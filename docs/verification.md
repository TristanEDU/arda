# Testing the Arda preview

The preview ran on one machine in a disposable home with its own Wayland display, session bus and Omarchy shell. Hyprland was nested, with a limited set of stock bindings and animations. The host desktop stayed available.

## Reference setup

| Component | Version or configuration |
| --- | --- |
| Display | Single 1920 × 1080 output at 100% and 125% scale |
| Graphics | AMD Lucienne integrated graphics, Mesa and Vulkan Radeon 26.3.1-3 |
| Omarchy | 4.6.1-1 |
| Hyprland | 0.57.2-12.1 |
| Quickshell | 0.3.2.r7.g2b4501a-15 |
| Ghostty and Neovim | 1.4.0-2 and 0.12.6-1 |
| Folio and Qt | 0.8.7-1 and 6.12.1-1 |
| Godot | 4.4.1 with the included Linux renderer changes |

## What ran

- A clean source checkout ran `tests/check` without a display or media. It covers payload verification, recovery after failed writes, configuration conflicts, preferences, optional hooks, the desk, renderer and application routing.
- Installation left Everforest selected until entry. The test installed two different local builds, rolled backward and forward, and checked the active revisions.
- The real theme selector, theme hook and compositor loaded the Gates and study. **Super + R** opened the Council. **Super + K** found one Council shortcut in each of the stock and optional menus. **Super + Ctrl + X** opened Agents with the bar hidden. **Super + Shift + Space** restored and hid the bar.
- The illustrated file manager opened a sample folder. Ghostty rendered the valley background and hosted a Neovim session. The test left one line unsaved, moved the editor to Rivendell and back with the map, visited the balcony, muted the world, switched away and returned to the same renderer, camera position and mute state. The editor then saved the original unsaved line and accepted more text after uninstall.
- With an illustrated Files window open, removal stopped. The same window continued to browse folders. Closing Files allowed removal. The parked renderer exited cleanly. The old theme, bar and dock returned.
- All four still landscapes were selected using the Council. Returning to the study restored a live room. A headless theme change followed by `./arda repair` restored the original shell settings. Installation and removal succeeded again.
- With no usable Vulkan driver in the test session, `doctor` identified the missing extensions. Direct selection produced a usable still desktop with the Council and map in about 3.5 seconds. No engine dialog opened. The study launched after restoring normal driver selection.
- The optional menu was enabled, checked and restored. The Codex event entries were staged, checked and removed only in the disposable account. Personal review of these events is always separate.
- Two [builds](build.md) from the same commit and locked inputs produced the same archive. The patched renderer and Files client were also rebuilt separately and matched the pinned binaries. The offscreen Files tests and the renderer’s shutdown tests passed.

## Interpreting timings

On this system the Council was available within about three seconds of invoking `./arda enter`. A first visit in a fresh test profile took roughly 20–26 seconds to reveal the room. A quick return with the renderer still parked took roughly 7–9 seconds to confirm the balcony and mute state. These wall times include installer checks and theme selection. The return measurement includes a short pause to capture a screenshot. Other hardware and application hooks can change these times considerably.

The quick switch can retain a renderer for up to 75 seconds while memory and power conditions allow. See [the field guide](guide.md) to opt out and [recovery](recovery.md) to return to the original desktop.

## What still needs real-world testing

The test replaced the lock-state query with locked, unlocked and unavailable responses. A locked or missing service prevented entry. It used a dummy audio output and isolated application launchers. System retints, external services and hardware commands were limited.

The run did not authenticate a user, suspend a physical machine, exercise the installed screensaver or use a real Codex account. Full login persistence, real idle activation, wake, notification letters and popup placement still need live testing. Headphone balance and simultaneous music playback still need listening tests. Check those in a separate account with saved work. Please [report](../CONTRIBUTING.md) results with other monitors, drivers, scaling and custom configurations.
