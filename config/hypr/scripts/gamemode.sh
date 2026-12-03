#!/usr/bin/env bash
# Toggle machine-local game mode; the Lua config reapplies it on every reload.
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/session.sh"
NOTIFY_ID=2595

if [[ "${1:-}" == "--self-test" ]]; then
    [[ "${SESSION_FILE}" == */hyprland-session.json ]]
    echo "ok"
    exit 0
fi

if [[ "$(session_get gamemode)" == "true" ]]; then
    session_set gamemode false
    label="OFF"
    description="Animations, blur, and effects restored"
else
    session_set gamemode true
    label="ON"
    description="Animations, blur, and effects disabled"
fi
hyprctl reload
notify-send -r "${NOTIFY_ID}" -i "input-gaming" -a "Gamemode" -t 2000 \
    "Gamemode ${label}" "${description}"
