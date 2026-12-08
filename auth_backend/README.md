# Project Oninoshima backend

This directory contains the JavaScript source for the embedded local backend.

## Rebuild the Windows executable

Do not use the old checked-in `gui/assets/backend/lawinserver.exe` as a release binary. Rebuild it from this source:

1. Install Node.js 18.x and the Visual Studio C++ build tools.
2. Run `build.bat) from this directory.
3. The generated executable is written to `gui/assets/backend/lawinserver.exe`.

The build uses the dependency versions recorded in `package-lock.json` and Nexe to build a Windows x64 executable using the Node.js 18.15.0 runtime. The GitHub Actions Windows workflow performs the same source build before scanning and packaging the launcher.

A successful build or antivirus scan does not, by itself, prove that the application is safe. Review source changes and the generated binary before distributing it.
