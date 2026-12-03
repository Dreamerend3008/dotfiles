#!/usr/bin/env bash
# Eye-care preferences are reapplied by the Lua config on every reload.
# Usage: eyecare.sh [toggle|on|off|warm|warmer|cool|status]
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/session.sh"
NOTIFY_ID=2598

mode="$(session_get eyecare)"
case "${1:-toggle}" in
    toggle) [[ "${mode}" == "off" ]] && mode="warm" || mode="off" ;;
    on|warm) mode="warm" ;;
    warmer|cool|off) mode="$1" ;;
    status) ;;
    *) echo "Usage: $(basename "$0") [toggle|on|off|warm|warmer|cool|status]" >&2; exit 1 ;;
esac

if [[ "${1:-toggle}" != "status" ]]; then
    session_set eyecare "${mode}"
    hyprctl reload >/dev/null
fi

case "${mode}" in
    warm) value="R 1.00 · G 0.93 · B 0.82 · Dim 0.98" ;;
    warmer) value="R 1.00 · G 0.88 · B 0.72 · Dim 0.95" ;;
    cool) value="R 1.00 · G 0.97 · B 0.90" ;;
    off) value="Disabled" ;;
esac
notify-send -r "${NOTIFY_ID}" -i "display-brightness" -a "Eye Comfort" -t 1800 \
    "Eye Comfort: ${mode^}" "${value}"
