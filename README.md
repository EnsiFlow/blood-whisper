# Blood Whisper

**Blood Whisper** is an ultra-fast, 100% offline speech-to-text utility for Linux (**Hyprland** / **Omarchy**), inspired by Superwhisper.

Written in **Blood** and **C**, it embeds the **TinyASR** neural engine (adapted from Telegram Desktop's voice recognition engine) and integrates natively into the Omarchy top bar (**Quickshell**) with a built-in graphical manager for **38 official language packs**.

---

<p align="center">
  <img src="assets/header.png" alt="Blood Whisper Banner" width="100%" />
  <img src="assets/logo.png" alt="Blood Whisper Banner" width="100%" />
</p>

## Preview

### Native Omarchy Panel (Language Switcher & 38 Official Packs)
![Blood Whisper Omarchy Panel](assets/screenshot-1.png)

### Real-Time Streaming Preview & Final Paste

While you hold **Right Alt** and speak, the active window glows with a translucent red border and the floating Dynamic Island capsule at the bottom center expands to show live streaming transcription word by word. The moment you release **Right Alt**, the final punctuated text is pasted at the cursor.

| Active Dictation (`Right Alt` held) | After Release — Final Text Pasted |
| :---: | :---: |
| ![Capsule expanded with live transcription while dictating](assets/screenshot-2.png) | ![Final text pasted into the omp terminal after release](assets/screenshot-3.png) |

---

## Features

- **100% Local & Private Transcription:** Zero cloud requests during recognition. Only optional language pack downloads use the network (GitHub); audio capture, VAD, punctuation, and transcription run locally in RAM.
- **Native Omarchy Panel (Quickshell):**
  - **Auto-localized UI (50 languages):** Follows the Omarchy shell language live via `Commons.Translations` (`i18n/*.json`), falling back to the base language and then English.
  - **Smart Recommended Pack:** Detects your system `LANG` / `LC_ALL` to suggest and install the matching language pack in one click.
  - **Searchable 38-Pack Manager:** Filter packs by code (`fr`, `ja`) or localized name, then install, switch, or delete directly from the popup menu.
  - **One-Click Re-Copy:** Keeps your latest dictation in the popup panel so you can re-copy it safely via `wl-copy` if your clipboard changed.
- **Dynamic Island Floating Capsule:**
  - Never takes keyboard focus (`WlrKeyboardFocus.None`).
  - Smooth live audio waveform while speaking (0% CPU when idle).
  - Elapsed timer (`0:04`) and amber border warning at `1:45` (15 seconds before the 2-minute recording cap).
  - Real-time streaming preview from TinyASR (`tinyasr_session_*`), finalized with automatic punctuation (`tinypar.tpar`) on release.
- **Low-Overhead Audio Thread (`pulse.c`):**
  - Dedicated C thread (`libpulse-simple`) with a **300 ms `int16` circular pre-buffer** (9.6 KiB, fits in L1 cache) so the first syllable is never clipped.
  - Zero float conversion, zero RMS math, and zero condition-variable broadcasts while idle.
- **Layout-Safe Hyprland Push-to-Talk:**
  - Hold **Right Alt (`Alt_R`)**: highlights the active window with a translucent red border and glow without shifting window geometry.
  - Release **Right Alt (`Alt_R`)**: drains remaining audio, finishes transcription with punctuation, and pastes directly at the cursor.
  - **Alt+Space (`ALT + space`)**: hands-free toggle — press once to start, press again to stop, transcribe, and paste.
  - **Escape (`Esc`)**: cancels the ongoing recording.
- **Smart Wayland Paste:** Uses `wl-copy` + `wtype`, automatically selecting `Ctrl+Shift+V` in terminals (`foot`, `ghostty`, `kitty`, `alacritty`, `wezterm`) and `Ctrl+V` elsewhere. Passes `-m alt` so releasing **Right Alt** never leaks `Alt+Ctrl+V` to the active app.

---

## Prerequisites

- **OS:** Arch Linux / Omarchy (Wayland + Hyprland 0.55+ Lua)
- **Blood Compiler (`v0.0.26+`):** Only required to build from source. Without it, `install.sh` downloads the latest prebuilt release from GitHub.
  ```bash
  curl -fsSL https://blood-lang.org/install.sh | sh
  export PATH="$HOME/.blood/bin:$PATH"
  ```
- **Build & Runtime Dependencies:** `clang` (source builds only); `libpulse`, `wl-clipboard`, `wtype`, `curl`, `gzip`, `tar` (auto-installed by `./install.sh`).

---

## Quick Installation

### One-Line Install (Prebuilt Binary — No Blood Compiler Required, x86_64 & arm64)

```bash
curl -fsSL https://raw.githubusercontent.com/EnsiFlow/blood-whisper/main/install.sh | bash
```

### Build from Source

```bash
git clone https://github.com/EnsiFlow/blood-whisper.git
cd blood-whisper
chmod +x install.sh
./install.sh
```

*(Replace `EnsiFlow` with your GitHub username if you forked the repository.)*

`install.sh` automates the full setup:
1. Installs missing system packages (`libpulse`, `wl-clipboard`, `wtype`, `curl`, `gzip`, `tar`).
2. Builds the native binary from source if `blood` is available; otherwise downloads the latest prebuilt release.
3. Cleanly stops any running daemon, installs `~/.local/bin/blood-whisper`, and deploys the Quickshell plugin to `~/.config/omarchy/plugins/blood.whisper` (registered in `~/.config/omarchy/shell.json`).
4. Configures Hyprland autostart (`~/.config/hypr/autostart.lua`) and keybindings (`~/.config/hypr/bindings.lua`).
5. Starts the background daemon and restarts the Omarchy shell.

To remove Blood Whisper completely (binary, plugin, installed packs, cache, socket, and Hyprland entries), run `./uninstall.sh`.

*(On first launch, click the microphone icon in the top bar and select **Recommended** to download the pack matching your system locale.)*

---

## Project Architecture

```text
blood-whisper/
├── main.blood              # Unix socket daemon (0% idle poll, zero-alloc ticks), Hyprland IPC & pack manager
├── pulse.c                 # C audio thread (libpulse-simple, int16 300ms pre-buffer) & atomic file writer
├── models.c                # Embeds models/ via C23 #embed (Silero VAD + punctuation model)
├── sounds.c                # Embeds sounds/ via C23 #embed (start, stop, cancel, error WAVs)
├── tinyasr.h               # TinyASR C header bindings
├── libtinyasr.a            # Precompiled TinyASR static library
├── package.blood           # Blood package manifest, linker config & FFI symbol allowlist
├── install.sh              # Build/download, install, and Omarchy/Hyprland setup script
├── uninstall.sh            # Clean removal of binary, plugin, packs, cache, and config
├── .github/
│   └── workflows/release.yml  # Automated x86_64 & arm64 release builds on push to main
├── assets/                 # README screenshots
├── models/                 # Source VAD (silero_vad.onnx) & punctuation (tinypar.tpar) models
├── sounds/                 # Source WAV feedback audio files
└── omarchy-plugin/
    └── blood.whisper/      # Native Quickshell widget & popup panel for Omarchy
        ├── manifest.json
        ├── i18n/           # 50 localized UI files (Commons.Translations)
        └── BarWidget.qml   # Bar icon, searchable pack panel, re-copy card & Dynamic Island capsule
```

---

## CLI Reference

Every feature is available both from the Omarchy bar popup and from the CLI:

| Command | Description |
| :--- | :--- |
| `blood-whisper daemon` | Starts the background daemon. |
| `blood-whisper start` | Enables the red Hyprland border/glow and starts capturing audio. |
| `blood-whisper stop` | Stops audio immediately, drains remaining samples, finishes transcription, and pastes at cursor. |
| `blood-whisper cancel` | Cancels recording without transcribing. |
| `blood-whisper toggle` | Hands-free toggle: starts capturing, or stops, transcribes, and pastes. |
| `blood-whisper status` | Prints JSON state (`{"status":"recording","lang":"fr","level":0.64,"partial":"Hello"}`). |
| `blood-whisper reload` | Reloads the active pack and language without restarting the daemon. |
| `blood-whisper langs` | Lists available languages in the currently loaded pack. |
| `blood-whisper set-lang <code>` | Switches the active transcription language (`en`, `fr`, `de`, `es`, etc.). |
| `blood-whisper packs` | Lists locally installed packs and the active pack. |
| `blood-whisper install-auto` | Downloads and activates the official pack matching your system `LANG`. |
| `blood-whisper install-lang <pack>` | Downloads and activates an official pack from [dkaraush/tinyasr](https://github.com/dkaraush/tinyasr). |
| `blood-whisper remove-lang <pack>` | Deletes an installed pack and falls back to another installed pack if available. |
| `blood-whisper use-pack <pack>` | Activates an already installed pack (validates name and existence, resets saved language). |
| `blood-whisper quit` | Cleanly shuts down the daemon, closes sockets, and frees models & audio buffers. |

---

## Performance & Memory

- **Idle CPU:** ~0% (`Poll.wait` with no timeout; no float conversion, RMS, or condvar wakeups in `pulse.c` when not recording).
- **File Descriptors:** Fixed **10 FDs** — all Unix sockets are explicitly closed on both normal and error paths (zero leaks under continuous Quickshell polling).
- **RAM Footprint:** ~60 MB idle (active TinyASR model + single 7.7 MB C capture buffer + 9.6 KiB `int16` pre-buffer).
- **Streaming Allocations:** Reused 16 KiB `tick_buf` (zero per-tick allocations); fallback `d.pcm` buffer is allocated lazily only if a streaming session fails.
- **Asset Extraction:** Atomic C writer (`blood_whisper_write_file`: stack buffer, `fwrite` + `fflush` + `fclose` + `rename`).
- **Binary Size:** ~4.8 MB standalone native executable.

---

## Troubleshooting

- **Verify zero FD leaks:**
  ```bash
  ls /proc/$(pidof blood-whisper)/fd | wc -l
  sleep 10
  ls /proc/$(pidof blood-whisper)/fd | wc -l
  ```
  Both counts should remain identical (typically ~10).
- **Clang 23.1.5 compiler warning:** If the Blood compiler warns about a loop-vectorization miscompile on Clang 23.1.5, upgrade to Clang 23.1.8+ or set `BLOOD_CC` to another Clang 16+ binary.
