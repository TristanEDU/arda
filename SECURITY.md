# Arda on your computer

Arda is executable software for a trusted local Omarchy account. A theme selected through the generic Git theme installer has different permissions and cannot provide the complete desktop. Read the [entry script](arda), [manager](preview/install.py), [theme hook](theme/75-westlands), [shell profile](desktop/profile.py), [launcher](desktop/westlands), [Hyprland rules](theme/hyprland.lua) and [Council](Council.qml) before enabling it.

## Installation and trust

- Download the Linux preview and checksum from the release owner. Check the archive before extraction, then run `./arda verify` to check extracted files. A checksum detects corruption. Someone able to replace both the archive and checksum could replace the software too. This preview has no independent signing key.
- The installer runs without root and has no download step. The graphics check in `doctor` loads your system Vulkan driver in a short-lived process. The installer copies a verified release into your home directory, registers one theme and one theme-change hook, and leaves your current selection in place.
- Entering uses the normal Omarchy theme switch. That can retint other applications, call your existing hooks, run configured theme sync or present Omarchy’s own permission prompts. Preserve your work and read any prompts. A copy of a theme can execute Lua, QML, shell and Python code in your session.
- The running desktop uses a bundled Godot renderer, a local Wayland adapter and a native door animation helper. The adapter gives **its own** Godot surface a desktop role and forwards input. It never replaces the compositor. A recently vacated room may stay unmapped and silent for up to 75 seconds on AC power, subject to memory pressure, lock state and release changes.
- The illustrated file manager is selected automatically through the normal Files actions on a matching system. It never installs a package or changes a desktop entry. The optional menu and Codex integrations each have a separate command. The installer leaves other plugins, accounts and hook lists alone.

## Local data

Arda uses desktop information to show your work. Treat screenshots of the Council, map, notifications, files, clipboard and agent pages as private.

| Function | Local data |
| --- | --- |
| Switcher, map and desk | Hyprland window metadata, workspace layout, application identities and titles. Explicit moves and window actions use compositor IPC. |
| Archives and satchel | Directory entries, filenames, thumbnails and the paths you choose to keep. Opening or editing a real file goes through native applications. |
| Letters, Clippings and calendar | Omarchy history and supported notification plugin output, clipboard content and images, timers and reminder text. An unavailable provider may leave a page empty. |
| Devices and sound | Local network, Bluetooth, power, audio and playback state. Explicit system controls can affect real devices. The separate world mixer affects only Arda. |
| Agents | Window and process identity, local Omarchy usage records and optional passive events. The optional Codex hook discards stdin and passes a state and local process identifier to the Council. It cannot approve requests. |
| Preferences | The last view, book markers, weather, sound, graphics choices and saved file shortcuts. These survive removal. |

The preview includes no analytics server or background updater. Some actions open programs or invoke services that may access the network under your own settings. Developer builds can fetch dependencies explicitly. Use a separate account when testing with sensitive data.

## Reporting

Use [GitHub private vulnerability reporting](https://github.com/TristanEDU/arda/security/advisories/new) under **Security → Report a vulnerability**. If that option is unavailable, request a private channel from the maintainer without sharing details publicly. Keep exploit details, tokens, personal documents and unsanitized logs out of public issues. For an ordinary visual or usability bug, see the [reporting guide](CONTRIBUTING.md).
