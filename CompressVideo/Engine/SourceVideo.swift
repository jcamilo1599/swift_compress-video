//
//  SourceVideo.swift
//  Compacto
//
//  Información técnica del video original que se va a comprimir.
//

import AVFoundation
import CoreMedia

enum VideoCodecKind: String, Sendable {
    case hevc, h264, prores, other

    var label: String {
        switch self {
        case .hevc: "HEVC"
        case .h264: "H.264"
        case .prores: "ProRes"
        case .other: "Video"
        }
    }

    init(subtype: FourCharCode) {
        switch subtype {
        case kCMVideoCodecType_HEVC, kCMVideoCodecType_HEVCWithAlpha, 0x68657631 /* hev1 */:
            self = .hevc
        case kCMVideoCodecType_H264:
            self = .h264
        case kCMVideoCodecType_AppleProRes422, kCMVideoCodecType_AppleProRes422HQ,
             kCMVideoCodecType_AppleProRes422LT, kCMVideoCodecType_AppleProRes422Proxy,
             kCMVideoCodecType_AppleProRes4444, kCMVideoCodecType_AppleProRes4444XQ,
             kCMVideoCodecType_AppleProResRAW, kCMVideoCodecType_AppleProResRAWHQ:
            self = .prores
        default:
            self = .other
        }
    }
}

struct SourceVideo: Equatable, Sendable {
    let url: URL
    let displayName: String
    let fileSize: Int64
    /// Duración en segundos.
    let duration: Double
    /// Tamaño de visualización (ya rotado según la orientación del video).
    let size: CGSize
    let frameRate: Double
    /// Bits por segundo de la pista de video.
    let videoBitrate: Double
    let hasAudio: Bool
    let audioBitrate: Double
    let audioChannels: Int
    let audioSampleRate: Double
    let codec: VideoCodecKind
    let isHDR: Bool
    let creationDate: Date?

    var aspectRatio: Double {
        guard size.height > 0 else { return 16.0 / 9.0 }
        return size.width / size.height
    }

    static func load(from url: URL, displayName: String? = nil) async throws -> SourceVideo {
        let asset = AVURLAsset(url: url)
        let duration = try await asset.load(.duration).seconds
        guard let videoTrack = try await asset.loadTracks(withMediaType: .video).first else {
            throw CompressionError.noVideoTrack
        }
        guard duration.isFinite, duration > 0 else { throw CompressionError.unreadable }

        let naturalSize = try await videoTrack.load(.naturalSize)
        let transform = try await videoTrack.load(.preferredTransform)
        let nominalFrameRate = try await videoTrack.load(.nominalFrameRate)
        let estimatedRate = try await videoTrack.load(.estimatedDataRate)
        let formats = try await videoTrack.load(.formatDescriptions)
        let characteristics = try await videoTrack.load(.mediaCharacteristics)

        let rotated = CGRect(origin: .zero, size: naturalSize).applying(transform)
        let size = CGSize(width: abs(rotated.width).rounded(), height: abs(rotated.height).rounded())

        var codec = VideoCodecKind.other
        var transfer: String?
        if let format = formats.first {
            codec = VideoCodecKind(subtype: CMFormatDescriptionGetMediaSubType(format))
            transfer = CMFormatDescriptionGetExtension(
                format, extensionKey: kCMFormatDescriptionExtension_TransferFunction
            ) as? String
        }
        let hdrTransfers = [
            kCMFormatDescriptionTransferFunction_ITU_R_2100_HLG as String,
            kCMFormatDescriptionTransferFunction_SMPTE_ST_2084_PQ as String,
        ]
        let isHDR = characteristics.contains(.containsHDRVideo) || hdrTransfers.contains(transfer ?? "")

        var hasAudio = false
        var audioBitrate = 0.0
        var audioChannels = 0
        var audioSampleRate = 0.0
        if let audioTrack = try await asset.loadTracks(withMediaType: .audio).first {
            hasAudio = true
            audioBitrate = Double(try await audioTrack.load(.estimatedDataRate))
            let audioFormats = try await audioTrack.load(.formatDescriptions)
            if let format = audioFormats.first,
               let asbd = CMAudioFormatDescriptionGetStreamBasicDescription(format)?.pointee {
                audioChannels = Int(asbd.mChannelsPerFrame)
                audioSampleRate = asbd.mSampleRate
            }
        }

        let values = try? url.resourceValues(forKeys: [.fileSizeKey, .totalFileAllocatedSizeKey])
        let fileSize = Int64(values?.fileSize ?? values?.totalFileAllocatedSize ?? 0)

        var videoBitrate = Double(estimatedRate)
        if videoBitrate <= 0, fileSize > 0 {
            videoBitrate = max(0, Double(fileSize) * 8 / duration - audioBitrate)
        }

        let creationDate = try? await asset.load(.creationDate)?.load(.dateValue)

        return SourceVideo(
            url: url,
            displayName: displayName ?? url.lastPathComponent,
            fileSize: fileSize,
            duration: duration,
            size: size,
            frameRate: nominalFrameRate > 0 ? Double(nominalFrameRate) : 30,
            videoBitrate: videoBitrate,
            hasAudio: hasAudio,
            audioBitrate: audioBitrate,
            audioChannels: audioChannels,
            audioSampleRate: audioSampleRate,
            codec: codec,
            isHDR: isHDR,
            creationDate: creationDate ?? nil
        )
    }
}

enum CompressionError: LocalizedError, Equatable {
    case noVideoTrack
    case unreadable
    case cannotRead
    case cannotWrite
    case interrupted
    case notEnoughSpace
    case failed(String)

    var errorDescription: String? {
        switch self {
        case .noVideoTrack:
            String(localized: "This file doesn't contain a video track.")
        case .unreadable:
            String(localized: "This video can't be read. It may be damaged or use an unsupported format.")
        case .cannotRead:
            String(localized: "The video couldn't be read. Try another video.")
        case .cannotWrite:
            String(localized: "The compressed video couldn't be created.")
        case .interrupted:
            String(localized: "Compression was interrupted. Keep Compacto open while it works and try again.")
        case .notEnoughSpace:
            String(localized: "There isn't enough free storage on this device for the compressed video.")
        case .failed(let message):
            message
        }
    }
}
