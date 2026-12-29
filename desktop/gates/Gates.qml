import QtQuick
import Quickshell
import qs.Commons

// A painted triptych on the existing scrim. The middle leaf remains
// stationary as search narrows, following the top held by the menu.
Item {
    id: gates
    property Item card: null
    property string rootPath: ""
    readonly property string painting: rootPath?"file://"+rootPath+"/art/gates.png":""
    // Prepare the art once near its display size. Large native panels
    // still get the original tiles. Sharing the size also shares the cache.
    readonly property size gateSize: width>2100?Qt.size(1024,1536):Qt.size(576,864)
    readonly property int lintel: card?Math.round(card.y):0
    readonly property int wide: card?Math.round(card.width):0
    readonly property int tall: card?Math.round(Math.max(card.height,height-2*lintel)):0
    readonly property int span: Math.max(0, Math.min(Math.round(tall/3),Math.floor((width-wide-2*Style.gapsOut-8)/2)))
    readonly property bool ready: testPaint.status===Image.Ready
    readonly property bool fits: !!(ready && card && tall>206 && span>=tall*.285)
    visible: fits && card.visible
    enabled: false
    Image {
        id: testPaint
        visible: false
        source: gates.painting
        asynchronous: true
        sourceSize: gates.gateSize
    }
    Item {
        x: gates.card?Math.round(gates.card.x)-gates.span:0
        y: gates.lintel
        width: gates.wide+2*gates.span
        height: gates.tall
        Repeater {
            model: 6
            Rectangle {
                required property int index
                anchors.fill: parent
                anchors.margins: -index*2
                anchors.topMargin: -index
                anchors.bottomMargin: -index*3
                color: "#26070302"
                radius: index*2
            }
        }
        Rectangle {
            anchors.fill: parent
            color: "#261914"
            border.color: "#6c5034"
            border.width: 1
        }
        Item {
            x: gates.span
            width: gates.wide
            height: parent.height
            clip: true
            Rectangle {
                anchors.fill: parent
                color: "#0e2122"
                border.color: "#bd9055"
            }
            Image {
                anchors.fill: parent
                anchors.margins: 2
                source: gates.rootPath?"file://"+gates.rootPath+"/theme/valley-ink.png":""
                fillMode: Image.PreserveAspectCrop
                verticalAlignment: Image.AlignBottom
                horizontalAlignment: Image.AlignRight
                smooth: true
                sourceSize: gates.width>2100?Qt.size(1672,941):Qt.size(1066,600)
                asynchronous: true
                opacity: .64
                clip: true
            }
        }
        Repeater {
            model: 2
            Item {
                required property int index
                x: index?parent.width-width:0
                width: Math.max(1,gates.span)
                height: parent.height
                clip: true
                Image {
                    source: gates.painting
                    width: 2*parent.width
                    x: -parent.index*parent.width
                    height: parent.height
                    fillMode: Image.Stretch
                    smooth: true
                    sourceSize: gates.gateSize
                    asynchronous: true
                }
            }
        }
    }
}
