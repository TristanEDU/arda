import QtQuick

// The valley shares its window identities, key handling and text editor
// with the Council beside a document. The artwork contains no words.
Item {
    id:glen
    readonly property var world:gateway.world
    readonly property bool painted:landscape.status===Image.Ready
    readonly property bool finding:gateway.page==="find"
    readonly property bool moving:world.turnPages && !world.still && !world.hiddenForLock
    readonly property string place:world.roads[world.current-1]??("Workspace "+world.current)
    readonly property color gold:"#f3cf88"
    readonly property color cream:"#fff2d7"
    readonly property color reed:"#c7ddcd"
    readonly property color light:"#fff8ce"
    readonly property color line:"#ad935c"
    readonly property var medallions:[3,13,9,11,12,1]
    readonly property bool canFold:gateway.byWindow && gateway.canFold && gateway.entire
    property alias field:queryLine
    function reachWindow(i){if(work.visible && i<work.count)work.positionViewAtIndex(i,ListView.Contain)}
    function firstResult(){if(matches.visible)matches.positionViewAtBeginning()}
    // Reuse a single decoded sheet for every emblem. Opening Council
    // immediately never waits behind ten independent region decodes.
    component Emblem: Item {
        id:seal
        required property string sheet
        required property rect tile
        readonly property real fit:Math.min(width/tile.width,height/tile.height)
        Item {
            anchors.centerIn:parent
            width:seal.tile.width*seal.fit;height:seal.tile.height*seal.fit
            clip:true
            Image {
                x:-seal.tile.x*seal.fit;y:-seal.tile.y*seal.fit
                width:sourceSize.width*seal.fit;height:sourceSize.height*seal.fit
                source:"file://"+glen.world.project+"/art/"+seal.sheet+".png"
                smooth:true;mipmap:true
            }
        }
    }
    Image {
        id:landscape
        anchors.fill:parent
        source:"file://"+world.project+"/art/moonfall.png"
        smooth:true;mipmap:true
    }
    // Fade the two edges only. The water and the moon stay at full value.
    Repeater {
        model:2
        Rectangle {
            required property int index
            width:665;height:parent.height
            x:index?parent.width-width:0
            rotation:index?180:0
            gradient:Gradient {
                orientation:Gradient.Horizontal
                GradientStop {position:0;color:"#33041414"}
                GradientStop {position:.65;color:"#73041514"}
                GradientStop {position:.84;color:"#70051616"}
                GradientStop {position:1;color:"#00031615"}
            }
        }
    }
    component Ink:Text {
        font.family:gateway.bodyFace
        font.pixelSize:26
        color:glen.cream
        textFormat:Text.PlainText
        elide:Text.ElideRight
        verticalAlignment:Text.AlignVCenter
        style:Text.Raised
        styleColor:"#c0010808"
    }
    component Caps:Ink {
        font.family:gateway.face
        font.pixelSize:19
        font.letterSpacing:1
        color:glen.gold
    }
    component Gilt: Item {
        id:foil
        height:11
        Rectangle {
            width:parent.width;height:1;anchors.verticalCenter:parent.verticalCenter
            gradient:Gradient {
                orientation:Gradient.Horizontal
                GradientStop {position:0;color:"#009c8253"}
                GradientStop {position:.31;color:glen.line}
                GradientStop {position:.69;color:glen.line}
                GradientStop {position:1;color:"#009c8253"}
            }
        }
        Repeater {
            model:3
            Rectangle {
                required property int index
                width:index===1?9:5;height:width;rotation:45
                x:(foil.width-width)*.5+17*(index-1)
                anchors.verticalCenter:parent.verticalCenter
                color:index===1?"#0f2320":glen.line;border.color:glen.gold
            }
        }
    }
    component Guide:Item {
        id:path
        required property string name
        property string hint:""
        property int size:20
        height:44
        signal follow()
        Caps {
            anchors.centerIn:parent
            width:parent.width
            horizontalAlignment:Text.AlignHCenter
            font.pixelSize:path.size
            color:under.containsMouse?glen.light:glen.gold
            text:(path.hint?path.hint+"   ·   ":"")+path.name
        }
        Rectangle {
            visible:under.containsMouse;anchors.horizontalCenter:parent.horizontalCenter
            width:parent.width*.68;height:1;y:parent.height-6;color:glen.gold
        }
        MouseArea {
            id:under;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor
            onClicked:path.follow()
        }
    }
    component Brush:Rectangle {
        id:stroke
        property bool chosen:false
        property bool hot:false
        property color stain:chosen?"#513e21":"#22493e"
        anchors.fill:parent
        opacity:chosen?.79:hot?.76:0
        Behavior on opacity {enabled:glen.moving;NumberAnimation {duration:78}}
        gradient:Gradient {
            orientation:Gradient.Horizontal
            GradientStop {position:0;color:"#0027483e"}
            GradientStop {position:.28;color:stroke.stain}
            GradientStop {position:.82;color:stroke.stain}
            GradientStop {position:1;color:"#0027483e"}
        }
        Repeater {
            model:2
            Rectangle {
                required property int index
                width:stroke.width;height:1;y:index*(stroke.height-1)
                gradient:Gradient {
                    orientation:Gradient.Horizontal
                    GradientStop {position:0;color:"#00ceae65"}
                    GradientStop {position:.46;color:stroke.chosen?"#aaecbf75":"#7acaedc7"}
                    GradientStop {position:1;color:"#00ceae65"}
                }
            }
        }
    }
    component Star:Rectangle {
        width:9;height:width;rotation:45
        color:"#0d1d1d";border.color:glen.gold;border.width:1.4
    }
    component Trail:Item {
        id:sign
        required property string title
        required property string detail
        required property string letter
        required property int seal
        property bool active:false
        property bool urgent:false
        width:bank.width;height:87
        signal follow()
        Brush {hot:tap.containsMouse;anchors.leftMargin:55}
        Rectangle {
            x:2;y:7;visible:sign.active || tap.containsMouse
            width:74;height:width;radius:37
            color:"#13091d19";border.width:sign.active?1.7:1
            border.color:sign.active?glen.gold:"#a9a567"
        }
        Emblem {
            id:coin
            x:7;anchors.verticalCenter:parent.verticalCenter
            width:64;height:width
            scale:tap.pressed?.94:tap.containsMouse?1.09:1
            Behavior on scale {enabled:glen.moving;NumberAnimation {duration:105;easing.type:Easing.OutCubic}}
            sheet:"guild"
            tile:Qt.rect(Math.round(sign.seal%4*313.5)+2,Math.round(Math.floor(sign.seal/4)*313.5)+2,310,310)
        }
        Ink {
            x:88;y:8;height:39;width:parent.width-x-59
            font.pixelSize:31;color:tap.containsMouse?glen.light:sign.active?glen.gold:glen.cream
            text:sign.title
        }
        Ink {
            x:89;y:46;height:30;width:parent.width-x-49
            color:sign.urgent?"#ffc277":glen.reed
            text:sign.detail;font.pixelSize:22
        }
        Caps {
            anchors.right:parent.right;anchors.rightMargin:12;anchors.verticalCenter:parent.verticalCenter
            font.pixelSize:21;text:glen.finding?"":sign.letter
        }
        MouseArea {
            id:tap;anchors.fill:parent;cursorShape:Qt.PointingHandCursor
            hoverEnabled:true;onClicked:sign.follow()
        }
    }
    // The time, route, and last standing place form the west bank.
    Item {
        id:bank
        x:58;y:67;width:482;height:795
        Guide {
            name:Qt.formatDateTime(world.clockDate,"ddd d MMM   ·   h:mm AP")+"   ·   Y"
            width:parent.width;y:-5;size:18
            onFollow:world.chapter("days")
        }
        Caps {
            y:42;height:63;width:parent.width;font.pixelSize:48
            horizontalAlignment:Text.AlignHCenter;text:"Rivendell";color:glen.cream
        }
        Gilt {y:122;width:parent.width}
        Rectangle {x:38;y:191;width:1;height:437;color:"#99896540"}
        Column {
            y:151;spacing:0
            Repeater {
                model:gateway.chapters
                Trail {
                    required property var modelData
                    required property int index
                    title:modelData[1]
                    detail:index===0 && glen.canFold && !glen.finding?"Fold beside your work":modelData[2]
                    letter:modelData[3];seal:glen.medallions[index]
                    active:index===0 && !glen.finding
                    urgent:index===2 && world.needsHelp
                    onFollow:{
                        if(index===0 && glen.canFold && !glen.finding)gateway.unroll()
                        else world.chapter(modelData[0])
                    }
                }
            }
        }
        Gilt {y:685;width:parent.width}
        Trail {
            y:705;title:"The Wizard’s Study";letter:"S";seal:7
            detail:world.live?"Return to your place":"Enter the study"
            onFollow:world.study()
        }
    }
    component Choice:Item {
        id:row
        required property string title
        required property string detail
        property string mark:""
        property bool same:false
        property var client:null
        property bool chosen:false
        readonly property int site:client?world.roads.indexOf(world.spaceOf(client)):-1
        readonly property bool hot:over.containsMouse || chosen
        readonly property int inset:site>=0?81:38
        signal follow()
        Brush {chosen:row.chosen;hot:over.containsMouse}
        Star {
            x:12;anchors.verticalCenter:parent.verticalCenter
            visible:row.site<0;color:row.hot?glen.gold:"#0b1b17"
        }
        Emblem {
            visible:row.site>=0 && !row.same;x:5;anchors.verticalCenter:parent.verticalCenter
            width:66;height:width
            sheet:"places"
            tile:Qt.rect((row.site%4)*362+3,Math.floor(row.site/4)*362+3,356,350)
        }
        Item {
            visible:row.site>=0 && row.same
            x:9;width:61;height:parent.height
            Rectangle {x:28;y:0;width:1;height:parent.height/2;color:"#867a4e"}
            Rectangle {x:28;y:parent.height/2;width:24;height:1;color:"#867a4e"}
            Star {x:24;anchors.verticalCenter:parent.verticalCenter;color:row.hot?glen.gold:"#102d24"}
        }
        Ink {
            x:row.inset;y:(parent.height-65)*.5;width:parent.width-x-12
            height:36;font.pixelSize:28;color:row.hot?glen.light:glen.cream
            text:row.title
        }
        Ink {
            x:row.inset;y:(parent.height-65)*.5+36
            width:parent.width-x-brand.width-28;height:27
            font.pixelSize:21;color:glen.reed;text:row.detail
        }
        Caps {
            id:brand
            anchors.right:parent.right;anchors.rightMargin:12
            y:(parent.height-65)*.5+36;height:27
            font.pixelSize:16;text:row.mark
        }
        MouseArea {id:over;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor;onClicked:row.follow()}
    }
    Item {
        id:east
        x:1124;y:67;width:491;height:795
        Guide {
            name:glen.place+"   ·   "+world.current
            width:parent.width;y:-5;size:18
            onFollow:world.chapter("roads")
        }
        Caps {
            y:42;height:63;width:parent.width;font.pixelSize:40
            horizontalAlignment:Text.AlignHCenter;text:glen.finding?"Find":"Open work";color:glen.cream
        }
        Gilt {y:122;width:parent.width}
        Item {
            anchors.fill:parent
            visible:!glen.finding
            Item {
                y:149;width:parent.width;height:225
                visible:!world.windows.length
                Emblem {
                    anchors.horizontalCenter:parent.horizontalCenter
                    y:0;width:162;height:129
                    readonly property int place:Math.max(0,Math.min(9,world.current-1))
                    sheet:"places"
                    tile:Qt.rect((place%4)*362+3,Math.floor(place/4)*362+3,356,350)
                }
                Ink {
                    width:parent.width;y:132;height:39;font.pixelSize:29
                    text:"No open windows";horizontalAlignment:Text.AlignHCenter
                }
                Ink {
                    width:parent.width;y:173;height:32
                    text:"Choose a tool or follow a road";color:glen.reed
                    horizontalAlignment:Text.AlignHCenter;font.pixelSize:22
                }
                MouseArea {anchors.fill:parent;cursorShape:Qt.PointingHandCursor;onClicked:world.chapter("roads")}
            }
            ListView {
                id:work
                y:147;width:parent.width;height:235;clip:true
                model:visible?world.windows:[]
                boundsBehavior:Flickable.StopAtBounds
                currentIndex:gateway.windowChoice===null?-1:world.windows.indexOf(gateway.windowChoice)
                onCurrentIndexChanged:if(currentIndex>=0)glen.reachWindow(currentIndex)
                delegate:Choice {
                    required property var modelData
                    required property int index
                    width:work.width;height:78
                    title:modelData?world.windowTitle(modelData):"Window closed"
                    detail:modelData?world.windowPlace(modelData):""
                    client:modelData
                    same:index>0 && index*height>work.contentY+1 &&
                         world.spaceOf(world.windows[index-1])===world.spaceOf(modelData)
                    chosen:gateway.windowChoice!==null && modelData===gateway.windowChoice
                    mark:chosen?"Enter":index===0 && !modelData?.activated?"Resume":""
                    onFollow:world.bring(modelData)
                }
            }
            Item {
                x:parent.width-1;y:work.y;height:work.height;width:5
                visible:work.contentHeight>work.height+1
                Rectangle {anchors.horizontalCenter:parent.horizontalCenter;height:parent.height;width:1;color:"#947344"}
                Rectangle {
                    y:work.visibleArea.yPosition*parent.height
                    height:work.visibleArea.heightRatio*parent.height;width:5
                    color:glen.gold;radius:2
                }
            }
            Gilt {y:389;width:parent.width}
            Row {
                y:413;width:parent.width;spacing:1
                Repeater {
                    model:[["D",world.reading.open?"At desk":"Desk",3],["J","Drawer",0],["G","Satchel",5]]
                    Item {
                        id:tool
                        required property var modelData
                        required property int index
                        width:163;height:107
                        Brush {hot:touch.containsMouse}
                        Item {
                            width:74;height:64;y:1;anchors.horizontalCenter:parent.horizontalCenter
                            Emblem {
                                visible:tool.index!==2;anchors.fill:parent
                                sheet:"archive"
                                tile:Qt.rect((tool.modelData[2]%3)*512,Math.floor(tool.modelData[2]/3)*512,512,512)
                            }
                            Image {
                                visible:tool.index===2;anchors.fill:parent
                                source:"file://"+world.project+"/art/satchel.png"
                                sourceSize.width:170;fillMode:Image.PreserveAspectFit
                                smooth:true;mipmap:true
                            }
                            scale:touch.containsMouse?1.09:1
                            Behavior on scale {enabled:glen.moving;NumberAnimation {duration:85}}
                        }
                        Caps {
                            y:66;height:36;width:parent.width;font.pixelSize:18
                            horizontalAlignment:Text.AlignHCenter
                            text:tool.modelData[0]+" · "+tool.modelData[1]
                        }
                        MouseArea {
                            id:touch;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor
                            onClicked:if(tool.index===0)world.chapter("deskwork");else world.action(tool.index===1?"drawer":"satchel")
                        }
                    }
                }
            }
            Grid {
                y:537;columns:2;columnSpacing:21
                Repeater {
                    model:gateway.quick
                    Item {
                        id:action
                        required property var modelData
                        width:235;height:47
                        Brush {hot:press.containsMouse}
                        Star {x:10;anchors.verticalCenter:parent.verticalCenter;width:7;color:press.containsMouse?glen.gold:"#0c1917"}
                        Ink {
                            x:31;width:parent.width-x-20-keycap.width;height:parent.height;font.pixelSize:26
                            color:press.containsMouse?glen.light:glen.cream;text:action.modelData[1]
                        }
                        Caps {
                            id:keycap;anchors.right:parent.right;anchors.rightMargin:9
                            height:parent.height;text:action.modelData[0]==="apps" && gateway.windowChoice?"":action.modelData[2];font.pixelSize:18
                        }
                        MouseArea {
                            id:press;anchors.fill:parent;cursorShape:Qt.PointingHandCursor
                            hoverEnabled:true;onClicked:world.action(action.modelData[0])
                        }
                    }
                }
            }
        }
        Item {
            anchors.fill:parent;visible:glen.finding
            Item {
                id:queryLine
                x:8;y:155;width:parent.width-16;height:49
                Ink {
                    anchors.fill:parent;visible:!gateway.query
                    text:"Find apps, windows and actions";font.pixelSize:24;color:glen.reed
                }
                Rectangle {y:parent.height+3;height:2;width:parent.width;color:glen.gold}
            }
            Ink {
                y:296;width:parent.width
                visible:!gateway.results.length;text:"No matches";color:glen.reed;horizontalAlignment:Text.AlignHCenter
            }
            ListView {
                id:matches
                y:224;width:parent.width;height:499;clip:true
                currentIndex:gateway.selected
                boundsBehavior:Flickable.StopAtBounds
                onCurrentIndexChanged:if(visible && currentIndex>=0)positionViewAtIndex(currentIndex,ListView.Contain)
                model:visible?gateway.results:[]
                delegate:Choice {
                    required property var modelData
                    required property int index
                    width:matches.width;height:71
                    title:modelData.title;detail:modelData.desc
                    client:modelData.kind==="window"?modelData.target:null
                    chosen:index===gateway.selected
                    mark:chosen?"Enter":""
                    onFollow:gateway.choose(modelData)
                }
            }
        }
        Gilt {y:731;width:parent.width}
        Row {
            y:750
            Guide {
                width:156;size:17;name:glen.finding?"Council":world.lampOn?"Lamp lit":"Lamp"
                hint:glen.finding?"":"I"
                onFollow:world.chapter(glen.finding?"council":"lamplight")
            }
            Guide {
                width:169;size:17;name:glen.finding?"Map":"Settings";hint:glen.finding?"":"W"
                onFollow:world.chapter(glen.finding?"roads":"settings")
            }
            Guide {
                width:166;size:17;hint:"Esc";name:glen.finding && world.fromStudy!=="find"?"Return":"Close"
                onFollow:if(glen.finding)world.chapter("council");else world.back()
            }
        }
    }
    // The illustrated destinations also respond in place. The controls
    // on both banks still provide the same immediate keyboard routes.
    component Light:Item {
        id:beacon
        required property string label
        signal follow()
        property bool reveal:false
        Timer {id:linger;interval:191;onTriggered:if(glint.containsMouse)beacon.reveal=true}
        onVisibleChanged:if(!visible){linger.stop();reveal=false}
        Connections {
            target:gateway
            function onPageChanged(){linger.stop();beacon.reveal=false}
        }
        Rectangle {
            anchors.centerIn:parent
            width:32;height:width;radius:width/2
            color:"#40f7d490";border.color:"#ffdc99"
            opacity:beacon.reveal?.79:0
            scale:glint.containsMouse?1.8:.63
            Behavior on scale {enabled:glen.moving;NumberAnimation {duration:166;easing.type:Easing.OutQuad}}
        }
        Ink {
            y:parent.height+3;anchors.horizontalCenter:parent.horizontalCenter
            text:beacon.label;visible:beacon.reveal
            font.pixelSize:24;color:glen.light
            Rectangle {
                anchors.fill:parent;anchors.margins:-9;z:-1;color:"#ec0c1c1b"
                border.width:1;border.color:"#ae8f50";radius:6
            }
        }
        MouseArea {
            id:glint;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor
            onPositionChanged:if(containsMouse && !beacon.reveal && !linger.running)linger.restart()
            onExited:{linger.stop();beacon.reveal=false}
            onClicked:beacon.follow()
        }
    }
    Light {x:771;y:31;width:128;height:120;label:"Time and weather";onFollow:world.chapter("settings")}
    Light {x:796;y:187;width:212;height:156;label:"Unfurl the map";onFollow:world.chapter("roads")}
    Light {x:722;y:415;width:202;height:261;label:"Walk to the balcony";onFollow:world.action("valley")}
}
