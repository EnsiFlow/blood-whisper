#!/usr/bin/env bash
set -e

REPO_SLUG="EnsiFlow/blood-whisper"
BIN_DIR="$HOME/.local/bin"
PLUGIN_DIR="$HOME/.config/omarchy/plugins/blood.whisper"
SHELL_JSON="$HOME/.config/omarchy/shell.json"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd || pwd)"

echo "==> 1. Vérification des dépendances système..."
for pkg in libpulse pulseaudio-utils wl-clipboard wtype curl gzip tar; do
  if ! pacman -Qi "$pkg" >/dev/null 2>&1; then
    sudo env OMARCHY_ALLOW_DIRECT_PACMAN=1 pacman -S --noconfirm "$pkg"
  fi
done

mkdir -p "$BIN_DIR"
TMP_DIR=""
cleanup() { [ -n "$TMP_DIR" ] && rm -rf "$TMP_DIR"; }
trap cleanup EXIT

if [ -f "$SCRIPT_DIR/main.blood" ] && command -v blood >/dev/null 2>&1; then
  echo "==> 2. Compilation locale depuis les sources Blood..."
  cd "$SCRIPT_DIR"
  blood build blood_whisper.main -o ./blood-whisper
  BIN_SRC="$SCRIPT_DIR/blood-whisper"
  PLUGIN_SRC="$SCRIPT_DIR/omarchy-plugin/blood.whisper"
else
  echo "==> 2. Téléchargement de la dernière version précompilée..."
  TMP_DIR="$(mktemp -d)"
  case "$(uname -m)" in
    aarch64|arm64) ASSET="blood-whisper-linux-aarch64.tar.gz" ;;
    x86_64|amd64)  ASSET="blood-whisper-linux-x86_64.tar.gz" ;;
    *) echo "Architecture non supportée : $(uname -m)"; exit 1 ;;
  esac
  RELEASE_URL="https://github.com/$REPO_SLUG/releases/latest/download/$ASSET"
  curl -fL --proto '=https' "$RELEASE_URL" | tar -xz -C "$TMP_DIR"
  BIN_SRC="$TMP_DIR/blood-whisper"
  PLUGIN_SRC="$TMP_DIR/omarchy-plugin/blood.whisper"
fi

echo "==> 3. Installation du binaire dans $BIN_DIR..."
"$BIN_DIR/blood-whisper" quit >/dev/null 2>&1 || true
for _ in $(seq 1 20); do
  pgrep -x blood-whisper >/dev/null 2>&1 || break
  sleep 0.1
done
pkill -TERM -x blood-whisper 2>/dev/null || true
rm -f "$BIN_DIR/blood-whisper"
cp "$BIN_SRC" "$BIN_DIR/blood-whisper"
chmod +x "$BIN_DIR/blood-whisper"

echo "==> 4. Installation du plugin Quickshell Omarchy..."
rm -rf "$PLUGIN_DIR"
mkdir -p "$PLUGIN_DIR"
cp -r "$PLUGIN_SRC/." "$PLUGIN_DIR/"

if [ -f "$SHELL_JSON" ]; then
  python3 - "$SHELL_JSON" << 'PY'
import json, sys
p = sys.argv[1]
try:
    with open(p, "r") as f:
        data = json.load(f)
except (json.JSONDecodeError, OSError):
    data = {}
plugins = data.setdefault("plugins", [])
if not any(item.get("id") == "blood.whisper" for item in plugins):
    plugins.append({"id": "blood.whisper", "enabled": True})
    with open(p, "w") as f:
        json.dump(data, f, indent=2)
PY
else
  echo "Avertissement : shell.json absent, plugin non enregistré dans la barre."
fi

echo "==> 5. Configuration Hyprland (autostart & raccourcis)..."
AUTOSTART="$HOME/.config/hypr/autostart.lua"
BINDINGS="$HOME/.config/hypr/bindings.lua"

mkdir -p "$(dirname "$AUTOSTART")"
[ ! -f "$AUTOSTART" ] && touch "$AUTOSTART"
if ! grep -q "blood-whisper" "$AUTOSTART"; then
  echo "o.launch_on_start(\"$BIN_DIR/blood-whisper daemon\")" >> "$AUTOSTART"
fi

[ ! -f "$BINDINGS" ] && touch "$BINDINGS"
if ! grep -q "blood-whisper" "$BINDINGS"; then
  cat << 'LUA' >> "$BINDINGS"

-- Blood Whisper Push-to-Talk & Toggle
hl.bind("Alt_R", hl.dsp.exec_cmd("blood-whisper start"), { ignore_mods = true })
hl.bind("Alt_R", hl.dsp.exec_cmd("blood-whisper stop"), { release = true, ignore_mods = true })
hl.bind("Escape", hl.dsp.exec_cmd("blood-whisper cancel"))
hl.bind("ALT + space", hl.dsp.exec_cmd("blood-whisper toggle"))
LUA
fi

echo "==> 6. Démarrage du démon et rechargement d'Omarchy..."
hyprctl reload >/dev/null 2>&1 || true
hyprctl dispatch "hl.dsp.exec_cmd('$BIN_DIR/blood-whisper daemon')" >/dev/null 2>&1 || true
omarchy-restart-shell >/dev/null 2>&1 || true

echo "Installation complète terminée !"