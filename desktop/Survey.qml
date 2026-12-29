import QtQuick

// An architect's miniature cut at either of two levels. The relief and its
// projections come from the live room. Only the renderer can supply a walk.
Item {
    id:tray
    readonly property var book:gateway
    readonly property var world:gateway.world
    readonly property bool painted:walnut.status===Image.Ready && hall.status===Image.Ready && upper.status===Image.Ready
    readonly property bool settled:visible && world.live && !world.stopping && !world.hiddenForLock
    readonly property bool motion:settled && world.turnPages && !world.still && !world.quiet && !world.vitals.onBattery
    readonly property color warm:"#ffeecb"
    readonly property color brass:"#edbe77"
    readonly property color mint:"#a8f6df"
    readonly property color glow:"#ffef9a"
    property int found:-1
    property int ceiling:-1
    property var origin:null
    property var thread:[]
    property int ticket:0
    property int expect:-1
    readonly property int index:book.cursor
    readonly property int chosen:index-3
    readonly property var place:chosen>=0?book.landmarks[chosen]:null
    readonly property var route:[0,3,1,2,4,-1,9,5,7,8,10,-1,6,11]
    readonly property bool overhead:ceiling>=0?ceiling===1:!!origin && origin[0][1]>245
    readonly property string restName:world.land!==4?"Study desktop":world.failed?"Retry study":world.suspended?"Wake study":world.live?"Rest study":"Starting…"
    readonly property string shadeName:world.live?"World settings":world.still?"Resume light":"Still the light"
    function step(i) {
        if(i===0)world.studyMode()
        else if(i===1 && !world.stopping)world.setRenderer()
        else if(i===2)book.chooseRegion()
        else if(i>=3 && i-3<book.landmarks.length)world.action(book.landmarks[i-3][0])
    }
    // Hover and arrow travel use one cursor. A page opening under a parked
    // pointer must not replace the keyboard's first action. Record no input.
    function levelFor(i) {
        if(i===6 || i===10 || i===11)ceiling=1
        else if(i===3 || i===13)ceiling=0
    }
    function floor(useUpper) {
        ceiling=useUpper?1:0
        if((overhead && chosen===13) || (!overhead && [6,10,11].includes(chosen)))
            book.cursor=useUpper?9:3
        world.tell("navigation")
    }
    Connections {
        target:tray.book
        function onCursorChanged(){tray.levelFor(tray.book.cursor-3)}
    }
    function aim(spot) {
        if(ready && visible && !world.hiddenForLock)book.cursor=spot
        found=spot
    }
    function away(spot) {if(found===spot)found=-1}
    function request() {
        ticket=0
        thread=[]
        collect.stop()
        if(!settled){origin=null;return}
        if(origin && (chosen<0 || route[chosen]<0))return
        collect.restart()
    }
    Timer {
        id:collect
        interval:tray.origin?75:1
        onTriggered:{
            if(!tray.settled)return
            tray.expect=tray.chosen
            tray.ticket=world.survey(tray.route[tray.chosen]??-1)
        }
    }
    Connections {
        target:tray.world
        function onFootpath(number,points){
            if(!tray.settled || number!==tray.ticket || tray.chosen!==tray.expect)return
            tray.origin=points
            tray.thread=points[2]
            tray.ticket=0
        }
    }
    onSettledChanged:if(ready)request()
    onChosenChanged:if(ready)request()
    property bool ready:false
    Component.onCompleted:{ready=true;levelFor(chosen);request()}

    component Script:Text {
        textFormat:Text.PlainText
        font.family:tray.book.bodyFace;font.pixelSize:28
        style:Text.Raised;styleColor:"#c0000000"
        color:tray.warm;elide:Text.ElideRight
        verticalAlignment:Text.AlignVCenter
    }
    component Inscription:Script {
        font.family:tray.book.face;font.pixelSize:20;font.letterSpacing:.62
        horizontalAlignment:Text.AlignHCenter;color:tray.brass
    }
    component Tie:Inscription {
        id:knot
        signal take()
        property bool here:false
        height:45;font.pixelSize:19
        color:edge.containsMouse?tray.glow:here?tray.mint:tray.brass
        font.underline:edge.containsMouse
        MouseArea {
            id:edge;anchors.fill:parent;hoverEnabled:true
            cursorShape:Qt.PointingHandCursor;onClicked:knot.take()
        }
    }
    Image {
        id:walnut;x:0;y:0;width:1672;height:862
        source:"file://"+tray.world.project+"/art/surveyor.png"
        mipmap:true;smooth:true
    }

    // Paired brass stamps belong to their objects. Digits keep their
    // established meaning in the Council and always change workspaces.
    component Seal:Item {
        id:stamp
        required property int mark
        property color metal:tray.brass
        Canvas {
            id:die
            anchors.centerIn:parent
            width:72;height:72;scale:stamp.width/72
            onVisibleChanged:if(visible)requestPaint()
            antialiasing:true
            Connections {
                target:stamp
                function onMetalChanged(){die.requestPaint()}
                function onMarkChanged(){die.requestPaint()}
            }
            onPaint:{
                const c=getContext("2d")
                c.reset()
                c.scale(3,3)
                c.strokeStyle=stamp.metal;c.fillStyle=stamp.metal
                c.lineWidth=1.9;c.lineCap="round";c.lineJoin="round"
                function line(...a){
                    c.beginPath();c.moveTo(a[0],a[1])
                    for(let j=2;j<a.length;j+=2)c.lineTo(a[j],a[j+1])
                    c.stroke()
                }
                function dot(x,y,r,solid){
                    c.beginPath();c.arc(x,y,r,0,2*Math.PI)
                    if(solid)c.fill();else c.stroke()
                }
                switch(stamp.mark){
                case 0:
                    c.beginPath();c.moveTo(6,16);c.quadraticCurveTo(6,4,21,2)
                    c.quadraticCurveTo(19,10,15,12);c.lineTo(12,12);c.lineTo(13,14)
                    c.quadraticCurveTo(11,17,6,16);c.stroke()
                    line(3,21,16,7);line(11,20,20,20);break
                case 1:
                    line(2,19,9,6,17,19);line(13,13,16,10,22,19,2,19)
                    dot(17,5,2.6,true);break
                case 2:
                    c.beginPath();c.moveTo(10,21)
                    c.bezierCurveTo(1,18,3,11,9,6)
                    c.quadraticCurveTo(8,10,10,11);c.quadraticCurveTo(15,8,12,1)
                    c.bezierCurveTo(22,9,23,19,14,21)
                    c.quadraticCurveTo(17,16,13,13)
                    c.quadraticCurveTo(8,16,10,21);c.fill();break
                case 3:
                    line(3,5,3,20,22,20);line(7,5,7,18);line(11,8,11,18)
                    line(15,5,20,17);line(3,9,7,9);break
                case 4:
                    c.beginPath();c.moveTo(4,20);c.lineTo(4,11)
                    c.bezierCurveTo(4,0,20,0,20,11)
                    c.lineTo(20,20);c.stroke()
                    line(2,21,8,21);line(16,21,22,21);line(8,14,12,10,16,14);line(12,10,12,20);break
                case 5:
                    line(12,1,15,9,22,12,15,15,12,23,9,15,2,12,9,9,12,1);dot(12,12,2,true);break
                case 6:
                    line(2,20,7,20,7,15,12,15,12,10,17,10,17,5,22,5)
                    line(3,13,12,4);break
                case 7:
                    line(4,21,4,9,12,2,20,9,20,21,4,21);line(12,3,12,21)
                    dot(8,14,1.4,true);dot(16,14,1.4,true);break
                case 8:
                    line(2,6,9,3,15,6,22,3,22,18,15,21,9,18,2,21,2,6)
                    line(9,4,9,18);line(15,6,15,20);break
                case 9:
                    dot(12,10,7.5,false);line(5,21,19,21);line(8,20,10,17);line(16,20,14,17)
                    dot(9.7,8,1.9,true);break
                case 10:
                    c.beginPath();c.moveTo(12,2);c.bezierCurveTo(-4,3,1,29,21,17)
                    c.bezierCurveTo(11,19,7,10,12,2);c.fill()
                    line(18,4,18,11);line(15,7.5,21,7.5);break
                case 11:
                    line(3,13,2,10,18,2,22,9,3,13)
                    line(10,13,5,21);line(12,12,17,21);line(15,4,18,10);break
                case 12:
                    dot(12,12,5,false)
                    for(let i=0;i<8;i++){
                        const x=Math.cos(i*Math.PI/4),y=Math.sin(i*Math.PI/4)
                        line(12+8*x,12+8*y,12+10.5*x,12+10.5*y)
                    }
                    break
                case 13:
                    line(5,3,19,3,19,21,5,21,5,3)
                    line(5,12,19,12);line(10,7,14,7);line(10,16,14,16);break
                }
            }
        }
    }

    component Gilt:Rectangle {
        height:1;color:"#987448"
        gradient:Gradient {
            orientation:Gradient.Horizontal
            GradientStop {position:0;color:"#00daae58"}
            GradientStop {position:.21;color:"#b9886e39"}
            GradientStop {position:.5;color:"#e5eabc6c"}
            GradientStop {position:.79;color:"#b9886e39"}
            GradientStop {position:1;color:"#00daae58"}
        }
    }

    // Each name and each pin offers the same request. Keep the same column
    // order, keyboard cursor and compositor actions as the plain index.
    Item {
        x:868;y:97;width:692;height:657
        Inscription {
            x:27;y:3;width:363;height:58;font.pixelSize:36
            horizontalAlignment:Text.AlignLeft
            text:"The study"
        }
        Tie {
            y:9;x:365;width:318
            text:"Y   ·   "+Qt.formatDateTime(tray.world.clockDate,"ddd d MMM · h:mm AP")
            onTake:tray.world.chapter("days")
        }
        Gilt {y:69;width:parent.width}
        Row {
            y:79;spacing:2
            Repeater {
                model:3
                Item {
                    id:peg
                    required property int index
                    width:229;height:65
                    enabled:index!==1 || !tray.world.stopping
                    readonly property bool bright:tray.index===index
                    Inscription {
                        width:parent.width;height:24;font.pixelSize:16
                        text:["Chamber","Light","Skies"][peg.index]
                        color:peg.bright?tray.glow:tray.brass
                    }
                    Script {
                        y:23;width:parent.width;height:42
                        font.pixelSize:25
                        font.underline:tap.containsMouse
                        color:peg.bright?tray.glow:tray.warm
                        horizontalAlignment:Text.AlignHCenter
                        text:[tray.restName,tray.world.cinematic?"Cinema":"Balanced",tray.shadeName][peg.index]
                    }
                    Gilt {y:65;x:15;width:parent.width-30;visible:peg.bright}
                    MouseArea {
                        id:tap;anchors.fill:parent;hoverEnabled:true
                        cursorShape:Qt.PointingHandCursor
                        onEntered:tray.aim(peg.index)
                        onPositionChanged:if(containsMouse)tray.aim(peg.index)
                        onExited:tray.away(peg.index)
                        onClicked:tray.step(peg.index)
                    }
                }
            }
        }
        Grid {
            x:18;y:171;columns:2;columnSpacing:14
            Repeater {
                model:tray.book.landmarks
                Item {
                    id:way
                    required property var modelData
                    required property int index
                    width:327;height:48
                    readonly property bool bright:tray.chosen===index
                    Rectangle {
                        x:6;y:6;radius:16;height:40;width:parent.width
                        visible:way.bright
                        gradient:Gradient {
                            orientation:Gradient.Horizontal
                            GradientStop {position:0;color:"#1c513d"}
                            GradientStop {position:.6;color:"#992b452e"}
                            GradientStop {position:1;color:"#0021342b"}
                        }
                    }
                    Seal {
                        mark:way.index;x:16;y:11;width:26;height:26
                        metal:way.bright?tray.mint:tray.brass
                    }
                    Script {
                        x:55;width:266;height:parent.height
                        font.pixelSize:29
                        text:way.modelData[1]
                        color:way.bright?tray.glow:tray.warm
                        font.underline:nameTap.containsMouse
                    }
                    MouseArea {
                        id:nameTap;anchors.fill:parent;hoverEnabled:true
                        cursorShape:Qt.PointingHandCursor
                        onEntered:tray.aim(way.index+3)
                        onPositionChanged:if(containsMouse)tray.aim(way.index+3)
                        onExited:tray.away(way.index+3)
                        onClicked:tray.step(way.index+3)
                    }
                }
            }
        }
        Gilt {y:522;width:270}
        Inscription {y:506;x:240;width:210;height:32;text:"Landscapes";font.pixelSize:17}
        Gilt {y:522;x:420;width:265}
        Row {
            x:8;y:536
            Repeater {
                model:tray.world.places
                Item {
                    id:town
                    required property string modelData
                    required property int index
                    readonly property int badge:[2,0,6,8,11][index]
                    width:131;height:118
                    // Share one atlas. Five independent crops would each
                    // decode a full landscape sheet on the first key.
                    Item {
                        y:4;anchors.horizontalCenter:parent.horizontalCenter
                        width:85;height:79;clip:true
                        Image {
                            x:-(town.badge%4*362+3)*parent.width/356
                            y:-(Math.floor(town.badge/4)*362+3)*parent.height/350
                            width:1448*parent.width/356;height:1086*parent.height/350
                            source:"file://"+tray.world.project+"/art/places.png"
                            mipmap:true;smooth:true
                        }
                    }
                    Script {
                        width:parent.width;height:42;y:76;font.pixelSize:24
                        horizontalAlignment:Text.AlignHCenter
                        color:placeTap.containsMouse?tray.glow:town.index===tray.world.land?tray.mint:tray.warm
                        font.underline:placeTap.containsMouse || town.index===tray.world.land
                        text:town.modelData
                    }
                    MouseArea {
                        id:placeTap;anchors.fill:parent;hoverEnabled:true
                        cursorShape:Qt.PointingHandCursor
                        onClicked:{tray.world.travel(town.index);tray.world.council=false}
                    }
                }
            }
        }
    }
    // The two plates use one orthographic projection. X and Z follow the
    // floor. Height lifts the trace up the actual flight of stairs.
    Item {
        id:relief
        x:120;y:90;width:664;height:664
        readonly property var transformRows:[[0.49999994,0.57614386],[0.56369936,0.56928408],[0.48407513,0.5487048],[0.49999994,0.63539976]]
        readonly property var points:[[0.4840751,0.5315206],[0.498089,0.1414679],[0.2077469,0.584388],[0.7877622,0.3980177],[0.4895851,0.7843692],[0.4999999,0.7094697],[0.6922927,0.7425826],[0.4689465,0.834087],[0.6597263,0.309677],[0.3093794,0.3474056],[0.7012902,0.4664245],[0.7320729,0.4958693],[0.4817341,0.2385257],[0.732057,0.5925817]]
        function project(p) {
            const m=transformRows
            const a=m[0][0],b=m[0][1],x=p[0]*.01,y=p[1]*.01,z=p[2]*.01
            return Qt.point(width*(a+x*(m[1][0]-a)+y*(m[2][0]-a)+z*(m[3][0]-a)),
                            height*(b+x*(m[1][1]-b)+y*(m[2][1]-b)+z*(m[3][1]-b)))
        }
        function pinpoint(i) {
            const p=points[i],d=({4:[7,-21],7:[-6,12],10:[-18,-12],11:[16,14]}[i]??[0,0])
            return Qt.point(width*p[0]+d[0],height*p[1]+d[1])
        }
        // The base stays fixed while a gallery is set onto the same posts.
        Image {
            id:hall;anchors.fill:parent
            source:"file://"+tray.world.project+"/art/mainfloor.png"
            smooth:true;mipmap:true
        }
        Image {
            id:upper;anchors.fill:parent
            source:"file://"+tray.world.project+"/art/upperfloor.png"
            smooth:true;mipmap:true
            opacity:tray.overhead?1:0
            Behavior on opacity {enabled:tray.motion;NumberAnimation{duration:126;easing.type:Easing.OutCubic}}
        }
        Canvas {
            id:line;anchors.fill:parent
            onAvailableChanged:if(available)requestPaint()
            onVisibleChanged:if(visible)requestPaint()
            Connections {
                target:tray
                function onThreadChanged(){line.requestPaint()}
            }
            onPaint:{
                const ctx=getContext("2d")
                ctx.reset()
                if(!tray.settled || tray.thread.length<2)return
                const list=tray.thread
                ctx.beginPath()
                for(let i=0;i<list.length;i++) {
                    const at=relief.project(list[i])
                    if(i===0)ctx.moveTo(at.x,at.y)
                    else ctx.lineTo(at.x,at.y)
                }
                ctx.lineJoin="round";ctx.lineCap="round"
                ctx.strokeStyle="#bd0b1a19";ctx.lineWidth=6
                ctx.stroke()
                ctx.strokeStyle="#e8fff0b0";ctx.lineWidth=2.6
                ctx.stroke()
                const stop=relief.project(list[list.length-1])
                ctx.fillStyle="#17544a"
                ctx.lineWidth=2.4;ctx.strokeStyle="#fff0bb"
                ctx.beginPath();ctx.arc(stop.x,stop.y,5,0,2*Math.PI);ctx.fill();ctx.stroke()
            }
        }
        // One bead of light traces the turn once, then the line rests.
        // A still setting, a quiet hour or battery power skips it entirely.
        Item {
            id:glint
            width:26;height:26
            property real u:0
            readonly property var path:tray.thread
            readonly property point tip:{
                if(path.length<2)return Qt.point(-36,-36)
                const f=(path.length-1)*u, n=Math.min(path.length-2,Math.floor(f))
                const a=relief.project(path[n]),b=relief.project(path[n+1])
                return Qt.point(a.x+(b.x-a.x)*(f-n),a.y+(b.y-a.y)*(f-n))
            }
            x:tip.x-13;y:tip.y-13
            visible:tray.motion && journey.running
            onPathChanged:{
                journey.stop()
                if(path.length>1 && tray.motion)journey.restart()
            }
            NumberAnimation {
                id:journey
                target:glint;property:"u";from:0;to:1
                duration:Math.max(245,Math.min(706,glint.path.length*8.7))
                easing.type:Easing.InOutSine
            }
            Rectangle {
                anchors.fill:parent;radius:13;color:"#59ffcc63"
                Rectangle {anchors.centerIn:parent;width:13;height:13;radius:7;color:"#a0ffe26c"}
                Rectangle {anchors.centerIn:parent;width:7;height:7;radius:4;color:"#fffdeb"}
            }
        }
        Repeater {
            model:tray.book.landmarks
            Item {
                id:needle
                required property int index
                required property var modelData
                readonly property bool bright:tray.chosen===index
                readonly property point pin:relief.pinpoint(index)
                x:pin.x-width/2;y:pin.y-height/2;width:48;height:48
                visible:index!==5 && (index===10 || index===11?tray.overhead:index===13?!tray.overhead:true)
                z:bright?4:1
                Rectangle {
                    anchors.centerIn:parent
                    width:needle.bright?43:32;height:width;radius:width/2
                    color:needle.bright?"#104333":"#f21e150c"
                    border.color:needle.bright?"#aeffdb":"#f7c877";border.width:needle.bright?2:1
                    Behavior on width {enabled:tray.motion;NumberAnimation {duration:88}}
                    Seal {
                        anchors.centerIn:parent;mark:needle.index
                        metal:needle.bright?tray.glow:tray.warm
                        width:parent.width*.699;height:width
                    }
                }
                MouseArea {
                    anchors.fill:parent;hoverEnabled:true
                    cursorShape:Qt.PointingHandCursor
                    onEntered:tray.aim(needle.index+3)
                    onPositionChanged:if(containsMouse)tray.aim(needle.index+3)
                    onExited:tray.away(needle.index+3)
                    onClicked:tray.step(needle.index+3)
                }
            }
        }
        Item {
            id:walker
            readonly property point step:tray.origin?relief.project(tray.origin[0]):Qt.point(-100,-100)
            readonly property real bearing:tray.origin?-tray.origin[1]*.001:0
            readonly property point next:tray.origin?relief.project([tray.origin[0][0]+100*Math.sin(bearing),tray.origin[0][1],tray.origin[0][2]-100*Math.cos(bearing)]):Qt.point(0,0)
            x:step.x-width/2;y:step.y-height/2;z:5
            width:41;height:41
            visible:!!tray.origin
            Rectangle {
                anchors.centerIn:parent;width:16;height:16;radius:8
                border.width:2;border.color:"#e5ffff"
                color:"#147764"
            }
            Canvas {
                anchors.centerIn:parent;width:48;height:48
                rotation:Math.atan2(walker.next.x-walker.step.x,walker.step.y-walker.next.y)*180/Math.PI
                onPaint:{
                    const c=getContext("2d")
                    c.reset();c.lineWidth=1.4;c.lineJoin="round"
                    c.fillStyle="#aeffdf";c.strokeStyle="#1d352c"
                    c.beginPath();c.moveTo(24,2);c.lineTo(31,14);c.lineTo(24,11);c.lineTo(17,14)
                    c.closePath();c.fill();c.stroke()
                }
            }
        }
    }
    Tie {x:95;y:104;width:158;here:!tray.overhead;text:"Study floor";onTake:tray.floor(false)}
    Tie {x:667;y:104;width:148;here:tray.overhead;text:"Gallery";onTake:tray.floor(true)}
    Tie {
        x:232;y:727;width:436;font.pixelSize:20
        text:tray.place?"Enter   ·   "+tray.place[1]:(tray.world.live?"S   Return to your place":"Wake and visit the study")
        color:tray.place?tray.glow:tray.mint
        onTake:tray.place?tray.step(tray.index):tray.world.study()
    }
    // Ribbons occupy the centre of the lower rail. The study, clock,
    // daylight and each chapter stay reachable without a keyboard.
    Tie {x:89;width:151;y:727;text:"/   Search";onTake:tray.world.chapter("find")}
    Tie {x:635;width:172;y:727;text:tray.world.lampOn?"I   Lamp lit":"I   Lamplight";onTake:tray.world.chapter("lamplight")}
    Row {
        x:18;y:865;spacing:4
        Tie {width:160;text:"C   Council";onTake:tray.world.chapter("council")}
        Tie {width:147;text:"R   Roads";onTake:tray.world.chapter("roads")}
        Tie {width:139;text:"A   Istari";onTake:tray.world.chapter("istari")}
    }
    Row {
        x:1184;y:865;spacing:6
        Tie {width:128;text:"H   House";onTake:tray.world.chapter("house")}
        Tie {width:130;text:"V   Sound";onTake:tray.world.chapter("mix")}
        Tie {width:186;text:tray.world.fromStudy==="realms"?"Esc   Close":"Esc   Return";onTake:tray.world.back()}
    }
}
