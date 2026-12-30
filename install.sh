#!/usr/bin/env bash
set -e

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN_DIR="$HOME/.local/bin"
PLUGIN_DIR="$HOME/.config/omarchy/plugins/blood.whisper"
SHELL_JSON="$HOME/.config/omarchy/shell.json"

echo "==> 1. Vérification des dépendances système..."
for pkg in libpulse wl-clipboard wtype curl gzip; do
  if ! pacman -Qi "$pkg" >/dev/null 2>&1; then
    sudo env OMARCHY_ALLOW_DIRECT_PACMAN=1 pacman -S --noconfirm "$pkg"
  fi
done

echo "==> 2. Recherche du compilateur Blood..."
if command -v blood >/dev/null 2>&1; then
  BLOOD_BIN="$(command -v blood)"
else
  BLOOD_BIN=$(find "$HOME/.blood" /usr /opt -name blood -type f -executable 2>/dev/null | head -n 1)
fi
if [ -z "$BLOOD_BIN" ]; then
  echo "Erreur : compilateur Blood introuvable. Installez Blood d'abord."
  exit 1
fi
mkdir -p "$BIN_DIR"
if [ "$BLOOD_BIN" != "$BIN_DIR/blood" ]; then
  rm -f "$BIN_DIR/blood"
  ln -s "$BLOOD_BIN" "$BIN_DIR/blood"
fi

echo "==> 3. Compilation du binaire autonome..."
cd "$REPO_DIR"
"$BLOOD_BIN" build blood_whisper.main -o ./blood-whisper

echo "==> 4. Installation du binaire dans $BIN_DIR..."
pkill -TERM -x blood-whisper 2>/dev/null || true
sleep 1
rm -f "$BIN_DIR/blood-whisper"
cp ./blood-whisper "$BIN_DIR/blood-whisper"
chmod +x "$BIN_DIR/blood-whisper"

echo "==> 5. Installation du plugin Quickshell Omarchy..."
rm -rf "$PLUGIN_DIR"
mkdir -p "$PLUGIN_DIR"
cp -r "$REPO_DIR/omarchy-plugin/blood.whisper/." "$PLUGIN_DIR/"

if [ -f "$SHELL_JSON" ]; then
  python3 -c '
import json, os
p = os.path.expanduser("~/.config/omarchy/shell.json")
with open(p, "r") as f:
    data = json.load(f)
right = data.setdefault("bar", {}).setdefault("layout", {}).setdefault("right", [])
if not any(item.get("id") == "blood.whisper" for item in right):
    right.insert(1, {"id": "blood.whisper"})
plugins = data.setdefault("plugins", [])
if not any(item.get("id") == "blood.whisper" for item in plugins):
    plugins.append({"id": "blood.whisper"})
with open(p, "w") as f:
    json.dump(data, f, indent=2)
'
else
  echo "Avertissement : shell.json absent, plugin non enregistré dans la barre."
fi

echo "==> 6. Configuration Hyprland (autostart & raccourcis)..."
AUTOSTART="$HOME/.config/hypr/autostart.lua"
BINDINGS="$HOME/.config/hypr/bindings.lua"

mkdir -p "$(dirname "$AUTOSTART")"
if [ ! -f "$AUTOSTART" ]; then
  echo "o.launch_on_start(\"$BIN_DIR/blood-whisper daemon\")" > "$AUTOSTART"
fi
if [ -f "$AUTOSTART" ] && ! grep -q "blood-whisper" "$AUTOSTART"; then
  echo "o.launch_on_start(\"$BIN_DIR/blood-whisper daemon\")" >> "$AUTOSTART"
fi

if [ ! -f "$BINDINGS" ]; then
  touch "$BINDINGS"
fi
if [ -f "$BINDINGS" ] && ! grep -q "blood-whisper" "$BINDINGS"; then
  cat << 'LUA' >> "$BINDINGS"

-- Blood Whisper Push-to-Talk (Alt Droite)
hl.bind("Alt_R", hl.dsp.exec_cmd("blood-whisper start"), { ignore_mods = true })
hl.bind("Alt_R", hl.dsp.exec_cmd("blood-whisper stop"), { release = true, ignore_mods = true })
hl.bind("Escape", hl.dsp.exec_cmd("blood-whisper cancel"))
hl.bind('ALT', 'space', 'exec', '$BIN_DIR/blood-whisper toggle')
LUA
fi

echo "==> 7. Démarrage du démon et rechargement d'Omarchy..."
hyprctl reload 2>/dev/null || true
hyprctl dispatch "hl.dsp.exec_cmd('$BIN_DIR/blood-whisper daemon')" >/dev/null 2>&1
sleep 1.2
omarchy-restart-shell 2>/dev/null || true

echo "Installation complète terminée !"
