# Leaving and recovering

Keep the extracted preview until installation is verified. From the extracted folder, `./arda status` shows the selected revision and any rollback. `./arda doctor` checks the installation. If you have discarded the download, the installed manager is also at `~/.local/state/omarchy/westlands/active/arda`.

## Return to familiar tools

- **Super + Shift + Space** toggles the original bar. **Super + Ctrl + X** opens Agents. **Super + K** searches shortcuts.
- Use the Omarchy theme picker, or run `./arda leave`. This selects the last theme saved at install or by `enter`. If you switch manually through Omarchy, choose the theme you want in its picker.
- If Arda is unresponsive, open a terminal through your normal shortcut. Choose a theme shown by `omarchy theme list`, for example `omarchy theme set everforest`. After the switch, run `./arda repair` if the prior dock or bar did not return. `omarchy toggle bar off` clears Omarchy’s bar-hidden flag.

## If the study stays still

The Council and normal shortcuts remain available when the renderer cannot open. From the extracted preview run `./arda doctor`. A missing Vulkan surface or Wayland surface extension usually means the selected Vulkan driver cannot provide the required desktop support. Check the graphics setup for your GPU first. The test checks loader extensions only. It cannot predict rendering speed or prove that a particular device will work.

You can stay with a still landscape or run `./arda leave`. After fixing a driver problem, retry in a fresh session or enter again. If a driver change affects other applications, save your work before restarting the session.

## Recover from a login problem

Sign in on another console as the same user. First confirm `everforest` is available with `omarchy theme list`. Run the following only if ordinary theme selection is unavailable.

```sh
OMARCHY_THEME_HEADLESS=1 omarchy theme set everforest
```

This prepares the standard theme for the next session. Save work before ending an existing session. The headless command skips the live hook. Once inside an unlocked Hyprland session on the other theme, run `./arda repair` from the extracted preview to restore pending bar or dock settings. This procedure leaves authentication and idle policy alone.

## Update, revert or remove

1. If you enabled them, run `./arda menu off` and `./arda codex unstage` from your current release. Leave unrelated plugins and personal hooks in place.
2. Run `./arda leave`, or choose a different theme and allow it to finish switching.
3. For an update, extract a new archive separately. Verify it and run its `./arda doctor` and `./arda install`. To switch between the two most recent installations, use `./arda rollback` while on another theme.
4. Close any windows using the illustrated Files client. To remove the installed preview, run `./arda uninstall`. It checks every managed release before removing any. It leaves personal files, settings and backup folders in place. You can delete your downloaded archive and extracted copy when you are finished.

If Files is still open, removal stops and the installation stays available. Close that window normally and retry. A suspended study gets time to shut down on its own. If the renderer is still finishing, wait a moment before trying again.

An interrupted link change leaves a journal. Run `./arda repair` while on another theme. Repair restores the links recorded in the last committed install state. It never adopts an unrelated installation. If a check identifies changed files, preserve those edits elsewhere and restore the matching original files from a verified archive before retrying. Do not delete a shared configuration directory.

## Installation checks

The manager expects an ordinary home directory with the default `~/.config`, `~/.local/state` and `~/.local/share` locations. It checks the parent folders it manages for ownership, shared write access and symlinks. It declines to replace an existing theme, active release, hook or background selection with the same name. If you have a development install or shared dotfiles, try the preview in a separate Omarchy account. Keep your working installation intact.

If only the illustrated menu or native Files is missing, check the [optional integrations and supported versions](guide.md). Use **Super + K** when the menu has focus. In the stock and illustrated menu, the first **Esc** clears a filter and a second closes the menu.

## Files created

| Path under your home | Purpose |
| --- | --- |
| `.local/share/westlands/releases/<revision>` | Self-contained release. Older builds remain available until removal. |
| `.local/share/westlands/preview.json` | Owned revisions, manifest hashes and the return theme. |
| `.local/state/omarchy/westlands/active` | Pointer to the selected release. |
| `.config/omarchy/themes/lord-of-the-rings` | Link to the assembled theme in the selected release. |
| `.config/omarchy/hooks/theme-set.d/75-westlands` | Theme selection and restoration hook. |
| `.local/state/omarchy/westlands/chrome.json` | Temporary copy of the previous shell settings and bar state. Keep this file until recovery finishes. |
| `.local/state/omarchy/westlands.json` and `.local/state/omarchy/westlands-satchel.json` | Preferences and saved item paths. |
| `.local/share/godot/app_userdata/The Wizard's Study/` | View, sound and world settings, and engine data. |
| `.config/omarchy/plugins/westlands.gate` | Optional illustrated menu. |
| `.local/share/westlands/signals/` and `.codex/hooks.json` | Optional local bridge and user-reviewed entries. |

While active the hook can set dock visibility in `.config/omarchy/shell.json` and toggle the bar. It restores the previous state on exit and preserves unrelated settings changed in the meantime. The normal Omarchy theme machinery also updates its current theme, background, application colors and caches.
