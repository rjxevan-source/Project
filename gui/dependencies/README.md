# Dependencies

This folder contains native dependencies used by the launcher.
- `console.dll` - Unreal Engine console support
- `memory.dll` - memory-leak workaround for some Fortnite versions
- `sinum.dll` - authentication redirect
- `starfall.dll` - additional authentication redirect
- `VC_redist.x64.exe` - Microsoft Visual C++ Redistributable

`cobalt.dll` was removed from this fork after Microsoft Defender quarantined it as
`Trojan:Win32/Malgent!MTB`. Do not restore or redistribute that file.
