//
//  PreviewGenerator.swift
//  Compacto
//
//  Codifica un fragmento corto del video con los ajustes elegidos para mostrar
//  cómo quedará (comparación antes/después) y medir el bitrate real del resultado.
//

import AVFoundation
import CoreGraphics

struct QualityPreview: Equatable, @unchecked Sendable {
    let plan: OutputPlan
    let original: CGImage
    let compressed: CGImage
    let clipURL: URL
    /// Bitrate de video medido en la muestra codificada (bits/s).
    let measuredVideoBitrate: Double

    static func == (lhs: QualityPreview, rhs: QualityPreview) -> Bool {
        lhs.clipURL == rhs.clipURL && lhs.plan == rhs.plan
    }
}

enum PreviewGenerator {
    static let sampleLength = OutputPlan.sampleLength

    static func sampleRange(duration: Double) -> CMTimeRange {
        let length = min(sampleLength, duration)
        let start = max(0, min(duration * 0.4 - length / 2, duration - length))
        return CMTimeRange(
            start: CMTime(seconds: start, preferredTimescale: 600),
            duration: CMTime(seconds: length, preferredTimescale: 600)
        )
    }

    static func make(source: SourceVideo, plan: OutputPlan, compressor: VideoCompressor) async throws -> QualityPreview {
        let range = sampleRange(duration: source.duration)
        let clipURL = WorkFiles.previews.appendingPathComponent("preview-\(UUID().uuidString).mp4")

        try await compressor.compress(
            source: source.url, destination: clipURL, plan: plan,
            timeRange: range, copyMetadata: false
        )
        try Task.checkCancellation()

        let clip = AVURLAsset(url: clipURL)
        var measured = 0.0
        if let track = try await clip.loadTracks(withMediaType: .video).first {
            measured = Double(try await track.load(.estimatedDataRate))
        }
        let clipDuration = try await clip.load(.duration).seconds
        let offset = min(1.0, max(0, clipDuration / 2))

        async let original = frame(
            of: AVURLAsset(url: source.url),
            at: range.start.seconds + offset
        )
        async let compressed = frame(of: clip, at: offset)
        let images = try await (original, compressed)

        return QualityPreview(
            plan: plan,
            original: images.0,
            compressed: images.1,
            clipURL: clipURL,
            measuredVideoBitrate: measured
        )
    }

    static func frame(of asset: AVAsset, at seconds: Double, maxSide: CGFloat = 2048) async throws -> CGImage {
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.requestedTimeToleranceBefore = CMTime(value: 1, timescale: 60)
        generator.requestedTimeToleranceAfter = CMTime(value: 1, timescale: 60)
        generator.maximumSize = CGSize(width: maxSide, height: maxSide)
        let time = CMTime(seconds: seconds, preferredTimescale: 600)
        return try await generator.image(at: time).image
    }

    static func thumbnail(for url: URL) async -> CGImage? {
        let asset = AVURLAsset(url: url)
        let duration = (try? await asset.load(.duration).seconds) ?? 0
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: 600, height: 600)
        let time = CMTime(seconds: min(1, duration / 3), preferredTimescale: 600)
        return try? await generator.image(at: time).image
    }
}

/// Carpetas temporales de trabajo. Se vacían al iniciar la app.
enum WorkFiles {
    static let root = FileManager.default.temporaryDirectory.appendingPathComponent("Compacto", isDirectory: true)
    static var imports: URL { folder("Imports") }
    static var previews: URL { folder("Previews") }
    static var exports: URL { folder("Exports") }

    private static func folder(_ name: String) -> URL {
        let url = root.appendingPathComponent(name, isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    static func cleanAll() {
        try? FileManager.default.removeItem(at: root)
    }

    static func remove(_ url: URL?) {
        guard let url, url.path.hasPrefix(root.path) else { return }
        try? FileManager.default.removeItem(at: url)
    }

    static func fileSize(_ url: URL) -> Int64 {
        let values = try? url.resourceValues(forKeys: [.fileSizeKey])
        return Int64(values?.fileSize ?? 0)
    }

    /// Espacio libre disponible para el archivo resultante.
    static func availableCapacity() -> Int64? {
        let values = try? root.deletingLastPathComponent()
            .resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey, .volumeAvailableCapacityKey])
        if let important = values?.volumeAvailableCapacityForImportantUsage, important > 0 {
            return important
        }
        return values?.volumeAvailableCapacity.map(Int64.init)
    }

    /// Nombre del archivo comprimido: "Nombre original-compacto.mp4".
    static func exportURL(for source: SourceVideo) -> URL {
        let base = (source.displayName as NSString).deletingPathExtension
        let clean = base.isEmpty ? "Video" : base
        let folder = exports.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("\(clean)-compacto.mp4")
    }
}
