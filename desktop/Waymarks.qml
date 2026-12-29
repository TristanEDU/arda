import QtQuick

// The same nine routes remain within reach even on objects without an index.
Item {
    id:rim
    required property var entry
    property color ink:"#fad995"
    property color warm:"#fffae0"
    property color shade:"#cf09080a"
    property int fontSize:19
    property real gap:0
    readonly property var world:entry.world
    readonly property var routes:[
        ["C","Council","council"],["R","Roads","roads"],["A","Istari","istari"],
        ["H","House","house"],["V","Sound","mix"],["L","Light","realms"],
        ["Y","Days","days"],["S","Study","study"],["/","Search","find"]
    ]
    height:48
    Item {
        anchors.fill:parent
        Repeater {
            model:rim.routes.filter(a=>a[2]!==rim.entry.page)
            Item {
                required property var modelData
                required property int index
                width:(rim.width-rim.gap)/8;height:rim.height
                x:index*width+(index>=4?rim.gap:0)
                Text {
                    anchors.centerIn:parent;width:parent.width
                    font.family:rim.entry.face;font.pixelSize:rim.fontSize
                    font.letterSpacing:.6;font.underline:walk.containsMouse
                    horizontalAlignment:Text.AlignHCenter
                    textFormat:Text.PlainText
                    color:walk.containsMouse?rim.warm:rim.ink
                    style:Text.Raised;styleColor:rim.shade
                    text:parent.modelData[0]+" · "+parent.modelData[1]
                }
                MouseArea {
                    id:walk;anchors.fill:parent;hoverEnabled:true
                    cursorShape:Qt.PointingHandCursor
                    onClicked:parent.modelData[2]==="study"?rim.world.study():rim.world.chapter(parent.modelData[2])
                }
            }
        }
    }
}
