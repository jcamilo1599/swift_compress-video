//
//  MovieTransfer.swift
//  Compacto
//
//  Tipos Transferable para importar videos (Fotos, arrastrar y soltar)
//  y exportar el resultado (Archivos, compartir).
//

import SwiftUI
import UniformTypeIdentifiers
import Photos

/// Video recibido desde Fotos o arrastrado a la app; se copia a la carpeta de trabajo.
struct ImportedMovie: Transferable {
    let url: URL
    let originalName: String

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(importedContentType: .movie) { received in
            let name = received.file.lastPathComponent
            let folder = WorkFiles.imports.appendingPathComponent(UUID().uuidString, isDirectory: true)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let destination = folder.appendingPathComponent(name)
            // Si es una copia temporal (Fotos), moverla evita duplicar videos grandes.
            // Si es el archivo original del usuario (arrastrar y soltar), siempre se copia.
            if received.isOriginalFile {
                try FileManager.default.copyItem(at: received.file, to: destination)
            } else {
                do {
                    try FileManager.default.moveItem(at: received.file, to: destination)
                } catch {
                    try FileManager.default.copyItem(at: received.file, to: destination)
                }
            }
            return ImportedMovie(url: destination, originalName: name)
        }
    }
}

/// Video comprimido listo para exportar.
struct CompressedMovie: Transferable {
    let url: URL

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .mpeg4Movie) { movie in
            SentTransferredFile(movie.url)
        }
        // Sin nombre sugerido, el exportador de archivos de SwiftUI en macOS lanza una excepción
        // (-[NSFileWrapper setPreferredFilename:]) al guardar.
        .suggestedFileName { $0.url.lastPathComponent }
    }
}

enum PhotoLibrarySaver {
    enum SaveError: LocalizedError {
        case denied

        var errorDescription: String? {
            String(localized: "Compacto doesn't have permission to add videos to your photo library. You can allow it in Settings.")
        }
    }

    static func save(videoAt url: URL, creationDate: Date?) async throws {
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited else { throw SaveError.denied }
        try await PHPhotoLibrary.shared().performChanges {
            let request = PHAssetCreationRequest.forAsset()
            let options = PHAssetResourceCreationOptions()
            options.shouldMoveFile = false
            request.addResource(with: .video, fileURL: url, options: options)
            if let creationDate { request.creationDate = creationDate }
        }
    }
}
