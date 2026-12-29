import QtQuick
import QtQuick.Shapes

// These are the twelve existing Household choices. The key order runs
// across the two doors, so the arrow keys match their physical positions.
Item {
    id:casework
    readonly property var world:gateway.world
    readonly property bool painted:carving.status===Image.Ready
    readonly property bool moving:visible && world.turnPages && !world.still && !world.hiddenForLock
    readonly property color amber:"#ffd092"
    readonly property color warm:"#fff3d5"
    readonly property color lit:"#fff5a1"
    readonly property color pale:"#f5d5a7"
    readonly property var ornaments:[
        [1,1],[2,0],[0,5],[1,3],[0,1],[0,2],[0,0],[0,3],[2,1],[1,0],[1,2],[0,4]
    ]
    function legend(i){
        const data=world.vitals
        if(i===0)return Qt.formatDateTime(world.clockDate,"ddd  d MMM  ·  h:mm AP")
        if(i===3)return "Return to a clipping"
        if(i===7){
            const cpu=world.cpu>=0?world.cpu+"%":"…"
            const ram=data.ram>=0?data.ram+"%":"…"
            return "CPU  "+cpu+"   ·   Memory  "+ram
        }
        if(i===8 && data.battery>=0)return "Battery  "+data.battery+"%"+(data.onBattery?"   ·   On battery":"")
        return gateway.utilities[i][2]
    }
    Image {
        id:carving;anchors.fill:parent;smooth:true;mipmap:true
        source:"file://"+world.project+"/art/timekeeper.png"
    }
    component Word:Text {
        textFormat:Text.PlainText
        font.family:gateway.bodyFace;font.pixelSize:28
        style:Text.Raised;styleColor:"#d4090402"
        color:casework.warm;elide:Text.ElideRight
        verticalAlignment:Text.AlignVCenter
    }
    component Name:Word {
        horizontalAlignment:Text.AlignHCenter
        font.family:gateway.face;font.pixelSize:21;font.letterSpacing:.7
        color:casework.amber
    }
    Name {
        anchors.horizontalCenter:parent.horizontalCenter;y:12;width:442;height:84
        text:"Household";font.pixelSize:45;color:casework.warm
    }
    Waymarks {entry:gateway;x:73;y:27;width:1526;gap:385;fontSize:19}
    Item {
        id:clockwork
        x:664;y:151;width:342;height:342
        property date ticking:new Date()
        readonly property date hour:casework.moving?ticking:world.clockDate
        // Only the open cabinet uses second precision.
        Timer {
            interval:1000;triggeredOnStart:true
            running:casework.moving;repeat:true
            onTriggered:clockwork.ticking=new Date()
        }
        Rectangle {
            anchors.fill:parent;anchors.margins:8
            color:"transparent";radius:width*.5
            border.width:1.6;border.color:wind.containsMouse?casework.lit:"#ab8043"
        }
        Rectangle {
            anchors.fill:parent;anchors.margins:56
            color:"transparent";radius:width*.5
            border.width:1.1;border.color:"#876335"
        }
        Rectangle {
            anchors.fill:parent;anchors.margins:60
            color:"transparent";radius:width*.5
            border.width:1;border.color:"#836a4480"
        }
        Repeater {
            model:60
            Item {
                id:tick
                required property int index
                readonly property bool main:index%5===0
                anchors.fill:parent;rotation:index*6
                Rectangle {
                    y:11;anchors.horizontalCenter:parent.horizontalCenter
                    width:tick.main?6:2;height:tick.main?width:5
                    rotation:tick.main?45:0
                    color:tick.main?"#ffee99":"#dcaf6d"
                }
                Name {
                    width:58;height:35;y:19;anchors.horizontalCenter:parent.horizontalCenter
                    rotation:-tick.rotation
                    visible:tick.main;font.pixelSize:22;font.letterSpacing:.25
                    text:tick.main?["XII","I","II","III","IV","V","VI","VII","VIII","IX","X","XI"][tick.index/5]:""
                    color:wind.containsMouse?casework.lit:casework.amber
                }
            }
        }
        Name {
            y:90;anchors.horizontalCenter:parent.horizontalCenter;height:46;width:145
            font.pixelSize:19;text:Qt.formatDate(clockwork.hour,"ddd d")
        }
        Name {
            y:207;anchors.horizontalCenter:parent.horizontalCenter;height:42;width:177
            font.pixelSize:17;color:casework.pale;text:Qt.formatTime(clockwork.hour,"h:mm AP")
        }
        component Hand:Item {
            id:needle
            required property real reach
            required property real breadth
            required property color metal
            anchors.fill:parent
            Rectangle {
                x:170.5-needle.breadth/2;y:171-needle.reach+17
                width:needle.breadth;height:needle.reach+5;radius:width/2
                border.color:"#421f0a";border.width:.9
                gradient:Gradient {
                    orientation:Gradient.Horizontal
                    GradientStop {position:0;color:"#83411e"}
                    GradientStop {position:.49;color:needle.metal}
                    GradientStop {position:1;color:"#d6a664"}
                }
            }
            Shape {
                x:171;y:171-needle.reach
                ShapePath {
                    fillColor:needle.metal;strokeColor:"#763510";strokeWidth:1
                    startX:0;startY:0
                    PathQuad {x:0;y:38;controlX:-needle.breadth*1.9;controlY:27}
                    PathQuad {x:0;y:0;controlX:needle.breadth*1.9;controlY:27}
                }
            }
            Rectangle {x:169;y:192-needle.reach;rotation:45;width:4;height:4;color:"#432215"}
        }
        Hand {
            breadth:11;reach:96;metal:"#ffe387"
            rotation:(clockwork.hour.getHours()%12)*30+clockwork.hour.getMinutes()/2
        }
        Hand {
            breadth:7;reach:141;metal:"#fff1be"
            rotation:clockwork.hour.getMinutes()*6+clockwork.hour.getSeconds()*.1
        }
        Item {
            anchors.fill:parent;visible:casework.moving
            rotation:clockwork.hour.getSeconds()*6
            Rectangle {x:170;y:16;width:2;height:193;color:"#ef8558"}
            Rectangle {x:165;y:199;width:12;height:14;radius:7;border.color:"#ffc887";color:"#9a341b"}
        }
        Rectangle {
            x:159;y:159;width:24;height:24;radius:12
            border.width:3;border.color:"#d49644";color:"#6c2713"
            Rectangle {x:6;y:4;width:9;height:7;radius:4;color:"#ffc699"}
        }
        MouseArea {
            id:wind;anchors.fill:parent
            hoverEnabled:true;cursorShape:Qt.PointingHandCursor
            onClicked:world.chapter("days")
        }
    }
    MouseArea {
        x:759;y:518;width:150;height:280;cursorShape:Qt.PointingHandCursor;hoverEnabled:true
        onClicked:world.action("cabinet")
        onContainsMouseChanged:visit.lit=containsMouse
    }
    component Handle:Item {
        id:door
        required property int index
        required property var modelData
        readonly property var carving:casework.ornaments[index]
        readonly property bool chosen:gateway.cursor===index
        readonly property bool bright:chosen || open.containsMouse
        x:index%2?1210:18;y:132+Math.floor(index/2)*111
        width:444;height:111
        Rectangle {
            visible:door.bright;anchors.fill:parent
            gradient:Gradient {
                orientation:Gradient.Horizontal
                GradientStop {position:0;color:"#00ffdb97"}
                GradientStop {position:.32;color:"#39efb975"}
                GradientStop {position:.74;color:"#28e19543"}
                GradientStop {position:1;color:"#00f7d291"}
            }
        }
        Rectangle {
            x:11;anchors.verticalCenter:parent.verticalCenter
            width:9;height:9;rotation:45
            color:door.chosen?casework.lit:"transparent"
            border.color:door.bright?casework.amber:"#775235"
        }
        // Keep one shared texture per atlas. Separate sourceClipRects
        // decode the entire PNG for each of the twelve handles on Qt's
        // software renderer, delaying both the paint and the next key.
        Item {
            id:ornament
            x:22;y:2;width:105;height:105;clip:true
            readonly property int row:door.carving[0]
            readonly property int number:door.carving[1]
            scale:open.pressed?.94:door.bright?1.075:1
            Behavior on scale {enabled:casework.moving;NumberAnimation {duration:92}}
            Image {
                x:-(ornament.number%3)*ornament.width
                y:-Math.floor(ornament.number/3)*ornament.height
                width:(ornament.row===2?2:3)*ornament.width
                height:ornament.row===2?ornament.height:ornament.height*2
                source:"file://"+casework.world.project+["/art/household.png","/art/archive.png","/desktop/instruments.png"][ornament.row]
                mipmap:true;smooth:true
            }
        }
        Word {
            x:134;y:8;width:303;height:50;font.pixelSize:31
            text:door.index===3?"Clipboard":door.modelData[1]
            color:door.bright?casework.lit:casework.warm
            font.underline:open.containsMouse
        }
        Word {
            x:134;y:53;width:305;height:43;font.pixelSize:22
            text:casework.legend(door.index);color:casework.pale
        }
        Rectangle {
            visible:door.index<10
            x:132;y:110;width:277;height:1;color:"#775f432b"
        }
        MouseArea {
            id:open;anchors.fill:parent;hoverEnabled:true
            cursorShape:Qt.PointingHandCursor
            onClicked:world.action(door.modelData[0])
        }
    }
    Repeater {model:gateway.utilities;Handle {}}
    component Label:Name {
        id:knob
        property bool lit:false
        signal choose()
        width:373;height:67;y:844
        font.underline:go.containsMouse || lit
        color:font.underline?casework.lit:casework.amber
        MouseArea {
            id:go;anchors.fill:parent;hoverEnabled:true
            cursorShape:Qt.PointingHandCursor;onClicked:knob.choose()
        }
    }
    Label {
        id:visit;x:77
        text:"J  ·  Instrument cabinet"
        onChoose:world.action("cabinet")
    }
    Label {
        x:1216;text:world.fromStudy==="house"?"Esc  ·  Close":"Esc  ·  Return"
        onChoose:world.back()
    }
}
