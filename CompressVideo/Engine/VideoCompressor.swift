//
//  VideoCompressor.swift
//  Compacto
//
//  Recodifica un video con AVAssetReader + AVAssetWriter.
//
//  Para no afectar al rendimiento del dispositivo:
//  • el trabajo corre en colas de prioridad `utility`, por debajo de la interfaz;
//  • el escalado y la rotación se hacen en GPU y la codificación en el codificador
//    por hardware (VideoToolbox), con la pista de eficiencia energética activada;
//  • los fotogramas se procesan de uno en uno (sin cargar el video en memoria);
//  • si el dispositivo se calienta, el ritmo de procesamiento baja automáticamente.
//

import AVFoundation
import CoreMedia
import VideoToolbox

final class VideoCompressor: @unchecked Sendable {
    private let lock = NSLock()
    private var cancelled = false
    private var activeReader: AVAssetReader?

    private let videoQueue = DispatchQueue(label: "com.faacil.compacto.video", qos: .utility)
    private let audioQueue = DispatchQueue(label: "com.faacil.compacto.audio", qos: .utility)

    var isCancelled: Bool { lock.withLock { cancelled } }

    func cancel() {
        lock.withLock {
            cancelled = true
            // Solo se cancela un lector que ya empezó a leer: cancelarlo antes de
            // `startReading()` hace fallar a AVFoundation.
            if let reader = activeReader, reader.status == .reading {
                reader.cancelReading()
            }
        }
    }

    /// Comprime `source` en `destination` (MP4) siguiendo `plan`.
    /// - Parameters:
    ///   - timeRange: tramo a codificar (se usa para las muestras de vista previa).
    ///   - copyMetadata: conserva fecha de creación y ubicación del original.
    ///   - progress: fracción completada (0...1), llamada con poca frecuencia.
    func compress(
        source: URL,
        destination: URL,
        plan: OutputPlan,
        timeRange: CMTimeRange? = nil,
        copyMetadata: Bool = true,
        progress: (@Sendable (Double) -> Void)? = nil
    ) async throws {
        try await withTaskCancellationHandler {
            try await run(
                source: source, destination: destination, plan: plan,
                timeRange: timeRange, copyMetadata: copyMetadata, progress: progress
            )
        } onCancel: {
            self.cancel()
        }
    }

    // MARK: - Implementación

