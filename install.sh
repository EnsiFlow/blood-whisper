#!/usr/bin/env bash
set -e
export PATH="$HOME/.blood/bin:$PATH"

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN_DIR="$HOME/.local/bin"
PLUGIN_DIR="$HOME/.config/omarchy/plugins/blood.whisper"

echo "==> 1. Compilation du binaire blood-whisper..."
cd "$REPO_DIR"
blood build blood_whisper.main -o ./blood-whisper

echo "==> 2. Installation du binaire dans $BIN_DIR..."
mkdir -p "$BIN_DIR"
pkill -9 -x blood-whisper 2>/dev/null || true
rm -f "$BIN_DIR/blood-whisper"
cp ./blood-whisper "$BIN_DIR/blood-whisper"
chmod +x "$BIN_DIR/blood-whisper"

echo "==> 3. Installation du plugin Quickshell Omarchy..."
mkdir -p "$PLUGIN_DIR"
cp "$REPO_DIR/omarchy-plugin/blood.whisper/"* "$PLUGIN_DIR/"

echo "==> 4. Configuration Hyprland (autostart & raccourci Alt_R)..."
AUTOSTART="$HOME/.config/hypr/autostart.lua"
BINDINGS="$HOME/.config/hypr/bindings.lua"

if [ -f "$AUTOSTART" ] && ! grep -q "blood-whisper" "$AUTOSTART"; then
  echo 'o.launch_on_start("/home/ensy/.local/bin/blood-whisper daemon")' >> "$AUTOSTART"
fi

if [ -f "$BINDINGS" ] && ! grep -q "blood-whisper" "$BINDINGS"; then
  cat << 'LUA' >> "$BINDINGS"

-- Blood Whisper Push-to-Talk (Alt Droite)
hl.bind("Alt_R", hl.dsp.exec_cmd("blood-whisper start"), { ignore_mods = true })
hl.bind("Alt_R", hl.dsp.exec_cmd("blood-whisper stop"), { release = true, ignore_mods = true })
LUA
fi

echo "==> 5. Redémarrage du démon et du shell Omarchy..."
hyprctl reload 2>/dev/null || true
uwsm app -- "$BIN_DIR/blood-whisper" daemon >/dev/null 2>&1 &
omarchy-restart-shell 2>/dev/null || true

echo "Installation terminée ! Pensez à vérifier que \"blood.whisper\" est ajouté dans ~/.config/omarchy/shell.json."
