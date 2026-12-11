//
//  EditorView.swift
//  Compacto
//
//  Video elegido + nivel de compresión + estimación + vista previa + opciones.
//

import SwiftUI

struct EditorView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        GeometryReader { proxy in
            let wide = proxy.size.width >= 820
            ScrollViewReader { reader in
            ScrollView {
                Group {
                    if wide {
                        HStack(alignment: .top, spacing: 20) {
                            VStack(spacing: 20) {
                                VideoCard()
                                PreviewCard()
                            }
                            .frame(maxWidth: .infinity)
                            VStack(spacing: 20) {
                                LevelCard()
                                EstimateCard()
                                AdvancedCard()
                                CompressButton()
                            }
                            .frame(width: min(440, proxy.size.width * 0.44))
                        }
                        .frame(maxWidth: 1180)
                    } else {
                        VStack(spacing: 16) {
                            VideoCard()
                            LevelCard()
                            EstimateCard().id("estimate")
                            PreviewCard().id("preview")
                            AdvancedCard().id("advanced")
                        }
                        .frame(maxWidth: 640)
                    }
                }
                .padding(.horizontal, wide ? 28 : 16)
                .padding(.top, 12)
                .padding(.bottom, wide ? 28 : 110)
                .frame(maxWidth: .infinity)
            }
            .onAppear {
                #if DEBUG
                if let target = UserDefaults.standard.string(forKey: "demoScroll") {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                        reader.scrollTo(target, anchor: .top)
                    }
                }
                #endif
            }
            }
            .overlay(alignment: .bottom) {
                if !wide {
                    CompressButton()
                        .padding(.horizontal, 20)
                        .padding(.top, 14)
                        .padding(.bottom, 8)
                        .frame(maxWidth: 640)
                        .frame(maxWidth: .infinity)
                        .background(alignment: .bottom) {
                            LinearGradient(
                                colors: [Theme.windowFill.opacity(0), Theme.windowFill.opacity(0.92), Theme.windowFill],
                                startPoint: .top, endPoint: .bottom
                            )
                            .ignoresSafeArea()
                        }
                }
            }
        }
    }
}

// MARK: - Video

private struct VideoCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let source = model.source {
            HStack(spacing: 16) {
                ZStack(alignment: .bottomTrailing) {
                    Group {
                        if let thumbnail = model.thumbnail {
                            Image(decorative: thumbnail, scale: 1)
                                .resizable()
                                .scaledToFill()
                        } else {
                            Rectangle().fill(Theme.subtleFill)
                                .overlay(Image(systemName: "film").foregroundStyle(.secondary))
                        }
                    }
                    .frame(width: 92, height: 92)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                    Text(verbatim: Format.duration(source.duration))
                        .font(.caption2.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(.black.opacity(0.55)))
                        .padding(6)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(verbatim: source.displayName)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Text(verbatim: Format.bytes(source.fileSize))
                        .font(.system(.title2, design: .rounded).weight(.bold))
                        .monospacedDigit()
                    FlowChips(source: source)
                }
                Spacer(minLength: 0)
            }
            .overlay(alignment: .topTrailing) {
                Button {
                    model.reset()
                } label: {
                    Image(systemName: "xmark")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(Theme.subtleFill))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("Remove video"))
            }
            .card()
        }
    }
}

private struct FlowChips: View {
    let source: SourceVideo

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 6) { chips }
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    InfoChip(text: Format.resolution(source.size))
                    InfoChip(text: Format.fps(source.frameRate))
                }
                HStack(spacing: 6) {
                    InfoChip(text: source.codec.label)
                    if source.isHDR { InfoChip(text: "HDR", highlighted: true) }
                }
            }
        }
    }

    @ViewBuilder
    private var chips: some View {
        InfoChip(text: Format.resolution(source.size))
        InfoChip(text: Format.fps(source.frameRate))
        InfoChip(text: source.codec.label)
        if source.isHDR { InfoChip(text: "HDR", highlighted: true) }
    }
}

// MARK: - Nivel

