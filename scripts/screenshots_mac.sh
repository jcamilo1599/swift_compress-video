#!/bin/zsh
# Capturas de App Store de la app de Mac (compilación Debug sin firmar).
#
# Uso: scripts/screenshots_mac.sh <Compacto.app> <en|es> <carpeta-demo> <carpeta-salida> <winid>
#   <winid>: utilidad que imprime "id ancho alto" de las ventanas de un proceso (CGWindowList).

set -e
APP=$1; LANG_CODE=$2; DEMO=$3; OUT=$4; WINID=$5
mkdir -p "$OUT"
VIDEO="$DEMO/IMG_4827.MOV"
RESULT="$DEMO/IMG_4827-compacto-mac.mp4"
case $LANG_CODE in
  en) LOCALE=en_US ;;
  es) LOCALE=es_MX ;;
esac

shoot() {
  local name=$1; local wait=$2; shift 2
  pkill -x Compacto 2>/dev/null || true
  sleep 1
  "$APP/Contents/MacOS/Compacto" -AppleLanguages "($LANG_CODE)" -AppleLocale $LOCALE -demoWindowSize 1440x900 "$@" >/dev/null 2>&1 &
  sleep $wait
  local id=$("$WINID" Compacto | awk '{print $1}' | head -1)
  screencapture -o -x -l "$id" "$OUT/mac_${LANG_CODE}_${name}.png"
  echo "✓ mac_${LANG_CODE}_${name}"
}

shoot 1_editor 14 -demoVideo "$VIDEO" -demoLevel balanced -demoAdvanced 0 -demoSlider 0.5 -demoZoom 0 -demoPhase none
shoot 2_advanced 14 -demoVideo "$VIDEO" -demoLevel strong -demoAdvanced 1 -demoSlider 0.42 -demoZoom 1 -demoPhase none
shoot 3_result 14 -demoVideo "$VIDEO" -demoLevel balanced -demoPhase finished -demoResultFile "$RESULT"
shoot 4_progress 14 -demoVideo "$VIDEO" -demoLevel balanced -demoPhase compressing -demoProgress 0.64
shoot 5_welcome 6 -demoPhase none
pkill -x Compacto 2>/dev/null || true
