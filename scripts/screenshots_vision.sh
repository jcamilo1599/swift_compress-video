#!/bin/zsh
# Capturas de App Store en el simulador de Apple Vision Pro (3840×2160).
# Uso: scripts/screenshots_vision.sh <id-simulador> <en|es> <carpeta-demo> <carpeta-salida>
set -e
DEV=$1; LANG_CODE=$2; DEMO=$3; OUT=$4
BUNDLE=com.faacil.CompressVideo
mkdir -p "$OUT"
C=$(xcrun simctl get_app_container "$DEV" $BUNDLE data)
mkdir -p "$C/Documents"
cp -f "$DEMO/IMG_4827.MOV" "$DEMO/IMG_4827-compacto-mac.mp4" "$C/Documents/"
VIDEO="$C/Documents/IMG_4827.MOV"; RESULT="$C/Documents/IMG_4827-compacto-mac.mp4"
case $LANG_CODE in en) LOCALE=en_US ;; es) LOCALE=es_MX ;; esac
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
  xcrun simctl launch --terminate-running-process "$DEV" $BUNDLE -AppleLanguages "($LANG_CODE)" -AppleLocale $LOCALE "$@" >/dev/null
  if [[ $mode == preview ]]; then wait_preview; else sleep 20; fi
  xcrun simctl io "$DEV" screenshot "$OUT/vision_${LANG_CODE}_${name}.png" >/dev/null 2>&1
  echo "✓ vision_${LANG_CODE}_${name}"
}
shoot 1_editor preview -demoVideo "$VIDEO" -demoLevel balanced -demoAdvanced 0 -demoSlider 0.5 -demoZoom 0
shoot 2_result plain -demoVideo "$VIDEO" -demoLevel balanced -demoPhase finished -demoResultFile "$RESULT"
shoot 3_welcome plain
