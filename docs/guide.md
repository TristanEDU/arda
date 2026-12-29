# A first evening in Arda

The silver trees on the Gates of Arda meet as the study loads. You can still open the Council with **Super + R** or use your usual window shortcuts. If you already have work on the screen, open the Council and press **S**. The study looks for an empty workspace and prefers workspace six. The first view may take tens of seconds, especially with a cold shader cache.

## Walk, look and return

| In the study | Action |
| --- | --- |
| W A S D and mouse | Walk and look together. Shift speeds up, Ctrl crouches. Arrow keys turn and tilt. |
| Click while looking | Stop movement or release the pointer. A second click can use an object. |
| Hold Alt | See available objects. Aim and use E, or click. |
| Tab and Shift + Tab | Select an object. Z brings it closer, Enter uses it. The wheel adjusts magnification. |
| Home | Return to the entrance. |
| Backspace | Return to your most recent window. |
| Esc | Interrupt a walk, leave a page or open the room controls. |
| M | Mute the world. |

Press **1** for the desk. Open the book to browse files, the quill to write, or the armillary to open the browser. **2** takes you to the hearth. The fire opens a terminal, the kettle sets a reminder. **4** takes you to the balcony. From the telescope, press **Tab** to find towers, use the wheel to zoom, and choose one to visit its workspace. **7** takes you to the hour and weather dials. **8** takes you to the map. **9** finds the agents, and **0** climbs to the upper gallery.

## Work from a window

Press **Super + R**. Over a wide application the Council folds beside your work. **C** opens the full view. These shortcuts act on the Council’s first page. When you close the Council, your app has its own keys again.

![An unsaved Neovim document alongside the folded Council](images/survey.jpg)

| Key | Action |
| --- | --- |
| / | Search for work, apps, agents and places. |
| C | Expand or fold the Council beside a window. |
| D | Bring a window to the writing desk. P chooses another page, X expands and U restores. |
| F | Browse files. Shift + F opens the native file manager. |
| G | Open the satchel. K in the Archives keeps or releases a shortcut. |
| R | Open the map. Digits visit workspaces. Tab selects a window, Shift and a digit send it without following. |
| A | See the agents. Open the actual agent to respond to a request. |
| H | Open household controls. System sound and power controls affect the computer. |
| Y | View the calendar and reminders. |
| N or P | Open letters or clippings. Notification history requires a compatible local provider. |
| F1 or F2 | Follow a ribbon. Add Shift to mark the current chapter. |
| V | Adjust world volume, music, interaction, navigation, notification and ambience levels. |
| W | Adjust the hour, weather, hints, stars, resolution and page transitions. |
| L | Pause the study or choose a landscape. |
| S | Return to the study. |

To send an editor to Rivendell, open **R**, use **Tab** to select its title, then press **Shift + 3**. The map stays open at your current location. Press **3** when you want to follow. **0** represents the tenth workspace.

The map, edge stars and telescope share ten workspaces. Drag from your current star to send the focused window elsewhere. Pause over a star to read its name. Gold shows your location. Blue-green marks open work. A red signal refers to an agent that needs attention. Missing activity data stays unknown.

## The Archives and native apps

| F in the Council | Super + Shift + F |
| --- | --- |
| ![Documents in the illustrated Archives cabinet](images/archives.jpg) | ![A sample letter open in the native Files preview](images/files.jpg) |

In the Archives press **3** for Documents. Type **/** to find a file, **Space** to preview it or **K** to keep it in the satchel. Use **Shift + F** in the Council to open Files directly. The illustrated client requires the matching Folio 0.8.7, launcher and Qt 6.12.1 builds. Other installations use the system file manager. Existing windows can retain their appearance until reopened.

![A sample letter displayed against a dark valley drawing in Ghostty](images/ghostty.jpg)

The stock Omarchy Ghostty config loads the current theme’s palette and valley illustration. A program that paints a solid background can cover that drawing. Arda leaves your application config in place.

## Optional integrations

![The illuminated surround on the optional Omarchy menu](images/menu.jpg)

**The illustrated menu.** From the extracted preview, while Arda is selected and the Omarchy menu is closed, run `./arda menu on`. Use **Super + Space** to see it and **Super + K** to search shortcuts. `./arda menu check` verifies the registration. `./arda menu off` restores the stock menu and keeps a backup in Omarchy state. Existing menu clones and edited plugins take priority.

**Codex task events.** This is optional. Review [the hook manager](../desktop/hooks) and [the small signal helper](../desktop/codex_signal.py) first. `./arda codex stage` adds passive entries to `~/.codex/hooks.json` and makes a local backup. Review and enable each entry yourself in Codex using `/hooks`. `./arda codex check` verifies the staged files. Codex controls trust separately. `./arda codex unstage` removes the matching entries. Your commands, transcripts and decisions stay out of these messages.

Disable these two optional integrations with the same version before updating, rolling back or removing Arda. See [recovery](recovery.md).

## A quieter session

| Choose a landscape in the lower right | Work against a still view |
| --- | --- |
| ![Floor plan, landmarks and the five desktop choices](images/places.jpg) | ![The Shire desktop at dusk](images/shire.jpg) |

Open **Super + R**, then **L**, and choose Rivendell, the Shire, Gondor or Mordor along the lower edge. Each uses a still illustration with light effects. **S** in the Council brings you back to the walkable study. **M** mutes the world. **W** in the Council lets you lower the render resolution.

The desktop may retain the room briefly on AC power after you switch away. To opt out, create `~/.local/state/omarchy/westlands/no-reuse` in your own account before switching away. Remove only that flag to opt back in.
