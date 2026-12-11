// Genera un video de demostración (atardecer procedural en 4K) para las capturas de la tienda.
//
// Uso: swift scripts/make_demo_video.swift <salida.mov> [segundos]
//
// El video se dibuja por completo con CoreGraphics (sin material de terceros) y se codifica
// en HEVC a alto bitrate, con grano de película, para que se comporte como un video real.

import AVFoundation
import CoreGraphics
import Foundation

setbuf(stdout, nil)
let args = CommandLine.arguments
guard args.count >= 2 else { print("uso: make_demo_video.swift <salida.mov> [segundos]"); exit(1) }
let output = URL(fileURLWithPath: args[1])
let seconds = args.count > 2 ? Double(args[2])! : 24
let width = 3840, height = 2160, fps = 30

try? FileManager.default.removeItem(at: output)
let writer = try AVAssetWriter(outputURL: output, fileType: .mov)
let videoInput = AVAssetWriterInput(mediaType: .video, outputSettings: [
    AVVideoCodecKey: AVVideoCodecType.hevc,
    AVVideoWidthKey: width,
    AVVideoHeightKey: height,
    AVVideoCompressionPropertiesKey: [
        AVVideoAverageBitRateKey: 48_000_000,
        AVVideoExpectedSourceFrameRateKey: fps,
        AVVideoMaxKeyFrameIntervalKey: fps,
    ],
])
videoInput.expectsMediaDataInRealTime = false
let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: videoInput, sourcePixelBufferAttributes: [
    kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
    kCVPixelBufferWidthKey as String: width,
    kCVPixelBufferHeightKey as String: height,
])
let audioInput = AVAssetWriterInput(mediaType: .audio, outputSettings: [
    AVFormatIDKey: kAudioFormatMPEG4AAC,
    AVSampleRateKey: 48_000,
    AVNumberOfChannelsKey: 2,
    AVEncoderBitRateKey: 256_000,
])
audioInput.expectsMediaDataInRealTime = false
writer.add(videoInput)
writer.add(audioInput)

// Metadatos como los de una cámara.
let date = AVMutableMetadataItem()
date.identifier = .quickTimeMetadataCreationDate
date.value = "2026-11-21T17:42:09-0500" as NSString
writer.metadata = [date]

precondition(writer.startWriting())
writer.startSession(atSourceTime: .zero)

let space = CGColorSpace(name: CGColorSpace.sRGB)!
func rgb(_ r: Double, _ g: Double, _ b: Double, _ a: Double = 1) -> CGColor {
    CGColor(colorSpace: space, components: [r, g, b, a])!
}

/// Perfil de montaña: suma de senos con fase desplazada (paralaje).
func ridge(_ x: Double, seed: Double, shift: Double, amplitude: Double, base: Double) -> Double {
    let t = x / Double(width) * 6.0 + shift
    let v = sin(t * 1.3 + seed) * 0.5 + sin(t * 2.7 + seed * 2) * 0.25 + sin(t * 5.9 + seed * 3) * 0.12 + sin(t * 13.1 + seed) * 0.05
    return base - v * amplitude
}

