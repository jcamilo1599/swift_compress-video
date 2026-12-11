//
//  DemoSupport.swift
//  Compacto
//
//  Argumentos de arranque solo para DEBUG, usados para preparar las capturas de la tienda:
//    -demoVideo <ruta>          abre ese video al iniciar
//    -demoName <nombre>         nombre a mostrar del video
//    -demoLevel <nivel>         light | balanced | strong | maximum
//    -demoAdvanced 1            despliega las opciones avanzadas
//    -demoSlider <0...1>        posición del comparador
//    -demoZoom 1                activa el zoom del comparador
//    -demoPhase <fase>          compressing | finished
//    -demoProgress <0...1>      progreso mostrado en la fase "compressing"
//    -demoResultFile <ruta>     resultado ya comprimido para la fase "finished"
//    -demoScroll <sección>      estimate | preview | advanced (iPhone)
//    -demoWindowSize <WxH>      tamaño de la ventana en macOS
//

#if DEBUG
import Foundation
#if os(macOS)
import AppKit
#endif

@MainActor
enum DemoSupport {
    static func apply(to model: AppModel) async {
        let defaults = UserDefaults.standard
        #if os(macOS)
        resizeWindow()
        #endif
        if let raw = defaults.string(forKey: "demoLevel"), let level = CompressionLevel(rawValue: raw) {
            model.settings.level = level
        }
        guard let path = defaults.string(forKey: "demoVideo") else { return }
        let url = URL(fileURLWithPath: path)
        await model.open(url: url, name: defaults.string(forKey: "demoName") ?? url.lastPathComponent, ownsFile: false)

        let phase = defaults.string(forKey: "demoPhase")
        if phase != "compressing" && phase != "finished" {
            // Espera a que la vista previa esté lista.
            for _ in 0..<3000 where model.isGeneratingPreview || model.preview == nil {
                try? await Task.sleep(for: .milliseconds(100))
            }
        }

        switch phase {
        case "compressing":
            model.phase = .compressing
            model.progress = defaults.object(forKey: "demoProgress") == nil ? 0.64 : defaults.double(forKey: "demoProgress")
            model.compressionStart = Date().addingTimeInterval(-38)
        case "finished":
            // Con -demoResultFile se muestra un resultado ya comprimido por la app (evita recomprimir).
            if let file = defaults.string(forKey: "demoResultFile"), let source = model.source, let plan = model.plan {
                let url = URL(fileURLWithPath: file)
                model.result = CompressionResult(
                    url: url, originalSize: source.fileSize, compressedSize: WorkFiles.fileSize(url),
                    plan: plan, duration: source.duration, creationDate: source.creationDate
                )
                model.progress = 1
                model.phase = .finished
            } else {
                model.compress()
            }
        default:
            break
        }
    }

    static var sliderPosition: Double? {
        UserDefaults.standard.object(forKey: "demoSlider") == nil ? nil : UserDefaults.standard.double(forKey: "demoSlider")
    }

    static var zoomed: Bool { UserDefaults.standard.bool(forKey: "demoZoom") }

    #if os(macOS)
    /// -demoWindowSize 1440x900: tamaño exacto de la ventana para las capturas de Mac.
    static func resizeWindow() {
        guard let raw = UserDefaults.standard.string(forKey: "demoWindowSize") else { return }
        let parts = raw.split(separator: "x").compactMap { Double($0) }
        guard parts.count == 2 else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            guard let window = NSApp.windows.first(where: { $0.isVisible && $0.canBecomeMain }) else { return }
            window.setFrame(NSRect(x: 80, y: 80, width: parts[0], height: parts[1]), display: true)
        }
    }
    #endif
}
#endif
