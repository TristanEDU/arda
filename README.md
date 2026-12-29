# Arda

**An immersive Middle-earth desktop environment for Omarchy.** Built on Westlands by [TristanEDU](https://github.com/TristanEDU). An unofficial fan project inspired by J.R.R. Tolkien.

[Get the Linux preview](https://github.com/TristanEDU/arda/releases/tag/v0.1.0-preview.1) · [Field guide](docs/guide.md) · [What changes](SECURITY.md) · [Recovery](docs/recovery.md) · [Help build Arda](CONTRIBUTING.md)

![Morning light falls across a writing desk, hearth and open arches above Rivendell](docs/images/study.jpg)

The fire opens a terminal. The book on the writing desk opens your files. From the balcony, a light in a distant tower tells you where you left an open window. Look through the telescope and follow it back to work.

The study lives beneath your ordinary Hyprland windows. Press **Super + R** over an editor and the Council folds in beside it. Unroll the map, send the editor to Rivendell and return to the same unsaved line. You can do all of this from the keyboard.

| Through the Gates of Arda | Out on the balcony |
| --- | --- |
| ![Twin silver trees and a celestial dial on the entrance doors](docs/images/gates.jpg) | ![A stone bridge between the waterfalls, seen from the balcony](docs/images/balcony.jpg) |

## Try the preview

**v0.1.0-preview.1** targets **Omarchy 4.6 on x86-64 Linux** with Hyprland’s Lua configuration, Quickshell and hardware Vulkan support. Start with a single display, standard home directories and about **4 GiB free**. Keep a familiar theme available. A cold launch can take tens of seconds.

1. Download [the Linux archive](https://github.com/TristanEDU/arda/releases/download/v0.1.0-preview.1/arda-0.1.0-preview.1-linux-x86_64.tar.zst) and [SHA256SUMS](https://github.com/TristanEDU/arda/releases/download/v0.1.0-preview.1/SHA256SUMS) into the same empty folder. GitHub’s automatic source downloads omit the engines and world media.
2. Review [what runs and what changes](SECURITY.md) and [how to recover](docs/recovery.md). This preview includes native executables and its own offline installer. The generic Omarchy theme installer cannot set it up.
3. In that folder, run the checks as your regular desktop user.

```sh
sha256sum -c SHA256SUMS &&
tar --zstd -xf arda-0.1.0-preview.1-linux-x86_64.tar.zst &&
cd arda-0.1.0-preview.1-linux-x86_64 &&
./arda verify &&
./arda doctor
```

If the checks pass, install for your account. Your current theme stays selected.

```sh
./arda install
```

Save your work. When you’re ready, enter from the same directory.

```sh
./arda enter
```

Omarchy selects **Lord Of The Rings** and runs your usual theme hooks and application retints. Arda keeps this theme identifier and the `westlands` paths for compatibility. The installer refuses to take over an existing development setup. Keep the extracted folder for recovery.

## Your first trip

| Super + R opens the Council | R unfurls the Roads |
| --- | --- |
| ![The Council with the valley at its center and open work on the right](docs/images/council.jpg) | ![A survey document sent to Rivendell from Bag End on the workspace map](docs/images/map.jpg) |

- **Visit the study.** Press **Super + R**, then **S**. Walk with **W A S D** and look with the mouse. Hold **Alt** to see what you can use. Aim and press **E**. Try **1** for the desk, **4** for the balcony or **Home** for the entrance. **Backspace** returns to your last window.
- **Move a window.** With the Council open, press **R**. Select a window with **Tab**. Send it to Rivendell with **Shift + 3**, then press **3** to follow. **Esc** backs out.
- **Work quietly.** **M** in the study or Council mutes the world. **V** in the Council opens its separate mixer. **L** lets you pause the room or choose a still landscape.
- **Find familiar tools.** **Super + K** searches shortcuts. **Super + Ctrl + X** opens Agents. **Super + Shift + Space** toggles the bar.

![A document open in Neovim, with the Council folded against its right edge](docs/images/survey.jpg)

The [field guide](docs/guide.md) covers the telescope, Archives, Files, Ghostty, weather, optional menu and reviewed Codex events. These images show the running desktop in a test account with sample files. The wide study and balcony views use clear morning light, full render scale and hidden hints.

## Leave or remove

Run `./arda leave` to return to the theme saved at entry, or select another theme in Omarchy. To remove Arda, disable any optional integrations, switch away, close the illustrated Files client and run `./arda uninstall`. Your settings remain. Changed files stop removal.

[Recovery](docs/recovery.md) covers updates, `./arda rollback`, interrupted installation, a failed launch and recovery from a text console.

## Inside the preview

The wizard’s study is the first walkable place. Rivendell, the Shire, Gondor and Mordor are also available as still landscapes. Godot renders the room. Quickshell connects it to your files, applications and workspaces. The Gates run on a separate Wayland surface while the study loads.

Testing so far covers one AMD machine in an isolated session. Other GPUs, multiple displays, custom Omarchy configurations and physical session changes need more testing. Illustrated Files requires matching Folio and Qt builds. Your system continues to handle login, locking, idle, sleep and screensavers. The separate historical screensaver is outside this release.

[Release notes](CHANGELOG.md) · [Test results](docs/verification.md) · [Build from source](docs/build.md) · [Report a problem](CONTRIBUTING.md) · [Security](SECURITY.md)

## Grow the world

More of Middle-earth starts with small journeys. A new room could open a project, a different instrument could switch workspaces, or an illustrated surface could make a familiar task easier. See [how Westlands connects the world to Omarchy](docs/worlds.md) and [how to contribute](CONTRIBUTING.md).

## Rights

Original software and documentation are [MIT licensed](LICENSE). Original creative work is available under [CC BY-NC 4.0](ASSETS.md) to the extent the creators hold those rights. You can share and adapt that work noncommercially with credit. Commercial use of that material requires separate permission. [Third-party notices](NOTICE.md) apply independently.

Arda is an unofficial fan project. Tolkien’s works, the setting, names and marks remain with their respective rights holders. No franchise rights are granted. There is no affiliation with or endorsement by the Tolkien Estate, Middle-earth Enterprises, the film studios or Omarchy.