func drawScene(_ ctx: CGContext, time t: Double) {
    let W = Double(width), H = Double(height)
    let horizon = H * 0.62
    let progress = t / seconds

    // Cielo.
    let sky = CGGradient(colorsSpace: space, colors: [
        rgb(0.10, 0.12, 0.33), rgb(0.36, 0.22, 0.52), rgb(0.93, 0.42, 0.38), rgb(1.0, 0.72, 0.42),
    ] as CFArray, locations: [0, 0.38, 0.78, 1])!
    ctx.drawLinearGradient(sky, start: CGPoint(x: 0, y: H), end: CGPoint(x: 0, y: H - horizon), options: [.drawsAfterEndLocation])

    // Sol que desciende lentamente, con halo.
    let sunX = W * 0.62
    let sunY = H - horizon + H * (0.16 - progress * 0.07)
    let halo = CGGradient(colorsSpace: space, colors: [rgb(1, 0.86, 0.6, 0.85), rgb(1, 0.6, 0.4, 0)] as CFArray, locations: [0, 1])!
    ctx.drawRadialGradient(halo, startCenter: CGPoint(x: sunX, y: sunY), startRadius: 0, endCenter: CGPoint(x: sunX, y: sunY), endRadius: H * 0.45, options: [])
    ctx.setFillColor(rgb(1, 0.93, 0.78))
    ctx.fillEllipse(in: CGRect(x: sunX - H * 0.075, y: sunY - H * 0.075, width: H * 0.15, height: H * 0.15))

    // Nubes alargadas que se desplazan.
    for i in 0..<7 {
        let cy = H - H * (0.12 + Double(i) * 0.055)
        let cx = (Double(i) * 0.37 * W + t * (40 + Double(i) * 12)).truncatingRemainder(dividingBy: W * 1.4) - W * 0.2
        ctx.setFillColor(rgb(1, 0.78, 0.7, 0.10 + Double(i % 3) * 0.04))
        ctx.fillEllipse(in: CGRect(x: cx, y: cy, width: W * 0.35, height: H * 0.025))
    }

    // Montañas en tres capas (paralaje).
    let layers: [(seed: Double, speed: Double, amp: Double, base: Double, color: CGColor)] = [
        (1.0, 0.010, H * 0.16, horizon - H * 0.10, rgb(0.42, 0.26, 0.48)),
        (2.3, 0.022, H * 0.12, horizon - H * 0.04, rgb(0.27, 0.17, 0.36)),
        (4.1, 0.040, H * 0.10, horizon + H * 0.01, rgb(0.14, 0.10, 0.22)),
    ]
    for layer in layers {
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 0, y: H - horizon))
        var x = 0.0
        while x <= W {
            let y = ridge(x, seed: layer.seed, shift: t * layer.speed * 6, amplitude: layer.amp, base: layer.base)
            path.addLine(to: CGPoint(x: x, y: H - y))
            x += 12
        }
        path.addLine(to: CGPoint(x: W, y: H - horizon))
        path.closeSubpath()
        ctx.addPath(path)
        ctx.setFillColor(layer.color)
        ctx.fillPath()
    }

    // Lago: reflejo del cielo, más oscuro, con destellos que se mueven.
    let lake = CGGradient(colorsSpace: space, colors: [rgb(0.62, 0.32, 0.36), rgb(0.12, 0.10, 0.25)] as CFArray, locations: [0, 1])!
    ctx.saveGState()
    ctx.clip(to: CGRect(x: 0, y: 0, width: W, height: H - horizon))
    ctx.drawLinearGradient(lake, start: CGPoint(x: 0, y: H - horizon), end: CGPoint(x: 0, y: 0), options: [])
    for i in 0..<60 {
        let depth = Double(i) / 60
        let y = (H - horizon) * (1 - depth) - 6
        let wobble = sin(t * 2.2 + Double(i) * 1.7) * 60
        let length = W * (0.03 + 0.12 * (1 - depth)) * (0.6 + 0.4 * sin(Double(i) * 3.1 + t))
        ctx.setFillColor(rgb(1, 0.85, 0.62, 0.35 * (1 - depth) + 0.05))
        ctx.fill(CGRect(x: sunX - length / 2 + wobble, y: y, width: length, height: 5 + depth * 10))
    }
    ctx.restoreGState()

    // Pájaros cruzando.
    ctx.setStrokeColor(rgb(0.12, 0.08, 0.18, 0.9))
    ctx.setLineWidth(7)
    ctx.setLineCap(.round)
    for i in 0..<5 {
        let bx = (t * 110 + Double(i) * 160).truncatingRemainder(dividingBy: W + 400) + W * 0.15
        let by = H - H * (0.24 + Double(i % 3) * 0.035) + sin(t * 3 + Double(i)) * 14
        let flap = 18 + sin(t * 9 + Double(i) * 2) * 12
        ctx.move(to: CGPoint(x: bx - 34, y: by + flap))
        ctx.addQuadCurve(to: CGPoint(x: bx, y: by), control: CGPoint(x: bx - 18, y: by + flap + 8))
        ctx.addQuadCurve(to: CGPoint(x: bx + 34, y: by + flap), control: CGPoint(x: bx + 18, y: by + flap + 8))
        ctx.strokePath()
    }
}

var frame = 0
let frames = Int(seconds * Double(fps))
let sampleRate = 48_000
let totalSamples = Int(seconds * Double(sampleRate))
var written = 0
var noiseState: UInt32 = 12345
let start = Date()

