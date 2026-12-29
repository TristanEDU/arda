import QtQuick
import Quickshell
import Quickshell.Hyprland

Item {
    id: chart
    required property var world
    required property string face
    required property string bodyFace
    // Coordinates are measured on the flat open atlas at 1672 × 941.
    readonly property var towns: [[390,356],[535,285],[674,201],[719,431],[970,340],[979,545],[1176,572],[1317,445],[1440,278],[238,261]]
    property int under:-1
    property int over:-1
    property string carrying:""
    property point pointer:Qt.point(0,0)
    property int first:0
    property int focusTown:-1
    property int scope:-1
    property var choice:null
    property bool lostChoice:false
    readonly property var all:visible&&world.council?Hyprland.toplevels.values.filter(w=>w.wayland && !w.wayland.parent && w.workspace?.id>0):[]
    readonly property var windowList:scope<0?all:all.filter(w=>w.workspace?.id===scope+1)
    property bool selectionSet:false
    readonly property int selected:choice?windowList.indexOf(choice):-1
    readonly property int preview:selected>=0?selected:hovered
    readonly property int shown:over>=0?over:under>=0?under:focusTown>=0?focusTown:
        preview>=0?(windowList[preview]?.workspace?.id??0)-1:scope
    readonly property string location:world.roads[shown>=0?shown:world.current-1]??"Beyond the map"
    onAllChanged:if(!all.length && carrying)clearDrag()
    readonly property int lastPage:6*Math.max(0,Math.floor((windowList.length-1)/6))
    readonly property int pages:lastPage/6+1
    readonly property string folio:pages>1?"    "+(first/6+1)+" / "+pages:""
    readonly property var local:shown<0?[]:all.filter(w=>w.workspace?.id===shown+1)
    // These are the same ten points as the desk and the workspace keys.
    // Only the rollers move. The chart stays under the pointer throughout.
    property real roll:0
    readonly property bool canUnfurl:visible && world.council && world.turnPages && !world.still && !world.hiddenForLock
    function flatten(){
        unfurl.stop()
        roll=0
    }
    onVisibleChanged:if(!visible){clearDrag();reset()}
    // Evaluate visibility, page choice and layer readiness as one binding.
    // A visibility callback can still see its old derived value.
    onCanUnfurlChanged:{
        flatten()
        if(canUnfurl)unfurl.restart()
    }
    NumberAnimation {
        id:unfurl
        target:chart;property:"roll";from:1;to:0;duration:352
        easing.type:Easing.InOutCubic
    }
    onWindowListChanged:{
        if(selectionSet && (!choice || !windowList.includes(choice))){
            selectionSet=false
            lostChoice=true
            choice=null
        }
        if(selected>=0)first=6*Math.floor(selected/6)
        else first=Math.min(first,lastPage)
    }
    property int hovered:-1
    property int grabbed:-1
    property var movingWindow:null
    property int pressedTown:-1
    property string moved:""
    property int movingTo:0
    readonly property var target:moved?all.find(w=>String(w.address)===moved):null
    readonly property bool arrived:!!target && target.workspace?.id===movingTo
    Timer {id:message;interval:1800;onTriggered:chart.moved=""}
    function clearDrag(){
        carrying="";over=-1;under=-1;grabbed=-1;hovered=-1;pressedTown=-1;movingWindow=null
    }
    function reset(){
        selectionSet=false;choice=null;lostChoice=false;focusTown=-1;scope=-1;first=0;moved=""
    }
    function back(){
        if(carrying){clearDrag();return true}
        if(scope>=0){reset();return true}
        return false
    }
    function steward(w){
        return w?world.agentRows.find(a=>a.target && a.target===w.wayland):null
    }
    function progress(agent){
        return agent?({"approval":"Needs approval","error":"Error","running":"Running","finished":"Finished"})[agent.task]??"":""
    }
    function title(w,brief=false){
        if(!w)return ""
        const agent=steward(w)
        if(agent){
            const name=world.companions.find(a=>a.id===agent.id)?.label??agent.label
            // Keep two shells of one agent distinct when their priority changes.
            const group=all.filter(other=>steward(other)?.id===agent.id)
            const label=name+(group.length>1?" "+(group.indexOf(w)+1):"")
            const state=progress(agent)
            return label+(!brief && state?"  ·  "+state:"")
        }
        return world.windowTitle(w.wayland)
    }
    function urgent(w){
        const agent=steward(w)
        return !world.quiet && !!agent && (agent.task==="approval"||agent.task==="error")
    }
    function offset(i){ return i*200+(i>=3?91:0) }
    function rectAt(x,y) {
        if(y<691||y>750)return -1
        for(let i=0;i<Math.min(6,windowList.length-first);i++){
            const start=183+offset(i)
            if(x>=start && x<=start+192)return first+i
        }
        return -1
    }
    Connections {
        target:chart.world
        function onInspectRequested(town){
            chart.clearDrag()
            chart.reset()
            chart.inspect(town)
        }
    }
    function inspect(n){
        if(n<0||n>=towns.length)return
        if(scope===n){reset();return}
        clearDrag();reset()
        scope=n
        focusTown=n
        world.tell("navigation")
    }
    function advance(direction){
        const next=Math.max(0,Math.min(first+direction*6,lastPage))
        if(first!==next){
            selectionSet=false;choice=null;lostChoice=false;hovered=-1;focusTown=-1
            first=next
            world.tell("navigation")
        }
    }
    function step(direction){
        if(!windowList.length)return
        const i=selected<0?(direction>0?first:Math.min(first+5,windowList.length-1)):
            (selected+direction+windowList.length)%windowList.length
        choice=windowList[i];selectionSet=true
        first=6*Math.floor(i/6)
        focusTown=-1;under=-1;hovered=-1;lostChoice=false;moved=""
    }
    function keys(e){
        flatten()
        if(carrying)return true
        const k=e.key
        if(k===Qt.Key_Left||k===Qt.Key_Right){
            const way=k===Qt.Key_Right?1:-1
            const n=focusTown<0?(world.current>=1&&world.current<=10?world.current-1:0):focusTown
            focusTown=(n+way+10)%10;under=-1;hovered=-1;selectionSet=false;choice=null;lostChoice=false;moved=""
        }else if(k===Qt.Key_Tab||k===Qt.Key_Backtab||k===Qt.Key_Down||k===Qt.Key_Up){
            step(k===Qt.Key_Down||k===Qt.Key_Tab?1:-1)
        }else if(k===Qt.Key_PageUp||k===Qt.Key_PageDown)advance(k===Qt.Key_PageDown?1:-1)
        else if(k===Qt.Key_Space){
            if(!e.isAutoRepeat)inspect(shown>=0?shown:world.current-1)
        }else if(k===Qt.Key_Enter||k===Qt.Key_Return){
            if(lostChoice)return true
            if(selected>=0)world.bring(choice.wayland)
            else if(focusTown>=0)world.go(focusTown+1)
            else if(scope>=0)world.go(scope+1)
        }else return false
        return true
    }
    function moveSelected(id){
        if(lostChoice||carrying)return
        const w=choice??windowList[first]
        if(w && windowList.includes(w))moveHere(w,id)
    }
    function near(point) {
        let best=-1,dist=1e8
        for(let i=0;i<towns.length;i++){
            const deltaX=Math.abs(towns[i][0]-point.x),deltaY=point.y-towns[i][1]
            const d=deltaX*deltaX+deltaY*deltaY
            if(deltaX<=75 && deltaY>=-60 && deltaY<=69 && d<dist){best=i;dist=d}
        }
        return best
    }
    function moveHere(w,id){
        if(!w || !windowList.includes(w))return
        const address=String(w.address)
        if(!/^(0x)?[0-9a-f]+$/i.test(address)|| !Number.isInteger(id) || id<1 || id>10)return
        const hex=address.startsWith("0x")?address:"0x"+address
        moved=address;movingTo=id
        message.restart()
        Hyprland.dispatch('hl.dsp.window.move({ workspace = "'+id+'", window = "address:'+hex+'", follow = false })')
        world.tell("navigation")
    }
    Image {
        id:plate
        anchors.fill:parent;source:"file://"+chart.world.project+"/art/scroll.png";mipmap:true
    }
    Canvas {
        anchors.fill:parent
        onPaint:{
            const c=getContext("2d")
            c.reset()
            const order=[9,0,1,2,3,4,5,6,7,8]
            for(let i=1;i<order.length;i++){
                const a=chart.towns[order[i-1]],b=chart.towns[order[i]]
                const steps=Math.round(Math.hypot(a[0]-b[0],a[1]-b[1])/10)
                for(let j=1;j<steps;j++){
                    const t=j/steps
                    c.fillStyle="#88351f";c.strokeStyle="#fde7a9";c.lineWidth=1.6
                    c.beginPath();c.arc(a[0]+(b[0]-a[0])*t+12*Math.sin(t*6.28),a[1]+(b[1]-a[1])*t+11*Math.sin(t*3.14),3.12,0,Math.PI*2);c.stroke();c.fill()
                }
            }
        }
    }
    component Ink:Text{
        font.family:chart.bodyFace;font.pixelSize:24;color:"#392714";textFormat:Text.PlainText
        elide:Text.ElideRight;verticalAlignment:Text.AlignVCenter
    }
    component Inscription:Ink {
        color:"#6d301b";font.family:chart.face;font.pixelSize:22
        horizontalAlignment:Text.AlignHCenter
        font.letterSpacing:1
    }
    Inscription {
        x:612;y:85;width:448;height:61
        font.pixelSize:37;font.letterSpacing:3
        text:"The Roads"
    }
    Inscription {
        z:5;x:340;y:112;width:212;height:46
        text:"R    ·    Council"
        color:backWest.containsMouse?"#9d281b":"#54311d"
        font.underline:backWest.containsMouse
        MouseArea {
            id:backWest;anchors.fill:parent;anchors.leftMargin:-180
            anchors.topMargin:-23;hoverEnabled:true;cursorShape:Qt.PointingHandCursor
            onClicked:chart.world.chapter("council")
        }
    }
    Inscription {
        z:5;x:1183;y:112;width:258;height:46
        text:chart.scope>=0?"Esc    ·    Show all":chart.world.fromStudy==="roads"?"Esc    ·    Close":"Esc    ·    Return"
        color:goBack.containsMouse?"#9d281b":"#54311d"
        font.underline:goBack.containsMouse
        MouseArea {
            id:goBack;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor
            onClicked:if(!chart.back())chart.world.back()
        }
    }
    // Each landmark uses one square of the illuminated atlas. The same
    // position is the target for the map, the keyboard and a dragged window.
    // All ten items share one decoded atlas. A different sourceClipRect on
    // each Image decoded the same large PNG ten times during shell startup.
    component Cameo: Item {
        id:landmark
        required property int town
        readonly property real fit:Math.min(width/356,height/350)
        Item {
            anchors.centerIn:parent
            width:356*landmark.fit;height:350*landmark.fit
            clip:true
            Image {
                id:atlas
                source:"file://"+chart.world.project+"/art/places.png"
                width:1448*landmark.fit;height:1086*landmark.fit
                x:-((landmark.town%4)*362+3)*landmark.fit
                y:-(Math.floor(landmark.town/4)*362+3)*landmark.fit
                smooth:true;mipmap:true
            }
        }
    }
    component Seal:Rectangle{
        property bool urgent:false
        property bool vivid:false
        property int town:0
        radius:width*.5
        border.color:"#57341d";border.width:1.8
        color:urgent?"#b53919":"#1d483f"
        Rectangle {anchors.fill:parent;anchors.margins:3;color:"transparent";border.color:parent.vivid?"#efcf7d":"#ad843d";radius:width*.5}
        Ink {
            anchors.centerIn:parent
            color:parent.vivid?"#fff4c9":"#392213"
            text:parent.town+1;font.pixelSize:parent.height*.614;font.family:chart.face;font.bold:true
        }
    }
    Repeater {
        model:chart.towns
        Item {
            id:site
            required property int index
            required property var modelData
            x:modelData[0]-75;y:modelData[1]-60;width:150;height:129
            readonly property var openHere:chart.all.filter(w=>w.workspace?.id===index+1)
            readonly property int count:openHere.length
            readonly property bool urgent:!chart.world.quiet && openHere.some(w=>chart.urgent(w))
            readonly property bool current:chart.world.current===index+1
            readonly property bool hot:chart.shown===index
            readonly property bool scoped:chart.scope===index
            readonly property color ink:urgent?"#ab3d1d":current?"#742119":count?"#19483c":"#4a3018"
            z:hot?2:1
            Item {
                width:110;height:102;anchors.horizontalCenter:parent.horizontalCenter
                scale:site.hot?1.12:1
                transformOrigin:Item.Bottom
                Behavior on scale {enabled:!chart.world.still;NumberAnimation {duration:135;easing.type:Easing.OutCubic}}
                Cameo {anchors.fill:parent;town:site.index}
            }
            Rectangle {
                y:96;height:33;width:Math.max(96,place.implicitWidth+24)
                anchors.horizontalCenter:parent.horizontalCenter
                color:site.hot||site.scoped?"#ffeaaf":"#fce4b2"
                border.color:site.ink;border.width:site.hot?2.3:1.3
                radius:9
                Ink {
                    id:place;anchors.centerIn:parent;font.pixelSize:21;font.bold:true
                    text:chart.world.roads[site.index]+(site.count?"  ·  "+site.count:"")
                    color:site.ink
                }
            }
            Seal {
                x:9;y:54;width:47;height:47;town:site.index
                vivid:site.current||site.hot||!!site.count||site.scoped
                color:site.hot?"#934122":vivid?site.ink:"#f7dea3"
                Rectangle {
                    visible:site.current || site.urgent;anchors.centerIn:parent
                    width:parent.width;height:width;radius:width*.5;color:"transparent";border.color:site.ink;border.width:2
                    scale:1.145
                    SequentialAnimation on scale {
                        running:chart.visible && site.urgent && !chart.world.still && chart.world.council
                        loops:Animation.Infinite
                        NumberAnimation{from:1.05;to:1.26;duration:1160;easing.type:Easing.InOutSine}
                        NumberAnimation{to:1.05;duration:1060;easing.type:Easing.InOutSine}
                    }
                }
            }
            // A pennant marks the current town independently of colour.
            Item {
                visible:site.current || site.urgent
                x:113;y:5;width:28;height:62
                Rectangle {x:0;y:1;width:3;height:48;color:"#412811"}
                Rectangle {x:-2;y:0;width:7;height:7;rotation:45;color:"#ddb768";border.color:"#553014"}
                Rectangle {
                    x:2;y:7;width:27;height:23;radius:2;border.color:"#542915";color:site.urgent?"#bd3919":"#742119"
                    Ink {anchors.centerIn:parent;text:site.urgent?"!":"✦";font.bold:true;font.pixelSize:18;color:"#fff1be"}
                }
            }
        }
    }
    Ink {
        x:159;y:645;width:624;height:44; horizontalAlignment:Text.AlignHCenter
        font.pixelSize:23
        style:Text.Outline;styleColor:"#e5ffe5b1"
        color:chart.arrived?"#19483c":"#482d15"
        text:chart.carrying?chart.over>=0?"Move to "+chart.location:"Drop on a settlement":
             chart.arrived?"Now in "+chart.world.roads[chart.movingTo-1]+"   ·   "+chart.title(chart.target):
             chart.lostChoice?"Choose a window again":
             chart.scope>=0?chart.world.roads[chart.scope]+"   ·   "+chart.windowList.length+" here    ·    Esc for all":
             chart.preview>=0?chart.title(chart.windowList[chart.preview]):
             "Travel   ·   1–0        Current   ·   "+(chart.world.roads[chart.world.current-1]??"Beyond")
    }
    Ink {
        x:883;y:645;width:627;height:44;horizontalAlignment:Text.AlignHCenter
        font.pixelSize:23
        style:Text.Outline;styleColor:"#e5ffe5b1"
        text:chart.scope>=0 && !chart.windowList.length?"No windows here   ·   Click the town to visit":
             chart.focusTown>=0?(chart.focusTown===chart.scope?"Space   ·   Show all":"Space   ·   Inspect "+chart.world.roads[chart.focusTown])+"       Enter   ·   Visit":
             chart.selected>=0?"Enter   ·   Resume       Shift + 1–0   ·   Move":
             chart.hovered>=0?"Click to resume       Drag to move":
             chart.shown<0?chart.windowList.length?(chart.pages>1?"Tab selects a window    ·    Drag to move":"Click to resume    ·    Drag to move"):"Choose a settlement to visit":
             chart.local.map(w=>chart.title(w)).join("  ·  ") || "Empty workspace"
    }
    Item {
        id:taskStrip;x:183;y:691;width:1283;height:60;z:1
        Repeater {
            model:chart.windowList.slice(chart.first,chart.first+6)
            Item {
                id:task
                required property int index
                required property var modelData
                readonly property int town:(modelData?.workspace?.id??0)-1
                readonly property bool picked:chart.selected===chart.first+index
                readonly property bool hot:chart.hovered===chart.first+index||picked
                readonly property bool urgent:chart.urgent(modelData)
                x:chart.offset(index);height:60;width:192
                Rectangle {
                    x:17;y:4;height:parent.height-8;width:parent.width-18;radius:6
                    color:task.hot?"#f6d282":"#c0fff2c7";border.color:task.urgent||task.picked?"#762519":"#ac7b3c";border.width:task.hot?2:1
                }
                Seal {
                    y:9;width:42;height:42;town:task.town;vivid:true;urgent:task.urgent
                    color:urgent?"#b53a1b":task.hot?"#743122":"#20473c"
                }
                Ink {
                    x:49;y:3;width:136;height:30;font.pixelSize:21;color:"#34200f"
                    text:chart.title(task.modelData,true);font.bold:task.hot
                }
                Ink {
                    x:49;y:28;width:136;height:29;font.pixelSize:18;minimumPixelSize:14;fontSizeMode:Text.HorizontalFit;color:task.urgent?"#992914":"#5c3718"
                    text:chart.progress(chart.steward(task.modelData)) || chart.world.roads[task.town] || "Beyond the map"
                }
            }
        }
        Repeater {
            model:[-1,1]
            Rectangle {
                id:turn
                required property int modelData
                x:modelData<0?-54:1290;y:9;width:42;height:42;radius:21
                visible:modelData<0?chart.first>0:chart.first<chart.lastPage
                color:arrow.containsMouse?"#78301a":"#ffe5a8";border.color:"#58321c";border.width:2
                Ink {
                    anchors.centerIn:parent;anchors.verticalCenterOffset:-3
                    text:turn.modelData<0?"‹":"›";font.pixelSize:40;font.bold:true
                    color:arrow.containsMouse?"#fff4c9":"#562e19"
                }
                MouseArea {
                    id:arrow;anchors.fill:parent;anchors.margins:-3;hoverEnabled:true
                    cursorShape:Qt.PointingHandCursor;onClicked:chart.advance(parent.modelData)
                }
            }
        }
    }
    Ink {
        x:184;y:751;width:579;height:34;horizontalAlignment:Text.AlignHCenter;font.pixelSize:19
        text:chart.scope>=0?"All settlements":"Right-click a town or use ← → and Space"
        font.underline:allTowns.containsMouse
        MouseArea {
            id:allTowns;enabled:chart.scope>=0;anchors.fill:parent;hoverEnabled:true
            cursorShape:Qt.PointingHandCursor;onClicked:chart.reset()
        }
    }
    Ink {
        x:919;y:751;width:574;height:34;horizontalAlignment:Text.AlignHCenter;font.pixelSize:19
        text:(chart.pages>1?"PgUp   ·   PgDn":"Tab to select    ·    Shift + 1–0 to move")+chart.folio
    }
    // One grab spans the entire chart. If a client disappears during a
    // drag, cancel it rather than picking up the new item at its old index.
    MouseArea {
        id:surface
        x:148;y:138;width:1376;height:613
        acceptedButtons:Qt.LeftButton|Qt.RightButton
        hoverEnabled:true;preventStealing:true
        cursorShape:chart.carrying?Qt.ClosedHandCursor:chart.hovered>=0?Qt.OpenHandCursor:chart.under>=0?Qt.PointingHandCursor:Qt.ArrowCursor
        function locate(mouse){
            const pos=mapToItem(chart,mouse.x,mouse.y)
            chart.pointer=pos
            chart.under=chart.near(pos)
            chart.hovered=chart.rectAt(pos.x,pos.y)
            if(chart.carrying)chart.over=chart.under
        }
        onPressed:mouse=>{
            chart.flatten()
            locate(mouse)
            chart.pressedTown=chart.under
            if(mouse.button===Qt.RightButton)return
            chart.grabbed=chart.hovered
            if(chart.grabbed>=0){
                chart.movingWindow=chart.windowList[chart.grabbed]
                chart.carrying=String(chart.movingWindow.address)
            }
        }
        onPositionChanged:mouse=>locate(mouse)
        onReleased:mouse=>{
            locate(mouse)
            const w=chart.movingWindow,started=!!chart.carrying
            const dest=chart.under
            const same=chart.hovered===chart.grabbed
            const hit=dest>=0 && chart.pressedTown===dest
            chart.clearDrag()
            if(mouse.button===Qt.RightButton){
                if(hit)chart.inspect(dest)
            }else if(started){
                if(!w || !chart.windowList.includes(w))return
                if(dest>=0)chart.moveHere(w,dest+1)
                else if(same)chart.world.bring(w.wayland)
            }else if(hit)chart.world.go(dest+1)
        }
        onWheel:wheel=>{
            if(!chart.carrying && wheel.angleDelta.y)chart.advance(wheel.angleDelta.y<0?1:-1)
        }
        onExited:if(!pressed)chart.clearDrag()
        onCanceled:chart.clearDrag()
    }
    Ink {
        visible:!!chart.carrying&&chart.pointer.y<676
        x:Math.min(chart.pointer.x+20,chart.width-width-98);y:chart.pointer.y
        text:chart.over>=0?"Move to "+chart.location:"◆"
        style:Text.Outline;styleColor:"#f4d399";font.bold:true
    }
    // The spindle and its contact shadow travel over the paper. Both
    // ends sit on a stationary timber surface. No layer here takes input.
    Repeater {
        model:2
        Item {
            required property int index
            readonly property bool west:index===0
            readonly property real span:Math.round(chart.roll*(chart.width*.5-132))
            visible:chart.roll>0
            z:9
            width:span+137;height:chart.height
            x:west?0:chart.width-width
            opacity:Math.min(1,chart.roll*31)
            clip:true
            Image {
                x:parent.west?0:parent.width-chart.width
                width:chart.width;height:chart.height
                source:"file://"+chart.world.project+"/study/walnut.png"
                sourceSize:Qt.size(1092,660)
                fillMode:Image.PreserveAspectCrop
                mipmap:true
            }
            Rectangle {anchors.fill:parent;color:"#ad140904"}
            // The roller shows the actual edge of the spread. Clip the
            // shared image in the scene, without decoding it again per edge.
            Item {
                id:lip
                readonly property bool leftEdge:parent.west
                x:leftEdge?parent.span:0
                width:137;height:parent.height;clip:true
                Image {
                    x:lip.leftEdge?0:lip.width-chart.width
                    height:chart.height;width:chart.width
                    source:plate.source;mipmap:true
                }
            }
        }
    }
}
