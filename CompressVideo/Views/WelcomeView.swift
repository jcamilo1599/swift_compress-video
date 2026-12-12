//
//  WelcomeView.swift
//  Compacto
//

import SwiftUI
import PhotosUI

struct WelcomeView: View {
    @Environment(AppModel.self) private var model
    @State private var pickerItem: PhotosPickerItem?
    @State private var isDropTargeted = false
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var sizeClass
    private var isWide: Bool { sizeClass == .regular }
    #else
    private let isWide = true
    #endif

    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                Spacer(minLength: 12)

                LogoView(size: 112)
                    .padding(.top, 8)

                VStack(spacing: 12) {
                    Text("Compress videos without losing what matters")
                        .font(.system(.largeTitle, design: .rounded).weight(.bold))
                        .multilineTextAlignment(.center)
                    Text("Shrink large videos to share, send or save space. Pick a compression level and see the estimated size and quality before you start.")
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: 560)

                VStack(spacing: 12) {
                    PhotosPicker(
                        selection: $pickerItem,
                        matching: .videos,
                        preferredItemEncoding: .current
                    ) {
                        Label("Choose from Photos", systemImage: "photo.on.rectangle.angled")
                    }
                    .buttonStyle(.primary)

                    Button {
                        model.showFileImporter = true
                    } label: {
                        Label("Browse Files", systemImage: "folder")
                    }
                    .buttonStyle(.secondary)
                }
                .frame(maxWidth: 420)

                #if os(macOS) || os(visionOS)
                dropZone
                #else
                if UIDevice.current.userInterfaceIdiom == .pad { dropZone }
                #endif

                features
                    .frame(maxWidth: 860)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 12)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 20)
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            pickerItem = nil
            model.importFromPhotos(PhotosPickerItemProxy {
                try await item.loadTransferable(type: ImportedMovie.self)
            })
        }
    }

    private var dropZone: some View {
        VStack(spacing: 8) {
            Image(systemName: "square.and.arrow.down.on.square")
                .font(.title2)
                .foregroundStyle(Theme.accent)
            Text("Or drop a video here")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: 420)
        .padding(.vertical, 22)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(
                    isDropTargeted ? AnyShapeStyle(Theme.accent) : AnyShapeStyle(Color.secondary.opacity(0.35)),
                    style: StrokeStyle(lineWidth: 1.5, dash: [7, 6])
                )
        )
        .dropDestination(for: ImportedMovie.self) { movies, _ in
            guard let movie = movies.first else { return false }
            model.importDropped(movie)
            return true
        } isTargeted: { isDropTargeted = $0 }
    }

    @ViewBuilder
    private var features: some View {
        if isWide {
            HStack(alignment: .top, spacing: 12) { featureItems }
        } else {
            VStack(spacing: 12) { featureItems }
        }
    }

    @ViewBuilder
    private var featureItems: some View {
        FeatureTile(
            systemImage: "lock.shield.fill",
            title: "Private",
            detail: "Everything happens on your device. Nothing is uploaded."
        )
        FeatureTile(
            systemImage: "bolt.fill",
            title: "Light on your device",
            detail: "Hardware encoding that slows down if your device gets warm."
        )
        FeatureTile(
            systemImage: "eye.fill",
            title: "Preview first",
            detail: "See the estimated size and compare quality before compressing."
        )
    }
}

private struct FeatureTile: View {
    let systemImage: String
    let title: LocalizedStringKey
    let detail: LocalizedStringKey

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: systemImage)
                .font(.headline)
                .foregroundStyle(Theme.accent)
                .frame(width: 36, height: 36)
                .background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(Theme.accent.opacity(0.13)))
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .card(padding: 14)
    }
}
