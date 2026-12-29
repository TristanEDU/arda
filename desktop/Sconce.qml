import QtQuick
import QtQuick.Shapes

// The suspended lamp belongs to the reader. Hyprland remains the only
// authority on whether the light really reached the display.
Item {
    id:light
    readonly property var book:gateway
    readonly property var world:book.world
    readonly property bool painted:plaque.status===Image.Ready && pilot.status===Image.Ready && burning.status===Image.Ready
    readonly property bool known:world.lampState==="day" || world.lampState==="warm"
    readonly property bool lit:world.lampOn
    readonly property var physical:world.lampSource
    readonly property bool busy:world.lampBusy
    readonly property bool animate:world.turnPages && !world.still && !world.hiddenForLock
    readonly property color gold:"#f3bf76"
    readonly property color linen:"#fff1d6"
    readonly property real above:Math.max(0,(book.parent.height/book.scale-book.height)/2)+3
    readonly property real centre:book.boardX+book.boardWidth*.5
    function move(left){
        if(left===book.toLeft || world.hiddenForLock)return
        book.toLeft=left
        world.tell("navigation")
        swing(left?1:-1)
    }
    function swing(direction){
        if(!animate || !painted || physical)return
        hook.velocity=direction*.23
        clock.running=true
    }
    function turn(){if(!busy)world.changeLamp()}
    onPaintedChanged:if(painted)swing(book.toLeft?-1:1)
    onAnimateChanged:if(!animate){clock.running=false;hook.angle=0;hook.velocity=0}

    component Letter:Text {
        color:light.linen
        font.family:light.book.bodyFace;font.pixelSize:26
        horizontalAlignment:Text.AlignHCenter;verticalAlignment:Text.AlignVCenter
        elide:Text.ElideRight;textFormat:Text.PlainText
    }
    component Fine:Letter {
        color:light.gold
        font.family:light.book.face;font.pixelSize:18;font.letterSpacing:.78
    }
    component Link:Item {
        property alias text:title.text
        signal chosen()
        height:47
        Fine {
            id:title
            anchors.fill:parent
            font.pixelSize:18
            color:linkDown.containsMouse?light.linen:light.gold
        }
        Rectangle {
            visible:linkDown.containsMouse
            x:12;width:parent.width-24;height:1;y:parent.height-5
            color:light.gold
        }
        MouseArea {
            id:linkDown;anchors.fill:parent;hoverEnabled:true
            cursorShape:Qt.PointingHandCursor
            onClicked:parent.chosen()
        }
    }

    // A second press on the same piece of glass turns the wick. The room
    // has yielded the seat, so the click cannot launch the action twice.
    MouseArea {
        readonly property real cx:light.width/2+((light.physical?.x??.5)-.5)*light.book.parent.width/light.book.scale
        readonly property real cy:light.height/2+((light.physical?.y??.5)-.5)*light.book.parent.height/light.book.scale
        x:cx-width/2;y:cy-height/2
        width:Math.max(42,height*.67)
        height:Math.min(322,Math.max(47,2.1*(light.physical?.r??0)*light.book.parent.height/light.book.scale))
        enabled:!!light.physical && !light.busy
        cursorShape:Qt.PointingHandCursor
        onClicked:light.turn()
    }
    Item {
        id:support
        x:light.centre
        Behavior on x {
            enabled:light.animate && light.painted && light.visible
            NumberAnimation { duration:202;easing.type:Easing.InOutSine }
        }
        Canvas {
            // Edge-on links alternate with open links. They run to the
            // screen edge even when a taller screen letterboxes the book.
            id:supportWire
            width:416;height:Math.ceil(459+light.above)
            x:-208;y:-light.above
            onPaint:{
                const ctx=getContext("2d")
                ctx.reset()
                function chain(cx,end){
                    let i=0
                    for(let t=end-3;t>=-17;t-=12){
                        const wide=i%2===0
                        const w=wide?9:4
                        ctx.beginPath()
                        ctx.ellipse(cx-w/2,t-8,w,17)
                        ctx.strokeStyle="#221812";ctx.lineWidth=4.6;ctx.stroke()
                        ctx.strokeStyle=wide?"#ad7441":"#7d5532";ctx.lineWidth=2.8;ctx.stroke()
                        ctx.beginPath();ctx.moveTo(cx-w/2+.3,t-4)
                        ctx.lineTo(cx-w/2+.3,t+1.2)
                        ctx.strokeStyle=wide?"#ffdf91":"#d5a673";ctx.lineWidth=1.36;ctx.stroke()
                        ++i
                    }
                }
                chain(21,height-8)
                chain(395,height-8)
                if(light.above>3 && !light.physical)chain(208,light.above+5)
            }
            onHeightChanged:requestPaint()
            Connections {
                target:light
                function onPhysicalChanged(){supportWire.requestPaint()}
            }
        }
        Item {
            id:hook
            visible:!light.physical
            property real angle:0
            property real velocity:0
            rotation:angle*180/Math.PI
            // Centre of mass roughly half a metre below the hook. Clamp a
            // delayed frame to keep this tiny movement damped and finite.
            FrameAnimation {
                id:clock
                running:false
                onTriggered:{
                    const dt=Math.min(.06,frameTime)
                    hook.velocity-=(18.8*Math.sin(hook.angle)+4.38*hook.velocity)*dt
                    hook.angle+=hook.velocity*dt
                    if(Math.abs(hook.angle)<.00032 && Math.abs(hook.velocity)<.0015){
                        hook.angle=0;hook.velocity=0;running=false
                    }
                }
            }
            Shape {
                visible:light.painted
                x:-289;y:-8;width:578;height:578
                opacity:light.lit?.87:wick.containsMouse?.68:.34
                ShapePath {
                    strokeWidth:0;strokeColor:"transparent"
                    fillGradient:RadialGradient {
                        centerX:289;centerY:289;centerRadius:289;focalX:289;focalY:289
                        GradientStop {position:0;color:"#bfffbd58"}
                        GradientStop {position:.32;color:"#67ff983f"}
                        GradientStop {position:1;color:"#00ef862b"}
                    }
                    startX:0;startY:0
                    PathLine{x:578;y:0}
                    PathLine{x:578;y:578}
                    PathLine{x:0;y:578}
                    PathLine{x:0;y:0}
                }
            }
            Image {
                id:pilot
                x:-94;width:188;height:394
                source:"file://"+light.world.project+"/art/lantern-pilot.png"
                visible:!light.lit
                mipmap:true;smooth:true
            }
            Image {
                id:burning
                x:-94;width:188;height:394
                source:"file://"+light.world.project+"/art/lantern-lit.png"
                visible:light.lit
                mipmap:true;smooth:true
            }
            MouseArea {
                id:wick
                x:-92;y:112;width:184;height:293
                hoverEnabled:true
                enabled:!light.busy
                cursorShape:Qt.PointingHandCursor
                onClicked:light.turn()
            }
        }
        Repeater {
            model:[-201,201]
            Item {
                required property int modelData
                x:modelData-9;y:793;width:18;height:96
                Repeater {
                    model:6
                    Rectangle {
                        required property int index
                        anchors.horizontalCenter:parent.horizontalCenter
                        y:index*14;width:index%2===0?7:14;height:22;radius:8
                        color:"transparent";border.width:4;border.color:"#41261a"
                        Rectangle {
                            anchors.fill:parent;anchors.margins:1;radius:8
                            color:"transparent";border.width:2;border.color:parent.index%2===0?"#b2733e":"#e3b269"
                        }
                    }
                }
            }
        }
        Item {
            id:tablet
            x:-320;y:402;width:640;height:427
            Image {
                id:plaque;anchors.fill:parent
                source:"file://"+light.world.project+"/art/moths.png"
                mipmap:true;smooth:true
            }
            MouseArea {
                x:17;y:34;width:606;height:119
                property real where:0
                cursorShape:pressed?Qt.ClosedHandCursor:Qt.OpenHandCursor
                onPressed:event=>where=mapToItem(light,event.x,event.y).x
                onReleased:event=>{
                    const end=mapToItem(light,event.x,event.y).x
                    if(Math.abs(end-where)>58)light.move(end<where)
                }
            }
            Fine {
                x:123;y:72;width:394;height:32;font.pixelSize:20
                text:"Reading light"
            }
            Letter {
                x:82;y:102;width:476;height:49
                font.pixelSize:38
                text:light.busy?"Turning the wick":light.lit?"By lamplight":
                    light.known?"Original colors":"Light unavailable"
            }
            Letter {
                x:68;y:154;width:504;height:91
                font.pixelSize:25
                wrapMode:Text.WordWrap
                maximumLineCount:3
                text:light.world.lampState==="other"?"Another display filter is in use. The lamp will leave it in place.":
                    !light.known?"Could not reach the display. Try again in a moment.":
                    light.lit?"Every display is warm until you lock or lower the wick. Your files keep their colors.":
                    "Warm the page on every display until you lock or turn it off. Your files keep their colors."
            }
            Rectangle {
                id:toggle
                x:68;y:260;width:504;height:62;radius:9
                border.width:1.5;border.color:light.gold
                color:action.pressed?"#854526":action.containsMouse || wick.containsMouse?"#5b371e":"#28231b"
                opacity:light.busy?.67:1
                Letter {
                    x:9;width:384;height:parent.height
                    font.pixelSize:30
                    text:!light.known?"Check again":light.lit?"Restore original colors":"Read by lamplight"
                }
                Rectangle {x:395;y:12;height:38;width:1;color:"#b38959"}
                Fine {x:398;width:102;height:parent.height;text:"Enter"}
                MouseArea {
                    id:action;anchors.fill:parent
                    enabled:!light.busy;hoverEnabled:true
                    cursorShape:Qt.PointingHandCursor
                    onClicked:light.turn()
                }
            }
            Row {
                x:61;y:338
                Link {width:154;text:light.book.toLeft?"Right  →":"←  Left";onChosen:light.move(!light.book.toLeft)}
                Link {width:158;text:"/  ·  Search";onChosen:light.world.chapter("find")}
                Link {width:206;text:light.world.fromStudy===light.book.page?"Esc  ·  Close":"Esc  ·  Return";onChosen:light.world.back()}
            }
        }
    }
}