private struct LevelCard: View {
    @Environment(AppModel.self) private var model

    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader("Compression level", systemImage: "dial.medium.fill")
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(CompressionLevel.allCases) { level in
                    LevelTile(
                        level: level,
                        isSelected: model.settings.level == level,
                        estimate: model.estimatedSize(for: level)
                    ) {
                        withAnimation(.snappy) { model.settings.level = level }
                    }
                }
            }
            Text(model.settings.level.explanation)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .animation(nil, value: model.settings.level)
        }
        .card()
    }
}

private struct LevelTile: View {
    let level: CompressionLevel
    let isSelected: Bool
    let estimate: Int64?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    LevelMeter(level: level, active: isSelected)
                    Spacer()
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.body)
                        .foregroundStyle(isSelected ? AnyShapeStyle(Theme.gradient) : AnyShapeStyle(Color.secondary.opacity(0.5)))
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(level.title)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.primary)
                    Text(level.tagline)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                if let estimate {
                    Text(verbatim: "≈ " + Format.bytes(estimate))
                        .font(.footnote.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(isSelected ? Theme.indigo : .secondary)
                        .contentTransition(.numericText())
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(isSelected ? Theme.indigo.opacity(0.09) : Theme.subtleFill.opacity(0.6))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(
                        isSelected ? AnyShapeStyle(Theme.gradient) : AnyShapeStyle(Color.clear),
                        lineWidth: 2
                    )
            )
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - Estimación

private struct EstimateCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let source = model.source, let plan = model.plan, let estimate = model.estimatedSize {
            let fraction = source.fileSize > 0 ? 1 - Double(estimate) / Double(source.fileSize) : 0
            VStack(alignment: .leading, spacing: 16) {
                SectionHeader("Estimated result", systemImage: "chart.bar.xaxis")

                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text(verbatim: "≈ " + Format.bytes(estimate))
                        .font(.system(size: 38, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    if fraction > 0.01 {
                        Text(verbatim: "−" + Format.percent(fraction))
                            .font(.subheadline.weight(.bold))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(Theme.mint))
                    }
                }

                SizeBars(original: source.fileSize, estimate: estimate)

                VStack(spacing: 10) {
                    DetailRow(
                        title: "Resolution", systemImage: "aspectratio",
                        value: transition(Format.resolution(source.size), Format.resolution(plan.renderSize))
                    )
                    DetailRow(
                        title: "Frame rate", systemImage: "film.stack",
                        value: transition(Format.fps(source.frameRate), Format.fps(plan.frameRate))
                    )
                    DetailRow(
                        title: "Video", systemImage: "video",
                        value: "\(plan.format.label) · \(Format.bitrate(Double(plan.videoBitrate)))"
                    )
                    DetailRow(title: "Audio", systemImage: "waveform", value: audioText(source: source, plan: plan))
                    if source.isHDR {
                        DetailRow(
                            title: "HDR", systemImage: "sun.max",
                            value: plan.preserveHDR ? String(localized: "Preserved") : String(localized: "Converted to SDR")
                        )
                    }
                }

                if fraction <= 0.05 {
                    Label("This video is already well compressed. Try a stronger level or a lower resolution.", systemImage: "info.circle")
                        .font(.footnote)
                        .foregroundStyle(.orange)
                } else {
                    Label(
                        model.isEstimateRefined
                            ? "Approximate size, refined with a real sample of your video."
                            : "Approximate size. The final result depends on the content of the video.",
                        systemImage: model.isEstimateRefined ? "checkmark.seal" : "info.circle"
                    )
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                }
            }
            .card()
            .animation(.snappy, value: estimate)
        }
    }

    private func transition(_ from: String, _ to: String) -> String {
        from == to ? to : "\(from) → \(to)"
    }

    private func audioText(source: SourceVideo, plan: OutputPlan) -> String {
        guard source.hasAudio else { return String(localized: "No audio") }
        guard let audio = plan.audio else { return String(localized: "Removed") }
        return "AAC · \(Format.bitrate(Double(audio.bitrate)))"
    }
}

private struct SizeBars: View {
    let original: Int64
    let estimate: Int64

    var body: some View {
        let ratio = original > 0 ? min(1, Double(estimate) / Double(original)) : 1
        VStack(spacing: 8) {
            bar(title: "Original", value: original, fraction: 1, style: AnyShapeStyle(Color.secondary.opacity(0.35)))
            bar(title: "Compressed", value: estimate, fraction: max(ratio, 0.015), style: AnyShapeStyle(Theme.horizontalGradient))
        }
    }

