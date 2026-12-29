import QtQuick

// A narrow lacquer panel beside the active document. The Council still
// owns the keys, the TextInput, the selected clients and every action.
Item {
    id:hand
    readonly property var world:ledger.world
    readonly property color gold:"#ffda93"
    readonly property color ivory:"#fff1d5"
    readonly property color sage:"#d8ecda"
    readonly property color silver:"#bdd7ca"
    readonly property bool painted:illumination.status===Image.Ready
    readonly property bool council:ledger.page==="council"
    readonly property bool desk:ledger.page==="deskwork"
    readonly property bool finding:ledger.page==="find"
    readonly property bool move:world.turnPages && !world.still
    readonly property bool busy:desk && world.deskWaiting
    readonly property var entry:desk && world.reading.open?world.placedWindow():null
    readonly property real ratio:Math.min(height*.93/840,width*.427/560,1.84)
    property alias field:writing
    readonly property bool showingNames:indexEdge.drawn
    function chapter(title){
        if(!busy)world.chapter(title)
    }
    function pick(index,menu){
        if(!visible || index<0 || index>=menu.count)return
        menu.positionViewAtIndex(index,ListView.Contain)
    }
    component Pen:Text {
        font.family:ledger.bodyFace
        color:hand.ivory
        font.pixelSize:22
        textFormat:Text.PlainText
        elide:Text.ElideRight
        verticalAlignment:Text.AlignVCenter
        renderType:Text.QtRendering
    }
    component Scored:Rectangle {
        x:50;width:460;height:1
        color:"#9fbd9451"
        Rectangle {anchors.centerIn:parent;width:6;height:6;rotation:45;color:"#e2ba71"}
    }
    component Inscription:Item {
        id:inscription
        required property string label
        property string keyName:""
        property int size:21
        property bool central:false
        signal select()
        opacity:enabled?1:.38
        Rectangle {
            anchors.fill:parent;anchors.margins:1;radius:6
            color:tap.pressed?"#61697945":tap.containsMouse?"#4557846c":"transparent"
        }
        Pen {
            x:6;width:parent.width-12;height:parent.height
            text:inscription.keyName?(inscription.keyName+"   ·   "+inscription.label):inscription.label
            horizontalAlignment:inscription.central?Text.AlignHCenter:Text.AlignLeft
            color:tap.containsMouse?hand.gold:hand.sage
            font.pixelSize:inscription.size
            font.underline:tap.containsMouse
        }
        MouseArea {
            id:tap;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor
            onClicked:inscription.select()
        }
    }
    // A window belongs to a place on the map. Only use an illustration
    // when Hyprland identifies its settlement. A closing window can
    // already have lost this association while it leaves the list.
    component Line:Item {
        id:line
        required property string heading
        property string detail:""
        property string mark:""
        property var client:null
        property bool same:false
        readonly property int site:client?world.roads.indexOf(world.spaceOf(client)):-1
        readonly property bool alone:height>112 && site>=0
        readonly property int inset:site<0?29:town.x+town.width+13
        readonly property int jump:detail?Math.floor((height-60)/2):0
        property bool selected:false
        property bool hot:selected || tap.containsMouse
        signal select()
        Rectangle {
            x:0;y:1;width:parent.width;height:parent.height-2;radius:6
            color:tap.pressed?"#6f5c8d6f":line.selected?"#9374451b":tap.containsMouse?"#52599a86":"transparent"
        }
        Rectangle {
            width:8;height:8;x:9;anchors.verticalCenter:parent.verticalCenter
            visible:line.site<0
            color:line.hot?hand.gold:"transparent"
            border.width:1;border.color:line.hot?hand.gold:"#c39852"
            rotation:45
        }
        Image {
            id:town
            visible:line.site>=0 && !line.same
            source:visible?"file://"+world.project+"/art/places.png":""
            sourceClipRect:visible?Qt.rect((line.site%4)*362+3,Math.floor(line.site/4)*362+3,356,350):Qt.rect(0,0,0,0)
            x:8;anchors.verticalCenter:parent.verticalCenter
            width:Math.min(142,parent.height-9);height:width
            fillMode:Image.PreserveAspectFit
            smooth:true;mipmap:true;asynchronous:true
        }
        Item {
            visible:line.site>=0 && line.same
            x:town.x;width:town.width;height:parent.height
            Rectangle {x:parent.width*.5;y:0;width:1;height:parent.height*.5;color:"#9b875f"}
            Rectangle {x:parent.width*.5;y:parent.height*.5;height:1;width:parent.width*.3;color:"#9b875f"}
            Rectangle {
                width:8;height:8;anchors.centerIn:parent;rotation:45
                border.color:hand.gold;color:line.hot?hand.gold:"#0d1d17"
            }
        }
        Pen {
            x:line.inset;y:2+line.jump;width:parent.width-x-8-(line.mark?key.width+6:0)
            height:line.detail?33:parent.height-4
            color:line.hot?hand.gold:hand.ivory
            text:line.heading
            font.pixelSize:line.alone?26:23;font.underline:tap.containsMouse
        }
        Pen {
            x:line.inset+1;y:33+line.jump;width:parent.width-x-9;height:25
            font.pixelSize:line.alone?21:18;color:hand.sage
            text:line.detail;visible:!!line.detail
        }
        Pen {
            id:key;anchors.right:parent.right;anchors.rightMargin:10
            y:2+line.jump;height:line.detail?33:parent.height-4
            text:line.mark;font.pixelSize:18;color:hand.gold
        }
        MouseArea {
            id:tap;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor
            onClicked:line.select()
        }
    }
    component Lines:ListView {
        id:stack
        x:48;width:464
        clip:true;boundsBehavior:Flickable.StopAtBounds
        highlightMoveDuration:0;highlightResizeDuration:0
        keyNavigationEnabled:false
        Rectangle {
            parent:stack
            visible:parent.contentHeight>parent.height
            width:3;height:Math.max(10,parent.visibleArea.heightRatio*parent.height)
            anchors.right:parent.right
            y:parent.visibleArea.yPosition*parent.height
            color:"#bbdcad5c";radius:2
        }
    }
    Item {
        id:panel
        width:560;height:840
        x:edge.position
        y:Math.round((parent.height-height*hand.ratio)*.5)
        transformOrigin:Item.TopLeft
        scale:hand.ratio
        transform:Rotation {
            id:joint
            origin.x:12;origin.y:410;axis {x:0;y:1;z:0}
            angle:0
        }
        NumberAnimation {
            id:turn;target:joint;property:"angle"
            from:11;to:0;easing.type:Easing.OutCubic;duration:145
        }
        Connections {
            target:hand
            function onVisibleChanged(){
                if(hand.visible && hand.move)turn.restart()
                else {turn.stop();joint.angle=0}
                if(hand.visible)Qt.callLater(()=>hand.pick(windows.currentIndex,windows))
            }
        }
        Repeater {
            model:15
            Rectangle {
                required property int index
                width:panel.width-7+index*2.65;height:panel.height-8+index*2.6
                radius:12+index;x:2-index*1.78;y:10-index*1.31
                color:"#120d0a06"
            }
        }
        MouseArea {anchors.fill:parent}
        // A thumb on the edge pulls out the index. The letter, name
        // and the space between them all belong to the same page.
        Item {
            id:indexEdge
            readonly property bool drawn:!hand.busy && (pointer.hovered || ledger.sealedRibbon>=0)
            width:drawn?247:64;height:642
            x:edge.dockedLeft?panel.width:-width;y:123;clip:true
            enabled:!hand.busy
            opacity:enabled?1:.42
            HoverHandler {id:pointer}
            Rectangle {
                visible:indexEdge.width>203
                x:edge.dockedLeft?-17:9;y:487;height:31;width:254;radius:8
                color:"#ed20150e"
                Pen {
                    anchors.fill:parent;anchors.rightMargin:edge.dockedLeft?0:20;anchors.leftMargin:edge.dockedLeft?20:0
                    color:"#f5dba7";font.pixelSize:18
                    text:"Right-click to mark"
                    horizontalAlignment:Text.AlignHCenter
                }
            }
            Behavior on width {
                enabled:hand.move
                NumberAnimation {duration:136;easing.type:Easing.OutCubic}
            }
            Repeater {
                model:[
                    ["R","The Roads","roads",0],["A","The Istari","istari",2],
                    ["H","Household","house",3],["V","World sound","mix",1],
                    ["L","Light & landscape","realms",0],["W","Study settings","settings",2],
                    ["Y","Book of Days","days",3],["I","Reading light","lamplight",1],
                    ["F1",world.leaves[world.ribbons[0]],"",4],["F2",world.leaves[world.ribbons[1]],"",5]
                ]
                Item {
                    id:tag
                    required property var modelData
                    required property int index
                    readonly property bool silk:index>7
                    readonly property bool marked:silk && ledger.sealedRibbon===index-8
                    readonly property bool urgent:index===1 && world.needsHelp
                    readonly property bool near:tab.containsMouse || marked
                    readonly property int stock:urgent?4:modelData[3]
                    readonly property int start:[24,231,434,637,844,1048][stock]
                    readonly property color lettering:index===9?"#331707":near?"#ffefc6":"#f5dba7"
                    x:edge.dockedLeft?indexEdge.width-width-(near?0:3):(near?0:3)
                    y:2+index*61+(silk?32:0)
                    width:259;height:54
                    Rectangle {
                        x:3;y:6;width:254;height:51;radius:17;color:"#650b0705"
                    }
                    Image {
                        anchors.fill:parent
                        mirror:edge.dockedLeft
                        source:"file://"+world.project+"/desktop/thumbs.png"
                        sourceClipRect:Qt.rect(0,tag.start,1254,197)
                        smooth:true;mipmap:true
                    }
                    Pen {
                        x:edge.dockedLeft?202:7;width:50;height:54
                        text:tag.modelData[0];horizontalAlignment:Text.AlignHCenter
                        font.family:ledger.face;font.pixelSize:tag.silk?19:23
                        color:tag.lettering
                        font.bold:tag.silk
                    }
                    Pen {
                        visible:indexEdge.width>70
                        x:edge.dockedLeft?24:71;y:0;height:54;width:164
                        font.pixelSize:tag.silk && (tag.marked || tag.near)?18:20
                        text:tag.marked?"Marked   ·   "+tag.modelData[0]:tag.urgent?"Needs attention":tag.modelData[1]
                        color:tag.lettering;font.underline:tag.near
                        font.weight:tag.silk?Font.DemiBold:Font.Normal
                    }
                    MouseArea {
                        id:tab;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor
                        acceptedButtons:tag.silk?Qt.LeftButton|Qt.RightButton:Qt.LeftButton
                        onClicked:e=>{
                            if(tag.silk)ledger.ribbon(tag.index-8,e.button===Qt.RightButton || !!(e.modifiers&Qt.ShiftModifier))
                            else hand.chapter(tag.modelData[2])
                        }
                    }
                }
            }
        }
        Image {
            id:illumination
            anchors.fill:parent
            source:"file://"+world.project+"/desktop/lacquer.png"
            sourceSize:Qt.size(1024,1536)
            asynchronous:true;smooth:true;mipmap:true
        }
        Pen {
            x:51;y:210;width:458;height:47
            font.family:ledger.face;font.pixelSize:30;font.letterSpacing:1.1
            color:hand.gold;horizontalAlignment:Text.AlignHCenter
            text:hand.council?"The Council":hand.desk?"The Writing Desk":"Find"
        }
        PageGrip {
            id:edge
            width:panel.width;height:panel.height
            titleY:211;folio:ledger;plane:hand;onDark:true
            enabled:!hand.busy
            turning:hand.move
        }
        Scored {y:257}
        Item {
            anchors.fill:parent;visible:hand.council
            Pen {
                x:50;y:328;width:460;height:48;text:"No open windows"
                horizontalAlignment:Text.AlignHCenter;visible:!windows.count
            }
            Lines {
                id:windows
                y:267;height:195
                model:visible?world.windows:[]
                currentIndex:ledger.windowChoice?world.windows.indexOf(ledger.windowChoice):-1
                onCurrentIndexChanged:hand.pick(currentIndex,windows)
                delegate:Line {
                    required property var modelData
                    required property int index
                    width:windows.width-5;height:windows.count===1?160:windows.count===2?95:65
                    client:modelData
                    same:index>0 && index*height>windows.contentY+1 &&
                         world.spaceOf(world.windows[index-1])===world.spaceOf(modelData)
                    heading:modelData?world.windowTitle(modelData):"Window closed"
                    detail:modelData?world.windowPlace(modelData):""
                    selected:ledger.windowChoice!==null && ledger.windowChoice===modelData
                    mark:selected?"Enter":""
                    onSelect:world.bring(modelData)
                }
            }
            Pen {
                x:51;y:427;width:458;height:35
                visible:windows.count===1 && !ledger.windowChoice
                font.pixelSize:18;color:hand.silver
                horizontalAlignment:Text.AlignHCenter
                text:"↓  then  Enter    ·    Return to work"
            }
            Scored {y:469}
            Row {
                x:50;y:473
                Inscription {width:142;height:48;central:true;keyName:"D";label:world.reading.open?"At desk":"Desk";onSelect:hand.chapter("deskwork")}
                Inscription {width:151;height:48;central:true;keyName:"J";label:"Drawer";onSelect:world.action("drawer")}
                Inscription {width:167;height:48;central:true;keyName:"G";label:"Satchel";onSelect:world.action("satchel")}
            }
            Scored {y:525}
            Grid {
                x:49;y:537;columns:2;columnSpacing:9
                Repeater {
                    model:ledger.quick
                    Inscription {
                        required property var modelData
                        width:227;height:46;size:21
                        keyName:modelData[0]==="apps" && ledger.windowChoice?"":modelData[2]
                        label:modelData[1]
                        onSelect:world.action(modelData[0])
                    }
                }
            }
        }
        Item {
            visible:hand.finding;anchors.fill:parent
            Pen {
                x:58;y:271;width:442;height:49
                visible:!ledger.query
                text:"Find an application, window or action"
                color:hand.silver
            }
            Item {id:writing;x:58;y:271;width:442;height:49}
            Rectangle {x:54;y:320;width:452;height:1;color:hand.silver}
            Pen {
                x:50;y:373;width:460;height:45
                text:"No matches";horizontalAlignment:Text.AlignHCenter
                visible:matches.count===0
            }
            Lines {
                id:matches
                y:335;height:384
                currentIndex:ledger.selected
                onCurrentIndexChanged:hand.pick(currentIndex,matches)
                model:visible?ledger.results:[]
                Connections {target:ledger;function onQueryChanged(){matches.positionViewAtBeginning()}}
                delegate:Line {
                    required property int index
                    required property var modelData
                    width:matches.width-5;height:64
                    heading:modelData.title;detail:modelData.desc
                    client:modelData.kind==="window"?modelData.target:null
                    selected:index===ledger.selected
                    onSelect:ledger.choose(modelData)
                }
            }
        }
        Item {
            anchors.fill:parent;visible:hand.desk
            Pen {
                x:50;y:271;width:460;height:39;font.pixelSize:25
                color:hand.sage;horizontalAlignment:Text.AlignHCenter
                text:hand.busy?(world.requestedWriting?"Opening your editor…":"Opening your terminal…"):
                    world.reading.open?(hand.entry?world.windowTitle(hand.entry):"At the desk"):"Bring a window to the desk"
            }
            Pen {
                x:50;y:309;width:460;height:33;color:hand.silver;font.pixelSize:19
                horizontalAlignment:Text.AlignHCenter
                text:hand.busy?"Esc   ·   Leave the desk":world.reading.open?
                    (world.reading.away?"One page has moved":world.reading.beside?"Two pages on the stand":
                     "From "+(world.roads[world.reading.origin-1]??world.reading.origin)):"↑    ↓    Choose      ·      Enter    Set down"
            }
            Lines {
                id:available
                visible:!world.reading.open && !hand.busy
                y:352;height:260
                model:visible?world.windows:[]
                currentIndex:choices.currentIndex
                onCurrentIndexChanged:hand.pick(currentIndex,available)
                delegate:Line {
                    required property var modelData
                    required property int index
                    client:modelData
                    width:available.width-5;height:available.count===1?92:65
                    heading:modelData?world.windowTitle(modelData):"Window closed"
                    detail:modelData?world.windowPlace(modelData):""
                    selected:index===choices.currentIndex
                    mark:selected?"Enter":""
                    onSelect:world.choosePaper(modelData)
                }
            }
            Row {
                visible:!world.reading.open && !hand.busy
                readonly property int icon:Math.round(Math.max(0,Math.min(137,258-available.contentHeight)))
                id:kit
                x:50;y:619-icon
                Repeater {
                    model:[["E","New editor","write"],["T","New terminal","shell"]]
                    Item {
                        required property int index
                        required property var modelData
                        width:230;height:48+kit.icon
                        Image {
                            x:Math.round((230-width)*.5);y:keycap.containsMouse?-2:0
                            width:kit.icon;height:width;visible:width>42
                            source:visible?"file://"+world.project+"/desktop/instruments.png":""
                            sourceClipRect:Qt.rect(index*887,0,887,887)
                            mipmap:true;smooth:true
                        }
                        Pen {
                            width:parent.width;height:48;y:kit.icon
                            horizontalAlignment:Text.AlignHCenter
                            font.underline:keycap.containsMouse
                            color:keycap.containsMouse?hand.gold:hand.sage
                            text:modelData[0]+"   ·   "+modelData[1]
                        }
                        MouseArea {
                            id:keycap;anchors.fill:parent
                            hoverEnabled:true;cursorShape:Qt.PointingHandCursor
                            onClicked:world.deskAction(modelData[2])
                        }
                    }
                }
            }
            Column {
                visible:!!world.reading.open && !hand.busy
                x:49;y:346;width:462
                Line {width:462;height:64;heading:"Resume work";detail:"Return to the active window";mark:"Enter";onSelect:world.deskAction("resume")}
                Line {width:462;height:64;heading:world.reading.full?"At the desk":"Full screen";detail:"Keep the same document and selection";mark:"X";onSelect:world.deskAction("expand")}
                Line {
                    width:462;height:64;heading:world.claspLabel
                    detail:world.reading.away?"Leave the other window at the desk":world.reading.beside?
                        (world.reading.reversed?"Keep the right page at the desk":"Keep the left page at the desk"):"Choose a reference for the right page"
                    mark:"P";onSelect:world.openBinding()
                }
                Line {width:462;height:64;heading:world.reading.beside?"Put both back":"Put back";detail:"Restore the original workspace and layout";mark:"U";onSelect:world.deskAction("restore")}
                Line {width:462;height:64;heading:"Stay here";detail:"Keep windows in their current workspaces";onSelect:world.deskAction("forget")}
            }
            Image {
                visible:hand.busy;width:186;height:186;x:187;y:394
                source:visible?"file://"+world.project+"/desktop/instruments.png":""
                sourceClipRect:Qt.rect(world.requestedWriting?0:887,0,887,887);mipmap:true
            }
            Pen {
                x:49;y:668;width:462;height:61
                horizontalAlignment:Text.AlignHCenter
                wrapMode:Text.WordWrap;maximumLineCount:2;font.pixelSize:19
                color:world.deskProblem?hand.gold:hand.sage
                text:world.deskProblem || (world.reading.open && !hand.busy?"Super + F    ·    Toggle full screen":"")
            }
        }
        Scored {y:732}
        Row {
            x:47;y:740
            Inscription {
                width:155;height:47;size:20;central:true
                visible:!hand.busy
                keyName:hand.council?"C":hand.finding?"":"/"
                label:hand.council?"Full view":hand.finding?"Council":"Search"
                onSelect:if(hand.council)ledger.unroll();else hand.chapter(hand.finding?"council":"find")
            }
            Inscription {width:151;height:47;size:20;central:true;visible:!hand.busy;keyName:hand.finding?"":"S";label:"Study";onSelect:world.study()}
            Inscription {width:hand.busy?466:160;height:47;size:20;central:true;keyName:"Esc";label:hand.council?"Close":"Return";onSelect:world.back()}
        }
    }
}
