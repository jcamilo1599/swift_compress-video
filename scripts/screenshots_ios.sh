#!/bin/zsh
# Capturas de App Store en un simulador de iOS (la app debe estar instalada en modo Debug).
#
# Uso: scripts/screenshots_ios.sh <id-simulador> <iphone|ipad> <en|es> <carpeta-demo> <carpeta-salida>
#   <carpeta-demo> contiene IMG_4827.MOV (scripts/make_demo_video.swift) e
#   IMG_4827-compacto-mac.mp4 (ese mismo video comprimido por la app, nivel Equilibrado, codificador por hardware).

set -e
DEV=$1; KIND=$2; LANG_CODE=$3; DEMO=$4; OUT=$5
BUNDLE=com.faacil.CompressVideo
mkdir -p "$OUT"

C=$(xcrun simctl get_app_container "$DEV" $BUNDLE data)
mkdir -p "$C/Documents"
cp -f "$DEMO/IMG_4827.MOV" "$DEMO/IMG_4827-compacto-mac.mp4" "$C/Documents/"
VIDEO="$C/Documents/IMG_4827.MOV"
RESULT="$C/Documents/IMG_4827-compacto-mac.mp4"
case $LANG_CODE in
  en) LOCALE=en_US ;;
  es) LOCALE=es_MX ;;
esac

# Espera a que exista una vista previa terminada (sin archivo temporal de escritura).
wait_preview() {
  local dir="$C/tmp/Compacto/Previews"
  for i in {1..150}; do
    sleep 2
    local done_file=$(find "$dir" -name 'preview-*.mp4' -size +1k -newer "$MARKER" 2>/dev/null | head -1)
    local writing=$(find "$dir" -name '*.sb-*' 2>/dev/null | head -1)
    if [[ -n "$done_file" && -z "$writing" ]]; then sleep 4; return; fi
  done
}

shoot() {
  local name=$1; local mode=$2; shift 2
  xcrun simctl terminate "$DEV" $BUNDLE >/dev/null 2>&1 || true
  rm -rf "$C/tmp/Compacto/Previews"
  MARKER=$(mktemp); sleep 1
  xcrun simctl launch --terminate-running-process "$DEV" $BUNDLE \
    -AppleLanguages "($LANG_CODE)" -AppleLocale $LOCALE "$@" >/dev/null
  if [[ $mode == preview ]]; then wait_preview; else sleep 10; fi
  xcrun simctl io "$DEV" screenshot "$OUT/${KIND}_${LANG_CODE}_${name}.png" >/dev/null 2>&1
  echo "✓ ${KIND}_${LANG_CODE}_${name}"
}

shoot 1_editor preview -demoVideo "$VIDEO" -demoLevel balanced -demoAdvanced 0 -demoSlider 0.5 -demoZoom 0
if [[ $KIND == iphone ]]; then
  shoot 2_preview preview -demoVideo "$VIDEO" -demoLevel balanced -demoScroll preview -demoSlider 0.5 -demoZoom 0
fi
shoot 3_result plain -demoVideo "$VIDEO" -demoLevel balanced -demoPhase finished -demoResultFile "$RESULT"
shoot 4_progress plain -demoVideo "$VIDEO" -demoLevel balanced -demoPhase compressing -demoProgress 0.64
shoot 5_welcome plain
if [[ $KIND == iphone ]]; then
  shoot 6_zoom preview -demoVideo "$VIDEO" -demoLevel strong -demoScroll preview -demoSlider 0.42 -demoZoom 1
else
  shoot 6_advanced preview -demoVideo "$VIDEO" -demoLevel strong -demoAdvanced 1 -demoSlider 0.42 -demoZoom 1
fi
