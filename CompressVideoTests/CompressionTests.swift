//
//  CompressionTests.swift
//  CompressVideoTests
//

import XCTest
import AVFoundation
import CoreGraphics
@testable import Compacto

final class CompressionPlanTests: XCTestCase {
    private func source(
        width: Double = 3840, height: Double = 2160, fps: Double = 60,
        videoBitrate: Double = 50_000_000, duration: Double = 60, hdr: Bool = false
    ) -> SourceVideo {
        SourceVideo(
            url: URL(fileURLWithPath: "/tmp/x.mov"), displayName: "x.mov",
            fileSize: Int64((videoBitrate + 256_000) * duration / 8),
            duration: duration, size: CGSize(width: width, height: height),
            frameRate: fps, videoBitrate: videoBitrate, hasAudio: true,
            audioBitrate: 256_000, audioChannels: 2, audioSampleRate: 48_000,
            codec: .hevc, isHDR: hdr, creationDate: nil
        )
    }

    func testLevelsShrinkProgressively() {
        let video = source()
        let sizes = CompressionLevel.allCases.map {
            CompressionSettings(level: $0).plan(for: video).estimatedBytes(duration: video.duration)
        }
        XCTAssertEqual(sizes, sizes.sorted(by: >), "Cada nivel debe producir un archivo más pequeño que el anterior")
        XCTAssertLessThan(sizes[0], video.fileSize)
        XCTAssertLessThan(Double(sizes[1]) / Double(video.fileSize), 0.25, "Balanceado en 4K60 debe ahorrar más del 75 %")
    }

    func testResolutionCapsAndPortraitOrientation() {
        let landscape = CompressionSettings(level: .balanced).plan(for: source())
        XCTAssertEqual(landscape.renderSize, CGSize(width: 1920, height: 1080))
        XCTAssertEqual(landscape.frameRate, 60)

        let portrait = CompressionSettings(level: .strong).plan(for: source(width: 1080, height: 1920, fps: 30))
        XCTAssertEqual(portrait.renderSize, CGSize(width: 720, height: 1280))
        XCTAssertEqual(portrait.frameRate, 30)

        var original = CompressionSettings(level: .maximum)
        original.resolution = .original
        original.frameRate = .original
        let kept = original.plan(for: source())
        XCTAssertEqual(kept.renderSize, CGSize(width: 3840, height: 2160))
        XCTAssertEqual(kept.frameRate, 60)
    }

    func testNeverUpscalesAndDimensionsAreEven() {
        let small = source(width: 641, height: 359, fps: 24, videoBitrate: 900_000)
        for level in CompressionLevel.allCases {
            let plan = CompressionSettings(level: level).plan(for: small)
            XCTAssertLessThanOrEqual(plan.renderSize.width, 642)
            XCTAssertEqual(Int(plan.renderSize.width) % 2, 0)
            XCTAssertEqual(Int(plan.renderSize.height) % 2, 0)
            XCTAssertLessThan(Double(plan.videoBitrate), 900_000, "Nunca debe superar el bitrate original")
        }
    }

    func testAudioAndHDROptions() {
        var settings = CompressionSettings(level: .balanced)
        XCTAssertEqual(settings.plan(for: source()).audio?.bitrate, 128_000)
        settings.keepAudio = false
        XCTAssertNil(settings.plan(for: source()).audio)

        let hdr = source(hdr: true)
        XCTAssertTrue(CompressionSettings(format: .hevc).plan(for: hdr).preserveHDR)
        XCTAssertFalse(CompressionSettings(format: .h264).plan(for: hdr).preserveHDR)
        XCTAssertGreaterThan(
            CompressionSettings(format: .h264).plan(for: source()).videoBitrate,
            CompressionSettings(format: .hevc).plan(for: source()).videoBitrate
        )
    }

