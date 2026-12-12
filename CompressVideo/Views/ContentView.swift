//
//  ContentView.swift
//  Compacto
//

import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @Environment(AppModel.self) private var model
    @State private var showAbout = false

    var body: some View {
        @Bindable var model = model
        NavigationStack {
            ZStack {
                switch model.phase {
                case .empty:
                    WelcomeView().transition(.opacity)
                case .importing:
                    ImportingView().transition(.opacity)
                case .ready:
                    EditorView().transition(.opacity)
                case .compressing:
                    CompressingView().transition(.opacity)
                case .finished:
                    ResultView().transition(.opacity.combined(with: .scale(scale: 0.98)))
                }
            }
            .animation(.smooth(duration: 0.3), value: model.phase)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(AppBackground())
            .navigationTitle(Text(verbatim: "Compacto"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                if model.phase == .ready || model.phase == .finished {
                    ToolbarItem(placement: .navigation) {
                        Button {
                            model.reset()
                        } label: {
                            Label("New video", systemImage: "plus")
                        }
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showAbout = true
                    } label: {
                        Label("About", systemImage: "info.circle")
                    }
                }
            }
        }
        .tint(Theme.accent)
        .fileImporter(
            isPresented: $model.showFileImporter,
            allowedContentTypes: [.movie, .video, .mpeg4Movie, .quickTimeMovie]
        ) { result in
            if case .success(let url) = result {
                model.importFile(url)
            }
        }
        .dropDestination(for: ImportedMovie.self) { movies, _ in
            guard model.phase == .empty || model.phase == .ready || model.phase == .finished,
                  let movie = movies.first else { return false }
            model.importDropped(movie)
            return true
        }
        .alert(
            Text(model.alert?.title ?? ""),
            isPresented: Binding(get: { model.alert != nil }, set: { if !$0 { model.alert = nil } }),
            presenting: model.alert
        ) { _ in
            Button("OK", role: .cancel) {}
        } message: { alert in
            Text(verbatim: alert.message)
        }
        .sheet(isPresented: $showAbout) {
            AboutView()
        }
        #if os(macOS)
        .frame(minWidth: 760, minHeight: 640)
        #endif
    }
}

private struct ImportingView: View {
    var body: some View {
        VStack(spacing: 16) {
            ProgressView()
                .controlSize(.large)
            Text("Preparing video…")
                .font(.headline)
            Text("Videos stored in iCloud may take a moment to download.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
