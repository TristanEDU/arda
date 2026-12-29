# Contributing to Arda

You can help by trying the preview, reporting a moment where the world interrupts your work, fixing a bug or building a new corner of Middle-earth.

## Report a problem

First save your work and check the [recovery guide](docs/recovery.md). For an ordinary bug, [open an issue](https://github.com/TristanEDU/arda/issues/new/choose) with the release version, Omarchy version, GPU family, display count and scale, which step failed and whether you could return to your previous theme. Describe what you expected and what you saw.

A cropped image of an empty test workspace is often enough. Redact paths, notification content, clipboard text, window titles, hostnames, account details and tokens. Never attach an entire config directory or shell log. For security concerns, use [private reporting](SECURITY.md#reporting).

## Propose an expansion

Read [how the world fits together](docs/worlds.md). Describe a journey someone could take from a real application into the world and back. Which task gets easier? What does the same action look like on the keyboard? A sketch or a short written idea is enough to start.

For artwork, sound or a new setting, identify the creator, how the work was made, any source material, and the license you can offer. Flag uncertainty early. Avoid copying book pages, published maps, film imagery, soundtracks, logos or other material you do not have permission to distribute. A fan credit cannot grant those rights.

## Submit a change

1. Read the [build guide](docs/build.md). A source checkout is enough for `tests/check`. Use a separate local copy of the matching release for work that needs the world media.
2. Keep the patch focused. Preserve native input, windows, familiar shortcuts, locking, idle behavior, independent world sound and theme recovery. Use a disposable account to test changes to a running desktop.
3. Describe what you tried, what happened when you left the theme, and what you could not test. Include checks for screen scale, fallback and accessibility where relevant. Keep compiled binaries, imported caches and personal fixtures out of the source tree.

Submit original code and written documentation under [MIT](LICENSE). For original creative contributions, use [CC BY-NC 4.0](ASSETS.md) for the rights you hold. Credit contributors and keep third-party terms intact. Include provenance, license links and required notices for any new dependency or source material.