    func testMeasuredSampleRefinesEstimate() {
        let plan = CompressionSettings().plan(for: source())
        let model = plan.estimatedBytes(duration: 60)
        let simple = plan.complexity(measuredVideoBitrate: Double(plan.videoBitrate) / 4)
        XCTAssertLessThan(simple, 0.3)
        XCTAssertLessThan(plan.estimatedBytes(duration: 60, complexity: simple), model)
        XCTAssertEqual(plan.complexity(measuredVideoBitrate: Double(plan.videoBitrate) * 3), 1)
        XCTAssertEqual(plan.estimatedBytes(duration: 60, complexity: 1), model)
    }
}

final class VideoCompressorTests: XCTestCase {
    private var workDir: URL!

    override func setUpWithError() throws {
        workDir = FileManager.default.temporaryDirectory.appendingPathComponent("CompactoTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: workDir, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: workDir)
    }

    func testCompressesRotatedVideoWithAudio() async throws {
        let input = workDir.appendingPathComponent("input.mov")
        try await TestVideo.make(at: input, width: 1280, height: 720, seconds: 3, rotateToPortrait: true)

        let source = try await SourceVideo.load(from: input)
        XCTAssertEqual(source.size, CGSize(width: 720, height: 1280), "El tamaño debe tener en cuenta la rotación")
        XCTAssertTrue(source.hasAudio)

        let plan = CompressionSettings(level: .strong).plan(for: source)
        XCTAssertEqual(plan.renderSize, CGSize(width: 720, height: 1280))

        let output = workDir.appendingPathComponent("output.mp4")
        let progress = ProgressBox()
        try await VideoCompressor().compress(source: input, destination: output, plan: plan) { value in
            progress.values.append(value)
        }

        let result = try await SourceVideo.load(from: output)
        XCTAssertEqual(result.size, plan.renderSize)
        XCTAssertEqual(result.duration, source.duration, accuracy: 0.15)
        XCTAssertTrue(result.hasAudio)
        XCTAssertEqual(result.codec, .hevc)
        XCTAssertLessThan(result.fileSize, source.fileSize, "El resultado debe pesar menos que el original")
        XCTAssertEqual(progress.values.last, 1)
    }

    func testH264WithoutAudioAndLowerFrameRate() async throws {
        let input = workDir.appendingPathComponent("input.mov")
        try await TestVideo.make(at: input, width: 1280, height: 720, seconds: 2, fps: 60)
        let source = try await SourceVideo.load(from: input)

        var settings = CompressionSettings(level: .balanced)
        settings.format = .h264
        settings.keepAudio = false
        settings.frameRate = .fps30
        settings.resolution = .sd480
        let plan = settings.plan(for: source)

        let output = workDir.appendingPathComponent("output.mp4")
        try await VideoCompressor().compress(source: input, destination: output, plan: plan)
        let result = try await SourceVideo.load(from: output)
        XCTAssertEqual(result.codec, .h264)
        XCTAssertFalse(result.hasAudio)
        XCTAssertEqual(result.size, CGSize(width: 854, height: 480))
        XCTAssertEqual(result.frameRate, 30, accuracy: 1.5)
    }

    func testCancellationRemovesPartialFile() async throws {
        let input = workDir.appendingPathComponent("input.mov")
        try await TestVideo.make(at: input, width: 1920, height: 1080, seconds: 6)
        let source = try await SourceVideo.load(from: input)
        let plan = CompressionSettings(level: .light).plan(for: source)
        let output = workDir.appendingPathComponent("output.mp4")

        let compressor = VideoCompressor()
        let task = Task {
            try await compressor.compress(source: input, destination: output, plan: plan)
        }
        try await Task.sleep(for: .milliseconds(150))
        compressor.cancel()
        do {
            try await task.value
            XCTFail("Debería haberse cancelado")
        } catch {
            XCTAssertTrue(error is CancellationError, "Error inesperado: \(error)")
        }
        XCTAssertFalse(FileManager.default.fileExists(atPath: output.path))
    }

    func testPreviewProducesFramesAndMeasuredBitrate() async throws {
        let input = workDir.appendingPathComponent("input.mov")
        try await TestVideo.make(at: input, width: 1920, height: 1080, seconds: 5)
        let source = try await SourceVideo.load(from: input)
        let plan = CompressionSettings(level: .strong).plan(for: source)

        let preview = try await PreviewGenerator.make(source: source, plan: plan, compressor: VideoCompressor())
        XCTAssertGreaterThan(preview.measuredVideoBitrate, 0)
        XCTAssertEqual(preview.compressed.width, Int(plan.renderSize.width))
        XCTAssertEqual(preview.original.width, 1920)
        let clip = AVURLAsset(url: preview.clipURL)
        let clipDuration = try await clip.load(.duration).seconds
        XCTAssertEqual(clipDuration, PreviewGenerator.sampleLength, accuracy: 0.2)
        WorkFiles.remove(preview.clipURL)
    }

    func testPowerEfficientSettingsAreAccepted() throws {
        let output = workDir.appendingPathComponent("probe.mp4")
        let writer = try AVAssetWriter(outputURL: output, fileType: .mp4)
        let plan = OutputPlan(
            renderSize: CGSize(width: 1920, height: 1080), frameRate: 30, videoBitrate: 4_000_000,
            format: .hevc, preserveHDR: false, audio: nil
        )
        let colors = VideoCompressor.ColorProperties(
            primaries: AVVideoColorPrimaries_ITU_R_709_2,
            transfer: AVVideoTransferFunction_ITU_R_709_2,
            matrix: AVVideoYCbCrMatrix_ITU_R_709_2
        )
        let settings = try XCTUnwrap(VideoCompressor.videoSettings(plan: plan, colors: colors, writer: writer))
        let compression = try XCTUnwrap(settings[AVVideoCompressionPropertiesKey] as? [String: Any])
        print("Ajustes aceptados:", compression.keys.sorted())
        XCTAssertNotNil(compression[AVVideoAverageBitRateKey])
    }
}

private final class ProgressBox: @unchecked Sendable {
    var values: [Double] = []
}

/// Genera videos de prueba con ruido (para que el codificador tenga trabajo real) y audio.
enum TestVideo {
    static func make(
        at url: URL, width: Int, height: Int, seconds: Double, fps: Int = 30,
        rotateToPortrait: Bool = false
    ) async throws {
        let writer = try AVAssetWriter(outputURL: url, fileType: .mov)
        let videoInput = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: width,
            AVVideoHeightKey: height,
            AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 20_000_000],
        ])
        videoInput.expectsMediaDataInRealTime = false
        if rotateToPortrait {
            videoInput.transform = CGAffineTransform(rotationAngle: .pi / 2)
        }
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(
            assetWriterInput: videoInput,
            sourcePixelBufferAttributes: [
                kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
                kCVPixelBufferWidthKey as String: width,
                kCVPixelBufferHeightKey as String: height,
            ]
        )
        let audioInput = AVAssetWriterInput(mediaType: .audio, outputSettings: [
            AVFormatIDKey: kAudioFormatMPEG4AAC,
            AVSampleRateKey: 48_000,
            AVNumberOfChannelsKey: 2,
            AVEncoderBitRateKey: 192_000,
        ])
        audioInput.expectsMediaDataInRealTime = false
        writer.add(videoInput)
        writer.add(audioInput)
        XCTAssertTrue(writer.startWriting())
        writer.startSession(atSourceTime: .zero)

        // Se alimenta la entrada que esté lista: AVAssetWriter intercala ambas pistas.
        let frames = Int(seconds * Double(fps))
        let sampleRate = 48_000
        let totalSamples = Int(seconds * Double(sampleRate))
        let chunk = 4800
        var written = 0
        var index = 0
        while index < frames || written < totalSamples {
            var progressed = false
            if index < frames, videoInput.isReadyForMoreMediaData {
                guard let pool = adaptor.pixelBufferPool else { throw CompressionError.cannotWrite }
                var buffer: CVPixelBuffer?
                CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer)
                guard let buffer else { throw CompressionError.cannotWrite }
                draw(into: buffer, frame: index, width: width, height: height)
                adaptor.append(buffer, withPresentationTime: CMTime(value: CMTimeValue(index), timescale: CMTimeScale(fps)))
                index += 1
                progressed = true
                if index == frames { videoInput.markAsFinished() }
            }
            if written < totalSamples, audioInput.isReadyForMoreMediaData {
                let count = min(chunk, totalSamples - written)
                audioInput.append(try sineBuffer(start: written, count: count, sampleRate: sampleRate))
                written += count
                progressed = true
                if written == totalSamples { audioInput.markAsFinished() }
            }
            if !progressed { try await Task.sleep(for: .milliseconds(1)) }
        }
        await writer.finishWriting()
        XCTAssertEqual(writer.status, .completed, "\(String(describing: writer.error))")
    }

    private static func draw(into buffer: CVPixelBuffer, frame: Int, width: Int, height: Int) {
        CVPixelBufferLockBaseAddress(buffer, [])
        defer { CVPixelBufferUnlockBaseAddress(buffer, []) }
        guard let base = CVPixelBufferGetBaseAddress(buffer) else { return }
        let bytesPerRow = CVPixelBufferGetBytesPerRow(buffer)
        arc4random_buf(base, bytesPerRow * height)
        let context = CGContext(
            data: base, width: width, height: height, bitsPerComponent: 8, bytesPerRow: bytesPerRow,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        )
        context?.setFillColor(CGColor(red: 0.2, green: 0.3, blue: 0.8, alpha: 0.82))
        context?.fill(CGRect(x: 0, y: 0, width: width, height: height))
        let x = CGFloat(frame * 12 % width)
        context?.setFillColor(CGColor(red: 1, green: 0.6, blue: 0.1, alpha: 1))
        context?.fillEllipse(in: CGRect(x: x, y: CGFloat(height) / 3, width: CGFloat(height) / 3, height: CGFloat(height) / 3))
    }

    private static func sineBuffer(start: Int, count: Int, sampleRate: Int) throws -> CMSampleBuffer {
        var samples = [Int16](repeating: 0, count: count * 2)
        for index in 0..<count {
            let value = Int16(sin(2 * .pi * 440 * Double(start + index) / Double(sampleRate)) * 8000)
            samples[index * 2] = value
            samples[index * 2 + 1] = value
        }
        var asbd = AudioStreamBasicDescription(
            mSampleRate: Double(sampleRate), mFormatID: kAudioFormatLinearPCM,
            mFormatFlags: kLinearPCMFormatFlagIsSignedInteger | kLinearPCMFormatFlagIsPacked,
            mBytesPerPacket: 4, mFramesPerPacket: 1, mBytesPerFrame: 4, mChannelsPerFrame: 2,
            mBitsPerChannel: 16, mReserved: 0
        )
        var format: CMAudioFormatDescription?
        CMAudioFormatDescriptionCreate(
            allocator: nil, asbd: &asbd, layoutSize: 0, layout: nil,
            magicCookieSize: 0, magicCookie: nil, extensions: nil, formatDescriptionOut: &format
        )
        let data = samples.withUnsafeBytes { Data($0) }
        var block: CMBlockBuffer?
        CMBlockBufferCreateWithMemoryBlock(
            allocator: nil, memoryBlock: nil, blockLength: data.count, blockAllocator: nil,
            customBlockSource: nil, offsetToData: 0, dataLength: data.count, flags: 0, blockBufferOut: &block
        )
        guard let block, let format else { throw CompressionError.cannotWrite }
        data.withUnsafeBytes { raw in
            _ = CMBlockBufferReplaceDataBytes(with: raw.baseAddress!, blockBuffer: block, offsetIntoDestination: 0, dataLength: data.count)
        }
        var sampleBuffer: CMSampleBuffer?
        CMAudioSampleBufferCreateReadyWithPacketDescriptions(
            allocator: nil, dataBuffer: block, formatDescription: format, sampleCount: count,
            presentationTimeStamp: CMTime(value: CMTimeValue(start), timescale: CMTimeScale(sampleRate)),
            packetDescriptions: nil, sampleBufferOut: &sampleBuffer
        )
        guard let sampleBuffer else { throw CompressionError.cannotWrite }
        return sampleBuffer
    }
}
