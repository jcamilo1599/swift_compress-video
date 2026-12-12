# Compacto: Video Compressor

App para comprimir videos en **iPhone, iPad, Mac y Apple Vision Pro** (un solo target SwiftUI multiplataforma, compra universal).

- **Niveles de compresión**: Ligera, Equilibrado, Alta y Máxima, cada uno con su tamaño estimado. Opciones avanzadas de resolución (4K a 480p), fotogramas por segundo, formato (HEVC o H.264) y audio.
- **Estimación y vista previa reales**: se codifica una muestra de 2 s con los ajustes elegidos para comparar antes/después con un deslizador (con zoom) y afinar el tamaño estimado.
- **Sin afectar al rendimiento**: AVAssetReader + AVAssetWriter con codificador por hardware (VideoToolbox, `MaximizePowerEfficiency`), colas de prioridad `utility`, procesamiento fotograma a fotograma y freno automático si el dispositivo se calienta.
- **Privado**: todo ocurre en el dispositivo. El original nunca se modifica; se conservan orientación, fecha de creación y HDR (con HEVC).
- **10 idiomas**: inglés, español, francés, alemán, italiano, portugués (Brasil), japonés, coreano, chino simplificado y ruso.
- **Android**: la versión para Android (Kotlin + Jetpack Compose + Media3) está en [`kotlin_compress-video`](../kotlin_compress-video), con el mismo diseño, niveles e idiomas.

![Compacto en iPhone](metadata/screenshots/iphone_es_1.jpg)

## Estructura

| Ruta | Contenido |
|------|-----------|
| `CompressVideo/Engine` | Motor: análisis del video, plan de compresión y estimación, compresor y vista previa |
| `CompressVideo/Model` | Estado de la app (`AppModel`) y soporte de capturas en DEBUG |
| `CompressVideo/Views` | Interfaz SwiftUI |
| `CompressVideo/AppIcon.icon` | Icono (Icon Composer) para iOS y macOS; visionOS usa `AppIconVision` |
| `CompressVideoTests` | Pruebas del plan de compresión y del motor con videos sintéticos |
| `metadata` | Textos de App Store (`store.json`, 11 idiomas) y capturas |
| `scripts` | Traducciones, metadatos, icono, video de demostración y capturas |

## Scripts

```sh
python3 scripts/translations.py      # String Catalogs (Localizable e InfoPlist)
python3 scripts/store_metadata.py    # metadata/store.json con validación de límites
swift scripts/make_icon.swift        # icono y capas de visionOS
swift scripts/make_demo_video.swift <salida.mov>   # video procedural para capturas
```

## Pruebas

```sh
xcodebuild test -project CompressVideo.xcodeproj -scheme CompressVideo -destination 'platform=macOS'
```

© Faacil · [Soporte](https://faacil.com/support)
