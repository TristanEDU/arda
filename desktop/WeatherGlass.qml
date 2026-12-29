import QtQuick

// The controller stays in the Council. This panel only presents its live
// state, and the room owns the preference even while a change is in flight.
Item {
    id:glass
    readonly property var book:gateway
    readonly property var world:book.world
    readonly property bool painted:plate.status===Image.Ready
    readonly property bool active:world.live && !world.stopping
    readonly property color gold:"#ffce81"
    readonly property color cream:"#fff3d5"
    readonly property color silver:"#acd9d9"
    readonly property color dim:"#b6aea2"
    readonly property var times:["Local time","Morning","Sunset","Midnight"]
    readonly property var skies:["Auto","Clear","Mist","Rain"]
    readonly property var sizes:[55,70,100]
    function choose(k,v){
        if(!active || k<0 || k>2)return
        book.cursor=k
        world.tell("glass "+k+" "+v)
    }
    function step(index){
        book.cursor=index
        if(index<4)world.choosePreference(book.options[index])
        else if(index===4)world.toggleStars()
        else if(index===5)world.togglePages()
        else if(index===6)world.chapter("mix")
        else world.study()
    }
    function move(left){
        if(book.toLeft===left)return
        book.toLeft=left
        world.tell("navigation")
    }
    component Lettering:Text {
        color:glass.cream;verticalAlignment:Text.AlignVCenter
        textFormat:Text.PlainText;renderType:Text.QtRendering
        font.family:glass.book.bodyFace;font.pixelSize:25
        elide:Text.ElideRight
    }
    component Caps:Lettering {
        font.family:glass.book.face;color:glass.gold;font.pixelSize:18
        font.letterSpacing:.85;horizontalAlignment:Text.AlignHCenter
    }
    component Switch:Item {
        property alias text:mark.text
        property bool selected:false
        signal touch()
        readonly property bool hovered:hit.containsMouse
        Rectangle {
            anchors.fill:parent;radius:3
            color:parent.selected?"#7f4825":hit.containsMouse?"#413a2c":"transparent"
            border.color:parent.selected?"#ffc776":hit.containsMouse?"#b0945d":"transparent"
            border.width:1
        }
        Caps {
            id:mark
            anchors.fill:parent;anchors.leftMargin:3;anchors.rightMargin:3
            color:!parent.enabled?glass.dim:parent.selected || parent.hovered?"#fff7db":
                  glass.silver
        }
        MouseArea {
            id:hit;anchors.fill:parent;hoverEnabled:true
            cursorShape:Qt.PointingHandCursor
            onClicked:parent.touch()
        }
    }
    component RowSeat:Item {
        required property int number
        height:50;width:606
        readonly property bool selected:glass.book.cursor===number
        readonly property bool lit:selected || rowMouse.containsMouse
        Rectangle {
            anchors.fill:parent;radius:4
            color:parent.selected?"#a5354b4c":rowMouse.containsMouse?"#8f173038":"transparent"
            border.width:1;border.color:parent.selected?"#c39054":"transparent"
        }
        Rectangle {
            x:18;width:parent.width-36;height:1;opacity:parent.selected?0:.32;color:glass.gold
        }
        Lettering {
            x:0;width:30;height:parent.height;color:glass.gold;font.pixelSize:15
            text:parent.selected?"◆":""
            horizontalAlignment:Text.AlignHCenter
        }
        MouseArea {
            id:rowMouse;anchors.fill:parent;hoverEnabled:true
            cursorShape:Qt.PointingHandCursor
            onClicked:glass.step(parent.number)
        }
    }
    Item {
        id:panel;x:glass.book.boardX;y:8
        width:glass.book.boardWidth;height:922
        Image {
            id:plate;anchors.fill:parent;smooth:true;mipmap:true
            source:"file://"+glass.world.project+"/art/weatherglass.png"
        }
        // Sunrise, midnight and local time share the physical hour dial.
        Repeater {
            model:[[.149,.079,.169,1],[.381,.106,.134,0],[.865,.082,.143,3]]
            Item {
                id:lens
                required property var modelData
                x:Math.round(panel.width*modelData[0]-width*.5)
                y:Math.round(panel.height*modelData[1]-height*.5)
                width:Math.round(panel.width*modelData[2]);height:width*.88
                enabled:glass.active
                Rectangle {
                    anchors.fill:parent;border.width:2;radius:height*.5
                    visible:lit.containsMouse
                    border.color:glass.gold;color:"#30ffcd6a"
                }
                MouseArea {
                    id:lit;anchors.fill:parent;hoverEnabled:true
                    cursorShape:Qt.PointingHandCursor
                    onClicked:glass.choose(0,lens.modelData[3])
                    onEntered:panel.preview=lens.modelData[3]
                    onExited:if(panel.preview===lens.modelData[3])panel.preview=-1
                }
            }
        }
        // The inlaid pin follows the hour setting, including keyboard turns.
        Rectangle {
            x:[363,146,508,464][glass.world.hour]-6
            y:[228,214,214,25][glass.world.hour]-6
            width:13;height:13;radius:6.5
            border.width:2;border.color:"#fff7ce";color:"#ffba58"
            visible:glass.active
            Behavior on x {enabled:glass.world.turnPages && !glass.world.still;NumberAnimation{duration:270;easing.type:Easing.InOutCubic}}
            Behavior on y {enabled:glass.world.turnPages && !glass.world.still;NumberAnimation{duration:270;easing.type:Easing.InOutCubic}}
        }
        property int preview:-1
        MouseArea {
            x:35;y:151;width:parent.width-70;height:83
            cursorShape:pressed?Qt.ClosedHandCursor:Qt.OpenHandCursor
            property real start:0
            onPressed:event=>{start=mapToItem(glass,event.x,event.y).x}
            onReleased:event=>{
                const delta=mapToItem(glass,event.x,event.y).x-start
                if(Math.abs(delta)>43)glass.move(delta<0)
            }
        }
        Caps {
            x:181;width:358;y:233;height:40;font.pixelSize:24
            text:panel.preview>=0 && glass.active?glass.times[panel.preview]:"The weather glass"
        }
        Switch {
            x:49;y:234;width:141;height:38
            text:glass.book.toLeft?"Right   →":"←   Left"
            onTouch:glass.move(!glass.book.toLeft)
        }
        Switch {
            x:532;y:234;width:137;height:38
            text:"I  ·  Lamp"
            onTouch:glass.world.chapter("lamplight")
        }
        Column {
            x:57;y:276;spacing:3
            Repeater {
                model:3
                RowSeat {
                    id:row
                    required property int index
                    number:index;enabled:glass.active
                    height:80
                    readonly property var picks:index===0?glass.times:index===1?glass.skies:["55%","70%","100%"]
                    readonly property int mark:index===0?glass.world.hour:index===1?glass.world.weather:glass.sizes.indexOf(glass.world.scale3D)
                    Lettering {
                        x:30;y:2;height:34;width:227
                        text:["Hour of the day","Weather","Detail"][row.number]
                        color:row.enabled?glass.cream:glass.dim
                    }
                    Lettering {
                        x:254;y:2;height:34;width:334
                        color:row.lit?glass.gold:glass.silver
                        horizontalAlignment:Text.AlignRight
                        font.pixelSize:22
                        text:!row.enabled?"Wake the study":row.number===0?
                             (glass.world.hour===0?Qt.formatDateTime(glass.world.clockDate,"h:mm AP"):"In the study"):
                             row.number===1?(glass.world.skyPhase || glass.world.skyState):"Render scale"
                    }
                    Row {
                        x:26;y:38;spacing:4
                        Repeater {
                            model:row.picks
                            Switch {
                                required property int index
                                required property string modelData
                                width:(560-4*(row.picks.length-1))/row.picks.length;height:36
                                text:modelData;selected:row.enabled && row.mark===index
                                onTouch:glass.choose(row.number,index)
                            }
                        }
                    }
                }
            }
            Repeater {
                model:[
                    ["Hints and bookmark",glass.world.hints?"On":"Off"],
                    ["Stars of the Roads",glass.world.showStars?"On":"Off"],
                    ["Turn the pages",glass.world.turnPages?"On":"Off"],
                    ["Sound of the valley","V  ·  Sound"],
                    ["Return to your place","S  ·  Study"]
                ]
                RowSeat {
                    id:line
                    required property int index
                    required property var modelData
                    number:3+index;height:50
                    enabled:index>0 || glass.active
                    Lettering {
                        x:30;width:357;height:parent.height;text:line.modelData[0]
                        color:!line.enabled?glass.dim:line.lit?glass.gold:glass.cream
                    }
                    Caps {
                        x:376;width:210;height:parent.height
                        horizontalAlignment:Text.AlignRight
                        color:!line.enabled?glass.dim:line.lit?glass.gold:glass.silver
                        text:line.enabled?line.modelData[1]:"Wake the study"
                    }
                }
            }
        }
        Row {
            x:54;y:796;spacing:4
            Switch {width:173;height:40;text:"/  ·  Search";onTouch:glass.world.chapter("find")}
            Switch {width:235;height:40;text:"L  ·  Landscape";onTouch:glass.world.chapter("realms")}
            Switch {width:196;height:40;text:"Esc  ·  Return";onTouch:glass.world.back()}
        }
    }
}
