# Expanding Arda

A useful addition begins with an ordinary task. Suppose you want to return to the document you left open in Rivendell. From the balcony you can find its tower through the telescope. From a terminal you can open the map. Both routes lead to the same workspace, the same window and the same unsaved text.

That is the pattern to preserve when you add a place, an object or a faster way to work.

## Where to start

| If you are changing… | Follow this path |
| --- | --- |
| How a place looks and feels | [The study](../study/study.gd) owns the room. [Travel](../study/travel.gd) handles movement and [objects](../study/objects.gd) ties controls to physical things. [Weather](../study/front.gd) moves the environment between conditions. |
| How an object connects to work | [Council](../Council.qml) is the shell. [Roads](../Roads.qml) presents workspaces. [The desk](../desktop/desk.py) places real windows and remembers where to return them. |
| Archives and native Files | [The illustrated drawer](../desktop/Archive.qml), [local file queries](../desktop/archive.py) and [client selection](../desktop/archive_client.py) have separate jobs. Keep the system file manager working when the illustrated build is unavailable. |
| The entrance or return journey | [The native Gates](../desktop/arda/main.cpp) can draw before the world is ready. [The study handoff](../study/arda.gd), [Wayland adapter](../desktop/layer.py) and [renderer lifetime](../desktop/porter.py) cooperate on first frame, exit and return. |
| Installation or shortcuts | [The manager](../preview/install.py), [theme hook](../theme/75-westlands), [profile](../desktop/profile.py) and [Hyprland bindings](../theme/hyprland.lua) handle the Omarchy session. |

## A small first expansion

Imagine a reading lamp in a future archive. Turning it should let you resume a document.

1. Describe how someone reaches the action from the room, from the keyboard over a window, and with the renderer paused. Include a way back.
2. Reuse the existing window or file action. Keep titles, file paths and private contents in the shell. A scene can usually respond to an opaque choice, a count or a light level.
3. Put lamp geometry, weather response, light, sound and animation in the world. Route sound through the world mixer. A muted or paused room should still offer a useful keyboard action.
4. Test with a real unsaved buffer. Switch away before the action completes, return, and check focus, undo history, audio, shortcuts and the previous theme. Include the failure case where the document was closed.

## Westlands and other worlds

Arda is the first world built on Westlands. The priority here is to deepen Middle-earth. A hobbit hole and the archives of Minas Tirith are possibilities for contributors to explore. Only the wizard’s study is walkable in this preview.

Westlands currently lives in this tree. It has no stable external world API. Keep setting-specific art, vocabulary and spatial behavior close to the world. Prefer small reusable changes to the shell for operations such as following a workspace or resuming an application. A change to a place name currently touches several surfaces, including the map and telescope. Verify that their workspace indices still agree.

The names `westlands`, `westlands.gate`, `75-westlands` and `lord-of-the-rings` are part of the integration with existing sessions. Changing them can strand preferences, shortcuts, optional integrations or recovery links. Keep identifiers stable when changing what people see.

Read the [build guide](build.md), [media terms](../ASSETS.md) and [contribution guide](../CONTRIBUTING.md) before sharing an expansion.
