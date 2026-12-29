import QtQuick

// This window has an empty input region. It can rise over the text while
// deliberately reading the edge without absorbing the next click or key.
Item {
    id:legend
    readonly property var host:parent
    readonly property var strip:host.strip
    readonly property var world:host.book
    readonly property int pos:Math.max(0,Math.min(9,strip.detail))
    readonly property bool home:world.current===pos+1
    readonly property int count:Number(world.townSummary.split(" ")[pos+2]??0)
    readonly property bool help:(world.callsForHelp&(1<<pos))!==0
    readonly property string windows:count===1?"1 window":count>0?count+" windows":"No windows"
    property bool raised:false
    Component.onCompleted:raised=true
    Item {
        id:panel
        width:468;height:156
        scale:Math.min(1,legend.width/width)
        transformOrigin:Item.Bottom
        x:Math.min(Math.max(0,legend.width-width),Math.max(0,
            (legend.width-width)*.5+legend.strip.pitch*(legend.pos-4.5)))
        y:legend.height-height-(legend.raised?10:-11)
        opacity:legend.raised?1:0
        Behavior on x {enabled:legend.raised && !legend.world.still;NumberAnimation{duration:106;easing.type:Easing.OutCubic}}
        Behavior on y {enabled:!legend.world.still;NumberAnimation{duration:169;easing.type:Easing.OutCubic}}
        Behavior on opacity {enabled:!legend.world.still;NumberAnimation{duration:107}}
        Image {
            anchors.fill:parent
            source:"file://"+legend.world.project+"/art/nameplate.png"
            sourceSize.width:947
            smooth:true;mipmap:true
        }
        Image {
            x:41;y:34;width:89;height:84
            source:"file://"+legend.world.project+"/art/places.png"
            sourceClipRect:Qt.rect((legend.pos%4)*362+3,Math.floor(legend.pos/4)*362+3,356,350)
            fillMode:Image.PreserveAspectFit;smooth:true;mipmap:true
        }
        component Ink:Text {
            x:161;width:276
            font.family:legend.host.letters
            horizontalAlignment:Text.AlignHCenter
            verticalAlignment:Text.AlignVCenter
            color:"#ead8a7"
            textFormat:Text.PlainText
            elide:Text.ElideRight
        }
        Ink {
            y:30;height:34
            font.family:legend.host.face;font.pixelSize:23
            text:(legend.pos+1)+"   ·   "+legend.world.roads[legend.pos]
            color:"#ffe7ae"
        }
        Ink {
            y:63;height:26;font.pixelSize:18
            text:legend.windows+(legend.help?"   ·   Agent needs you":legend.home?"   ·   You are here":"")
            color:legend.help?"#ffc798":"#f5edcf"
        }
        Ink {
            y:91;height:24;font.pixelSize:16
            text:legend.strip.carrying?"Release to move this window":legend.home?
                "Click for the map   ·   Drag to send":"Visit   ·   Right-click for the map"
        }
    }
}
