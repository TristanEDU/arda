import QtQuick
import Quickshell
import Quickshell.Io
import qs.Ui
import qs.Commons as Commons
import qs.plugins.menu as Omarchy

// Inherit the installed menu. Its filter, rows, focus, input method, bar
// commands and window live in Omarchy. The only addition is a painting
// behind the controls. If the panel's layout ever changes, leave it alone.
Omarchy.Menu {
    id: entrance
    readonly property string vault: Commons.Color.stateHome + "/omarchy/westlands"
    // Register the face once. Repeated font registration changes fallback
    // glyph metrics when the theme returns on a whole-pixel screen.
    readonly property string handName: hand.status===FontLoader.Ready ? hand.name : ""
    FontLoader {
        id: hand
        source: "file://" + Commons.Color.home + "/.config/omarchy/themes/lord-of-the-rings/fonts/Cinzel.ttf"
    }
    property bool chosen: false
    property bool original: true
    property string candidate: ""
    property string installed: ""
    readonly property bool atHome: chosen && !!installed && installed===candidate && !original
    property Item cloth: null
    property Item frame: null
    function locateFrame() {
        for (let i=0; i<data.length; i++) {
            const p=data[i]
            if (!(p instanceof OverlayWindow) || !p.contentItem) continue
            const parts=p.contentItem.children
            if (parts.length<3 || !(parts[0] instanceof Rectangle) ||
                !(parts[1] instanceof MouseArea) || !(parts[2] instanceof BorderSurface)) continue
            cloth=parts[0]
            frame=parts[2]
            return
        }
    }
    Component.onCompleted: locateFrame()
    FileView {
        id: current
        path: Commons.Color.currentThemePath+".name"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: entrance.chosen=text().trim()==="lord-of-the-rings"
        onLoadFailed: entrance.chosen=false
    }
    // Plain Omarchy and older releases need their original menu even
    // while this extension is installed. Watch the parent because each
    // flag may be new and the active release is an atomic link swap.
    FileView {
        id: plain
        path: entrance.vault+"/plain"
        printErrors: false
        onLoaded: entrance.original=true
        onLoadFailed: entrance.original=false
    }
    FileView {
        id: release
        path: entrance.vault+"/active/revision"
        printErrors: false
        onLoaded: {
            const rev=text().trim()
            entrance.candidate=/^[0-9a-f]{40}$/.test(rev)?
                Commons.Color.home+"/.local/share/westlands/releases/"+rev:""
        }
        onLoadFailed: entrance.candidate=""
    }
    // An image decode can finish after rollback. Read both paintings from
    // the same immutable release, even while the active link is changing.
    FileView {
        path: (entrance.candidate || entrance.vault+"/unavailable")+"/desktop/gates/manifest.json"
        printErrors: false
        onLoaded: {
            try { entrance.installed=JSON.parse(text()).id==="westlands.gate"?entrance.candidate:"" }
            catch (e) { entrance.installed="" }
        }
        onLoadFailed: entrance.installed=""
    }
    FileView {
        path: entrance.vault
        printErrors: false
        watchChanges: true
        onFileChanged: {plain.reload();release.reload()}
    }
    Connections {
        target: entrance
        function onOpenedChanged() {
            if (!entrance.opened) return
            if (!entrance.frame) entrance.locateFrame()
        }
    }

    // Keep the description and action together on wide screens. Leave
    // room for the two wings even with a full list. All other modes keep
    // their own widths, including arbitrary caller-specified dmenu widths.
    readonly property int guideWidth: Math.floor(Math.min(Commons.Style.space(1210),
        (cloth?.width??0)-2*(Commons.Style.gapsOut+6+Math.ceil(Commons.Style.space(590)*.3))))
    Binding {
        target: entrance
        property: "cardWidth"
        value: entrance.guideWidth
        when: entrance.atHome && !!painting.item?.ready && !!entrance.frame && entrance.mode==="keybindings" &&
              entrance.guideWidth>Commons.Style.space(800)
    }
    // Let the etching show through the card only while both wings are present.
    // Restore the exact stock bindings on a theme change or failed image.
    readonly property bool dressed: !!(atHome && painting.item?.fits)
    Binding {
        target: entrance.frame
        property: "color"
        value: "#30102324"
        when: entrance.dressed
    }
    Binding {
        target: entrance
        property: "border"
        value: "#b38b52"
        when: entrance.dressed
    }
    Binding {
        target: entrance.frame
        property: "radius"
        value: 1
        when: entrance.dressed
    }
    Binding {
        target: entrance
        property: "fontFamily"
        value: entrance.handName
        when: entrance.atHome && !!entrance.frame && !!entrance.handName && entrance.mode==="menu" &&
              entrance.language==="en" && !Quickshell.env("OMARCHY_MENU_FONT")
    }
    Loader {
        id: painting
        parent: entrance.cloth
        active: entrance.atHome && !!entrance.frame && !!entrance.cloth
        enabled: false
        anchors.fill: parent
        source: "Gates.qml"
        onLoaded: {item.rootPath=entrance.installed;item.card=entrance.frame}
    }
}
