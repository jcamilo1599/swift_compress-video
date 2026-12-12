// Genera los recursos del icono de Compacto.
//
// Uso: swift scripts/make_icon.swift
//
// Produce:
//   CompressVideo/AppIcon.icon/Assets/glyph.svg      (capa del icono Liquid Glass)
//   CompressVideo/Assets.xcassets/AppIconVision...    (capas de visionOS)
//   metadata/icon-1024.png                            (vista previa / marketing)

import AppKit
import CoreGraphics

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let size: CGFloat = 1024

// Color de marca (igual a Theme.brand en la app): mandarina sólido, sin degradados.
let brand = CGColor(srgbRed: 0xEF / 255.0, green: 0x5B / 255.0, blue: 0x20 / 255.0, alpha: 1)
let brandIconJSON = String(format: "srgb:%.5f,%.5f,%.5f,1.00000", 0xEF / 255.0, 0x5B / 255.0, 0x20 / 255.0)

// MARK: - Geometría del glifo (en un lienzo de 1024)
//
// Una "pantalla" redondeada con el botón de reproducción calado y cuatro flechas
// diagonales que apuntan hacia ella: el video se comprime.

struct Glyph {
    /// Escala global (visionOS usa un glifo más pequeño porque su icono es circular).
    var scale: CGFloat = 1
    var center: CGPoint { CGPoint(x: size / 2, y: size / 2) }
    var screen: CGFloat { 380 * scale }
    var screenRadius: CGFloat { screen * 0.26 }
    var arrowLength: CGFloat { 118 * scale }
    var arrowGap: CGFloat { 30 * scale }
    var thickness: CGFloat { 48 * scale }

    var screenRect: CGRect {
        CGRect(x: center.x - screen / 2, y: center.y - screen / 2, width: screen, height: screen)
    }

    var triangle: [CGPoint] {
        let r = screen * 0.21
        let cx = center.x + r * 0.2
        let cy = center.y
        return [
            CGPoint(x: cx - r * 0.8, y: cy - r),
            CGPoint(x: cx + r, y: cy),
            CGPoint(x: cx - r * 0.8, y: cy + r),
        ]
    }

    var cornerRadius: CGFloat { screen * 0.035 }

    /// Cada flecha: cola, punta y los dos extremos de la cabeza.
    var arrows: [(tail: CGPoint, tip: CGPoint, headA: CGPoint, headB: CGPoint)] {
        [(-1.0, -1.0), (1.0, -1.0), (-1.0, 1.0), (1.0, 1.0)].map { sx, sy in
            let offset = screen / 2 + arrowGap
            let tip = CGPoint(x: center.x + sx * offset, y: center.y + sy * offset)
            let tail = CGPoint(x: tip.x + sx * arrowLength, y: tip.y + sy * arrowLength)
            let head = arrowLength * 0.62
            return (tail, tip, CGPoint(x: tip.x + sx * head, y: tip.y), CGPoint(x: tip.x, y: tip.y + sy * head))
        }
    }

    func roundedTrianglePath() -> CGPath {
        let path = CGMutablePath()
        let pts = triangle
        for i in 0..<pts.count {
            let prev = pts[(i + pts.count - 1) % pts.count]
            let cur = pts[i]
            let next = pts[(i + 1) % pts.count]
            let a = toward(cur, prev, cornerRadius)
            let b = toward(cur, next, cornerRadius)
            if i == 0 { path.move(to: a) } else { path.addLine(to: a) }
            path.addQuadCurve(to: b, control: cur)
        }
        path.closeSubpath()
        return path
    }

    func screenPath() -> CGPath {
        let path = CGMutablePath()
        path.addRoundedRect(in: screenRect, cornerWidth: screenRadius, cornerHeight: screenRadius)
        path.addPath(roundedTrianglePath())
        return path
    }

    func toward(_ from: CGPoint, _ to: CGPoint, _ d: CGFloat) -> CGPoint {
        let dx = to.x - from.x, dy = to.y - from.y
        let len = max(hypot(dx, dy), 0.001)
        return CGPoint(x: from.x + dx / len * d, y: from.y + dy / len * d)
    }

    func svg() -> String {
        func f(_ v: CGFloat) -> String { String(format: "%.2f", v) }
        let r = screenRect, k = screenRadius
        var d = "M\(f(r.minX + k)) \(f(r.minY)) H\(f(r.maxX - k)) A\(f(k)) \(f(k)) 0 0 1 \(f(r.maxX)) \(f(r.minY + k)) "
        d += "V\(f(r.maxY - k)) A\(f(k)) \(f(k)) 0 0 1 \(f(r.maxX - k)) \(f(r.maxY)) "
        d += "H\(f(r.minX + k)) A\(f(k)) \(f(k)) 0 0 1 \(f(r.minX)) \(f(r.maxY - k)) "
        d += "V\(f(r.minY + k)) A\(f(k)) \(f(k)) 0 0 1 \(f(r.minX + k)) \(f(r.minY)) Z "
        let pts = triangle
        for i in 0..<pts.count {
            let prev = pts[(i + pts.count - 1) % pts.count]
            let cur = pts[i]
            let next = pts[(i + 1) % pts.count]
            let a = toward(cur, prev, cornerRadius)
            let b = toward(cur, next, cornerRadius)
            d += (i == 0 ? "M" : "L") + "\(f(a.x)) \(f(a.y)) "
            d += "Q\(f(cur.x)) \(f(cur.y)) \(f(b.x)) \(f(b.y)) "
        }
        d += "Z"
        let arrowPaths = arrows.map { a in
            "<path d=\"M\(f(a.tail.x)) \(f(a.tail.y)) L\(f(a.tip.x)) \(f(a.tip.y)) M\(f(a.headA.x)) \(f(a.headA.y)) L\(f(a.tip.x)) \(f(a.tip.y)) L\(f(a.headB.x)) \(f(a.headB.y))\" fill=\"none\" stroke=\"#FFFFFF\" stroke-width=\"\(f(thickness))\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/>"
        }.joined(separator: "\n  ")
        return """
        <?xml version="1.0" encoding="UTF-8"?>
        <svg xmlns="http://www.w3.org/2000/svg" version="1.1" viewBox="0 0 1024 1024" width="1024" height="1024">
          <path d="\(d)" fill="#FFFFFF" fill-rule="evenodd"/>
          \(arrowPaths)
        </svg>

        """
    }
}

