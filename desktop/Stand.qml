import QtQuick
import QtQuick.Shapes

// This blotter belongs to the Council. It never handles a keystroke,
// starts a second terminal, or draws the contents of an application.
Item {
    id:chart
    readonly property var book:gateway
    readonly property var world:book.world
    readonly property var papers:choices
    readonly property var placed:mounted?world.placedWindow():null
    readonly property string kind:placed?world.deskKind(placed):""
    readonly property bool bound:book.onBrass
    readonly property bool mounted:!!world.reading.open
    readonly property bool waiting:world.deskWaiting
    readonly property bool choosing:(!mounted || world.pairing) && !waiting && papers.count>0
    readonly property var other:world.reading.beside?world.readingWindow(world.reading.beside):null
    readonly property string gold:"#dbb778"
    readonly property string cream:"#f8ead0"
    readonly property string rush:"#baccb3"
    function town(id){return world.roads[id-1]??("Workspace "+id)}
    function home(){
        if(waiting)world.back()
        else world.chapter("council")
    }
    component Letter: Text {
        font.family:chart.book.bodyFace
        font.pixelSize:25
        color:chart.cream
        textFormat:Text.PlainText
        verticalAlignment:Text.AlignVCenter
        horizontalAlignment:Text.AlignHCenter
        elide:Text.ElideRight
    }
    component Gilt: Letter {
        font.family:chart.book.face
        font.letterSpacing:1.54
        font.pixelSize:20
        color:chart.gold
    }
    component Chain: Item {
        height:22
        // A pen-drawn spear at each end and a raised stone in the middle.
        Repeater {
            model:2
            Item {
                required property int index
                id:wing
                width:parent.width*.5;height:22
                x:index*width
                transform:Scale {origin.x:wing.width*.5;xScale:wing.index?-1:1}
                Rectangle {x:26;y:10.5;width:parent.width-42;height:1;color:"#83714e"}
                Shape {
                    x:0;y:0
                    ShapePath {
                        fillColor:"#c4a366";strokeColor:"transparent"
                        PathSvg {path:"M 0,11 Q 12,10 19,7 L 27,11 L 19,15 Q 13,12 0,11 M 18,1 Q 31,11 49,6 C 33,15 28,7 18,1 M 18,21 Q 31,11 49,16 C 33,7 28,15 18,21"}
                    }
                }
            }
        }
        Rectangle {
            width:11;height:11;rotation:45;anchors.centerIn:parent
            color:"#477266";border.color:chart.gold
            Rectangle {anchors.centerIn:parent;width:4;height:4;color:chart.cream}
        }
    }
    component Route: Letter {
        signal take()
        property bool faint:false
        readonly property bool hot:hit.containsMouse
        color:hot?"#fff3cf":faint?chart.rush:chart.gold
        font.pixelSize:23
        font.underline:hot
        height:42
        MouseArea {
            id:hit
            anchors.fill:parent;anchors.margins:-5
            hoverEnabled:true;cursorShape:Qt.PointingHandCursor
            onClicked:parent.take()
        }
    }
    component Tool: Item {
        id:tool
        required property bool pen
        property bool small:false
        Image {
            anchors.top:parent.top
            anchors.horizontalCenter:parent.horizontalCenter
            height:parent.height-(tool.small?43:63);width:height
            source:"file://"+world.project+"/desktop/instruments.png"
            sourceClipRect:Qt.rect(tool.pen?0:887,0,887,887)
            asynchronous:true;mipmap:true;smooth:true
            scale:world.still?1.:touch.pressed?.96:touch.containsMouse?1.041:1.
        }
        Letter {
            anchors.bottom:parent.bottom;width:parent.width;height:tool.small?38:56
            font.pixelSize:tool.small?23:32
            color:touch.containsMouse?"#fff5ce":chart.cream
            font.underline:touch.containsMouse
            text:tool.pen?"E    ·    New editor":"T    ·    New terminal"
        }
        MouseArea {
            id:touch
            anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor
            onClicked:world.deskAction(tool.pen?"write":"shell")
        }
    }
    // These are the three inlaid faces on the rendered stand. The
    // controls stay outside the reserved surface, even during launch.
    Row {
        id:brass
        visible:chart.bound
        width:Math.min(chart.width*.82,846*standUnit)
        height:57*standUnit
        anchors.horizontalCenter:parent.horizontalCenter
        y:chart.height+46*standUnit-height*.5
        property int over:0
        property int down:0
        readonly property int chosen:visible?(down?down+3:over):0
        onChosenChanged:if(chart.world)chart.world.tell("inlay "+chosen)
        onVisibleChanged:if(!visible){over=0;down=0}
        Repeater {
            model:3
            Item {
                id:slot
                required property int index
                readonly property int cord:index===0?0:index===2?1:-1
                readonly property bool tied:cord>=0 && book.sealedRibbon===cord
                readonly property string name:cord<0?"":(world.leaves[world.ribbons[cord]]??"")
                width:brass.width/3;height:brass.height
                Text {
                    anchors.centerIn:parent
                    anchors.verticalCenterOffset:touch.pressed?1:0
                    width:parent.width*.82
                    font.family:book.face
                    font.pixelSize:Math.min(29,Math.max(13,Math.round(slot.height*.378)))
                    font.letterSpacing:.73
                    minimumPixelSize:10
                    fontSizeMode:Text.HorizontalFit
                    horizontalAlignment:Text.AlignHCenter
                    textFormat:Text.PlainText
                    elide:Text.ElideRight
                    text:slot.cord>=0?(slot.tied?"Marked  ·  ":"F"+(slot.cord+1)+"  ·  ")+slot.name:
                         chart.waiting?(world.requestedWriting?"Editor  ·  Esc to cancel":"Terminal  ·  Esc to cancel"):"/  ·  Search"
                    color:touch.pressed?"#f8b466":touch.containsMouse || slot.tied?"#fffbe3":"#f4d398"
                    style:Text.Raised;styleColor:"#df130b04"
                }
                MouseArea {
                    id:touch
                    anchors.fill:parent;hoverEnabled:true
                    cursorShape:Qt.PointingHandCursor
                    acceptedButtons:slot.cord<0?Qt.LeftButton:Qt.LeftButton|Qt.RightButton
                    onEntered:brass.over=slot.index+1
                    onExited:if(brass.over===slot.index+1)brass.over=0
                    onPressed:brass.down=slot.index+1
                    onReleased:brass.down=0
                    onCanceled:brass.down=0
                    onClicked:e=>{
                        if(slot.cord>=0)book.ribbon(slot.cord,e.button===Qt.RightButton || !!(e.modifiers&Qt.ShiftModifier))
                        else if(chart.waiting)world.back()
                        else world.chapter("find")
                    }
                }
            }
        }
    }
    Item {
        id:desk
        width:960;height:520
        anchors.centerIn:parent
        scale:Math.min(chart.width/994,chart.height/550)
        Item {
            visible:!chart.waiting
            anchors.fill:parent
            Gilt {
                anchors.horizontalCenter:parent.horizontalCenter
                y:14;height:33;font.pixelSize:17;font.letterSpacing:3.1
                text:chart.town(chart.mounted?world.reading.here:world.current)
            }
            Gilt {
                width:parent.width;y:47;height:55;font.pixelSize:37
                text:world.pairing?"The right page":"The Writing Desk";color:chart.cream
            }
            Chain {anchors.horizontalCenter:parent.horizontalCenter;y:102;width:566}
            Row {
                anchors.horizontalCenter:parent.horizontalCenter
                y:149;spacing:74
                visible:!chart.mounted && !chart.choosing
                Tool {width:308;height:236;pen:true}
                Tool {width:308;height:236;pen:false}
            }
            Row {
                y:146;x:world.pairing?127:50;spacing:65;visible:chart.choosing
                Column {
                    visible:!world.pairing;width:224;spacing:20
                    Tool {width:224;height:111;pen:true;small:true}
                    Tool {width:224;height:111;pen:false;small:true}
                }
                Column {
                    spacing:7;width:world.pairing?740:574
                    Gilt {
                        width:parent.width;height:29;font.pixelSize:17
                        text:(world.pairing?"Set beside your work   ·   ":"Bring a window here   ·   ")+(papers.currentIndex+1)+" / "+papers.count
                    }
                    ListView {
                        width:parent.width;height:216
                        clip:true;model:papers.model
                        currentIndex:papers.currentIndex
                        boundsBehavior:Flickable.StopAtBounds
                        delegate: Item {
                            id:paper
                            required property var modelData
                            required property int index
                            readonly property bool here:papers.currentIndex===index
                            width:ListView.view.width;height:72
                            Letter {
                                x:37;y:5;width:parent.width-46;height:33
                                horizontalAlignment:Text.AlignLeft
                                text:!paper.modelData?"Window closed":world.windowTitle(paper.modelData)==="~"?world.windowKind(paper.modelData):world.windowTitle(paper.modelData)
                                color:choose.containsMouse?"#ffe4aa":chart.cream
                                font.underline:choose.containsMouse
                            }
                            Letter {
                                x:37;y:37;width:parent.width-42;height:28;font.pixelSize:20
                                horizontalAlignment:Text.AlignLeft;color:chart.rush
                                text:paper.modelData?world.windowPlace(paper.modelData):""
                            }
                            Rectangle {visible:paper.here;x:6;y:26;width:11;height:11;rotation:45;color:chart.gold}
                            MouseArea {
                                id:choose;anchors.fill:parent
                                cursorShape:Qt.PointingHandCursor;hoverEnabled:true
                                onClicked:{papers.currentIndex=paper.index;world.choosePaper(paper.modelData)}
                            }
                        }
                    }
                }
            }
            Item {
                visible:chart.mounted && !world.pairing
                x:102;y:144;width:756;height:243
                Image {
                    x:32;y:0;width:80;height:80
                    source:chart.mounted?("file://"+world.project+(chart.kind?"/desktop/instruments.png":"/art/kingseal.png")):""
                    sourceClipRect:chart.kind?Qt.rect(chart.kind==="Editor"?0:887,0,887,887):Qt.rect(0,0,0,0)
                    fillMode:Image.PreserveAspectFit;asynchronous:true;smooth:true;mipmap:true
                }
                Letter {
                    x:125;width:532;height:43;font.pixelSize:30
                    text:chart.other && chart.placed?world.windowKind(chart.placed)+"     ·     "+world.windowKind(chart.other):
                         chart.placed?world.windowTitle(chart.placed):""
                }
                Letter {
                    x:125;y:43;width:532;height:34;font.pixelSize:22
                    color:chart.rush
                    text:chart.other?"From "+chart.town(world.reading.origin)+"    ·    From "+chart.town(world.reading.rightOrigin):chart.mounted?(chart.placed && world.windowKind(chart.placed)!==world.windowTitle(chart.placed)?world.windowKind(chart.placed)+"   ·   ":"")+"From "+chart.town(world.reading.origin)+"   ·   "+(world.reading.full?"Full screen":"At the desk"):""
                }
                Column {
                    y:109;width:parent.width;spacing:14
                    Row {
                        spacing:26
                        Route {width:365;text:"Enter    ·    Resume work";font.pixelSize:29;onTake:world.deskAction("resume")}
                        Route {width:365;text:world.reading.full?"X    ·    At the desk":"X    ·    Full screen";font.pixelSize:29;onTake:world.deskAction("expand")}
                    }
                    Row {
                        spacing:26
                        Route {width:365;text:world.reading.beside?"U    ·    Put both back":"U    ·    Put back";font.pixelSize:29;onTake:world.deskAction("restore")}
                        Route {width:365;text:"Stay here";font.pixelSize:29;onTake:world.deskAction("forget")}
                    }

                }
            }
            Letter {
                visible:!chart.mounted || world.pairing || !!world.deskProblem
                width:822;y:403;anchors.horizontalCenter:parent.horizontalCenter
                height:38;font.pixelSize:21;color:world.deskProblem?"#ffae86":chart.rush
                text:world.deskProblem || (world.pairing?"↑   ↓    Choose a window      ·      Enter    Set beside      ·      Esc    Return":chart.choosing?
                      "↑   ↓    Choose a window      ·      Enter    Bring here":
                      "New work opens in a free settlement. Put back returns it here.")
            }
            Route {
                visible:chart.mounted && !world.pairing && !world.deskProblem
                width:700;y:399;anchors.horizontalCenter:parent.horizontalCenter
                text:"P    ·    "+world.claspLabel;font.pixelSize:26
                onTake:world.openBinding()
            }
            Chain {anchors.horizontalCenter:parent.horizontalCenter;y:447;width:744}
            Route {x:chart.bound && !world.fromStudy?(parent.width-width)*.5:98;y:470;text:world.pairing?"Esc    ·    Return":book.page===world.fromStudy?"Esc    ·    Close":world.fromStudy?"Esc    ·    Return":"Esc    ·    Council";onTake:world.back()}
            Route {visible:!!world.fromStudy;anchors.horizontalCenter:parent.horizontalCenter;y:470;text:"Council";onTake:chart.home()}
            Route {visible:!chart.bound;anchors.right:parent.right;anchors.rightMargin:98;y:470;text:"/    ·    Search";onTake:world.chapter("find")}
        }
        Item {
            anchors.fill:parent;visible:chart.waiting && !chart.bound
            // The scribe's mark on the miniature follows the paper.
            Shape {
                width:100;height:69;anchors.centerIn:parent;scale:1.18
                ShapePath {
                    strokeColor:"#cbb67e";strokeWidth:2.1;fillColor:"transparent"
                    PathSvg {path:"M 24,28 C 14,5 55,6 38,19 C 33,24 24,24 29,19 C 36,13 35,30 43,42 Q 45,44 47,35 L 51,21 L 58,41 C 60,35 61,23 68,16 C 76,7 80,18 74,21 Q 70,23 68,18"}
                }
                ShapePath {
                    strokeColor:"#a1834f";strokeWidth:1.36;fillColor:"transparent"
                    PathSvg {path:"M 14,45 Q 21,39 27,42 C 23,35 16,39 12,47 Q 20,43 26,45 C 44,48 57,55 72,46 Q 87,37 78,33 C 65,27 69,57 85,43 Q 91,37 87,29 C 82,32 82,36 85,39 M 24,45 C 33,54 38,47 41,49 M 25,45 Q 29,49 26,53 M 34,45 Q 36,40 32,35 M 64,50 Q 73,53 76,56"}
                }
            }
            Route {
                anchors.horizontalCenter:parent.horizontalCenter
                anchors.bottom:parent.bottom;anchors.bottomMargin:8
                text:(world.requestedWriting?"Opening your editor":"Opening your terminal")+"   ·   Esc to leave the desk"
                onTake:world.back()
            }
        }
    }
}
