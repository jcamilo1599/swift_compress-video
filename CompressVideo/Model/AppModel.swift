//
//  AppModel.swift
//  Compacto
//

import SwiftUI
import AVFoundation
import Observation
#if os(iOS)
import UIKit
#endif

struct CompressionResult: Equatable {
    let url: URL
    let originalSize: Int64
    let compressedSize: Int64
    let plan: OutputPlan
    let duration: Double
    let creationDate: Date?

    var savedBytes: Int64 { originalSize - compressedSize }
    var savedFraction: Double {
        guard originalSize > 0 else { return 0 }
        return Double(savedBytes) / Double(originalSize)
    }
    var isSmaller: Bool { compressedSize < originalSize }
}

struct AppAlert: Identifiable {
    let id = UUID()
    let title: LocalizedStringKey
    let message: String
}

@MainActor
@Observable
final class AppModel {
    enum Phase: Equatable {
        case empty, importing, ready, compressing, finished
    }

    enum SaveState: Equatable {
        case idle, saving, saved
    }

    var phase: Phase = .empty
    var source: SourceVideo?
    var thumbnail: CGImage?
    var settings: CompressionSettings {
        didSet {
            guard settings != oldValue else { return }
            Self.store(settings)
            schedulePreview()
        }
    }

    var preview: QualityPreview?
    var isGeneratingPreview = false
    var previewFailed = false

    var progress: Double = 0
    var compressionStart: Date?
    var thermalState: ProcessInfo.ThermalState = ProcessInfo.processInfo.thermalState
    var result: CompressionResult?
    var photoSaveState: SaveState = .idle

    var alert: AppAlert?
    var showFileImporter = false
    var showFileExporter = false

    @ObservationIgnored private var previewTask: Task<Void, Never>?
    @ObservationIgnored private var previewCompressor: VideoCompressor?
    @ObservationIgnored private var compressionTask: Task<Void, Never>?
    @ObservationIgnored private var compressor: VideoCompressor?
    @ObservationIgnored private var scopedURL: URL?
    @ObservationIgnored private var thermalObserver: NSObjectProtocol?

