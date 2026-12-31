#!/usr/bin/env bash
set -e

BIN_DIR="$HOME/.local/bin"
PLUGIN_DIR="$HOME/.config/omarchy/plugins/blood.whisper"
SHELL_JSON="$HOME/.config/omarchy/shell.json"
DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/blood-whisper"
CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/blood-whisper"
SOCK_PATH="${XDG_RUNTIME_DIR:-/tmp}/blood-whisper.sock"

echo "==> 1. Arrêt du démon Blood Whisper..."
"$BIN_DIR/blood-whisper" quit 2>/dev/null || true
pkill -TERM -x blood-whisper 2>/dev/null || true
rm -f "$SOCK_PATH"

echo "==> 2. Suppression du binaire, des modèles et du cache..."
rm -f "$BIN_DIR/blood-whisper"
rm -rf "$DATA_DIR" "$CACHE_DIR"

echo "==> 3. Suppression du plugin Omarchy..."
rm -rf "$PLUGIN_DIR"

if [ -f "$SHELL_JSON" ]; then
  python3 - "$SHELL_JSON" << 'PY'
import json, sys
p = sys.argv[1]
try:
    with open(p, "r") as f:
        data = json.load(f)
except (json.JSONDecodeError, OSError):
    sys.exit(0)
plugins = data.get("plugins", [])
data["plugins"] = [item for item in plugins if item.get("id") != "blood.whisper"]
with open(p, "w") as f:
    json.dump(data, f, indent=2)
PY
fi

echo "==> 4. Nettoyage de la configuration Hyprland..."
AUTOSTART="$HOME/.config/hypr/autostart.lua"
BINDINGS="$HOME/.config/hypr/bindings.lua"

[ -f "$AUTOSTART" ] && sed -i '/blood-whisper/d' "$AUTOSTART"
[ -f "$BINDINGS" ] && sed -i '/Blood Whisper Push-to-Talk/d; /blood-whisper/d' "$BINDINGS"

echo "==> 5. Rechargement de Hyprland et Omarchy..."
hyprctl reload >/dev/null 2>&1 || true
omarchy-restart-shell >/dev/null 2>&1 || true

echo "Désinstallation complète terminée !"