let glyph = Glyph()
let visionGlyph = Glyph(scale: 0.8)

// MARK: - Dibujo con CoreGraphics

func makeContext() -> CGContext {
    let ctx = CGContext(
        data: nil, width: Int(size), height: Int(size), bitsPerComponent: 8, bytesPerRow: 0,
        space: CGColorSpace(name: CGColorSpace.sRGB)!,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
    // Coordenadas con el origen arriba a la izquierda, como el SVG.
    ctx.translateBy(x: 0, y: size)
    ctx.scaleBy(x: 1, y: -1)
    return ctx
}

func drawBackground(_ ctx: CGContext) {
    ctx.setFillColor(brand)
    ctx.fill(CGRect(x: 0, y: 0, width: size, height: size))
}

func drawGlyph(_ ctx: CGContext, glyph: Glyph = glyph, color: CGColor, shadow: Bool) {
    ctx.saveGState()
    if shadow {
        ctx.setShadow(offset: CGSize(width: 0, height: 14), blur: 30, color: CGColor(srgbRed: 0.35, green: 0.1, blue: 0.0, alpha: 0.25))
    }
    ctx.beginTransparencyLayer(auxiliaryInfo: nil)
    ctx.setFillColor(color)
    ctx.addPath(glyph.screenPath())
    ctx.fillPath(using: .evenOdd)
    ctx.setStrokeColor(color)
    ctx.setLineWidth(glyph.thickness)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)
    for arrow in glyph.arrows {
        ctx.move(to: arrow.tail)
        ctx.addLine(to: arrow.tip)
        ctx.strokePath()
        ctx.move(to: arrow.headA)
        ctx.addLine(to: arrow.tip)
        ctx.addLine(to: arrow.headB)
        ctx.strokePath()
    }
    ctx.endTransparencyLayer()
    ctx.restoreGState()
}

func save(_ ctx: CGContext, to url: URL) {
    let image = ctx.makeImage()!
    let rep = NSBitmapImageRep(cgImage: image)
    try! FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try! rep.representation(using: .png, properties: [:])!.write(to: url)
    print("✓", url.path.replacingOccurrences(of: root.path + "/", with: ""))
}

func write(_ text: String, to url: URL) {
    try! FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try! text.write(to: url, atomically: true, encoding: .utf8)
    print("✓", url.path.replacingOccurrences(of: root.path + "/", with: ""))
}

// 1. Icono completo (vista previa y marketing).
do {
    let ctx = makeContext()
    drawBackground(ctx)
    drawGlyph(ctx, color: CGColor(gray: 1, alpha: 1), shadow: true)
    save(ctx, to: root.appendingPathComponent("metadata/icon-1024.png"))
}

// 2. Icon Composer (.icon) para iOS, iPadOS y macOS.
let iconDir = root.appendingPathComponent("CompressVideo/AppIcon.icon")
write(glyph.svg(), to: iconDir.appendingPathComponent("Assets/glyph.svg"))
write("""
{
  "fill" : {
    "solid" : "\(brandIconJSON)"
  },
  "groups" : [
    {
      "layers" : [
        {
          "glass" : true,
          "image-name" : "glyph.svg",
          "name" : "glyph",
          "position" : {
            "scale" : 1,
            "translation-in-points" : [
              0,
              0
            ]
          }
        }
      ],
      "name" : "Glyph",
      "shadow" : {
        "kind" : "layer-color",
        "opacity" : 0.5
      },
      "translucency" : {
        "enabled" : true,
        "value" : 0.3
      }
    }
  ],
  "supported-platforms" : {
    "squares" : "shared"
  }
}

""", to: iconDir.appendingPathComponent("icon.json"))

// 3. visionOS: capa trasera (fondo) y delantera (glifo).
let vision = root.appendingPathComponent("CompressVideo/Assets.xcassets/AppIconVision.solidimagestack")
do {
    let back = makeContext()
    drawBackground(back)
    save(back, to: vision.appendingPathComponent("Back.solidimagestacklayer/Content.imageset/back.png"))

    let front = makeContext()
    drawGlyph(front, glyph: visionGlyph, color: CGColor(gray: 1, alpha: 1), shadow: false)
    save(front, to: vision.appendingPathComponent("Front.solidimagestacklayer/Content.imageset/front.png"))
}
write("""
{
  "info" : { "author" : "xcode", "version" : 1 },
  "layers" : [ { "filename" : "Front.solidimagestacklayer" }, { "filename" : "Back.solidimagestacklayer" } ]
}

""", to: vision.appendingPathComponent("Contents.json"))
for layer in ["Front", "Back"] {
    write("""
    { "info" : { "author" : "xcode", "version" : 1 } }

    """, to: vision.appendingPathComponent("\(layer).solidimagestacklayer/Contents.json"))
    write("""
    { "images" : [ { "filename" : "\(layer.lowercased()).png", "idiom" : "vision", "scale" : "2x" } ], "info" : { "author" : "xcode", "version" : 1 } }

    """, to: vision.appendingPathComponent("\(layer).solidimagestacklayer/Content.imageset/Contents.json"))
}