    init() {
        settings = Self.loadSettings()
        thermalObserver = NotificationCenter.default.addObserver(
            forName: ProcessInfo.thermalStateDidChangeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.thermalState = ProcessInfo.processInfo.thermalState
            }
        }
    }

    // MARK: - Valores derivados

    var plan: OutputPlan? {
        source.map { settings.plan(for: $0) }
    }

    /// Relación medida con la muestra codificada; solo vale para el plan con el que se codificó.
    private func complexity(for plan: OutputPlan) -> Double {
        guard let preview, preview.plan == plan else { return 1 }
        return plan.complexity(measuredVideoBitrate: preview.measuredVideoBitrate)
    }

    var estimatedSize: Int64? {
        guard let source, let plan else { return nil }
        return plan.estimatedBytes(duration: source.duration, complexity: complexity(for: plan))
    }

    var isEstimateRefined: Bool {
        guard let preview, let plan else { return false }
        return preview.plan == plan
    }

    func estimatedSize(for level: CompressionLevel) -> Int64? {
        guard let source else { return nil }
        let plan = settings.with(level: level).plan(for: source)
        return plan.estimatedBytes(duration: source.duration, complexity: complexity(for: plan))
    }

    var estimatedRemaining: TimeInterval? {
        guard let compressionStart, progress > 0.03 else { return nil }
        let elapsed = Date().timeIntervalSince(compressionStart)
        return max(0, elapsed / progress * (1 - progress))
    }

    // MARK: - Importación

    func importFromPhotos(_ item: PhotosPickerItemProxy) {
        beginImport()
        Task {
            do {
                guard let movie = try await item.load() else {
                    phase = source == nil ? .empty : .ready
                    return
                }
                await open(url: movie.url, name: movie.originalName, ownsFile: true)
            } catch {
                failImport(error)
            }
        }
    }

    func importDropped(_ movie: ImportedMovie) {
        beginImport()
        Task { await open(url: movie.url, name: movie.originalName, ownsFile: true) }
    }

    func importFile(_ url: URL) {
        beginImport()
        Task {
            #if os(macOS)
            // En macOS se lee el archivo en su ubicación, sin copiarlo.
            let accessing = url.startAccessingSecurityScopedResource()
            let opened = await open(url: url, name: url.lastPathComponent, ownsFile: false)
            if accessing {
                if opened { scopedURL = url } else { url.stopAccessingSecurityScopedResource() }
            }
            #else
            do {
                let copy = try await Task.detached(priority: .userInitiated) {
                    try Self.copyIntoWorkspace(url)
                }.value
                await open(url: copy, name: url.lastPathComponent, ownsFile: true)
            } catch {
                failImport(error)
            }
            #endif
        }
    }

    nonisolated private static func copyIntoWorkspace(_ url: URL) throws -> URL {
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }
        let folder = WorkFiles.imports.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let destination = folder.appendingPathComponent(url.lastPathComponent)
        var coordinationError: NSError?
        var copyError: Error?
        NSFileCoordinator().coordinate(readingItemAt: url, options: .forUploading, error: &coordinationError) { readURL in
            do { try FileManager.default.copyItem(at: readURL, to: destination) } catch { copyError = error }
        }
        if let error = coordinationError ?? copyError { throw error }
        return destination
    }

    @discardableResult
    func open(url: URL, name: String, ownsFile: Bool) async -> Bool {
        do {
            let video = try await SourceVideo.load(from: url, displayName: name)
            releaseCurrentSource(keeping: url)
            source = video
            preview = nil
            result = nil
            thumbnail = await PreviewGenerator.thumbnail(for: url)
            phase = .ready
            schedulePreview(immediately: true)
            return true
        } catch {
            if ownsFile { WorkFiles.remove(url.deletingLastPathComponent()) }
            failImport(error)
            return false
        }
    }

    private func beginImport() {
        cancelPreview()
        phase = .importing
    }

    private func failImport(_ error: Error) {
        phase = source == nil ? .empty : .ready
        let message = (error as? LocalizedError)?.errorDescription
            ?? String(localized: "This video can't be read. It may be damaged or use an unsupported format.")
        alert = AppAlert(title: "Couldn't open the video", message: message)
    }

    func reset() {
        cancelPreview()
        compressionTask?.cancel()
        releaseCurrentSource(keeping: nil)
        WorkFiles.remove(result?.url.deletingLastPathComponent())
        source = nil
        thumbnail = nil
        preview = nil
        result = nil
        photoSaveState = .idle
        phase = .empty
    }

    private func releaseCurrentSource(keeping url: URL?) {
        if let scopedURL, scopedURL != url {
            scopedURL.stopAccessingSecurityScopedResource()
            self.scopedURL = nil
        }
        if let old = source?.url, old != url {
            WorkFiles.remove(old.deletingLastPathComponent())
        }
        WorkFiles.remove(preview?.clipURL)
    }

    // MARK: - Vista previa

    func schedulePreview(immediately: Bool = false) {
        guard let source, phase == .ready || phase == .importing else { return }
        cancelPreview()
        let plan = settings.plan(for: source)
        if let preview, preview.plan == plan { return }
        isGeneratingPreview = true
        previewFailed = false
        let compressor = VideoCompressor()
        previewCompressor = compressor
        previewTask = Task { [weak self] in
            if !immediately {
                try? await Task.sleep(for: .milliseconds(450))
            }
            guard !Task.isCancelled else { return }
            do {
                let generated = try await PreviewGenerator.make(source: source, plan: plan, compressor: compressor)
                guard !Task.isCancelled, let self else {
                    WorkFiles.remove(generated.clipURL)
                    return
                }
                WorkFiles.remove(self.preview?.clipURL)
                self.preview = generated
                self.isGeneratingPreview = false
            } catch {
                guard !Task.isCancelled, let self else { return }
                self.isGeneratingPreview = false
                self.previewFailed = true
            }
        }
    }

    private func cancelPreview() {
        previewTask?.cancel()
        previewCompressor?.cancel()
        previewTask = nil
        previewCompressor = nil
        isGeneratingPreview = false
    }

    // MARK: - Compresión

    func compress() {
        guard let source, let plan, phase == .ready else { return }
        let estimate = plan.estimatedBytes(duration: source.duration, complexity: complexity(for: plan))
        if let available = WorkFiles.availableCapacity(), available < Int64(Double(estimate) * 1.6) + 50_000_000 {
            alert = AppAlert(title: "Not enough storage", message: CompressionError.notEnoughSpace.errorDescription ?? "")
            return
        }

        cancelPreview()
        WorkFiles.remove(result?.url.deletingLastPathComponent())
        result = nil
        photoSaveState = .idle
        progress = 0
        compressionStart = Date()
        phase = .compressing
        setScreenAwake(true)

        let compressor = VideoCompressor()
        self.compressor = compressor
        let destination = WorkFiles.exportURL(for: source)
        let onProgress: @Sendable (Double) -> Void = { [weak self] value in
            Task { @MainActor in self?.updateProgress(value) }
        }

        compressionTask = Task { [weak self] in
            do {
                try await compressor.compress(
                    source: source.url, destination: destination, plan: plan,
                    progress: onProgress
                )
                guard let self else { return }
                self.result = CompressionResult(
                    url: destination,
                    originalSize: source.fileSize,
                    compressedSize: WorkFiles.fileSize(destination),
                    plan: plan,
                    duration: source.duration,
                    creationDate: source.creationDate
                )
                self.progress = 1
                self.phase = .finished
            } catch {
                WorkFiles.remove(destination.deletingLastPathComponent())
                guard let self else { return }
                self.phase = self.source == nil ? .empty : .ready
                if !(error is CancellationError) {
                    let message = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
                    self.alert = AppAlert(title: "Compression failed", message: message)
                }
                self.schedulePreview(immediately: true)
            }
            self?.setScreenAwake(false)
            self?.compressor = nil
        }
    }

    private func updateProgress(_ value: Double) {
        guard phase == .compressing else { return }
        progress = max(progress, value)
    }

    func cancelCompression() {
        compressor?.cancel()
        compressionTask?.cancel()
    }

    /// Vuelve a los ajustes con el mismo video para probar otro nivel.
    func adjustSettings() {
        phase = .ready
        photoSaveState = .idle
        schedulePreview(immediately: true)
    }

    func saveToPhotos() {
        guard let result, photoSaveState != .saving else { return }
        photoSaveState = .saving
        Task {
            do {
                try await PhotoLibrarySaver.save(videoAt: result.url, creationDate: result.creationDate)
                photoSaveState = .saved
            } catch {
                photoSaveState = .idle
                let message = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
                alert = AppAlert(title: "Couldn't save the video", message: message)
            }
        }
    }

    func exportFinished(_ outcome: Result<URL, Error>) {
        if case .failure(let error) = outcome, (error as NSError).code != NSUserCancelledError {
            alert = AppAlert(title: "Couldn't save the video", message: error.localizedDescription)
        }
    }

    private func setScreenAwake(_ awake: Bool) {
        #if os(iOS)
        UIApplication.shared.isIdleTimerDisabled = awake
        #endif
    }

    // MARK: - Persistencia de ajustes

    private static let settingsKey = "compressionSettings"

    private static func loadSettings() -> CompressionSettings {
        guard let data = UserDefaults.standard.data(forKey: settingsKey),
              let settings = try? JSONDecoder().decode(CompressionSettings.self, from: data) else {
            return CompressionSettings()
        }
        return settings
    }

    private static func store(_ settings: CompressionSettings) {
        if let data = try? JSONEncoder().encode(settings) {
            UserDefaults.standard.set(data, forKey: settingsKey)
        }
    }
}

/// Envoltorio para cargar un elemento de PhotosPicker sin exponer PhotosUI al modelo.
struct PhotosPickerItemProxy {
    let load: () async throws -> ImportedMovie?
}
