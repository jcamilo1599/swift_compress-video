//
//  Components.swift
//  Compacto
//
//  Estilo visual compartido: colores, tarjetas, botones y logotipo.
//

import SwiftUI

enum Theme {
    static let violet = Color(red: 0.475, green: 0.318, blue: 1.0)   // #7951FF
    #if os(visionOS)
    /// Sobre el vidrio de visionOS se usa un tono más claro para mantener el contraste.
    static let indigo = Color(red: 0.70, green: 0.73, blue: 1.0)
    #else
    static let indigo = Color(red: 0.333, green: 0.360, blue: 0.996)  // #555CFE
    #endif
    static let cyan = Color(red: 0.133, green: 0.757, blue: 0.933)   // #22C1EE
    static let mint = Color(red: 0.16, green: 0.78, blue: 0.55)

    static let gradient = LinearGradient(
        colors: [violet, indigo, cyan],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let horizontalGradient = LinearGradient(
        colors: [violet, cyan],
        startPoint: .leading,
        endPoint: .trailing
    )

    static var cardFill: Color {
        #if os(macOS)
        Color(nsColor: .controlBackgroundColor)
        #elseif os(visionOS)
        Color.clear
        #else
        Color(uiColor: .secondarySystemGroupedBackground)
        #endif
    }

    static var windowFill: Color {
        #if os(macOS)
        Color(nsColor: .windowBackgroundColor)
        #elseif os(visionOS)
        Color.clear
        #else
        Color(uiColor: .systemGroupedBackground)
        #endif
    }

    static var subtleFill: Color { Color.primary.opacity(0.06) }
}

// MARK: - Fondo

struct AppBackground: View {
    var body: some View {
        #if os(visionOS)
        Color.clear
        #else
        ZStack {
            Theme.windowFill
            GeometryReader { proxy in
                Circle()
                    .fill(Theme.violet.opacity(0.16))
                    .frame(width: proxy.size.width * 0.9)
                    .blur(radius: 90)
                    .offset(x: -proxy.size.width * 0.35, y: -proxy.size.width * 0.45)
                Circle()
                    .fill(Theme.cyan.opacity(0.13))
                    .frame(width: proxy.size.width * 0.8)
                    .blur(radius: 90)
                    .offset(x: proxy.size.width * 0.5, y: -proxy.size.width * 0.3)
            }
        }
        .ignoresSafeArea()
        #endif
    }
}

// MARK: - Tarjeta

struct CardModifier: ViewModifier {
    var padding: CGFloat = 18

    func body(content: Content) -> some View {
        #if os(visionOS)
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        #else
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Theme.cardFill)
                    .shadow(color: .black.opacity(0.05), radius: 14, y: 6)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.06), lineWidth: 1)
            )
        #endif
    }
}

extension View {
    func card(padding: CGFloat = 18) -> some View {
        modifier(CardModifier(padding: padding))
    }
}

struct SectionHeader: View {
    let title: LocalizedStringKey
    let systemImage: String
    var trailing: AnyView?

    init(_ title: LocalizedStringKey, systemImage: String, trailing: AnyView? = nil) {
        self.title = title
        self.systemImage = systemImage
        self.trailing = trailing
    }

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: systemImage)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.gradient)
            Text(title)
                .font(.headline)
            Spacer(minLength: 0)
            if let trailing { trailing }
        }
    }
}

// MARK: - Botones

struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .padding(.horizontal, 20)
            .background(
                Capsule(style: .continuous)
                    .fill(Theme.horizontalGradient)
                    .opacity(isEnabled ? 1 : 0.45)
            )
            .shadow(color: Theme.violet.opacity(isEnabled ? 0.35 : 0), radius: 14, y: 8)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
            .contentShape(Capsule())
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    #if os(visionOS)
    private let secondaryFillOpacity = 0.2
    #else
    private let secondaryFillOpacity = 0.12
    #endif

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .foregroundStyle(Theme.indigo)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .padding(.horizontal, 18)
            .background(Capsule(style: .continuous).fill(Theme.indigo.opacity(secondaryFillOpacity)))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
            .contentShape(Capsule())
    }
}

