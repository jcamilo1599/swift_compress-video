//
//  CompressionSettings.swift
//  Compacto
//
//  Opciones que elige el usuario y el plan de salida calculado a partir de ellas.
//

import Foundation
import CoreGraphics

enum CompressionLevel: String, CaseIterable, Identifiable, Codable, Sendable {
    case light, balanced, strong, maximum

    var id: String { rawValue }

    /// Lado corto máximo (p. ej. 1080 = 1080p). `nil` conserva la resolución original.
    var shortSideCap: Int? {
        switch self {
        case .light: nil
        case .balanced: 1080
        case .strong: 720
        case .maximum: 480
        }
    }

    var frameRateCap: Double {
        switch self {
        case .light, .balanced: 60
        case .strong, .maximum: 30
        }
    }

    /// Bits por píxel y fotograma (referencia H.264 a 30 fps).
    var bitsPerPixel: Double {
        switch self {
        case .light: 0.11
        case .balanced: 0.075
        case .strong: 0.055
        case .maximum: 0.04
        }
    }

    /// Fracción máxima del bitrate original que puede usar el resultado.
    var sourceRatioCap: Double {
        switch self {
        case .light: 0.75
        case .balanced: 0.5
        case .strong: 0.3
        case .maximum: 0.16
        }
    }

    var audioBitrate: Int {
        switch self {
        case .light: 160_000
        case .balanced: 128_000
        case .strong: 96_000
        case .maximum: 64_000
        }
    }

    var index: Int { Self.allCases.firstIndex(of: self) ?? 0 }
}

enum ResolutionOption: String, CaseIterable, Identifiable, Codable, Sendable {
    case automatic, original, uhd2160, qhd1440, fhd1080, hd720, sd540, sd480

    var id: String { rawValue }

    var shortSide: Int? {
        switch self {
        case .automatic, .original: nil
        case .uhd2160: 2160
        case .qhd1440: 1440
        case .fhd1080: 1080
        case .hd720: 720
        case .sd540: 540
        case .sd480: 480
        }
    }
}

enum FrameRateOption: String, CaseIterable, Identifiable, Codable, Sendable {
    case automatic, original, fps60, fps30, fps24

    var id: String { rawValue }

    var cap: Double? {
        switch self {
        case .automatic, .original: nil
        case .fps60: 60
        case .fps30: 30
        case .fps24: 24
        }
    }
}

enum VideoFormat: String, CaseIterable, Identifiable, Codable, Sendable {
    case hevc, h264

    var id: String { rawValue }

    var label: String {
        switch self {
        case .hevc: "HEVC"
        case .h264: "H.264"
        }
    }

    /// Eficiencia relativa frente a H.264.
    var efficiency: Double {
        switch self {
        case .hevc: 0.62
        case .h264: 1.0
        }
    }
}

struct CompressionSettings: Codable, Equatable, Sendable {
    var level: CompressionLevel = .balanced
    var resolution: ResolutionOption = .automatic
    var frameRate: FrameRateOption = .automatic
    var format: VideoFormat = .hevc
    var keepAudio = true

    var hasAdvancedChanges: Bool {
        resolution != .automatic || frameRate != .automatic || format != .hevc || !keepAudio
    }

    func with(level: CompressionLevel) -> CompressionSettings {
        var copy = self
        copy.level = level
        return copy
    }
}

struct AudioPlan: Equatable, Sendable {
    var bitrate: Int
    var channels: Int
    var sampleRate: Double
}

struct OutputPlan: Equatable, Sendable {
    var renderSize: CGSize
    var frameRate: Double
    var videoBitrate: Int
    var format: VideoFormat
    var preserveHDR: Bool
    var audio: AudioPlan?

    static let minimumVideoBitrate = 120_000.0
    static let maximumLongSide = 4096.0

    /// Duración de la muestra que se codifica para la vista previa (segundos).
    static let sampleLength = 2.0

