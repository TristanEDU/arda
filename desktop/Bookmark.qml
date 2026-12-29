import QtQuick

// The cover rests in the outer margin. No title, clipboard or notification
// text is read to populate it. The native client always keeps the keyboard.
Item {
    id:leaf
    readonly property var host:parent
    readonly property var world:host.book
    readonly property color ink:"#302014"
    readonly property color wine:"#762519"
    readonly property color green:"#19483c"
    readonly property color gold:"#855628"
    readonly property var alert:!world.quiet?world.agentRows.find(a=>a.target && ["approval","error"].includes(a.task)):null
    readonly property var working:world.agentRows.filter(a=>a.target && a.task==="running").length
    readonly property string home:world.roads[world.current-1]??("Workspace "+world.current)
    readonly property bool canBind:!!world.reading.open && world.current===world.reading.here &&
            !world.reading.full && !!world.reading.crowded && !world.reading.beside
    property bool shown:false
    function choose(action) {
        const book=world
        const parentHost=host
        const request=alert
        if(book.hiddenForLock || book.council)return
        if(action==="mute"){
            if(book.live)book.tell("mute")
            else book.chapter("mix")
            return
        }
        if(action==="together" && canBind)book.openBinding()
        else if(action==="study")book.study()
        else if(action==="istari" && request && book.windows.includes(request.target))book.visitAgent(request)
        else if(action==="resume")book.returnWork()
        else book.chapter(action)
        // The host closes on chapter or workspace change. A visit to the
        // already active agent still needs to fold the card.
        parentHost.dismiss()
    }
    Component.onCompleted:shown=true
    Item {
        id:card
        anchors.verticalCenter:parent.verticalCenter
        width:336;height:504
        x:leaf.shown?0:-314
        opacity:leaf.shown?1:.21
        Behavior on x {enabled:!leaf.world.still; NumberAnimation {duration:173;easing.type:Easing.OutCubic}}
        Behavior on opacity {enabled:!leaf.world.still;NumberAnimation {duration:113}}
        Image {
            anchors.fill:parent;source:"file://"+leaf.world.project+"/art/bookmark.png"
            sourceSize.width:680;smooth:true;mipmap:true
        }
        // The sun and hanging lamp are one control. Only successful
        // changes at the compositor can change the illumination.
        Item {
            // Only the painting changes. The corner mounts and red
            // binding remain those on the original manuscript.
            x:21;y:10;width:294;height:119;clip:true
            Image {
                x:-21;y:-10;width:336;height:504
                source:"file://"+leaf.world.project+"/desktop/nightfall.png"
                sourceSize.width:680;smooth:true;mipmap:true
                opacity:leaf.world.lampOn?1:0
                Behavior on opacity {enabled:!leaf.world.still;NumberAnimation {duration:289;easing.type:Easing.InOutQuad}}
            }
        }
        Item {
            id:ridge
            x:24;y:10;width:288;height:119
            readonly property string legend:leaf.world.lampBusy?"Turning the wick":
                leaf.world.lampOn?"Restore original colors":leaf.world.lampState==="day"?
                "Warm all displays":leaf.world.lampState==="other"?"Display filter in use":"Check reading light"
            Item {
                y:80;height:29
                anchors.horizontalCenter:parent.horizontalCenter
                width:wickText.implicitWidth+59
                Canvas {
                    anchors.fill:parent
                    property color silk:wick.containsMouse?"#6b291b":"#142e2b"
                    onSilkChanged:requestPaint()
                    onWidthChanged:requestPaint()
                    onPaint:{
                        const c=getContext("2d")
                        const w=width,h=height
                        c.clearRect(0,0,w,h)
                        c.fillStyle=silk
                        c.lineWidth=1
                        c.strokeStyle="#d8b478"
                        c.beginPath()
                        c.moveTo(1,5);c.lineTo(21,3)
                        c.quadraticCurveTo(w*.5,0,w-21,3)
                        c.lineTo(w-1,5);c.lineTo(w-10,h*.5);c.lineTo(w-2,h-2)
                        c.lineTo(w-18,h-4);c.quadraticCurveTo(w*.5,h,18,h-4)
                        c.lineTo(2,h-2);c.lineTo(10,h*.5)
                        c.closePath();c.fill();c.stroke()
                        c.strokeStyle="#73efce90"
                        c.beginPath()
                        c.moveTo(7,7);c.quadraticCurveTo(w*.5,1,w-7,7)
                        c.moveTo(11,h-6);c.quadraticCurveTo(w*.5,h,w-11,h-6)
                        c.stroke()
                    }
                }
                Text {
                    id:wickText;anchors.centerIn:parent
                    text:ridge.legend
                    color:"#ffedc1"
                    font.family:leaf.host.letters;font.pixelSize:15;font.weight:Font.DemiBold
                    textFormat:Text.PlainText
                }
                Repeater {
                    model:2
                    Rectangle {
                        required property int index
                        width:4.5;height:4.5;rotation:45;color:"#e6b96c"
                        anchors.verticalCenter:parent.verticalCenter
                        x:index===0?15:parent.width-19.5
                    }
                }
            }
            MouseArea {
                id:wick;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor
                onClicked:leaf.world.edgeLamp()
            }
        }
        component Hand: Text {
            textFormat:Text.PlainText
            font.family:leaf.host.letters;font.pixelSize:17
            color:leaf.ink;elide:Text.ElideRight
            verticalAlignment:Text.AlignVCenter
        }
        component Link: Hand {
            id:line
            property string action
            width:276;x:30;height:31
            color:hit.containsMouse?leaf.wine:leaf.green
            font.underline:hit.containsMouse
            horizontalAlignment:Text.AlignHCenter
            MouseArea {
                id:hit;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor
                onClicked:leaf.choose(line.action)
            }
        }
        component Divider: Item {
            x:37;width:262;height:8
            Rectangle {anchors.verticalCenter:parent.verticalCenter;width:parent.width;height:1;color:"#62865922"}
            Rectangle {width:6;height:6;anchors.centerIn:parent;rotation:45;color:leaf.wine}
        }
        Link {
            y:124;height:38;action:"roads";text:leaf.home
            font.family:leaf.host.face;font.pixelSize:23;font.letterSpacing:.66
        }
        Link {y:160;height:29;action:"days";font.pixelSize:18;text:Qt.formatDateTime(leaf.world.clockDate,"ddd d MMM    ·    h:mm AP")}
        Divider {y:191}
        component Line: Item {
            id:row
            required property int mark
            required property string name
            required property string detail
            required property string action
            property bool accent:false
            x:30;width:276;height:55
            Rectangle {anchors.fill:parent;radius:6;color:"#1a713e20";visible:link.containsMouse}
            Image {
                x:4;y:4;width:46;height:46;fillMode:Image.PreserveAspectFit
                source:"file://"+leaf.world.project+"/art/household.png"
                sourceClipRect:Qt.rect(512*(row.mark%3),512*Math.floor(row.mark/3),512,512)
                smooth:true;mipmap:true
            }
            Hand {
                x:59;y:4;width:parent.width-64;height:25
                font.family:leaf.host.face;font.pixelSize:16;font.letterSpacing:.36
                text:row.name;color:row.accent||link.containsMouse?leaf.wine:leaf.green
            }
            Hand {x:59;y:27;width:parent.width-64;height:24;font.pixelSize:16;text:row.detail}
            MouseArea {
                id:link;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor
                onClicked:leaf.choose(row.action)
            }
        }
        Line {
            y:201;mark:4;action:leaf.world.realWindows || !leaf.world.windows.length?"study":"resume"
            name:action==="study"?"The Study":"Return to work"
            detail:action==="resume"?"Most recent window":leaf.world.realWindows?"Visit your last position":"Enter and look around"
        }
        Line {
            y:256;mark:2;action:"istari";accent:!!leaf.alert
            name:leaf.alert?leaf.alert.label:"The Istari"
            detail:leaf.alert?(leaf.alert.task==="approval"?"Needs approval":"Error")+"   ·   Return":
                    leaf.working&&!leaf.world.quiet?leaf.working+" running   ·   Visit agents":"Agents and usage"
        }
        Line {
            y:311;mark:5;action:"letters";name:"Letters"
            detail:leaf.world.quiet?"Do Not Disturb":!leaf.world.notificationReady?"Open history":
                    leaf.world.letters?leaf.world.letters+" unread":"No unread letters"
        }
        Line {
            y:366;mark:0;action:"mute";name:"World sound"
            detail:!leaf.world.live?"Open world mixer":leaf.world.muted?"Muted   ·   Restore sound":leaf.world.levels[0]+"%   ·   Mute the study"
        }
        Divider {y:424}
        Link {
            y:435;height:34;action:"council"
            width:leaf.canBind?133:276
            text:leaf.canBind?"The Council":"The Council    ·    Super + R"
            font.pixelSize:18;font.bold:true
        }
        Rectangle {x:167;y:442;width:1;height:21;visible:leaf.canBind;color:"#86966427"}
        Link {
            x:172;y:435;width:134;height:34;action:"together";visible:leaf.canBind
            text:"Side by side";font.bold:true;font.pixelSize:18
        }
    }
}
