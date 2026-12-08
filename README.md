# Project Oninoshima

A Windows launcher rebrand based on the [Reboot Launcher](https://github.com/Auties00/Reboot-Launcher).

This repository is a personal fork and customization. The original upstream authors
and project retain their own names and work; this fork is not an official upstream release.

## Components

- `gui/`: Windows graphical launcher (Flutter)
- `common/`: shared Dart logic
- `cli/`: command-line project
- `auth_backend/` and `server_browser_backend/`: backend components

## Security review

See [SECURITY.md](SECURITY.md) for the current dependency hash inventory, external sandbox context, and the checks still required before distribution.

## Security status

The installer and credential-persistence behavior have been hardened in the
`project-oninoshima` branch. The installer no longer edits Microsoft Defender
exclusions, creates an automatic startup entry, requests elevation by default,
changes the OpenSSL user environment variable, or grants broad write permissions.
Game and hosting password fields no longer persist their values; legacy plaintext
entries are cleared when the app starts.

**Important:** this does not establish that every program bundled in or downloaded
by the project is safe. The source includes native EXE/DLL files and download paths
for DLLs used by its game-server / game-process integration. These binaries still
require independent provenance, hash verification, and malware scanning. Never
turn off antivirus or add exclusions to make a blocked binary run.

## Build

See [gui/README.md](gui/README.md) for Windows build instructions.

## Upstream attribution

Original project: [Auties00/Reboot-Launcher](https://github.com/Auties00/Reboot-Launcher).