    private func run(
        source: URL,
        destination: URL,
        plan: OutputPlan,
        timeRange: CMTimeRange?,
        copyMetadata: Bool,
        progress: (@Sendable (Double) -> Void)?
    ) async throws {
        try? FileManager.default.removeItem(at: destination)

        let asset = AVURLAsset(url: source)
        let duration = try await asset.load(.duration)
        guard let videoTrack = try await asset.loadTracks(withMediaType: .video).first else {
            throw CompressionError.noVideoTrack
        }
        let audioTrack = plan.audio == nil ? nil : try await asset.loadTracks(withMediaType: .audio).first
        let naturalSize = try await videoTrack.load(.naturalSize)
        let transform = try await videoTrack.load(.preferredTransform)
        let formats = try await videoTrack.load(.formatDescriptions)
        let range = timeRange ?? CMTimeRange(start: .zero, duration: duration)

        let reader: AVAssetReader
        let writer: AVAssetWriter
        do {
            reader = try AVAssetReader(asset: asset)
            writer = try AVAssetWriter(outputURL: destination, fileType: .mp4)
        } catch {
            throw CompressionError.cannotRead
        }
        reader.timeRange = range
        writer.shouldOptimizeForNetworkUse = true

        // Video: composición (rotación + escalado + fotogramas por segundo) en GPU.
        let colors = Self.colorProperties(plan: plan, format: formats.first)
        let composition = Self.makeComposition(
            track: videoTrack, naturalSize: naturalSize, transform: transform,
            duration: duration, plan: plan, colors: colors
        )
        let pixelFormat = plan.preserveHDR
            ? kCVPixelFormatType_420YpCbCr10BiPlanarVideoRange
            : kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange
        let videoOutput = AVAssetReaderVideoCompositionOutput(
            videoTracks: [videoTrack],
            videoSettings: [
                kCVPixelBufferPixelFormatTypeKey as String: pixelFormat,
                kCVPixelBufferIOSurfacePropertiesKey as String: [String: Any](),
            ]
        )
        videoOutput.videoComposition = composition
        videoOutput.alwaysCopiesSampleData = false

        guard let videoSettings = Self.videoSettings(plan: plan, colors: colors, writer: writer) else {
            throw CompressionError.cannotWrite
        }
        let videoInput = AVAssetWriterInput(mediaType: .video, outputSettings: videoSettings)
        videoInput.expectsMediaDataInRealTime = false
        guard reader.canAdd(videoOutput), writer.canAdd(videoInput) else {
            throw CompressionError.cannotWrite
        }
        reader.add(videoOutput)
        writer.add(videoInput)

        // Audio: AAC estéreo/mono.
        var audioPair: (output: AVAssetReaderTrackOutput, input: AVAssetWriterInput)?
        if let audioTrack, let audioPlan = plan.audio,
           let audioSettings = Self.audioSettings(plan: audioPlan, writer: writer) {
            var readerSettings: [String: Any] = [
                AVFormatIDKey: kAudioFormatLinearPCM,
                AVSampleRateKey: audioPlan.sampleRate,
                AVNumberOfChannelsKey: audioPlan.channels,
                AVLinearPCMBitDepthKey: 16,
                AVLinearPCMIsFloatKey: false,
                AVLinearPCMIsBigEndianKey: false,
                AVLinearPCMIsNonInterleaved: false,
            ]
            readerSettings[AVChannelLayoutKey] = Self.channelLayout(channels: audioPlan.channels)
            let output = AVAssetReaderTrackOutput(track: audioTrack, outputSettings: readerSettings)
            output.alwaysCopiesSampleData = false
            let input = AVAssetWriterInput(mediaType: .audio, outputSettings: audioSettings)
            input.expectsMediaDataInRealTime = false
            if reader.canAdd(output), writer.canAdd(input) {
                reader.add(output)
                writer.add(input)
                audioPair = (output, input)
            }
        }

        if copyMetadata {
            writer.metadata = await Self.preservedMetadata(of: asset)
        }

        // Inicio atómico respecto a `cancel()`.
        let started: Bool? = lock.withLock {
            guard !cancelled else { return nil }
            activeReader = reader
            return reader.startReading()
        }
        defer { lock.withLock { activeReader = nil } }
        guard let started else { throw CancellationError() }
        guard started else {
            throw Self.mapReaderError(reader.error)
        }
        guard writer.startWriting() else {
            reader.cancelReading()
            throw Self.mapWriterError(writer.error)
        }
        writer.startSession(atSourceTime: range.start)

        let reporter = ProgressReporter(start: range.start.seconds, length: range.duration.seconds, handler: progress)

        async let videoFinished: Void = pump(
            output: videoOutput, input: videoInput, queue: videoQueue, throttle: true,
            onSample: { reporter.report(CMSampleBufferGetPresentationTimeStamp($0).seconds) }
        )
        if let audioPair {
            await pump(output: audioPair.output, input: audioPair.input, queue: audioQueue, throttle: false, onSample: nil)
        }
        await videoFinished

        if isCancelled {
            reader.cancelReading()
            writer.cancelWriting()
            try? FileManager.default.removeItem(at: destination)
            throw CancellationError()
        }
        if reader.status == .failed {
            writer.cancelWriting()
            try? FileManager.default.removeItem(at: destination)
            throw Self.mapReaderError(reader.error)
        }
        if writer.status == .failed {
            reader.cancelReading()
            try? FileManager.default.removeItem(at: destination)
            throw Self.mapWriterError(writer.error)
        }

        await writer.finishWriting()
        guard writer.status == .completed else {
            try? FileManager.default.removeItem(at: destination)
            throw Self.mapWriterError(writer.error)
        }
        progress?(1)
    }

