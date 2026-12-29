import QtQuick

// The stone looks at one real client. The slate at its side keeps all
// destinations visible, with no terminal contents or account details.
Item {
    id:glass
    readonly property var world:gateway.world
    readonly property bool painted:plinth.status===Image.Ready
    readonly property bool moving:visible && world.turnPages && !world.still && !world.hiddenForLock && !world.quiet
    readonly property var chosen:world.agentRows[roster.currentIndex]??null
    readonly property string kind:chosen?.task??"unknown"
    readonly property color gold:"#ffd38c"
    readonly property color light:"#fff7bd"
    readonly property color ivory:"#fff2dc"
    readonly property color silver:"#c3cfeb"
    readonly property color glint:tint(kind)
    readonly property bool call:["approval","error"].includes(kind)
    function tint(key){
        return ({approval:"#ffb461",error:"#ff9076",running:"#83e1ed",finished:"#b4e995"})[key]??"#cad1e4"
    }
    function signalName(a){return gateway.agentStates[a?.task]??"No task signal"}
    function destination(a){
        if(a?.target)return "Return to window"
        return a?.installed?"Open agent":"Usage panel"
    }
    function visit(a){
        if(a)world.visitAgent(a)
        else world.launch(0)
    }
    Image {
        id:plinth;anchors.fill:parent;smooth:true;mipmap:true
        source:"file://"+world.project+"/art/starglass.png"
    }
    component Word:Text {
        textFormat:Text.PlainText
        color:glass.ivory
        font.family:gateway.bodyFace;font.pixelSize:26
        verticalAlignment:Text.AlignVCenter
        style:Text.Raised;styleColor:"#d4050109"
        elide:Text.ElideRight
    }
    component Name:Word {
        font.family:gateway.face
        font.pixelSize:21;font.letterSpacing:1.3
        horizontalAlignment:Text.AlignHCenter
        color:glass.gold
    }
    component Rule:Rectangle {
        height:1
        gradient:Gradient {
            orientation:Gradient.Horizontal
            GradientStop {position:0;color:"#00646379"}
            GradientStop {position:.16;color:"#99695746"}
            GradientStop {position:.5;color:"#b0a08153"}
            GradientStop {position:.84;color:"#99695746"}
            GradientStop {position:1;color:"#00646379"}
        }
    }
    component Seal:Canvas {
        id:medal
        required property int ordinal
        property url atlas:"file://"+world.project+"/art/guild.png"
        function showSeal(){
            if(!visible || !available)return
            if(!isImageLoaded(atlas))loadImage(atlas)
            else requestPaint()
        }
        onVisibleChanged:showSeal()
        onAvailableChanged:showSeal()
        onOrdinalChanged:if(visible)requestPaint()
        onImageLoaded:requestPaint()
        onPaint:{
            if(!isImageLoaded(atlas))return
            const ctx=getContext("2d"), unit=1254/4
            ctx.clearRect(0,0,width,height)
            ctx.save()
            ctx.beginPath();ctx.arc(width*.5,height*.5,width*.49,0,2*Math.PI)
            ctx.clip()
            ctx.drawImage(atlas,(ordinal%4)*unit,Math.floor(ordinal/4)*unit,unit,unit,0,0,width,height)
            ctx.restore()
        }
    }

    // The jewel responds to a real change of state. Its halo is still in
    // quiet hours. No state is inferred from the mere presence of a window.
    Item {
        id:stone
        x:137;y:122;width:552;height:552
        property real breathe:0
        SequentialAnimation on breathe {
            running:glass.moving && glass.call;loops:Animation.Infinite
            NumberAnimation {from:0;to:1;duration:1460;easing.type:Easing.InOutSine}
            NumberAnimation {to:0;duration:1610;easing.type:Easing.InOutSine}
        }
        Repeater {
            model:5
            Rectangle {
                required property int index
                anchors.centerIn:parent
                width:parent.width-index*6;height:width;radius:width/2
                color:"transparent";border.color:glass.glint;border.width:index===0?2:6
                visible:glass.chosen!==null
                opacity:(glass.call?.66+.25*(glass.moving?stone.breathe:0):touch.containsMouse?.57:.19)/(index*2+1)
            }
        }
        // A small drifting constellation around the selected seal. Stars
        // light in order across the arc with the highest reported usage.
        Item {
            id:track
            x:212;y:246
            visible:!!glass.chosen
            property real travel:0
            function refresh(){
                if(glass.moving)lightUp.restart()
                else travel=0
            }
            Connections {
                target:glass
                function onKindChanged(){track.refresh()}
            }
            Connections {
                target:roster
                function onCurrentIndexChanged(){track.refresh()}
            }
            NumberAnimation {
                id:lightUp;target:track;property:"travel";from:1;to:0
                duration:520;easing.type:Easing.OutCubic
            }
            Repeater {
                model:21
                Rectangle {
                    required property int index
                    readonly property real bearing:(130+index*13+15*track.travel)*Math.PI/180
                    readonly property bool known:(glass.chosen?.used??-1)>=0
                    readonly property bool bright:known && (glass.chosen?.used??-1)>0 && index<=(glass.chosen?.used??-1)/5
                    x:Math.cos(bearing)*115-width/2
                    y:Math.sin(bearing)*115-height/2
                    width:index%5===0?10:5;height:width;rotation:45
                    color:bright?glass.glint:"#050b19"
                    border.color:known?glass.glint:glass.gold
                    opacity:known?1:.56
                }
            }
            Seal {
                x:-87;y:-87;width:174;height:174
                ordinal:glass.world.emblem(glass.chosen?.id??"")
                opacity:.86-.62*track.travel
            }
        }
        Rectangle {
            x:68;y:365;width:416;height:115
            gradient:Gradient {
                orientation:Gradient.Horizontal
                GradientStop {position:0;color:"#00060614"}
                GradientStop {position:.21;color:"#ab040612"}
                GradientStop {position:.8;color:"#ab050819"}
                GradientStop {position:1;color:"#00060614"}
            }
        }
        Word {
            x:73;y:363;width:405;height:58;font.pixelSize:37
            horizontalAlignment:Text.AlignHCenter
            text:glass.chosen?.label??"All agents"
            font.underline:touch.containsMouse
        }
        Name {
            x:76;y:417;width:400;height:38
            font.pixelSize:20;color:glass.glint
            text:glass.chosen?glass.destination(glass.chosen):"Usage and accounts"
        }
        MouseArea {
            id:touch;anchors.fill:parent;hoverEnabled:true
            containmentMask:QtObject {
                function contains(point:point):bool {
                    return Math.pow(point.x-276,2)+Math.pow(point.y-276,2)<=276*276
                }
            }
            cursorShape:Qt.PointingHandCursor
            onWheel:e=>{if(e.angleDelta.y){roster.pick(e.angleDelta.y>0?-1:1);e.accepted=true}}
            onClicked:glass.visit(glass.chosen)
        }
    }
    Rectangle {
        x:401;y:674;width:39;height:59;radius:20
        visible:glass.kind!=="unknown"
        gradient:Gradient {
            GradientStop {position:0;color:"#00091018"}
            GradientStop {position:.5;color:"#34041019"}
            GradientStop {position:.79;color:glass.glint}
            GradientStop {position:1;color:"#00091018"}
        }
        opacity:glass.call?.80:.55
        Rectangle {
            x:15;y:37;width:10;height:10;rotation:45
            color:glass.ivory
        }
    }
    Item {
        id:slate
        x:842;y:50;width:764;height:735
        Name {
            x:0;width:558;height:72;horizontalAlignment:Text.AlignLeft
            text:"The Istari";font.pixelSize:49;color:glass.ivory
        }
        Name {
            x:531;y:11;width:218;height:53
            text:world.fromStudy==="istari"?"Esc  ·  Close":"Esc  ·  Return"
            color:away.containsMouse?glass.light:glass.gold;font.underline:away.containsMouse
            MouseArea {
                id:away;anchors.fill:parent;hoverEnabled:true
                cursorShape:Qt.PointingHandCursor;onClicked:world.back()
            }
        }
        Word {
            y:76;width:parent.width;height:42;font.pixelSize:23;color:glass.silver
            text:glass.chosen?"↑ ↓    Choose      ·      Enter    Open":"No recent records"
        }
        Word {
            x:505;y:76;width:228;height:42;font.pixelSize:23;color:glass.silver
            text:glass.chosen?"Highest usage":""
            horizontalAlignment:Text.AlignRight
        }
        Rule {y:120;width:parent.width}
        Item {
            visible:!glass.chosen
            x:63;y:189;width:620;height:340
            Name {
                y:33;width:parent.width;height:82;font.pixelSize:33
                text:"The seeing stone"
            }
            Word {
                y:131;width:parent.width;height:135
                horizontalAlignment:Text.AlignHCenter
                font.pixelSize:28;color:glass.silver
                text:"Open All agents for accounts and local models.\nYour agents will appear here as the system\nreports their windows or usage."
            }
            MouseArea {anchors.fill:parent;cursorShape:Qt.PointingHandCursor;onClicked:world.launch(0)}
        }
        ListView {
            id:watch
            y:135;width:parent.width;height:482;clip:true
            boundsBehavior:Flickable.StopAtBounds
            model:glass.world.agentRows
            currentIndex:roster.currentIndex
            highlightMoveDuration:0;highlightResizeDuration:0
            delegate:Item {
                id:row
                required property var modelData
                required property int index
                readonly property bool chosen:index===roster.currentIndex
                readonly property bool current:chosen || choose.containsMouse
                readonly property color tone:glass.tint(modelData.task)
                readonly property string site:modelData.target?world.spaceOf(modelData.target):""
                width:watch.width;height:116
                Rectangle {
                    x:0;y:2;width:parent.width;height:111
                    visible:row.current
                    gradient:Gradient {
                        orientation:Gradient.Horizontal
                        GradientStop {position:0;color:"#00688895"}
                        GradientStop {position:.24;color:"#37688895"}
                        GradientStop {position:.77;color:"#21688895"}
                        GradientStop {position:1;color:"#00688895"}
                    }
                }
                Seal {
                    x:10;y:17;width:78;height:78
                    ordinal:glass.world.emblem(row.modelData.id)
                }
                Word {
                    x:110;y:7;width:451;height:51;font.pixelSize:34
                    text:row.modelData.label
                    color:row.current?glass.light:glass.ivory
                    font.underline:choose.containsMouse
                }
                Word {
                    x:563;y:12;width:169;height:42
                    horizontalAlignment:Text.AlignRight
                    text:row.modelData.used<0?"Unknown":row.modelData.used+"%"
                    color:row.modelData.used>=90?"#ffb193":glass.gold
                }
                Word {
                    x:111;y:55;width:274;height:38;font.pixelSize:24
                    text:glass.signalName(row.modelData);color:row.tone
                }
                Word {
                    x:391;y:55;width:350;height:38;font.pixelSize:23
                    color:glass.silver;horizontalAlignment:Text.AlignRight
                    text:row.site && !row.modelData.label.endsWith(row.site)?row.site:glass.destination(row.modelData)
                }
                Rectangle {
                    x:111;y:100;width:630;height:2
                    color:"#41556174";visible:row.modelData.used>=0
                    Rectangle {
                        width:parent.width*Math.max(0,row.modelData.used)/100;height:3
                        color:row.modelData.used>=90?"#ff9d74":row.tone
                    }
                }
                MouseArea {
                    id:choose;anchors.fill:parent;hoverEnabled:true
                    cursorShape:Qt.PointingHandCursor
                    onClicked:glass.visit(row.modelData)
                }
            }
        }
        Rectangle {
            visible:watch.contentHeight>watch.height+1
            x:756;y:watch.y;width:4;height:watch.height
            color:"#514b5060"
            Rectangle {
                y:watch.visibleArea.yPosition*parent.height
                height:watch.visibleArea.heightRatio*parent.height;width:parent.width;color:glass.gold
            }
        }
        Rule {y:633;width:parent.width}
        Item {
            y:646;width:parent.width;height:90
            Word {
                y:1;width:492;height:42;text:"All agents";font.pixelSize:33
                color:registry.containsMouse?glass.light:glass.ivory
                font.underline:registry.containsMouse
            }
            Word {y:44;width:518;height:38;text:"Usage, accounts and local models";color:glass.silver;font.pixelSize:24}
            Name {x:492;y:11;width:249;height:55;horizontalAlignment:Text.AlignRight;text:"Super  Ctrl  X";font.pixelSize:20}
            MouseArea {id:registry;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor;onClicked:world.launch(0)}
        }
    }
    Waymarks {entry:gateway;x:71;y:816;width:1404;fontSize:20}
}