    /// Relación entre el bitrate medido en la muestra y el objetivo (0,2...1).
    func complexity(measuredVideoBitrate: Double) -> Double {
        guard videoBitrate > 0, measuredVideoBitrate > 0 else { return 1 }
        return min(max(measuredVideoBitrate / Double(videoBitrate), 0.2), 1)
    }

    /// Tamaño estimado del archivo resultante.
    /// - Parameter complexity: relación medida en una muestra corta (1 = el codificador usa todo el objetivo).
    ///
    /// El control de tasa de los codificadores por hardware empieza por debajo del objetivo y
    /// se acerca a él con el tiempo, así que la muestra pesa menos cuanto más largo es el video.
    func estimatedBytes(duration: Double, complexity: Double = 1) -> Int64 {
        let ratio = min(max(complexity, 0.2), 1)
        let sampleWeight = min(1, pow(Self.sampleLength / max(duration, 0.1), 0.3))
        let video = Double(videoBitrate) * (1 - (1 - ratio) * sampleWeight)
        let audioBits = Double(audio?.bitrate ?? 0)
        let payload = (video + audioBits) * max(duration, 0) / 8
        return Int64(payload * 1.012 + 32_000)
    }
}

extension CompressionSettings {
    func plan(for source: SourceVideo) -> OutputPlan {
        let width = max(source.size.width, 2)
        let height = max(source.size.height, 2)
        let shortSide = min(width, height)

        let cap: Int? = switch resolution {
        case .automatic: level.shortSideCap
        case .original: nil
        default: resolution.shortSide
        }

        var scale = 1.0
        if let cap, shortSide > Double(cap) {
            scale = Double(cap) / shortSide
        }
        let longSide = max(width, height) * scale
        if longSide > OutputPlan.maximumLongSide {
            scale *= OutputPlan.maximumLongSide / longSide
        }
        let renderSize = CGSize(width: Self.even(width * scale), height: Self.even(height * scale))

        let sourceFrameRate = source.frameRate > 0 ? source.frameRate : 30
        let frameRateCap: Double = switch frameRate {
        case .automatic: level.frameRateCap
        case .original: 240
        default: frameRate.cap ?? 240
        }
        let fps = min(sourceFrameRate, frameRateCap)

        // Modelo de bits por píxel: los fotogramas extra cuestan menos que los primeros.
        let pixels = renderSize.width * renderSize.height
        let effectiveFrames = 30 * pow(fps / 30, 0.75)
        var bitrate = pixels * level.bitsPerPixel * effectiveFrames * format.efficiency

        if source.videoBitrate > 0 {
            bitrate = min(bitrate, source.videoBitrate * level.sourceRatioCap)
        }
        bitrate = max(bitrate, OutputPlan.minimumVideoBitrate)
        if source.videoBitrate > 0 {
            // Nunca usar más bits que el original.
            bitrate = min(bitrate, source.videoBitrate * 0.95)
        }

        var audio: AudioPlan?
        if keepAudio, source.hasAudio {
            let channels = min(max(source.audioChannels, 1), 2)
            let sampleRate: Double = switch source.audioSampleRate {
            case 44_100, 48_000: source.audioSampleRate
            case let rate where rate > 44_100: 48_000
            default: 44_100
            }
            var audioBitrate = level.audioBitrate
            if source.audioBitrate > 0 {
                audioBitrate = min(audioBitrate, Int(source.audioBitrate))
            }
            let floor = channels == 1 ? 32_000 : 64_000
            audioBitrate = max(audioBitrate, floor)
            audioBitrate = (audioBitrate / 1000) * 1000
            audio = AudioPlan(bitrate: audioBitrate, channels: channels, sampleRate: sampleRate)
        }

        return OutputPlan(
            renderSize: renderSize,
            frameRate: fps,
            videoBitrate: Int(bitrate.rounded()),
            format: format,
            preserveHDR: source.isHDR && format == .hevc,
            audio: audio
        )
    }

    private static func even(_ value: Double) -> Double {
        max(2, (value / 2).rounded() * 2)
    }
}
