# Changelog

All notable changes to Blood Whisper are documented in this file. The format
is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the
version below matches the `version` field in `omarchy-plugin/blood.whisper/manifest.json`.

## [Unreleased]

- Add MIT `LICENSE`, `THIRD-PARTY-NOTICES.md` (TinyASR/Apache-2.0, Silero VAD/MIT)
  and the `license` field in the plugin manifest.
- Embed `models/` and `sounds/` assets via C23 `#embed` instead of
  base64-generated `models.c` / `sounds.c`; remove Git LFS from the repository.
- Add unit tests for `json_string`, `words_text`, `valid_pack_name`,
  `format_level` and `sockaddr_un` boundary cases.
- Add `SECURITY.md` and this changelog.
- Run `qmllint` on the plugin QML in CI.

## [1.1.0]

Current release. Real-time streaming transcription with a floating
"Dynamic Island" capsule in the Omarchy top bar.

### Features

- Real-time streaming preview: a TinyASR live session (`tinyasr_session_*`)
  transcribes incoming audio while you speak; the floating capsule expands to
  show the last recognized words, then the final punctuated text
  (`tinypar.tpar`) is pasted at the cursor on release.
- Floating audio capsule: live waveform driven by microphone RMS, cancel
  (✕) and stop (✓) buttons, elapsed timer and amber warning at 1:45.
- Push-to-talk on Right Alt and hands-free toggle on Alt+Space; Escape cancels.
- Omarchy panel (`PopupCard`): active language switcher, installed packs,
  one-click Recommended pack, searchable list of 38 official packs, and a
  one-click re-copy card for the last transcription.
- Fully localized UI: 50 languages via `Commons.Translations` (`i18n/*.json`),
  following the Omarchy shell language live, with base-language then English
  fallback. All text rendered with `Text.PlainText`.
- Daemon `reload` command: reload the active pack and language without
  restarting the daemon; `status` JSON includes the live microphone level
  and the streaming transcription preview.

### Installation

- `install.sh` builds from source when the Blood compiler is available and
  otherwise downloads the latest prebuilt release; `uninstall.sh` removes the
  binary, plugin, packs, cache and shell registration.

### Performance and reliability

- 0% idle CPU: blocking `Poll.wait`, zero idle polling (state pushed to
  Quickshell via `IpcHandler`), and an int16 pre-buffer in `pulse.c`
  (no float conversion, RMS or broadcasts when not recording).
- Zero per-tick allocations through a reused `tick_buf`; the full-recording
  buffer is only allocated as a fallback if a streaming session fails.
- Fixed a Unix socket file-descriptor leak that previously grew unbounded
  until `EMFILE`; atomic C asset extraction (`fwrite` + `rename`).
- Daemon socket paths are bounded to the 108-byte `sockaddr_un` limit, and
  pack names are validated before use.
