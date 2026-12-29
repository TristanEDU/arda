# Arda release notes

## 0.1.0-preview.1

Arda brings a wizard’s study overlooking Rivendell to Omarchy. It is built on Westlands. Walk from the entrance to the balcony, use the map to move real windows, or summon the Council from a keyboard. The doors run independently of the 3D engine during startup. The study can keep a suspended room briefly on AC power.

The package includes the complete room, the separate world mixer, four still destinations, the Omarchy palette, a Ghostty illustration, an optional framed menu, the compatible illustrated Files build and an optional bridge for locally reviewed Codex events.

The public installer is `./arda`. The theme is still listed as **Lord Of The Rings** in Omarchy. Westlands identifiers for preferences, hooks, session paths and the optional menu remain intact.

Original software is [MIT licensed](LICENSE). Original creative contributions are available for noncommercial sharing and adaptation with credit under [CC BY-NC 4.0](ASSETS.md), to the extent of the creators’ rights. [Third-party notices](NOTICE.md) and the rights of the setting’s owners apply separately.

### Before you install

- Target system is Omarchy 4.6 on x86-64 with Hyprland, Quickshell, Wayland and hardware Vulkan support. The reference setup uses a single 1080p panel. Multiple displays, hybrid GPU routing and other compositor versions are experimental.
- Use the complete Linux archive. The generic theme installer and GitHub’s source downloads cannot supply this runtime. Read [what changes](SECURITY.md) and [how to leave](docs/recovery.md) before entry.
- A cold launch can take tens of seconds. Use the Council while the world loads. Pausing the room or choosing a still background reduces the load.
- An existing personal installation with the same theme or hook name will be preserved. This release does not migrate a development install.
- A full Omarchy session supplies system settings, lock, sleep, idle and application launchers. App appearance depends on the application and user overrides. The historical screensaver, personal notification plugin and private agents configuration are separate.
- The four still destinations are 1920 × 1080 JPEG exports from original 1672 × 941 illustrations. The walkable study renders independently.
