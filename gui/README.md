# Project Oninoshima

Project Oninoshima is a community-maintained rebrand of the Reboot Launcher GUI.
The source was forked from [Auties00/Reboot-Launcher](https://github.com/Auties00/Reboot-Launcher).
The original internal Dart package name is retained so existing package imports continue to work.

## Build

Requirements:
- Flutter SDK compatible with the SDK constraint in `pubspec.yaml`
- Visual Studio with the Desktop development with C++ workload
- Inno Setup / flutter_distributor for installer packaging
- Microsoft Visual C++ Redistributable may be required at runtime; install it from Microsoft's official site if Windows reports it is missing

From this directory:

```powershell
flutter pub get
flutter run -d windows
flutter build windows --release
```

To package a Windows installer after configuring flutter_distributor:

```powershell
package.bat
```

## Security notes

The installer no longer adds Microsoft Defender exclusions, creates a startup
entry, requests administrator privileges by default, modifies the OpenSSL
environment variable, or grants everyone full control of the install folder.

Passwords previously saved in plaintext by older builds are cleared at startup;
game and hosting passwords are now kept only for the current session.

This is not a malware-free certification. The upstream project contains and
downloads native EXE/DLL components, including components used for game-process
DLL injection. Those binary payloads have not yet been independently verified
or hash-pinned in this fork. Do not disable antivirus protection or allow files
that Microsoft Defender blocks. Review every binary dependency before public release.

## Upstream attribution

Original project: [Auties00/Reboot-Launcher](https://github.com/Auties00/Reboot-Launcher).