extension ButtonStyle where Self == PrimaryButtonStyle {
    static var primary: PrimaryButtonStyle { PrimaryButtonStyle() }
}

extension ButtonStyle where Self == SecondaryButtonStyle {
    static var secondary: SecondaryButtonStyle { SecondaryButtonStyle() }
}

// MARK: - Logotipo

/// Logotipo de la app dibujado en vectores (mismo diseño que el icono).
struct LogoView: View {
    var size: CGFloat = 96

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.235, style: .continuous)
                .fill(Theme.gradient)
            RoundedRectangle(cornerRadius: size * 0.235, style: .continuous)
                .fill(
                    RadialGradient(
                        colors: [.white.opacity(0.3), .clear],
                        center: .topLeading, startRadius: 0, endRadius: size
                    )
                )
            ZStack {
                LogoScreen().fill(.white, style: FillStyle(eoFill: true))
                LogoArrows().stroke(.white, style: StrokeStyle(lineWidth: size * 0.047, lineCap: .round, lineJoin: .round))
            }
            .frame(width: size, height: size)
            .shadow(color: .black.opacity(0.15), radius: size * 0.03, y: size * 0.015)
        }
        .frame(width: size, height: size)
        .shadow(color: Theme.violet.opacity(0.35), radius: size * 0.16, y: size * 0.08)
        .accessibilityHidden(true)
    }
}

/// Medidas del glifo relativas a un lienzo de 1 (igual que scripts/make_icon.swift sobre 1024).
private enum LogoMetrics {
    static let screen: CGFloat = 380 / 1024
    static let arrowLength: CGFloat = 118 / 1024
    static let arrowGap: CGFloat = 30 / 1024
}

/// Pantalla redondeada con el triángulo de reproducción calado (relleno par-impar).
struct LogoScreen: Shape {
    func path(in rect: CGRect) -> Path {
        let side = rect.width * LogoMetrics.screen
        let screen = CGRect(x: rect.midX - side / 2, y: rect.midY - side / 2, width: side, height: side)
        var path = Path(roundedRect: screen, cornerRadius: side * 0.26, style: .continuous)
        let r = side * 0.21
        let cx = rect.midX + r * 0.2
        let cy = rect.midY
        let points = [
            CGPoint(x: cx - r * 0.8, y: cy - r),
            CGPoint(x: cx + r, y: cy),
            CGPoint(x: cx - r * 0.8, y: cy + r),
        ]
        path.addPath(Self.roundedPolygon(points, radius: side * 0.035))
        return path
    }

    private static func roundedPolygon(_ points: [CGPoint], radius: CGFloat) -> Path {
        var path = Path()
        let count = points.count
        for index in 0..<count {
            let previous = points[(index + count - 1) % count]
            let current = points[index]
            let next = points[(index + 1) % count]
            let start = interpolate(current, previous, radius)
            let end = interpolate(current, next, radius)
            if index == 0 { path.move(to: start) } else { path.addLine(to: start) }
            path.addQuadCurve(to: end, control: current)
        }
        path.closeSubpath()
        return path
    }

    private static func interpolate(_ from: CGPoint, _ to: CGPoint, _ distance: CGFloat) -> CGPoint {
        let dx = to.x - from.x
        let dy = to.y - from.y
        let length = max(sqrt(dx * dx + dy * dy), 0.001)
        return CGPoint(x: from.x + dx / length * distance, y: from.y + dy / length * distance)
    }
}