    private func bar(title: LocalizedStringKey, value: Int64, fraction: Double, style: AnyShapeStyle) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title).font(.caption.weight(.medium)).foregroundStyle(.secondary)
                Spacer()
                Text(verbatim: Format.bytes(value)).font(.caption.weight(.semibold)).monospacedDigit()
            }
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.subtleFill)
                    Capsule().fill(style).frame(width: proxy.size.width * fraction)
                }
            }
            .frame(height: 8)
        }
    }
}

private struct DetailRow: View {
    let title: LocalizedStringKey
    let systemImage: String
    let value: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: systemImage)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
                .frame(width: 20)
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer(minLength: 8)
            Text(verbatim: value)
                .font(.subheadline.weight(.medium))
                .monospacedDigit()
                .multilineTextAlignment(.trailing)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
    }
}

// MARK: - Vista previa

private struct PreviewCard: View {
    @Environment(AppModel.self) private var model
    @State private var position: CGFloat = 0.5
    @State private var zoomed = false
    @State private var showSample = false

    var body: some View {
        if let source = model.source {
            VStack(alignment: .leading, spacing: 14) {
                SectionHeader(
                    "Quality preview", systemImage: "eye",
                    trailing: AnyView(zoomButton)
                )

                ZStack {
                    if let preview = model.preview {
                        ComparisonSlider(
                            original: preview.original,
                            compressed: preview.compressed,
                            aspectRatio: source.aspectRatio,
                            position: $position,
                            zoomed: zoomed
                        )
                    } else {
                        placeholder(aspectRatio: source.aspectRatio)
                    }
                    if model.isGeneratingPreview {
                        HStack(spacing: 8) {
                            ProgressView().controlSize(.small)
                            Text("Generating preview…").font(.footnote.weight(.medium))
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(.regularMaterial, in: Capsule())
                    } else if model.previewFailed && model.preview == nil {
                        Label("Preview unavailable for this video", systemImage: "eye.slash")
                            .font(.footnote.weight(.medium))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .background(.regularMaterial, in: Capsule())
                    }
                }
                .aspectRatio(source.aspectRatio, contentMode: .fit)
                // Los videos verticales se limitan en altura para no ocupar toda la pantalla.
                .frame(maxWidth: source.aspectRatio < 1 ? 460 * source.aspectRatio : .infinity)
                .frame(maxWidth: .infinity)

                HStack(alignment: .center, spacing: 12) {
                    Text("Drag the divider to compare the original with the result.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    Button {
                        showSample = true
                    } label: {
                        Label("Play sample", systemImage: "play.fill")
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(Theme.indigo.opacity(0.12)))
                            .foregroundStyle(Theme.indigo)
                    }
                    .buttonStyle(.plain)
                    .disabled(model.preview == nil)
                    .opacity(model.preview == nil ? 0.5 : 1)
                }
            }
            .card()
            .onAppear {
                #if DEBUG
                if let demo = DemoSupport.sliderPosition { position = demo }
                if DemoSupport.zoomed { zoomed = true }
                #endif
            }
            .sheet(isPresented: $showSample) {
                if let preview = model.preview {
                    SamplePlayerView(url: preview.clipURL)
                }
            }
        }
    }

