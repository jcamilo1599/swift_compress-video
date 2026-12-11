//
//  ProgressAndResultViews.swift
//  Compacto
//

import SwiftUI
import AVKit

// MARK: - Progreso

struct CompressingView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            content
        }
    }

    private var content: some View {
        VStack(spacing: 28) {
            Spacer(minLength: 0)

            ZStack {
                Circle()
                    .stroke(Theme.subtleFill, lineWidth: 16)
                Circle()
                    .trim(from: 0, to: max(0.005, model.progress))
                    .stroke(
                        AngularGradient(
                            colors: [Theme.violet, Theme.indigo, Theme.cyan, Theme.violet],
                            center: .center
                        ),
                        style: StrokeStyle(lineWidth: 16, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 0.25), value: model.progress)
                VStack(spacing: 4) {
                    Text(verbatim: Format.percent(model.progress))
                        .font(.system(size: 46, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                    if let plan = model.plan {
                        Text(verbatim: "\(Format.shortResolution(plan.renderSize)) · \(plan.format.label)")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .frame(width: 220, height: 220)

            VStack(spacing: 8) {
                Text("Compressing video…")
                    .font(.title2.weight(.bold))
                Group {
                    if let remaining = model.estimatedRemaining {
                        Text("About \(Format.remaining(remaining)) remaining")
                    } else {
                        Text("Calculating time remaining…")
                    }
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .monospacedDigit()
            }

            VStack(spacing: 10) {
                if model.thermalState == .serious || model.thermalState == .critical {
                    Label("Your device is warm. Compacto is working more gently to keep it cool.", systemImage: "thermometer.medium")
                        .foregroundStyle(.orange)
                } else {
                    Label("Uses the hardware encoder to keep your device fast and cool.", systemImage: "leaf.fill")
                        .foregroundStyle(.secondary)
                }
                #if os(iOS)
                Label("Keep Compacto open until it finishes.", systemImage: "iphone")
                    .foregroundStyle(.secondary)
                #endif
            }
            .font(.footnote)
            .multilineTextAlignment(.center)
            .frame(maxWidth: 420)

            Button(role: .cancel) {
                model.cancelCompression()
            } label: {
                Text("Cancel")
            }
            .buttonStyle(.secondary)
            .frame(maxWidth: 260)
            .keyboardShortcut(.cancelAction)

            Spacer(minLength: 0)
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Resultado

struct ResultView: View {
    @Environment(AppModel.self) private var model
    @State private var player: AVPlayer?
    @State private var appeared = false

    var body: some View {
        if let result = model.result {
            GeometryReader { proxy in
                let wide = proxy.size.width >= 820
                ScrollView {
                    Group {
                        if wide {
                            HStack(alignment: .center, spacing: 28) {
                                playerCard(result)
                                    .frame(maxWidth: .infinity)
                                VStack(spacing: 20) {
                                    header(result)
                                    comparison(result)
                                    actions(result)
                                }
                                .frame(width: min(420, proxy.size.width * 0.4))
                            }
                            .frame(maxWidth: 1180)
                            .frame(minHeight: proxy.size.height - 56)
                        } else {
                            VStack(spacing: 20) {
                                header(result)
                                comparison(result)
                                playerCard(result)
                                actions(result)
                            }
                            .frame(maxWidth: 640)
                        }
                    }
                    .padding(.horizontal, wide ? 28 : 16)
                    .padding(.vertical, 20)
                    .frame(maxWidth: .infinity)
                }
            }
            .onAppear {
                player = AVPlayer(url: result.url)
                withAnimation(.spring(response: 0.5, dampingFraction: 0.6).delay(0.1)) { appeared = true }
            }
            .onDisappear { player?.pause() }
            .fileExporter(
                isPresented: Binding(get: { model.showFileExporter }, set: { model.showFileExporter = $0 }),
                item: CompressedMovie(url: result.url),
                contentTypes: [.mpeg4Movie],
                defaultFilename: result.url.lastPathComponent
            ) { outcome in
                model.exportFinished(outcome)
            }
        }
    }

    private func header(_ result: CompressionResult) -> some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Theme.gradient)
                    .frame(width: 84, height: 84)
                    .shadow(color: Theme.violet.opacity(0.4), radius: 16, y: 8)
                Image(systemName: "checkmark")
                    .font(.system(size: 36, weight: .bold))
                    .foregroundStyle(.white)
            }
            .scaleEffect(appeared ? 1 : 0.4)
            .opacity(appeared ? 1 : 0)

            Text("Your video is ready")
                .font(.system(.title, design: .rounded).weight(.bold))
            if result.isSmaller {
                Text("You saved \(Format.bytes(result.savedBytes)) (\(Format.percent(result.savedFraction)))")
                    .font(.headline)
                    .foregroundStyle(Theme.mint)
            } else {
                Text("The compressed file isn't smaller than the original. Try a stronger level.")
                    .font(.subheadline)
                    .foregroundStyle(.orange)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(.top, 8)
    }

    private func comparison(_ result: CompressionResult) -> some View {
        HStack(spacing: 0) {
            sizeColumn(title: "Before", value: result.originalSize, highlight: false)
            Image(systemName: "arrow.right")
                .font(.title3.weight(.bold))
                .foregroundStyle(Theme.gradient)
                .frame(width: 44)
            sizeColumn(title: "After", value: result.compressedSize, highlight: true)
        }
        .card()
    }

    private func sizeColumn(title: LocalizedStringKey, value: Int64, highlight: Bool) -> some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
            Text(verbatim: Format.bytes(value))
                .font(.system(.title2, design: .rounded).weight(.bold))
                .monospacedDigit()
                .foregroundStyle(highlight ? AnyShapeStyle(Theme.gradient) : AnyShapeStyle(.primary))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
    }

    private func playerCard(_ result: CompressionResult) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            let ratio = result.plan.renderSize.width / max(result.plan.renderSize.height, 1)
            PlayerView(player: player)
                .aspectRatio(ratio, contentMode: .fit)
                .frame(maxWidth: 520 * ratio)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .frame(maxWidth: .infinity)
            HStack(spacing: 6) {
                InfoChip(text: Format.resolution(result.plan.renderSize))
                InfoChip(text: Format.fps(result.plan.frameRate))
                InfoChip(text: result.plan.format.label)
                InfoChip(text: Format.duration(result.duration))
            }
        }
        .card(padding: 12)
    }

    private func actions(_ result: CompressionResult) -> some View {
        VStack(spacing: 12) {
            Button {
                model.saveToPhotos()
            } label: {
                switch model.photoSaveState {
                case .idle:
                    Label("Save to Photos", systemImage: "photo.badge.plus")
                case .saving:
                    HStack(spacing: 8) {
                        ProgressView().tint(.white)
                        Text("Saving…")
                    }
                case .saved:
                    Label("Saved to Photos", systemImage: "checkmark.circle.fill")
                }
            }
            .buttonStyle(.primary)
            .disabled(model.photoSaveState != .idle)

            HStack(spacing: 12) {
                ShareLink(item: result.url) {
                    Label("Share", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(.secondary)

                Button {
                    model.showFileExporter = true
                } label: {
                    #if os(macOS)
                    Label("Save As…", systemImage: "folder")
                    #else
                    Label("Save to Files", systemImage: "folder")
                    #endif
                }
                .buttonStyle(.secondary)
            }

            HStack(spacing: 20) {
                Button {
                    model.adjustSettings()
                } label: {
                    Label("Adjust settings", systemImage: "slider.horizontal.3")
                }
                Button {
                    model.reset()
                } label: {
                    Label("New video", systemImage: "plus")
                }
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Theme.indigo)
            .buttonStyle(.plain)
            .padding(.top, 6)
        }
    }
}

// MARK: - Reproductor de la muestra

struct SamplePlayerView: View {
    let url: URL
    @Environment(\.dismiss) private var dismiss
    @State private var player = AVQueuePlayer()
    @State private var looper: AVPlayerLooper?

    var body: some View {
        NavigationStack {
            PlayerView(player: player)
                .ignoresSafeArea(edges: .bottom)
                .navigationTitle(Text("Compressed sample"))
                #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
                #endif
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }
                    }
                }
        }
        #if os(macOS)
        .frame(minWidth: 640, minHeight: 420)
        #endif
        .onAppear {
            let item = AVPlayerItem(url: url)
            looper = AVPlayerLooper(player: player, templateItem: item)
            player.play()
        }
        .onDisappear { player.pause() }
    }
}

// MARK: - Acerca de

struct AboutView: View {
    @Environment(\.dismiss) private var dismiss

    private var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(short) (\(build))"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    LogoView(size: 88)
                        .padding(.top, 12)
                    VStack(spacing: 4) {
                        Text(verbatim: "Compacto").font(.title.weight(.bold))
                        Text("Version \(version)").font(.subheadline).foregroundStyle(.secondary)
                    }

                    VStack(alignment: .leading, spacing: 14) {
                        aboutRow("lock.shield.fill", "Your videos never leave your device. Compacto doesn't collect any data.")
                        aboutRow("bolt.fill", "Compression uses your device's hardware encoder and slows down automatically if the device gets warm.")
                        aboutRow("sparkles", "The original video is never modified. Compacto always creates a new file.")
                    }
                    .card()

                    VStack(spacing: 0) {
                        Link(destination: URL(string: "https://faacil.com/support")!) {
                            linkRow("Support", systemImage: "questionmark.circle")
                        }
                        Divider().padding(.leading, 48)
                        Link(destination: URL(string: "https://faacil.com/privacy-policy")!) {
                            linkRow("Privacy Policy", systemImage: "hand.raised")
                        }
                    }
                    .card(padding: 4)

                    Text(verbatim: "© Faacil")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .padding(20)
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
            }
            .background(AppBackground())
            .navigationTitle(Text("About"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 560)
        #endif
    }

    private func aboutRow(_ systemImage: String, _ text: LocalizedStringKey) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: systemImage)
                .foregroundStyle(Theme.gradient)
                .frame(width: 22)
            Text(text)
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func linkRow(_ title: LocalizedStringKey, systemImage: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: systemImage)
                .foregroundStyle(Theme.indigo)
                .frame(width: 24)
            Text(title).foregroundStyle(.primary)
            Spacer()
            Image(systemName: "arrow.up.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 14)
        .contentShape(Rectangle())
    }
}