/// Cuatro flechas diagonales que apuntan hacia la pantalla.
struct LogoArrows: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let w = rect.width
        let offset = w * (LogoMetrics.screen / 2 + LogoMetrics.arrowGap)
        let length = w * LogoMetrics.arrowLength
        let head = length * 0.62
        for (sx, sy) in [(-1.0, -1.0), (1.0, -1.0), (-1.0, 1.0), (1.0, 1.0)] {
            let tip = CGPoint(x: rect.midX + sx * offset, y: rect.midY + sy * offset)
            path.move(to: CGPoint(x: tip.x + sx * length, y: tip.y + sy * length))
            path.addLine(to: tip)
            path.move(to: CGPoint(x: tip.x + sx * head, y: tip.y))
            path.addLine(to: tip)
            path.addLine(to: CGPoint(x: tip.x, y: tip.y + sy * head))
        }
        return path
    }
}

// MARK: - Pequeños elementos

struct InfoChip: View {
    let text: String
    var systemImage: String?
    var highlighted = false

    var body: some View {
        HStack(spacing: 4) {
            if let systemImage {
                Image(systemName: systemImage).font(.caption2.weight(.bold))
            }
            Text(verbatim: text)
                .font(.caption.weight(.semibold))
                .monospacedDigit()
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .foregroundStyle(highlighted ? AnyShapeStyle(.white) : AnyShapeStyle(.secondary))
        .background(
            Capsule().fill(highlighted ? AnyShapeStyle(Theme.horizontalGradient) : AnyShapeStyle(Theme.subtleFill))
        )
    }
}

/// Cuatro barras que muestran visualmente la intensidad de la compresión.
struct LevelMeter: View {
    let level: CompressionLevel
    var active = true

    var body: some View {
        HStack(alignment: .bottom, spacing: 3) {
            ForEach(0..<4, id: \.self) { index in
                Capsule()
                    .fill(index <= level.index
                          ? AnyShapeStyle(active ? AnyShapeStyle(Theme.gradient) : AnyShapeStyle(Color.secondary))
                          : AnyShapeStyle(Theme.subtleFill))
                    .frame(width: 5, height: 7 + CGFloat(index) * 4)
            }
        }
        .accessibilityHidden(true)
    }
}

enum Format {
    static func bytes(_ value: Int64) -> String {
        ByteCountFormatter.string(fromByteCount: max(value, 0), countStyle: .file)
    }

    static func bitrate(_ bitsPerSecond: Double) -> String {
        if bitsPerSecond >= 1_000_000 {
            return (bitsPerSecond / 1_000_000).formatted(.number.precision(.fractionLength(1))) + " Mbps"
        }
        return (bitsPerSecond / 1000).formatted(.number.precision(.fractionLength(0))) + " kbps"
    }

    static func duration(_ seconds: Double) -> String {
        let total = Int(seconds.rounded())
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let secs = total % 60
        if hours > 0 { return String(format: "%d:%02d:%02d", hours, minutes, secs) }
        return String(format: "%d:%02d", minutes, secs)
    }

    static func resolution(_ size: CGSize) -> String {
        "\(Int(size.width))×\(Int(size.height))"
    }

    static func shortResolution(_ size: CGSize) -> String {
        let shortSide = Int(min(size.width, size.height))
        switch shortSide {
        case 2100...: return "4K"
        case 1400..<2100: return "\(shortSide)p"
        default: return "\(shortSide)p"
        }
    }

    static func fps(_ value: Double) -> String {
        let rounded = (value * 100).rounded() / 100
        if abs(rounded - rounded.rounded()) < 0.05 {
            return "\(Int(rounded.rounded())) fps"
        }
        return rounded.formatted(.number.precision(.fractionLength(2))) + " fps"
    }

    static func percent(_ fraction: Double) -> String {
        fraction.formatted(.percent.precision(.fractionLength(0)))
    }

    static func remaining(_ seconds: TimeInterval) -> String {
        let value = max(1, Int(seconds.rounded()))
        let duration = Duration.seconds(value >= 60 ? (value + 30) / 60 * 60 : value)
        return duration.formatted(.units(allowed: [.hours, .minutes, .seconds], width: .abbreviated, maximumUnitCount: 2))
    }
}