    /// Mueve muestras del lector al escritor cuando el escritor está listo.
    private func pump(
        output: AVAssetReaderOutput,
        input: AVAssetWriterInput,
        queue: DispatchQueue,
        throttle: Bool,
        onSample: ((CMSampleBuffer) -> Void)?
    ) async {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            let state = PumpState()
            input.requestMediaDataWhenReady(on: queue) { [self] in
                guard !state.finished else { return }
                while input.isReadyForMoreMediaData {
                    if isCancelled {
                        state.finish(input: input, continuation: continuation)
                        return
                    }
                    let buffer: CMSampleBuffer? = autoreleasepool { output.copyNextSampleBuffer() }
                    guard let buffer else {
                        state.finish(input: input, continuation: continuation)
                        return
                    }
                    onSample?(buffer)
                    if !input.append(buffer) {
                        state.finish(input: input, continuation: continuation)
                        return
                    }
                    if throttle { Self.throttleIfHot() }
                }
            }
        }
    }

    /// Reduce el ritmo si el dispositivo se está calentando.
    private static func throttleIfHot() {
        switch ProcessInfo.processInfo.thermalState {
        case .serious:
            Thread.sleep(forTimeInterval: 0.025)
        case .critical:
            Thread.sleep(forTimeInterval: 0.09)
        default:
            break
        }
    }

    // MARK: - Configuración

    static func frameDuration(for fps: Double) -> CMTime {
        let rate = max(1, fps)
        return CMTime(value: 1000, timescale: CMTimeScale((rate * 1000).rounded()))
    }

    private static func makeComposition(
        track: AVAssetTrack,
        naturalSize: CGSize,
        transform: CGAffineTransform,
        duration: CMTime,
        plan: OutputPlan,
        colors: ColorProperties
    ) -> AVMutableVideoComposition {
        let composition = AVMutableVideoComposition()
        composition.renderSize = plan.renderSize
        composition.frameDuration = frameDuration(for: plan.frameRate)
        composition.colorPrimaries = colors.primaries
        composition.colorTransferFunction = colors.transfer
        composition.colorYCbCrMatrix = colors.matrix

        let displayRect = CGRect(origin: .zero, size: naturalSize).applying(transform)
        var layerTransform = transform.concatenating(
            CGAffineTransform(translationX: -displayRect.minX, y: -displayRect.minY)
        )
        let scaleX = plan.renderSize.width / max(abs(displayRect.width), 1)
        let scaleY = plan.renderSize.height / max(abs(displayRect.height), 1)
        layerTransform = layerTransform.concatenating(CGAffineTransform(scaleX: scaleX, y: scaleY))

        let layer = AVMutableVideoCompositionLayerInstruction(assetTrack: track)
        layer.setTransform(layerTransform, at: .zero)
        let instruction = AVMutableVideoCompositionInstruction()
        instruction.timeRange = CMTimeRange(start: .zero, duration: duration)
        instruction.layerInstructions = [layer]
        composition.instructions = [instruction]
        return composition
    }

    struct ColorProperties {
        var primaries: String
        var transfer: String
        var matrix: String

        var dictionary: [String: Any] {
            [
                AVVideoColorPrimariesKey: primaries,
                AVVideoTransferFunctionKey: transfer,
                AVVideoYCbCrMatrixKey: matrix,
            ]
        }
    }

    private static func colorProperties(plan: OutputPlan, format: CMFormatDescription?) -> ColorProperties {
        guard plan.preserveHDR else {
            return ColorProperties(
                primaries: AVVideoColorPrimaries_ITU_R_709_2,
                transfer: AVVideoTransferFunction_ITU_R_709_2,
                matrix: AVVideoYCbCrMatrix_ITU_R_709_2
            )
        }
        var transfer = AVVideoTransferFunction_ITU_R_2100_HLG
        if let format,
           let value = CMFormatDescriptionGetExtension(format, extensionKey: kCMFormatDescriptionExtension_TransferFunction) as? String,
           value == (kCMFormatDescriptionTransferFunction_SMPTE_ST_2084_PQ as String) {
            transfer = AVVideoTransferFunction_SMPTE_ST_2084_PQ
        }
        return ColorProperties(
            primaries: AVVideoColorPrimaries_ITU_R_2020,
            transfer: transfer,
            matrix: AVVideoYCbCrMatrix_ITU_R_2020
        )
    }

    /// Ajustes del codificador; prueba de más completo a más simple hasta que el escritor los acepte.
    static func videoSettings(plan: OutputPlan, colors: ColorProperties, writer: AVAssetWriter) -> [String: Any]? {
        let fps = max(1, Int(plan.frameRate.rounded()))
        var base: [String: Any] = [
            AVVideoAverageBitRateKey: plan.videoBitrate,
            AVVideoExpectedSourceFrameRateKey: fps,
            AVVideoMaxKeyFrameIntervalKey: fps * 2,
            AVVideoAllowFrameReorderingKey: true,
        ]
        let codec: AVVideoCodecType
        switch plan.format {
        case .hevc:
            codec = .hevc
            base[AVVideoProfileLevelKey] = plan.preserveHDR
                ? kVTProfileLevel_HEVC_Main10_AutoLevel as String
                : kVTProfileLevel_HEVC_Main_AutoLevel as String
        case .h264:
            codec = .h264
            base[AVVideoProfileLevelKey] = AVVideoProfileLevelH264HighAutoLevel
            base[AVVideoH264EntropyModeKey] = AVVideoH264EntropyModeCABAC
        }

        var efficient = base
        efficient[kVTCompressionPropertyKey_MaximizePowerEfficiency as String] = true
        if plan.preserveHDR {
            efficient[kVTCompressionPropertyKey_HDRMetadataInsertionMode as String] = kVTHDRMetadataInsertionMode_Auto as String
        }

        let minimal: [String: Any] = [
            AVVideoAverageBitRateKey: plan.videoBitrate,
            AVVideoMaxKeyFrameIntervalKey: fps * 2,
        ]

        for compression in [efficient, base, minimal] {
            for includeColors in [true, false] {
                var settings: [String: Any] = [
                    AVVideoCodecKey: codec,
                    AVVideoWidthKey: Int(plan.renderSize.width),
                    AVVideoHeightKey: Int(plan.renderSize.height),
                    AVVideoCompressionPropertiesKey: compression,
                ]
                if includeColors { settings[AVVideoColorPropertiesKey] = colors.dictionary }
                if writer.canApply(outputSettings: settings, forMediaType: .video) {
                    return settings
                }
            }
        }
        return nil
    }

    static func audioSettings(plan: AudioPlan, writer: AVAssetWriter) -> [String: Any]? {
        var candidates = [plan.bitrate]
        for fallback in [128_000, 96_000, 64_000] where !candidates.contains(fallback) {
            candidates.append(fallback)
        }
        for bitrate in candidates {
            var settings: [String: Any] = [
                AVFormatIDKey: kAudioFormatMPEG4AAC,
                AVSampleRateKey: plan.sampleRate,
                AVNumberOfChannelsKey: plan.channels,
                AVEncoderBitRateKey: bitrate,
            ]
            settings[AVChannelLayoutKey] = channelLayout(channels: plan.channels)
            if writer.canApply(outputSettings: settings, forMediaType: .audio) {
                return settings
            }
        }
        return nil
    }

    private static func channelLayout(channels: Int) -> Data {
        var layout = AudioChannelLayout()
        layout.mChannelLayoutTag = channels == 1 ? kAudioChannelLayoutTag_Mono : kAudioChannelLayoutTag_Stereo
        return Data(bytes: &layout, count: MemoryLayout<AudioChannelLayout>.size)
    }

    /// Fecha de creación, ubicación y datos de la cámara del video original.
    private static func preservedMetadata(of asset: AVAsset) async -> [AVMetadataItem] {
        guard let items = try? await asset.load(.metadata) else { return [] }
        let wanted: Set<AVMetadataIdentifier> = [
            .quickTimeMetadataCreationDate, .quickTimeMetadataLocationISO6709,
            .quickTimeMetadataMake, .quickTimeMetadataModel, .quickTimeMetadataSoftware,
            .commonIdentifierCreationDate, .commonIdentifierLocation,
            .commonIdentifierMake, .commonIdentifierModel,
        ]
        return items.filter { item in
            guard let identifier = item.identifier else { return false }
            return wanted.contains(identifier)
        }
    }

    /// Códigos de AVFoundation: operación interrumpida (-11847) y servicios multimedia reiniciados (-11819).
    private static func isInterruption(_ error: Error?) -> Bool {
        guard let error = error as NSError?, error.domain == AVFoundationErrorDomain else { return false }
        return error.code == -11847 || error.code == -11819
    }

    private static func mapReaderError(_ error: Error?) -> Error {
        if isInterruption(error) { return CompressionError.interrupted }
        if let error { return CompressionError.failed(error.localizedDescription) }
        return CompressionError.cannotRead
    }

    private static func mapWriterError(_ error: Error?) -> Error {
        if isInterruption(error) { return CompressionError.interrupted }
        if let error = error as? AVError, error.code == .diskFull {
            return CompressionError.notEnoughSpace
        }
        if let error = error as NSError?, error.domain == NSCocoaErrorDomain,
           error.code == NSFileWriteOutOfSpaceError {
            return CompressionError.notEnoughSpace
        }
        if let error { return CompressionError.failed(error.localizedDescription) }
        return CompressionError.cannotWrite
    }
}

/// Estado de una bomba de muestras; solo se accede desde su cola serie.
private final class PumpState: @unchecked Sendable {
    private(set) var finished = false

    func finish(input: AVAssetWriterInput, continuation: CheckedContinuation<Void, Never>) {
        guard !finished else { return }
        finished = true
        input.markAsFinished()
        continuation.resume()
    }
}

/// Informa el progreso como mucho cada ~0,1 s para no saturar el hilo principal.
private final class ProgressReporter: @unchecked Sendable {
    private let start: Double
    private let length: Double
    private let handler: (@Sendable (Double) -> Void)?
    private var lastValue = -1.0
    private var lastTime = Date.distantPast

    init(start: Double, length: Double, handler: (@Sendable (Double) -> Void)?) {
        self.start = start
        self.length = length
        self.handler = handler
    }

    func report(_ seconds: Double) {
        guard let handler, length > 0, seconds.isFinite else { return }
        let value = min(max((seconds - start) / length, 0), 0.999)
        let now = Date()
        guard value - lastValue >= 0.002, now.timeIntervalSince(lastTime) >= 0.1 else { return }
        lastValue = value
        lastTime = now
        handler(value)
    }
}
