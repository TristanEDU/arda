# Building Arda

The public Git tree contains code, configuration, tests, import declarations, notices and documentation. For a complete build you need the matching Linux preview, which carries the licensed artwork, audio, compiled engine data and native components. See [media terms](../ASSETS.md) and [third-party notices](../NOTICE.md) before redistributing. A checkout alone can run the Python tests. Read [Expanding Arda](worlds.md) for a guide to the Westlands components.

## Repack the pinned inputs

Use a clean Git checkout of the source tag, Bash, Python 3.11 or newer, Git, GNU tar, bsdtar and zstd on x86-64 Linux. Verify the download with the release checksum before extracting it into a separate folder. From the source root, use the following commands with a new output folder outside your checkout.

```sh
tests/check
tools/release restore ../arda-0.1.0-preview.1-linux-x86_64
tools/release check
tools/release build ../candidate
```

The restore step copies only inputs named by [media](../media.sha256), [imports](../imports.sha256) and [runtime](../runtime.sha256). It checks each against the hashes in this checkout. It never runs code in the supplied archive or replaces a different local input. The build reads the committed tree, verifies its independent runtime components, generates the theme and release inventory and emits the archive and checksum file. Names, timestamps, order and permissions are normalized. The reference build uses GNU tar 1.35 and zstd 1.6.0. Use the same versions for byte-level comparisons.

To confirm your rebuild, keep the downloaded `SHA256SUMS` outside `candidate`, then compare it with `candidate/SHA256SUMS`. Run `sha256sum -c SHA256SUMS` in each folder. The Linux artifact can be reproduced from the tag and its locked inputs. Recreating every illustration or baked scene from source is outside the scope of this preview.

The packager deliberately stops on pending source changes and existing outputs. For code changes, make a local commit before building. Use a new version for a different public bundle.

## Native components

- **Entrance.** Install a C++20 compiler, pkgconf, Wayland, wayland-protocols, EGL, GLES, libpng, libsndfile and libpulse development files. Run `desktop/arda/build runtime/rebuilt/arda` and compare the result with `runtime/bin/arda`. The shader files live beside the entrance sources.
- **Study.** The fallback executable is from the [official Godot 4.4.1 Linux x86-64 release](https://github.com/godotengine/godot/releases/tag/4.4.1-stable). To rebuild the custom renderer, obtain the official `godot-4.4.1-stable.tar.xz` source release and run `tools/renderer /path/to/godot-4.4.1-stable.tar.xz`. This checks SHA-512, applies the local patches, and uses SCons 4.9.1. Set `WESTLANDS_SCONS` to that executable or let uv install it into a build environment. Use a Linux compiler toolchain, patch, pkgconf, Wayland, Vulkan and [Godot’s Linux build dependencies](https://docs.godotengine.org/en/4.4/contributing/development/compiling/compiling_for_linuxbsd.html). The template is created in a new folder under `runtime`. Run `tests/pool_shutdown runtime/renderer/godot --loops 2` on the pinned binary.
- **Files.** See [the optional client build](../tools/files/build). It checks the exact packaged Folio and Qt versions, obtains checksum-pinned upstream sources and shader tools, and builds in a new private folder. Run `tools/files/build --test` for the offscreen Qt tests. A different package revision falls back to the system client. Do not downgrade your desktop for this preview.

Rebuilding these components is separate from repacking. Compiler changes can affect binary identity. Review and test changes before revising any pin. The template and optional Files launcher also check their identities at runtime in [layer.py](../desktop/layer.py) and [archive_client.py](../desktop/archive_client.py).

## Graphics check

[The graphics probe](../desktop/graphics.py) asks the [Vulkan loader for window system extensions](https://docs.vulkan.org/refpages/latest/refpages/source/vkEnumerateInstanceExtensionProperties.html) in a separate process. The desktop needs [Wayland surface support](https://docs.vulkan.org/refpages/latest/refpages/source/VK_KHR_wayland_surface.html). `./arda doctor` runs this check. Cold launches check again before creating the room, so a missing driver can leave the Council and still desktop usable.

## Study assets

There are two inputs for the world. The media list includes the textures, models, geometry, light data, fonts and recordings. The import list contains only the referenced Godot 4.4.1 desktop imports and two project indexes. It excludes user settings, editor history and driver caches.

For scene work, use a disposable copy of the restored `study` and a clean cache with the official editor. Godot's headless importer can report dummy texture errors while saving mesh thumbnails. Graphical imports can rewrite normal-map settings. Review changes to the sidecars, verify the engine's source and destination checksums with [collect.py](../desktop/collect.py), and inspect the running room. The preview uses the locked renderer-ready data so installation never invokes an editor.
