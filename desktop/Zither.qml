import QtQuick

// Six sounding lengths. Moving a bridge sets one of the existing study
// channels. The ornament is fixed, and the controls own real values.
Item {
    id:instrument
    readonly property var world:gateway.world
    readonly property bool painted:soundboard.status===Image.Ready
    readonly property bool moving:visible && world.turnPages && !world.still && !world.hiddenForLock
    readonly property color ivory:"#fff0d6"
    readonly property color gold:"#ffcf83"
    readonly property color lit:"#fff6ae"
    readonly property color silver:"#bfdfd5"
    property int hearing:-1
    function touch(i){
        if(i<0 || i>=gateway.channels.length || !world.live)return
        const n=gateway.channels[i][1]
        const length=keys.itemAt(i)
        if(length)length.pluck()
        hearing=world.muted || world.levels[0]===0 || !world.levels[n]?-1:i
        if(hearing>=0){
            elapsed.interval=n===1 || n===3?2670:670
            elapsed.restart()
        }
        world.tell("hear "+n)
    }
    Timer {id:elapsed;onTriggered:instrument.hearing=-1}
    Connections {
        target:instrument.world
        function onMutedChanged(){if(instrument.world.muted)instrument.hearing=-1}
        function onLevelsChanged(){
            const i=instrument.hearing
            if(i>=0 && (!instrument.world.levels[0] || !instrument.world.levels[gateway.channels[i][1]]))instrument.hearing=-1
        }
    }
    onMovingChanged:if(!moving)hearing=-1
    Image {
        id:soundboard;anchors.fill:parent
        source:"file://"+world.project+"/art/nightingales.png"
        mipmap:true;smooth:true
    }
    component Type:Text {
        font.family:gateway.bodyFace
        font.pixelSize:26
        textFormat:Text.PlainText
        elide:Text.ElideRight
        color:instrument.ivory
        verticalAlignment:Text.AlignVCenter
        style:Text.Raised;styleColor:"#ca090401"
    }
    component Face:Type {
        font.family:gateway.face;font.pixelSize:21;font.letterSpacing:1
        horizontalAlignment:Text.AlignHCenter;color:instrument.gold
    }
    component Gold:Rectangle {
        gradient:Gradient {
            GradientStop {position:0;color:"#5e300c"}
            GradientStop {position:.1;color:"#ffcd6d"}
            GradientStop {position:.23;color:"#fff2a0"}
            GradientStop {position:.47;color:"#b36a25"}
            GradientStop {position:.79;color:"#6c300f"}
            GradientStop {position:1;color:"#e7a551"}
        }
        border.width:1;border.color:"#3d1705"
    }
    component Peg:Gold {
        id:stud
        property bool active:false
        property bool green:false
        property real angle:0
        width:31;height:width;radius:width/2
        Rectangle {
            anchors.fill:parent;anchors.margins:stud.width*.085;radius:width*.5
            border.width:1.6;border.color:"#532108"
            gradient:Gradient {
                GradientStop {position:0;color:stud.green?"#b3f9de":"#f5cf81"}
                GradientStop {position:.36;color:stud.green?"#308885":"#af6427"}
                GradientStop {position:1;color:stud.green?"#042e2c":"#4c240b"}
            }
            Rectangle {
                width:parent.width*.71;height:Math.max(2,parent.width*.083)
                anchors.centerIn:parent;radius:height*.5;rotation:stud.angle
                color:"#240c07";border.color:"#7f561f";border.width:.6
            }
        }
        Rectangle {anchors.fill:parent;anchors.margins:-3;radius:width*.5;visible:stud.active;color:"transparent";border.color:instrument.lit}
    }
    component Destination:Item {
        id:path
        required property string word
        property int size:19
        height:49
        signal follow()
        Face {
            anchors.fill:parent;font.pixelSize:path.size
            font.underline:over.containsMouse
            color:over.containsMouse?instrument.lit:instrument.gold;text:path.word
        }
        MouseArea {
            id:over;anchors.fill:parent;hoverEnabled:true
            cursorShape:Qt.PointingHandCursor;onClicked:path.follow()
        }
    }
    Destination {x:96;y:73;width:183;word:"C  ·  Council";onFollow:world.chapter("council")}
    Destination {x:888;y:73;width:192;word:world.fromStudy==="mix"?"Esc  ·  Close":"Esc  ·  Return";onFollow:world.back()}
    Face {
        x:275;y:64;width:613;height:73
        font.pixelSize:44;color:instrument.ivory
        text:"Sound of the valley"
    }
    Type {
        x:96;y:144;width:976;height:42
        horizontalAlignment:Text.AlignHCenter;font.pixelSize:23
        text:world.live?"↑ ↓    Choose       ← →    Adjust       Shift    1%       Enter or click a name to listen":"Wake the study to tune the instrument"
    }
    component Course:Item {
        id:voice
        required property var modelData
        required property int index
        readonly property int channel:modelData[1]
        readonly property int amount:instrument.world.levels[channel]
        readonly property bool chosen:gateway.cursor===index
        readonly property bool active:chosen || hear.containsMouse || tune.containsMouse
        readonly property bool sounding:instrument.hearing===index
        readonly property bool quiet:world.muted || !world.levels[0] || !amount
        readonly property real stop:wire.width*amount/100
        width:974;height:70
        function pluck(){if(instrument.moving)ring.restart()}
        onAmountChanged:if(visible && chosen)pluck()
        opacity:world.live?1:.5
        enabled:world.live
        Rectangle {
            visible:voice.chosen;x:1;y:1;width:parent.width;height:68
            gradient:Gradient {
                orientation:Gradient.Horizontal
                GradientStop {position:0;color:"#00ffc070"}
                GradientStop {position:.18;color:"#37ee9b43"}
                GradientStop {position:.78;color:"#2fefad60"}
                GradientStop {position:1;color:"#00ffce70"}
            }
        }
        Rectangle {
            width:12;height:12;x:3;anchors.verticalCenter:parent.verticalCenter
            rotation:45;border.color:instrument.gold;border.width:1.5
            color:voice.active?instrument.lit:"#2f190e"
        }
        Type {
            x:32;width:203;height:parent.height;font.pixelSize:31
            text:voice.modelData[0];color:voice.active?instrument.lit:instrument.ivory
            font.underline:hear.containsMouse || voice.sounding
        }
        MouseArea {
            id:hear;x:0;width:226;height:parent.height
            hoverEnabled:true;cursorShape:Qt.PointingHandCursor
            onClicked:{gateway.cursor=voice.index;instrument.touch(voice.index)}
        }
        // A damped transverse vibration, pinned at both ends. Heavier
        // strings carry the slowest mode. With motion off this is static.
        Item {
            id:wire
            x:259;y:8;width:591;height:54
            property real progress:1
            NumberAnimation {
                id:ring;target:wire;property:"progress";from:0;to:1
                duration:539-voice.index*25
            }
            Connections {
                target:instrument
                function onMovingChanged(){if(!instrument.moving){ring.stop();wire.progress=1}}
            }
            Canvas {
                id:tone
                x:-10;width:wire.width+20;height:wire.height;antialiasing:true
                property real phase:wire.progress
                property real bridge:voice.stop
                property bool faint:voice.quiet
                onPhaseChanged:requestPaint()
                onBridgeChanged:requestPaint()
                onFaintChanged:requestPaint()
                onVisibleChanged:if(visible)requestPaint()
                onPaint:{
                    const ctx=getContext("2d")
                    ctx.clearRect(0,0,width,height)
                    const period=Math.PI*2*phase*(4.77+voice.index*.372)
                    const amp=phase>=1?0:12.4*Math.exp(-4.029*phase)
                    const points=[]
                    for(let j=0;j<=46;j++){
                        const t=j/46
                        const a=Math.sin(t*Math.PI)*Math.sin(period)
                        const b=Math.sin(t*Math.PI*3)*Math.sin(period*3+.4)
                        points.push([10+t*wire.width,height*.5+amp*(a+.27*b)])
                    }
                    function stroke(offset,weight,ink){
                        ctx.beginPath()
                        ctx.moveTo(points[0][0],points[0][1]+offset)
                        for(let p=1;p<points.length;p++)ctx.lineTo(points[p][0],points[p][1]+offset)
                        ctx.strokeStyle=ink;ctx.lineWidth=weight;ctx.stroke()
                    }
                    stroke(4,5.5,"rgba(10,4,1,0.58)")
                    stroke(0,4.7-voice.index*.32,"#855330")
                    stroke(-.3,1.54,"#e9b773")
                    ctx.save()
                    ctx.beginPath();ctx.rect(0,0,10+bridge,height);ctx.clip()
                    stroke(-1,1.98,faint?"#dbb976":"#fff5ba")
                    ctx.restore()
                }
            }
            Repeater {
                model:11
                Item {
                    required property int index
                    x:wire.width*index/10
                    Rectangle {
                        x:-.5;y:39;width:1;height:parent.index%5?4:9
                        color:"#d6935f"
                    }
                }
            }
            Peg {x:-14;y:13;width:28;angle:voice.index*36-20}
            Peg {x:wire.width-14;y:13;width:28;angle:voice.index*67+29}
            Rectangle {
                x:voice.stop-19;y:13;width:38;height:38;radius:19;color:"#810b0403"
            }
            Peg {
                width:voice.active?42:37;y:(parent.height-height)*.5
                x:voice.stop-width*.5
                green:!voice.quiet;active:voice.chosen || voice.sounding
                angle:voice.amount*2.55-30
            }
            MouseArea {
                id:tune
                x:-22;y:-8;width:parent.width+44;height:70
                hoverEnabled:true;cursorShape:pressed?Qt.ClosedHandCursor:Qt.SizeHorCursor
                function setAt(x){
                    const value=Math.round(100*Math.max(0,Math.min(1,(x-22)/wire.width)))
                    if(value!==voice.amount)world.mix(voice.channel,value)
                }
                onPressed:e=>{gateway.cursor=voice.index;setAt(e.x);voice.pluck()}
                onPositionChanged:e=>{if(pressed)setAt(e.x)}
                onWheel:e=>{
                    if(e.angleDelta.y){
                        gateway.cursor=voice.index
                        const step=e.modifiers&Qt.ShiftModifier?1:5
                        world.mix(voice.channel,voice.amount+Math.sign(e.angleDelta.y)*step)
                        e.accepted=true
                    }
                }
            }
        }
        Type {
            x:880;width:84;height:parent.height
            horizontalAlignment:Text.AlignRight;font.pixelSize:30
            text:voice.amount+"%";color:voice.active?instrument.lit:instrument.gold
        }
    }
    Column {
        x:92;y:214;spacing:4
        Repeater {id:keys;model:gateway.channels;Course {}}
    }
    component Latch:Item {
        id:switcher
        required property int number
        required property string name
        required property string action
        required property bool active
        width:487;height:87
        enabled:world.live;opacity:enabled?1:.52
        Peg {
            x:13;y:20;width:44;active:gateway.cursor===switcher.number
            angle:switcher.active?47:-47;green:switcher.active
            Behavior on angle {enabled:instrument.moving;NumberAnimation {duration:136;easing.type:Easing.OutCubic}}
        }
        Type {
            x:77;y:8;height:39;width:parent.width-80;font.pixelSize:26
            font.underline:tap.containsMouse
            color:gateway.cursor===switcher.number?instrument.lit:instrument.ivory
            text:switcher.name
        }
        Face {
            x:77;y:47;height:28
            font.pixelSize:18;color:switcher.active?instrument.silver:instrument.gold
            text:switcher.active?"On":"Off"
        }
        MouseArea {
            id:tap;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor
            onClicked:{gateway.cursor=switcher.number;world.tell(switcher.action)}
        }
    }
    Row {
        x:93;y:676
        Latch {number:7;name:"Quiet music during playback";action:"duck";active:world.duck}
        Latch {number:8;name:"Keep ambience while working";action:"background";active:world.ambience}
    }
    Row {
        x:82;y:786
        Destination {width:137;word:"R · Roads";onFollow:world.chapter("roads")}
        Destination {width:139;word:"A · Istari";onFollow:world.chapter("istari")}
        Destination {width:151;word:"H · House";onFollow:world.chapter("house")}
        Destination {width:138;word:"L · Light";onFollow:world.chapter("realms")}
        Destination {width:131;word:"Y · Days";onFollow:world.chapter("days")}
        Destination {width:144;word:"S · Study";onFollow:world.study()}
        Destination {width:153;word:"/ · Search";onFollow:world.chapter("find")}
    }
    Item {
        id:rose
        x:1156;y:49;width:456;height:613
        readonly property bool marked:gateway.cursor===6 || roseTouch.containsMouse
        opacity:enabled?1:.52;enabled:world.live
        // The central stone is the master switch. Surrounding apertures
        // are part of the physical rosette, untouched by labels.
        Rectangle {
            x:192;y:200;width:74;height:74;radius:37
            color:world.muted?"#cb671b0e":rose.marked?"#605dfff2":"transparent"
            border.color:rose.marked?instrument.lit:world.muted?"#ffca83":"transparent";border.width:2
            Face {anchors.centerIn:parent;color:instrument.ivory;visible:world.muted;text:"M";font.pixelSize:26}
        }
        Face {
            width:parent.width;y:506;height:57;font.pixelSize:27
            font.underline:roseTouch.containsMouse;color:rose.marked?instrument.lit:instrument.gold
            text:world.muted?"M   ·   Unmute world":"M   ·   Mute world"
        }
        Type {
            y:566;height:33;width:parent.width;font.pixelSize:21
            color:instrument.silver;horizontalAlignment:Text.AlignHCenter
            text:!world.live?"Study asleep":world.muted?"World muted":!world.levels[0]?"Master at zero":
                 world.duck && world.playing?"Music quieter during media playback":"World audio only"
        }
        MouseArea {
            id:roseTouch;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor
            onClicked:{gateway.cursor=6;world.action("mute")}
        }
    }
    Item {
        x:1150;y:697;width:459;height:124;enabled:world.live;opacity:enabled?1:.45
        readonly property bool mark:next.containsMouse || gateway.cursor===9
        Type {
            width:parent.width;height:55
            font.pixelSize:28;horizontalAlignment:Text.AlignHCenter
            text:world.piece || "Music"
        }
        Face {
            width:parent.width;height:40;y:57
            text:"Next piece   ›";font.pixelSize:20
            font.underline:parent.mark;color:parent.mark?instrument.lit:instrument.gold
        }
        MouseArea {
            id:next;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor
            onClicked:{gateway.cursor=9;world.tell("piece");instrument.hearing=-1}
        }
    }
}
