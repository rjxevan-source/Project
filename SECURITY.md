# Security review notes — Project Oninoshima

## Current status

**Not security-certified and not approved for public distribution.** The first source-hardening pass removes the installer behaviors that should not be present (Defender exclusions, auto-start registration, machine-wide environment/registry changes, broad install-folder write permissions, and default elevation) and stops persisting game/hosting password text. It removes the legacy `cobalt.dll` flagged by Microsoft Defender, but does not verify all remaining native payloads.

Do not disable Microsoft Defender, create exclusions, or allow a file merely to make this launcher work.

## SHA-256 inventory

These SHA-256 values were calculated from the binary bytes in this branch using the GitHub file API. They identify the files inspected; they do not by themselves prove the files are safe.

| File | SHA-256 |
|---|---|
| Removed `gui/dependencies/dlls/cobalt.dll` | `004e13e13d13f9b34936031e9b6cb082664580ec5a6b1f8aca0ea41c43daa6aa` (removed after Defender quarantine)
| `gui/dependencies/dlls/console.dll` | `a4873bd206a1bbf05eea868d28f4850942fed8eb55a465ecc05604c5bc9c43c7` |
| `gui/dependencies/dlls/memory.dll` | `09678b68e73eeb4463e3b442e0982eba7ff08b07df0614b12a02ed4c9f17fb7a` |
| `gui/dependencies/dlls/sinum.dll` | `fb69e9ee715f5cbbdadd0e8e3cb07ee37b9dc1ac41f8ea04ebee66e4f7026f72` |
| `gui/dependencies/dlls/starfall.dll` | `ab75738870a20df8e85ad63358aa1fd3acad04e5abafe046fef58e3b9bfe461d` |

## External sandbox context

- [Triage: Reboot Launcher sample (submitted 2026-08-19)](https://tria.ge/260819-22a5faysey/behavioral1) records registry creation for the `Reboot` URL protocol, process enumeration, and `SetWindowsHookEx` behavior. The URL-protocol writes match the feature in this source; process hooks and game-process integration still deserve review. Its Windows 11 task listed 14 signatures for `lawinserver.exe` and tagged that task with adware, persistence, ransomware, and spyware categories; the corresponding Windows 10 task listed zero signatures. This is a sandbox finding, not a definitive malware verdict.
- [Triage: cobalt.dll](https://tria.ge/240617-r95nxavbna/static1) matches the removed `cobalt.dll` SHA-256 above and reports a 3/10 score with an unsigned-PE signature. A separate [later behavioral report for the upstream cobalt.dll download URL](https://tria.ge/251206-kps12swkbw) scored 10/10 and recorded a Google phishing-page detection and an MZ/PE download. The later report does not publish a hash in its summary, so it should not be assumed to be the same binary. Microsoft Defender also quarantined the copy in this fork as `Trojan:Win32/Malgent!MTB` (reported by the user). The DLL has therefore been removed from this fork and must not be restored.
- A separate [Triage result for `titanium.rar`](https://tria.ge/261206-py547as19p) lists `memory.dll` and `starfall.dll` with SHA-256 values matching the files above inside a sample whose overall score is 8/10. That archive-level verdict must not be treated as a verdict on each nested DLL, but the exact hash reuse is a reason to withhold approval pending deeper analysis.

## Backend source review (partial)

The checked-in JavaScript backend source was reviewed in `auth_backend/index.js`, `auth_backend/structure/user.js`, `auth_backend/structure/main.js`, `auth_backend/structure/cloudstorage.js`, `auth_backend/structure/mcp.js`, `auth_backend/structure/xmpp.js`, and supporting modules.

- This is a local Fortnite service emulator, not an official Epic authentication service. Its OAuth-like routes return hard-coded placeholder tokens and synthetic account information. Never enter a real Epic Games password into a third-party/private-server launcher or backend.
- The backend writes local profile and ClientSettings data. This appears consistent with its emulator purpose, but it is still code that handles game state and should be treated as untrusted until tested.
- The HTTP service and XMPP/matchmaker WebSocket service previously listened on the machine's default network interfaces. They have now been changed to bind to `127.0.0.1` only, limiting those services to the same PC. This should be tested with the actual launcher/game flow before release.
- No clear shell-command execution was found in the specific backend files reviewed. This is not a complete audit of every backend module or bundled native executable.

## Automated validation added

A GitHub Actions workflow now runs on pushes to `project-oninoshima` and pull requests targeting `master` or `project-oninoshima`. On a Windows runner it updates Microsoft Defender signatures, scans the checked-in repository, records SHA-256 hashes for EXE/DLL files, then runs Flutter dependency resolution, analysis, tests, and a Windows release build. The workflow has been added but has not yet produced a successful run. A clean CI run is useful evidence, not a guarantee that every binary is safe or that a locally downloaded installer is safe.

## Remaining work before a release

1. Verify provenance and signatures for every bundled EXE/DLL, especially `gui/assets/backend/lawinserver.exe`, `gui/assets/build/*`, and `gui/dependencies/redist/VC_redist.x64.exe`.
2. Finish reviewing all backend modules and compare the compiled `gui/assets/backend/lawinserver.exe` against a reproducible build; the EXE's SHA-256 has not been established in this review.
3. Replace automatic DLL downloads with HTTPS plus pinned, independently verified SHA-256 values before enabling them in a public build.
4. Run an up-to-date Microsoft Defender scan and a second independent scanner against the final build artifacts.
5. Review the Windows CI result and fix any Defender, analyzer, test, or build failures. Obtain a second independent malware scan and review the generated binary hash manifest.

Until those checks pass, keep the pull request in draft and do not distribute the installer.