    private var zoomButton: some View {
        Button {
            withAnimation(.snappy) { zoomed.toggle() }
        } label: {
            Image(systemName: zoomed ? "minus.magnifyingglass" : "plus.magnifyingglass")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(zoomed ? .white : Theme.indigo)
                .frame(width: 32, height: 32)
                .background(
                    Circle().fill(zoomed ? AnyShapeStyle(Theme.gradient) : AnyShapeStyle(Theme.indigo.opacity(0.12)))
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(zoomed ? "Zoom out" : "Zoom in"))
    }

    private func placeholder(aspectRatio: Double) -> some View {
        ZStack {
            if let thumbnail = model.thumbnail {
                Image(decorative: thumbnail, scale: 1)
                    .resizable()
                    .scaledToFill()
                    .blur(radius: 18)
                    .opacity(0.6)
            } else {
                Theme.subtleFill
            }
        }
        .aspectRatio(aspectRatio, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

struct ComparisonSlider: View {
    let original: CGImage
    let compressed: CGImage
    let aspectRatio: Double
    @Binding var position: CGFloat
    var zoomed: Bool

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = proxy.size.height
            let x = width * position
            ZStack(alignment: .topLeading) {
                frame(compressed, size: proxy.size)
                frame(original, size: proxy.size)
                    .mask(alignment: .leading) {
                        Rectangle().frame(width: max(0, x))
                    }

                Rectangle()
                    .fill(.white)
                    .frame(width: 2, height: height)
                    .shadow(color: .black.opacity(0.35), radius: 3)
                    .offset(x: x - 1)

                Image(systemName: "chevron.left.chevron.right")
                    .font(.caption.weight(.heavy))
                    .foregroundStyle(Theme.indigo)
                    .frame(width: 38, height: 38)
                    .background(Circle().fill(.white).shadow(color: .black.opacity(0.25), radius: 6, y: 2))
                    .position(x: x, y: height / 2)

                // Zona de arrastre alrededor del divisor (permite seguir desplazando la página).
                Color.clear
                    .frame(width: 56, height: height)
                    .contentShape(Rectangle())
                    .offset(x: x - 28)
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                position = min(max((x + value.translation.width) / width, 0.02), 0.98)
                            }
                    )
            }
            .contentShape(Rectangle())
            .onTapGesture { location in
                withAnimation(.snappy) {
                    position = min(max(location.x / width, 0.02), 0.98)
                }
            }
            .overlay(alignment: .topLeading) { badge("Original") }
            .overlay(alignment: .topTrailing) { badge("Compressed") }
        }
        .aspectRatio(aspectRatio, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Comparison between the original and the compressed video"))
        .accessibilityValue(Text(verbatim: Format.percent(position)))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: position = min(position + 0.1, 0.98)
            case .decrement: position = max(position - 0.1, 0.02)
            @unknown default: break
            }
        }
    }

    private func frame(_ image: CGImage, size: CGSize) -> some View {
        Image(decorative: image, scale: 1)
            .resizable()
            .interpolation(.high)
            .scaledToFill()
            .frame(width: size.width, height: size.height)
            .scaleEffect(zoomed ? 2.6 : 1)
            .frame(width: size.width, height: size.height)
            .clipped()
    }

    private func badge(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .font(.caption.weight(.bold))
            .foregroundStyle(.white)
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(Capsule().fill(.black.opacity(0.5)))
            .padding(10)
    }
}

// MARK: - Opciones avanzadas

private struct AdvancedCard: View {
    @Environment(AppModel.self) private var model
    @State private var expanded = false

