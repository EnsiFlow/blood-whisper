# Security Policy

## Supported Versions

| Version | Supported |
| ------- | --------- |
| 1.1.x  | Yes       |

## Reporting a Vulnerability

Please report security vulnerabilities privately — do not open a public
GitHub issue for them.

- **Email:** ensy@ensy-ax15 (maintainer)
- **GitHub:** Use the [Security Advisories](https://github.com/EnsiFlow/blood-whisper/security/advisories/new)
  form on this repository.

Please include:

- A description of the vulnerability and its potential impact.
- Steps to reproduce, or a proof of concept.
- Affected version (manifest version, e.g. `1.1.0`) and commit SHA, if known.
- Any suggested fix, if you have one.

You will receive an acknowledgement as soon as possible. The maintainer aims
to respond within 7 days and to publish a fix or a workaround as quickly as
reasonably possible.

## Scope and Notes

Blood Whisper is a local-only tool:

- Audio capture and transcription run entirely on-device. No audio or text is
  sent to any server during recognition.
- The only network access is the optional download of language packs from
  GitHub (`dkaraush/tinyasr`) and, during installation only, the download of
  the latest prebuilt release from this repository's GitHub Releases.
- The daemon listens on a Unix socket in `$XDG_RUNTIME_DIR` (per-user, not
  world-accessible) and binds no TCP ports.
- The Quickshell plugin runs inside Omarchy's long-lived, unsandboxed shell.
  It executes the daemon binary through argv-based `Process` invocations
  (no shell interpolation) and renders all text with `Text.PlainText`.

The project is provided "AS IS" under the terms of its `LICENSE`. This
policy is a good-faith effort to handle reports responsibly; it is not a
guarantee of a fix for every reported issue.
