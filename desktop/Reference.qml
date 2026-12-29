import QtQuick
import QtQuick.Shapes

// Pinned to the outer edge of the real stand. The book still owns the
// one keyboard grab. Window contents never enter this surface.
Item {
    id:sheet
    readonly property var world:reader
    readonly property bool turned:world.turnPages && !world.still
    readonly property real marginY:world.atDesk?world.reading.box[1]*height/10000:height*.102
    readonly property real side:world.atDesk?(world.reading.box[0]+world.reading.box[2])*width/10000:width
    // From the folded index, turn the page in the same cover. The
    // brass clasp on the actual stand keeps its own smaller slip.
    readonly property real ratio:fromDesk?Math.min(height*.93/720,width*.427/480,1.84*7/6):
        Math.min(height*.80/720,width*.86/480,1.69)
    readonly property color ink:"#302219"
    readonly property color wine:"#743524"
    readonly property color pine:"#194038"

    MouseArea {anchors.fill:parent;onClicked:world.back()}
    Item {
        id:board
        width:480;height:720
        x:fromDesk?edge.position:Math.max(0,Math.min(sheet.side-height*sheet.ratio*.022,parent.width-width*sheet.ratio-parent.height*.033))
        y:fromDesk?Math.round((parent.height-height*sheet.ratio)*.5):Math.max(0,Math.min(sheet.marginY-9*sheet.ratio,parent.height*.98-height*sheet.ratio))
        transformOrigin:Item.TopLeft
        scale:sheet.ratio
        transform:Rotation {
            id:joint
            origin.x:18;origin.y:360;axis {x:0;y:1;z:0}
            angle:0
        }
        NumberAnimation {
            target:joint;property:"angle"
            from:17;to:0;easing.type:Easing.OutCubic
            duration:161;running:sheet.turned
        }
        Repeater {
            model:14
            Rectangle {
                required property int index
                width:board.width-8+index*2.9;height:board.height-8+index*2.7;radius:20+index
                x:6-index*1.45;y:9-index*1.35
                color:"#120c0904"
            }
        }
        MouseArea {anchors.fill:parent}
        Image {
            anchors.fill:parent
            source:"file://"+world.project+"/desktop/swallows.png"
            sourceSize:Qt.size(960,1440)
            mipmap:true;smooth:true
        }
        component Script: Text {
            font.family:lettering
            textFormat:Text.PlainText
            color:sheet.ink
            elide:Text.ElideRight
            verticalAlignment:Text.AlignVCenter
            horizontalAlignment:Text.AlignHCenter
        }
        Script {
            x:42;y:160;width:396;height:44
            text:"Side by side"
            font.family:headings;font.pixelSize:30;font.letterSpacing:1
            color:sheet.wine
        }
        PageGrip {
            id:edge
            width:board.width;height:board.height
            titleY:160;visible:fromDesk
            plane:sheet;folio:handbook;turning:sheet.turned
        }
        Script {
            x:49;y:205;width:382;height:29
            color:sheet.pine;font.pixelSize:19
            text:"Choose a window for the right page"
        }
        Shape {
            x:64;y:239
            ShapePath {
                strokeWidth:1.2;strokeColor:"#9a6534";fillColor:"transparent"
                PathSvg {path:"M0,7 H153 Q164,7 159,2 Q154,-1 151,5 Q157,16 176,4 Q195,16 201,5 Q198,-1 193,2 Q188,7 199,7 H352"}
            }
        }
        ListView {
            id:leaves
            x:52;y:265;width:376;height:292
            clip:true;model:world.otherPages
            boundsBehavior:Flickable.StopAtBounds
            currentIndex:world.pairIndex
            highlightMoveDuration:sheet.turned?108:0
            highlightResizeDuration:0
            delegate:Item {
                id:option
                required property var modelData
                required property int index
                readonly property bool chosen:world.pairIndex===index
                readonly property bool valid:!!modelData && world.windows.includes(modelData)
                readonly property string title:{
                    if(!valid)return "Window closed"
                    const name=world.windowTitle(modelData)
                    const tail=world.windowKind(modelData)
                    for(const join of [" - "," — "," – "," · "]){
                        if(name.length>join.length+tail.length && name.endsWith(join+tail))
                            return name.slice(0,-join.length-tail.length)
                    }
                    return name
                }
                width:leaves.width;height:73
                Rectangle {
                    visible:option.chosen || pick.containsMouse
                    x:2;y:3;width:parent.width-4;height:parent.height-6
                    color:pick.pressed?"#43804320":pick.containsMouse?"#2f804320":"#17643f19"
                    radius:5
                }
                Rectangle {
                    x:10;y:34;width:9;height:9;rotation:45
                    border.color:sheet.wine;color:option.chosen?sheet.wine:"transparent"
                }
                Script {
                    x:31;y:5;width:parent.width-39;height:34
                    horizontalAlignment:Text.AlignLeft;font.pixelSize:22;color:sheet.ink
                    text:option.title
                    font.underline:pick.containsMouse && option.valid
                }
                Script {
                    x:31;y:38;width:parent.width-39;height:28
                    horizontalAlignment:Text.AlignLeft;font.pixelSize:18;color:sheet.pine
                    text:option.valid?world.windowPlace(option.modelData):""
                }
                MouseArea {
                    id:pick;anchors.fill:parent;hoverEnabled:true
                    cursorShape:option.valid?Qt.PointingHandCursor:Qt.ArrowCursor
                    onClicked:{world.pairIndex=option.index;world.choosePaper(option.modelData)}
                }
            }
        }
        Item {
            visible:leaves.count<=2 && !world.deskProblem
            width:114;height:114;x:183;y:433
            Image {
                width:parent.width;height:width
                source:parent.visible?"file://"+world.project+"/art/kingseal.png":""
                smooth:true;mipmap:true;asynchronous:true
                sourceSize:Qt.size(232,232)
                rotation:seal.containsMouse?3:-7
                scale:seal.pressed?.94:seal.containsMouse?1.035:1.
                Behavior on rotation {enabled:sheet.turned;NumberAnimation {duration:102}}
            }
            MouseArea {
                id:seal;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor
                onClicked:world.choosePaper(world.otherPages[world.pairIndex])
            }
        }
        Script {
            x:53;y:557;width:374;height:56
            font.pixelSize:19;color:world.deskProblem?sheet.wine:sheet.pine
            wrapMode:Text.WordWrap;maximumLineCount:2
            text:world.deskProblem || (leaves.count===1?"Enter    ·    Place together":"↑   ↓     "+(world.pairIndex+1)+"  /  "+leaves.count+"     ·     Enter to place")
        }
        Script {
            x:79;y:616;width:322;height:53;font.pixelSize:21;color:sheet.wine
            text:"Esc     ·     Return";font.underline:close.containsMouse
            MouseArea {
                id:close;anchors.fill:parent;cursorShape:Qt.PointingHandCursor;hoverEnabled:true
                onClicked:world.back()
            }
        }
    }
}