func audioBuffer(start: Int, count: Int) -> CMSampleBuffer {
    // Oleaje suave: ruido filtrado con envolvente lenta.
    var samples = [Int16](repeating: 0, count: count * 2)
    var last = 0.0
    for i in 0..<count {
        noiseState = noiseState &* 1664525 &+ 1013904223
        let white = Double(Int32(bitPattern: noiseState)) / Double(Int32.max)
        last = last * 0.985 + white * 0.015
        let time = Double(start + i) / Double(sampleRate)
        let envelope = 0.45 + 0.4 * sin(time * 0.9) * sin(time * 0.37 + 1)
        let value = Int16(max(-1, min(1, last * 9 * envelope)) * 9000)
        samples[i * 2] = value
        samples[i * 2 + 1] = value
    }
    var asbd = AudioStreamBasicDescription(
        mSampleRate: Double(sampleRate), mFormatID: kAudioFormatLinearPCM,
        mFormatFlags: kLinearPCMFormatFlagIsSignedInteger | kLinearPCMFormatFlagIsPacked,
        mBytesPerPacket: 4, mFramesPerPacket: 1, mBytesPerFrame: 4, mChannelsPerFrame: 2,
        mBitsPerChannel: 16, mReserved: 0
    )
    var format: CMAudioFormatDescription?
    CMAudioFormatDescriptionCreate(allocator: nil, asbd: &asbd, layoutSize: 0, layout: nil, magicCookieSize: 0, magicCookie: nil, extensions: nil, formatDescriptionOut: &format)
    let data = samples.withUnsafeBytes { Data($0) }
    var block: CMBlockBuffer?
    CMBlockBufferCreateWithMemoryBlock(allocator: nil, memoryBlock: nil, blockLength: data.count, blockAllocator: nil, customBlockSource: nil, offsetToData: 0, dataLength: data.count, flags: 0, blockBufferOut: &block)
    data.withUnsafeBytes { _ = CMBlockBufferReplaceDataBytes(with: $0.baseAddress!, blockBuffer: block!, offsetIntoDestination: 0, dataLength: data.count) }
    var buffer: CMSampleBuffer?
    CMAudioSampleBufferCreateReadyWithPacketDescriptions(allocator: nil, dataBuffer: block!, formatDescription: format!, sampleCount: count, presentationTimeStamp: CMTime(value: CMTimeValue(start), timescale: CMTimeScale(sampleRate)), packetDescriptions: nil, sampleBufferOut: &buffer)
    return buffer!
}

while frame < frames || written < totalSamples {
    var progressed = false
    if frame < frames, videoInput.isReadyForMoreMediaData, let pool = adaptor.pixelBufferPool {
        var pixelBuffer: CVPixelBuffer?
        CVPixelBufferPoolCreatePixelBuffer(nil, pool, &pixelBuffer)
        let buffer = pixelBuffer!
        CVPixelBufferLockBaseAddress(buffer, [])
        let base = CVPixelBufferGetBaseAddress(buffer)!
        let bytesPerRow = CVPixelBufferGetBytesPerRow(buffer)
        // Grano de película: ruido de fondo bajo la escena casi opaca.
        arc4random_buf(base, bytesPerRow * height)
        let ctx = CGContext(data: base, width: width, height: height, bitsPerComponent: 8, bytesPerRow: bytesPerRow, space: space,
                            bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
        ctx.beginTransparencyLayer(auxiliaryInfo: nil)
        ctx.setAlpha(0.955)
        drawScene(ctx, time: Double(frame) / Double(fps))
        ctx.endTransparencyLayer()
        CVPixelBufferUnlockBaseAddress(buffer, [])
        adaptor.append(buffer, withPresentationTime: CMTime(value: CMTimeValue(frame), timescale: CMTimeScale(fps)))
        frame += 1
        progressed = true
        if frame % 60 == 0 { print("fotograma \(frame)/\(frames)") }
        if frame == frames { videoInput.markAsFinished() }
    }
    if written < totalSamples, audioInput.isReadyForMoreMediaData {
        let count = min(4800, totalSamples - written)
        audioInput.append(audioBuffer(start: written, count: count))
        written += count
        progressed = true
        if written == totalSamples { audioInput.markAsFinished() }
    }
    if !progressed { usleep(1000) }
}

let semaphore = DispatchSemaphore(value: 0)
writer.finishWriting { semaphore.signal() }
semaphore.wait()
let size = (try? output.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
print("listo: \(output.path) — \(size / 1_000_000) MB en \(Int(Date().timeIntervalSince(start))) s, estado \(writer.status.rawValue) \(writer.error.map { "\($0)" } ?? "")")
