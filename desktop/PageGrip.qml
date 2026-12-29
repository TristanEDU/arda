import QtQuick

// Pick up the header illustration to see the other side of a document.
// This mouse area only exists over the page, inside an open Council.
Item {
    id:edge
    required property var folio
    required property Item plane
    required property real titleY
    required property bool turning
    property bool onDark:false
    readonly property bool dockedLeft:folio?.toLeft??false
    property real shift:0
    readonly property int leftStop:Math.round(plane.height*.026)
    readonly property int rightStop:Math.round(plane.width-plane.height*.026-width*parent.scale)
    readonly property real dock:dockedLeft?leftStop:rightStop
    property real stop:dock
    readonly property real position:Math.max(leftStop,Math.min(rightStop,stop+shift))
    Behavior on stop {
        enabled:edge.turning && edge.visible && !lift.pressed && !edge.shift
        NumberAnimation {duration:158;easing.type:Easing.OutCubic}
    }
    Behavior on shift {
        enabled:edge.turning && edge.visible && !lift.pressed
        NumberAnimation {duration:130;easing.type:Easing.OutCubic}
    }
    onVisibleChanged:if(!visible)shift=0
    MouseArea {
        id:lift
        x:19;y:19;width:parent.width-38;height:edge.titleY-25
        cursorShape:pressed?Qt.ClosedHandCursor:Qt.OpenHandCursor
        property real first
        onPressed:e=>first=mapToItem(edge.plane,e.x,e.y).x
        onPositionChanged:e=>{
            if(!pressed)return
            const travel=mapToItem(edge.plane,e.x,e.y).x-first
            if(Math.abs(travel)>4 || edge.shift)edge.shift=travel
        }
        onCanceled:edge.shift=0
        onReleased:e=>{
            if(Math.abs(edge.shift)>29*edge.parent.scale)
                edge.folio.dockAt(edge.shift<0)
            edge.shift=0
        }
    }
    Text {
        x:edge.dockedLeft?parent.width-93:41;y:edge.titleY
        width:52;height:43
        text:edge.dockedLeft?"→":"←"
        color:edge.onDark?(arrow.containsMouse?"#fff7c8":"#e7c57f"):(arrow.containsMouse?"#852f1b":"#70401e")
        font.family:"DejaVu Serif";font.pixelSize:arrow.pressed?21:25
        horizontalAlignment:Text.AlignHCenter;verticalAlignment:Text.AlignVCenter
        textFormat:Text.PlainText
        MouseArea {
            id:arrow;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor
            onClicked:edge.folio.dockAt(!edge.dockedLeft)
        }
    }
}
