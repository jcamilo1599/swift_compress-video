//
//  CompressVideoApp.swift
//  Compacto
//
//  Created by Juan Camilo Marín Ochoa on 27/06/23.
//

import SwiftUI

@main
struct CompactoApp: App {
    #if os(macOS)
    @State private var model = AppModel()
    #endif

    init() {
        // Limpia archivos temporales de sesiones anteriores.
        WorkFiles.cleanAll()
    }

    var body: some Scene {
        #if os(macOS)
        Window(Text(verbatim: "Compacto"), id: "main") {
            ContentView()
                .environment(model)
                #if DEBUG
                .task { await DemoSupport.apply(to: model) }
                #endif
        }
        .defaultSize(width: 1180, height: 840)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("Open Video…") {
                    model.showFileImporter = true
                }
                .keyboardShortcut("o")
                .disabled(model.phase == .compressing || model.phase == .importing)
            }
        }
        #else
        WindowGroup {
            RootView()
        }
        #if os(visionOS)
        .defaultSize(width: 1180, height: 840)
        #endif
        #endif
    }
}

/// Cada ventana (por ejemplo, en iPad) tiene su propio estado.
private struct RootView: View {
    @State private var model = AppModel()

    var body: some View {
        ContentView()
            .environment(model)
            #if DEBUG
            .task { await DemoSupport.apply(to: model) }
            #endif
    }
}