    var body: some View {
        @Bindable var model = model
        if let source = model.source {
            VStack(alignment: .leading, spacing: 14) {
                Button {
                    withAnimation(.snappy) { expanded.toggle() }
                } label: {
                    HStack {
                        SectionHeader("Advanced options", systemImage: "slider.horizontal.3")
                        if model.settings.hasAdvancedChanges {
                            Circle().fill(Theme.violet).frame(width: 8, height: 8)
                        }
                        Image(systemName: "chevron.down")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .rotationEffect(.degrees(expanded ? 180 : 0))
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                if expanded {
                    VStack(spacing: 12) {
                        OptionRow(title: "Resolution", systemImage: "aspectratio") {
                            Picker(selection: $model.settings.resolution) {
                                ForEach(resolutionOptions(for: source)) { option in
                                    Text(option.title(automatic: Format.shortResolution(settingsPlanSize(source)))).tag(option)
                                }
                            } label: { Text("Resolution") }
                        }
                        OptionRow(title: "Frame rate", systemImage: "film.stack") {
                            Picker(selection: $model.settings.frameRate) {
                                ForEach(frameRateOptions(for: source)) { option in
                                    Text(option.title).tag(option)
                                }
                            } label: { Text("Frame rate") }
                        }
                        OptionRow(title: "Format", systemImage: "square.stack.3d.up") {
                            Picker(selection: $model.settings.format) {
                                ForEach(VideoFormat.allCases) { format in
                                    Text(format.title).tag(format)
                                }
                            } label: { Text("Format") }
                        }
                        OptionRow(title: "Keep audio", systemImage: "speaker.wave.2") {
                            Toggle("Keep audio", isOn: $model.settings.keepAudio)
                                .toggleStyle(.switch)
                                .disabled(!source.hasAudio)
                        }

                        Text(model.settings.format == .hevc
                             ? "HEVC creates smaller files and keeps HDR. It plays on all recent devices."
                             : "H.264 plays everywhere, including older devices and some websites, but files are larger.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .fixedSize(horizontal: false, vertical: true)

                        if model.settings.hasAdvancedChanges {
                            Button("Restore defaults") {
                                withAnimation(.snappy) {
                                    model.settings.resolution = .automatic
                                    model.settings.frameRate = .automatic
                                    model.settings.format = .hevc
                                    model.settings.keepAudio = true
                                }
                            }
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.indigo)
                            .buttonStyle(.plain)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
            .card()
            .onAppear {
                #if DEBUG
                if UserDefaults.standard.bool(forKey: "demoAdvanced") { expanded = true }
                #endif
            }
        }
    }

    private func settingsPlanSize(_ source: SourceVideo) -> CGSize {
        var automatic = model.settings
        automatic.resolution = .automatic
        return automatic.plan(for: source).renderSize
    }

    private func resolutionOptions(for source: SourceVideo) -> [ResolutionOption] {
        let shortSide = Int(min(source.size.width, source.size.height))
        return ResolutionOption.allCases.filter { option in
            guard let value = option.shortSide else { return true }
            return value < shortSide || option == model.settings.resolution
        }
    }

    private func frameRateOptions(for source: SourceVideo) -> [FrameRateOption] {
        FrameRateOption.allCases.filter { option in
            guard let cap = option.cap else { return true }
            return cap < source.frameRate - 0.5 || option == model.settings.frameRate
        }
    }
}

private struct OptionRow<Control: View>: View {
    let title: LocalizedStringKey
    let systemImage: String
    @ViewBuilder let control: () -> Control

    var body: some View {
        HStack {
            Label(title, systemImage: systemImage)
                .font(.subheadline)
            Spacer(minLength: 8)
            control()
                .labelsHidden()
                .pickerStyle(.menu)
                .tint(Theme.indigo)
        }
    }
}

// MARK: - Botón principal

private struct CompressButton: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Button {
            model.compress()
        } label: {
            Label("Compress video", systemImage: "arrow.down.right.and.arrow.up.left")
        }
        .buttonStyle(.primary)
        .keyboardShortcut(.return, modifiers: .command)
        .disabled(model.source == nil)
    }
}

// MARK: - Textos de las opciones

extension CompressionLevel {
    var title: LocalizedStringKey {
        switch self {
        case .light: "Light"
        case .balanced: "Balanced"
        case .strong: "Strong"
        case .maximum: "Maximum"
        }
    }

    var tagline: LocalizedStringKey {
        switch self {
        case .light: "Best quality"
        case .balanced: "Recommended"
        case .strong: "Smaller file"
        case .maximum: "Smallest file"
        }
    }

    var explanation: LocalizedStringKey {
        switch self {
        case .light: "Almost identical to the original, with a moderate size reduction."
        case .balanced: "Great quality at a fraction of the size. Ideal for most videos."
        case .strong: "Small files for messaging apps and email. Looks good on phone screens."
        case .maximum: "The smallest possible file. Quality loss is visible on large screens."
        }
    }
}

extension ResolutionOption {
    func title(automatic: String) -> LocalizedStringKey {
        switch self {
        case .automatic: "Automatic (\(automatic))"
        case .original: "Original"
        case .uhd2160: "4K"
        case .qhd1440: "1440p"
        case .fhd1080: "1080p"
        case .hd720: "720p"
        case .sd540: "540p"
        case .sd480: "480p"
        }
    }
}

extension FrameRateOption {
    var title: LocalizedStringKey {
        switch self {
        case .automatic: "Automatic"
        case .original: "Original"
        case .fps60: "60 fps"
        case .fps30: "30 fps"
        case .fps24: "24 fps"
        }
    }
}

extension VideoFormat {
    var title: LocalizedStringKey {
        switch self {
        case .hevc: "HEVC (smaller)"
        case .h264: "H.264 (compatible)"
        }
    }
}
