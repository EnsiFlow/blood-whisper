# Blood Whisper

**Blood Whisper** is an ultra-fast, 100% offline speech-to-text utility for Linux (**Hyprland** / **Omarchy**), inspired by Superwhisper.

Written in **Blood** and **C**, it embeds the **TinyASR** neural engine (Telegram Desktop's voice recognition engine) and integrates natively into the Omarchy top bar (**Quickshell**) with a built-in graphical manager for **38 official language packs**.

---

## Preview

### Native Omarchy Panel (Language Switcher & 38 Official Packs)
![Blood Whisper Omarchy Panel](assets/screenshot-1.png)

### Real-Time Streaming Preview & Final Paste

While you hold **Right Alt** and speak, the active window glows with a translucent red border and the floating capsule at the bottom center expands to show the live transcription as it is recognized word by word. The moment you release **Right Alt**, the final punctuated text is pasted at the cursor — as visible in the terminal on the right.

| Active Dictation (`Right Alt` held) | After Release — Final Text Pasted |
| :---: | :---: |
| ![Capsule expanded with live transcription while dictating](assets/screenshot-2.png) | ![Final text pasted into the omp terminal after release](assets/screenshot-3.png) |
---

## Features

- **100% Local Transcription:** Zero cloud requests during recognition. Only optional language pack installation uses the network (GitHub); audio capture and transcription run locally in RAM with near-zero latency.
- **Native Omarchy Panel (Quickshell):**
  - **Auto-localized UI (50 languages):** Follows the Omarchy shell language live via `Commons.Translations` (`i18n/*.json`, one per Omarchy locale), with per-key fallback to the base language, then English.
  - **Smart Recommended Pack:** Detects your system `LANG` / `LC_ALL` to suggest and install the matching language pack in one click.
  - **Full 38-Pack Manager:** Download, switch, or delete any official Telegram / TinyASR language pack directly from the popup menu (with localized tooltips on hover).
- **Real-Time Streaming Preview:** A TinyASR live session (`tinyasr_session_*`) transcribes incoming audio incrementally while you speak, and the floating capsule expands to display the last recognized words in real time. On release, the session is finalized with automatic punctuation (`tinypar.tpar`) and the final text is pasted at the cursor.
- **Zero-Latency RAM Audio Capture (`PulseAudio` / `PipeWire`):** Dedicated C thread (`pulse.c`) with a **300 ms circular pre-buffer** in RAM so the first syllable is never clipped.
- **Layout-Safe Hyprland Push-to-Talk:**
  - Hold **Right Alt (`Alt_R`)**: highlights the active window with a translucent red border and targeted shadow glow without shifting window geometry.
  - Release **Right Alt (`Alt_R`)**: transcribes with automatic punctuation (`tinypar.tpar`) and pastes directly at the cursor.
  - **Alt+Space (`ALT + space`)**: hands-free toggle — press once to start dictation, press again to stop, transcribe and paste.
  - **Escape (`Esc`)**: cancels the ongoing recording.
- **Smart Wayland Paste:** Uses `wl-copy` + `wtype`, automatically switching to `Ctrl+Shift+V` in terminals (`foot`, `ghostty`, `kitty`, `alacritty`, `wezterm`) and `Ctrl+V` in browsers and editors. The `wtype` command keeps `-m alt` held while pressing Ctrl/Ctrl+Shift+V: because Push-to-Talk is Right Alt, this prevents Wayland from receiving `Alt+Ctrl+V` / `Alt+Ctrl+Shift+V` when the key is released.

---

## Prerequisites

- **OS:** Arch Linux / Omarchy (Wayland + Hyprland 0.55+ Lua)
- **Blood Compiler (`v0.0.26+`):** Only needed to build the native binary from source. Without it, `install.sh` downloads the latest prebuilt release instead. Install Blood first:
  ```bash
  curl -fsSL https://blood-lang.org/install.sh | sh
  export PATH="$HOME/.blood/bin:$PATH"
  ```
- **Build & Runtime Dependencies:** `clang` (required only for the Blood build); `libpulse`, `wl-clipboard`, `wtype`, `curl`, `gzip`, `tar` (automatically checked and installed by `./install.sh`).

---

## Quick Installation

```bash
git lfs install
git clone https://github.com/EnsiFlow/blood-whisper.git
cd blood-whisper
chmod +x install.sh
./install.sh
```

*(Replace `EnsiFlow` with your GitHub username if you forked the repository.)*

The `install.sh` script automates the entire setup:
1. Installs missing system packages (`libpulse`, `wl-clipboard`, `wtype`, `curl`, `gzip`, `tar`).
2. If run from a source checkout with the `blood` compiler available, builds the standalone binary locally; otherwise downloads the latest prebuilt release from GitHub.
3. Installs `~/.local/bin/blood-whisper` and deploys the Quickshell plugin to `~/.config/omarchy/plugins/blood.whisper` (and registers it in `~/.config/omarchy/shell.json`).
4. Configures autostart (`~/.config/hypr/autostart.lua`) and keybindings (`~/.config/hypr/bindings.lua`): Push-to-Talk on **Right Alt**, cancel on **Escape**, and hands-free toggle on **Alt+Space**.
5. Starts the background daemon and restarts the Omarchy shell.

To remove Blood Whisper entirely (binary, plugin, installed packs, cache and shell registration), run `./uninstall.sh`.

*(On first launch, click the microphone icon in the top bar and select **Recommended** to download the speech pack matching your system locale).*

`models.c` and `sounds.c` use Git LFS: install `git-lfs` and run `git lfs install` before cloning so the checkout contains the embedded assets. Only optional language pack installation downloads files over the network; transcription itself never contacts the cloud.

---

## Project Architecture

```text
blood-whisper/
├── main.blood              # Unix socket daemon, Hyprland IPC, pack manager & transcription
├── pulse.c                 # Real-time C audio capture thread (libpulse-simple + 300ms pre-buffer)
├── models.c                # Embedded binary assets (Silero VAD + punctuation model)
├── sounds.c                # Embedded WAV feedback sounds (start, stop, cancel, error)
├── tinyasr.h               # TinyASR C header bindings
├── libtinyasr.a            # Precompiled TinyASR static library
├── package.blood           # Blood package & linker configuration
├── install.sh              # End-to-end build/download, install, and Omarchy setup script
├── uninstall.sh            # Removes the binary, plugin, packs, cache and registration
├── .github/
│   └── workflows/release.yml  # Builds and publishes the prebuilt release on push to main
├── AGENTS.md               # AI coding assistant instructions for the repository
├── .agents/
│   └── skills/blood/       # Blood language reference, examples & compiler guide
├── assets/                 # README preview screenshots
├── models/                 # Source VAD (silero_vad.onnx) & punctuation (tinypar.tpar) models
├── sounds/                 # Source WAV feedback audio files (start, stop, cancel, error)
└── omarchy-plugin/
    └── blood.whisper/      # Native Quickshell widget & popup panel for Omarchy
        ├── manifest.json
        ├── i18n/               # Interface translations (50 locales, Commons.Translations)
        └── BarWidget.qml
```

---

## CLI Reference

Every feature is accessible from the Omarchy bar popup, or via CLI commands:

| Command | Description |
| :--- | :--- |
| `blood-whisper daemon` | Starts the background daemon. |
| `blood-whisper start` | Enables the red Hyprland border/glow and starts capturing audio. |
| `blood-whisper stop` | Restores window styling, drains audio buffer, transcribes, and pastes at cursor. |
| `blood-whisper cancel` | Cancels recording without transcribing. |
| `blood-whisper toggle` | Toggles dictation hands-free: starts capturing, or stops, transcribes and pastes. |
| `blood-whisper status` | Prints current daemon state as JSON (`{"status":"recording","lang":"fr","level":0.64,"partial":"Hello"}`), including the live microphone level and the streaming transcription preview. |
| `blood-whisper reload` | Reloads the active pack and language without restarting the daemon. |
| `blood-whisper langs` | Lists available languages in the currently loaded pack. |
| `blood-whisper set-lang <code>` | Switches the active transcription language (`en`, `fr`, `de`, `es`, etc.). |
| `blood-whisper packs` | Lists locally installed packs and the active pack. |
| `blood-whisper install-auto` | Downloads and activates the official pack matching your system `LANG`. |
| `blood-whisper install-lang <pack>` | Downloads and activates an official pack from [dkaraush/tinyasr](https://github.com/dkaraush/tinyasr). |
| `blood-whisper remove-lang <pack>` | Deletes an installed pack and falls back to another installed pack if available. |
| `blood-whisper use-pack <pack>` | Activates an already installed pack (validates its name and existence, then resets the language). |
| `blood-whisper quit` | Cleanly shuts down the daemon and frees memory. |

---

## Performance & Memory

- **RAM Footprint:** ~60 MB idle (active TinyASR model + fixed 7.7 MB static audio ring/capture buffer, zero memory leaks).
- **Circular Pre-Buffer:** 300 ms (`4800` samples at 16 kHz) kept continuously in RAM for instant capture on key press.
- **Binary Size:** ~5.8 MB standalone native executable.
