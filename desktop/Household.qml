import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Bluetooth

// Loaded only while using the open instrument cabinet. No device names, profiles or
// activity samples go to the 3D process or a file.
Item {
    id:house
    readonly property var book:gateway
    readonly property var world:book.world
    readonly property string section:book.page
    readonly property var names:["System audio","The beacons","Bluetooth","The forge","Power"]
    readonly property var margins:["Horn and voice","Network","Paired devices","System monitor","Energy"]
    readonly property int tab:book.deviceKeys.indexOf(section)
    property var dataNow:({})
    property string request:""
    property bool changing:false
    property bool answered:false
    property string message:""
    property string pending:""
    property int cursor:0
    property var history:[]
    property int cpu:-1
    readonly property bool system:section==="monitor" || section==="power" || section==="network"
    readonly property bool measuring:section==="monitor"
    readonly property bool collected:dataNow.page===section
    readonly property var sink:section==="audio"?Pipewire.defaultAudioSink:null
    readonly property var mic:section==="audio"?Pipewire.defaultAudioSource:null
    readonly property var outputs:section==="audio"?Pipewire.nodes.values.filter(n=>n && n.isSink && !n.isStream && n.audio):[]
    PwObjectTracker {objects:house.outputs.concat([house.mic,house.sink]).filter((n,i,a)=>n && i===a.indexOf(n))}
    readonly property var radio:section==="bluetooth"?Bluetooth.defaultAdapter:null
    readonly property var paired:radio?radio.devices.values.filter(d=>d && (d.paired||d.connected)):[]
    function label(n){return n?.description||n?.nickname||n?.name||"Device"}
    function pct(n){return Math.max(0,Math.min(100,Math.round(n)))}
    function charge(c){
        let s=c.charge+"%   ·   "+c.state
        if(c.minutes)s+="   ·   about "+Math.floor(c.minutes/60)+"h "+(c.minutes%60)+"m"
        return s
    }
    function flash(note){ message=note;clearMessage.restart() }
    function clearChoice(){ pending="";expire.stop() }
    function dismiss(){
        if(!pending)return false
        clearChoice()
        return true
    }
    function reset(){
        dataNow={};history=[];cpu=-1;cursor=0;message=""
        clearChoice()
        Qt.callLater(refresh)
    }
    onSectionChanged:reset()
    Component.onCompleted:reset()
    Timer { id:expire;interval:6000;onTriggered:house.clearChoice() }
    Timer { id:clearMessage;interval:4800;onTriggered:house.message="" }
    Timer {
        interval:house.measuring?1260:6100
        running:house.visible && house.system;repeat:true
        onTriggered:if(!house.pending)house.refresh()
    }
    function refresh(verb="",target=""){
        if(!visible || !system || reader.running)return
        request=section;answered=false;changing=!!verb
        const base=["python3","-I",world.project+"/desktop/steward.py",section]
        reader.command=verb?base.concat([verb,target]):base
        reader.running=true
    }
    function accept(record){
        if(record.page!==section)return
        answered=true
        if(measuring && dataNow.ticks>0 && record.ticks>dataNow.ticks){
            cpu=pct(100*(1-(record.rest-dataNow.rest)/(record.ticks-dataNow.ticks)))
            history=history.concat([cpu]).slice(-44)
        }
        dataNow=record
        if(record.changed===false)flash("No change confirmed. Try Omarchy with O.")
        else if(record.changed===true)flash("Updated")
    }
    Process {
        id:reader
        environment:house.world.childEnv
        stdout:SplitParser { onRead:line=>{try{house.accept(JSON.parse(line))}catch(e){}} }
        onExited:{
            house.changing=false
            if(house.request!==house.section)Qt.callLater(house.refresh)
            else if(!house.answered)house.dataNow={page:house.section,ok:false}
        }
    }
    readonly property string summary:{
        const data=dataNow
        if(system && !collected)return "Reading…"
        if(system && !data.ok)return "No reading available"
        switch(section){
        case "audio":return sink?"System volume affects every app":"No output detected"
        case "network":
            return ({"full":"Internet available","portal":"Sign-in required","limited":"Limited access","none":"No internet access"})[data.access] || data.summary || "Connection unknown"
        case "bluetooth":return !radio?"No adapter detected":!radio.enabled?"Radio off":paired.length?paired.filter(d=>d.connected).length+" connected   ·   "+paired.length+" known":"No paired devices"
        case "power":return data.cells?.map(charge).join("    /    ")||"No battery reading"
        case "monitor":return [data.cores+" logical cores",data.temperature!=null?data.temperature+" °C":"",data.load!=null?"Load   "+data.load:""].filter(Boolean).join("   ·   ")
        default:return ""
        }
    }
    readonly property string guide:{
        if(pending)return "Confirm again to apply   ·   Esc cancels"
        if(changing)return "Waiting for the system…"
        if(message)return message
        switch(section){
        case "audio":return "← →  volume    ·    Shift  1%    ·    Enter  mute / select"
        case "network":return "Saved connections   ·   O to join another"
        case "bluetooth":return "Select a device   ·   O to pair a new one"
        case "power":return "Choose a profile   ·   Enter to review"
        default:return "Live while this page is open"
        }
    }
    readonly property var rows:{
        const a=[]
        if(section==="audio"){
            if(sink?.audio)a.push({op:"output",name:label(sink),node:sink})
            if(mic?.audio)a.push({op:"input",name:label(mic),node:mic})
            for(const n of outputs)if(n!==sink)a.push({op:"route",name:label(n),node:n,detail:"Use as output",key:"route"+n.id})
        }else if(section==="bluetooth" && radio){
            const enabled=radio.enabled
            a.push({op:"radio",name:"Bluetooth",state:enabled?"On":"Off",detail:enabled?"Turn off Bluetooth":"Turn on Bluetooth",key:"radio"+enabled,node:radio,next:!enabled})
            if(enabled)for(const d of paired){
                const connected=d.connected
                const power=d.batteryAvailable?"   ·   "+Math.round(d.battery*100)+"%":""
                a.push({op:"blue",name:d.name||d.deviceName||"Device",state:connected?"Connected":"Paired",detail:(connected?"Disconnect":"Connect")+power,key:"device"+d.address+connected,node:d,next:!connected})
            }
        }else if(collected && dataNow.ok && section==="network"){
            const state=dataNow.wifi
            if(state){
                const on=state==="enabled"
                a.push({op:"wifi",target:on?"off":"on",name:"Wi-Fi",state:on?"On":"Off",detail:on?"Turn off Wi-Fi":"Turn on Wi-Fi",key:"wifi"+state})
            }
            for(const p of dataNow.profiles){
                a.push({op:p.active?"down":"up",target:p.id,name:p.name||"Saved connection",state:p.active?"Active":"Saved",detail:p.type+"    ·    "+(p.active?"Disconnect":"Connect"),key:"link"+p.id+p.active})
            }
        }else if(collected && dataNow.ok && section==="power"){
            for(const p of dataNow.profiles){
                const current=dataNow.current===p.id
                a.push({op:"select",target:p.id,name:p.name,state:current?"In use":"",detail:current?"Current profile":"Switch profile",key:"profile"+p.id,current:current})
            }
        }
        return a
    }
    onRowsChanged:{
        if(cursor>=rows.length)cursor=Math.max(0,rows.length-1)
        if(pending && rows[cursor]?.key!==pending)clearChoice()
    }
    function move(i){
        if(!rows.length)return
        if(i!==cursor)clearChoice()
        cursor=(i+rows.length)%rows.length
        items.positionViewAtIndex(cursor,ListView.Contain)
    }
    function slider(row){return row?.op==="input" || row?.op==="output"}
    function valid(row){
        return row?.node && (row.op==="input"?row.node===mic:row.node===sink) && !!row.node.audio
    }
    function volume(row,fraction){
        if(!valid(row))return
        row.node.audio.volume=Math.max(0,Math.min(1,fraction))
    }
    function invoke(i){
        const row=rows[i]
        if(!row || row.current || changing || world.hiddenForLock)return
        move(i)
        message=""
        if(slider(row)){
            if(valid(row))row.node.audio.muted=!row.node.audio.muted
            return
        }
        if(!row.key || row.key!==pending){
            pending=row.key;expire.restart()
            return
        }
        if(system && reader.running){flash("Refreshing…");return}
        clearChoice()
        switch(row.op){
        case "route":
            if(outputs.includes(row.node))Pipewire.preferredDefaultAudioSink=row.node
            break
        case "blue":
            if(radio?.enabled && paired.includes(row.node))row.node.connected=row.next
            break
        case "radio":
            if(radio && radio===row.node)radio.enabled=row.next
            break
        default:refresh(row.op,row.target)
        }
    }
    function handle(e){
        const k=e.key
        if(k===Qt.Key_Escape)return dismiss()
        if(k===Qt.Key_O){if(!e.isAutoRepeat)world.showPanel(section);return true}
        if(k===Qt.Key_PageUp || k===Qt.Key_PageDown){
            const keys=book.deviceKeys
            world.chapter(keys[(tab+keys.length+(k===Qt.Key_PageUp?-1:1))%keys.length])
            return true
        }
        const row=rows[cursor]
        if(k===Qt.Key_Left || k===Qt.Key_Right){
            if(slider(row) && valid(row)){
                const step=(e.modifiers&Qt.ShiftModifier)?1:5
                const vol=Math.round(row.node.audio.volume*100)
                const next=vol+(k===Qt.Key_Right?step:-step)
                if(vol<=100)volume(row,next/100)
                else if(next<vol)row.node.audio.volume=next/100
            }
        }else if(k===Qt.Key_Tab || k===Qt.Key_Down)move(cursor+1)
        else if(k===Qt.Key_Backtab || k===Qt.Key_Up)move(cursor-1)
        else if(k===Qt.Key_Home)move(0)
        else if(k===Qt.Key_End)move(rows.length-1)
        else if(k===Qt.Key_Return || k===Qt.Key_Enter || k===Qt.Key_Space){
            if(!e.isAutoRepeat)invoke(cursor)
        }else return false
        return true
    }
    component Glyph:Text {
        font.family:house.book.bodyFace
        font.pixelSize:26
        textFormat:Text.PlainText
        renderType:Text.QtRendering
        style:Text.Raised;styleColor:"#af0a0301"
        color:house.ink
        elide:Text.ElideRight
        verticalAlignment:Text.AlignVCenter
    }
    component Heading:Glyph {
        font.family:house.book.face
        color:house.wine
        font.letterSpacing:1
        horizontalAlignment:Text.AlignHCenter
    }
    component Note:Glyph {
        color:house.umber
        horizontalAlignment:Text.AlignHCenter
        font.pixelSize:22
    }
    component Line:Item {
        width:parent.width;height:12
        Rectangle {width:parent.width;height:1;anchors.centerIn:parent;color:house.line}
        Repeater {
            model:3
            Rectangle {
                required property int index
                anchors.centerIn:parent;anchors.horizontalCenterOffset:(index-1)*14
                width:index===1?8:4;height:width;rotation:45;color:house.wine
            }
        }
    }
    component Link:Heading {
        signal press()
        height:48
        font.pixelSize:22
        font.underline:tap.containsMouse
        color:tap.containsMouse?house.wine:house.pine
        font.bold:true
        MouseArea {id:tap;anchors.fill:parent;anchors.margins:-5;hoverEnabled:true;cursorShape:Qt.PointingHandCursor;onClicked:parent.press()}
    }
    // The same cabinet opened to its working face. No measurement is
    // inferred from a missing adapter, battery or sample.
    readonly property color ink:"#fff1d9"
    readonly property color umber:"#eac599"
    readonly property color wine:"#ffcf78"
    readonly property color pine:"#a1e3db"
    readonly property color line:"#806f583f"
    readonly property bool moving:visible && world.turnPages && !world.still && !world.hiddenForLock
    Rectangle {anchors.fill:parent;color:"#21140f"}
    Image {
        anchors.fill:parent;smooth:true;mipmap:true
        source:"file://"+house.world.project+"/art/workings.png"
    }
    Heading {
        x:412;y:8;width:858;height:79;font.pixelSize:46
        text:house.names[house.tab]??"";color:house.ink
    }
    Link {x:67;y:21;width:265;text:"H  ·  Household";onPress:house.world.chapter("house")}
    Link {x:1309;y:21;width:283;text:"O  ·  Omarchy";onPress:house.world.showPanel(house.section)}
    Note {
        x:35;y:852;width:399;height:74
        text:"PgUp   /   PgDn    ·    Instruments"
    }
    Link {
        x:1238;y:858;width:331;height:62
        text:house.pending?"Esc  ·  Cancel":"Esc  ·  Return"
        onPress:if(!house.dismiss())house.world.back()
    }
    Repeater {
        model:house.names
        Item {
            id:tool
            required property int index
            required property string modelData
            readonly property bool chosen:index===house.tab
            x:22;y:138+index*132;width:355;height:124
            Rectangle {
                visible:tool.chosen || selection.containsMouse;anchors.fill:parent
                gradient:Gradient {
                    orientation:Gradient.Horizontal
                    GradientStop {position:0;color:"#00ec9f5e"}
                    GradientStop {position:.29;color:"#2be89a5c"}
                    GradientStop {position:.8;color:"#34e89a5c"}
                    GradientStop {position:1;color:"#00ec9f5e"}
                }
            }
            Item {
                x:5;y:12;width:101;height:101;clip:true
                scale:tool.chosen?1.05:.95
                Behavior on scale {enabled:house.moving;NumberAnimation {duration:110}}
                Image {
                    width:303;height:202
                    x:-(tool.index%3)*101;y:-Math.floor(tool.index/3)*101
                    source:"file://"+house.world.project+"/art/household.png"
                    smooth:true;mipmap:true
                }
            }
            Glyph {
                x:124;y:10;width:228;height:61
                text:tool.modelData;font.pixelSize:30
                font.underline:selection.containsMouse;color:tool.chosen?house.wine:house.ink
            }
            Glyph {
                x:125;y:65;width:227;height:40
                text:house.margins[tool.index];font.pixelSize:23;color:house.umber
            }
            MouseArea {
                id:selection;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor
                onClicked:house.world.chapter(house.book.deviceKeys[tool.index])
            }
        }
    }
    Item {
        id:meter
        x:544;y:270;width:256;height:256
        readonly property var selection:house.rows[house.cursor]??null
        readonly property bool manual:house.section==="audio" && house.slider(selection) && !!house.valid(selection)
        readonly property var battery:house.section==="power"?house.dataNow.cells?.[0]:null
        readonly property bool linked:house.section==="bluetooth" && !!house.radio
        readonly property bool cell:linked && selection?.op==="blue" && !!selection.node?.batteryAvailable
        readonly property real level:{
            if(manual)return Math.round(selection.node.audio.volume*100)
            if(house.measuring)return house.cpu
            if(battery && Number.isFinite(battery.charge))return battery.charge
            if(cell)return Math.round(selection.node.battery*100)
            return -1
        }
        readonly property string mark:{
            if(manual)return selection.op==="input"?"Mic":"Output"
            if(cell || house.section==="power")return "Battery"
            if(house.measuring)return "CPU"
            if(linked)return "Paired"
            if(house.section==="network")return "Wi-Fi"
            return "—"
        }
        readonly property string value:{
            if(level>=0)return level+"%"
            if(linked)return house.radio.enabled?String(house.paired.length):"Off"
            if(house.collected && house.section==="network" && house.dataNow.wifi)return house.dataNow.wifi==="enabled"?"On":"Off"
            return "—"
        }
        readonly property bool quiet:manual && !!selection.node?.audio?.muted
        Repeater {
            model:41
            Item {
                required property int index
                anchors.fill:parent
                rotation:-116+index*5.8
                Rectangle {
                    y:9;anchors.horizontalCenter:parent.horizontalCenter
                    width:parent.index%5?2:4;height:parent.index%5?10:19
                    color:meter.level>=parent.index*2.5?(meter.quiet?"#ec9f81":house.pine):"#967850"
                }
            }
        }
        Heading {
            x:36;y:52;width:184;height:38;font.pixelSize:22
            text:meter.mark;color:house.umber
        }
        Note {
            x:8;y:88;width:240;height:73;font.pixelSize:52
            text:meter.value;color:house.ink
        }
        Note {
            x:16;y:161;width:224;height:36;font.pixelSize:22
            text:meter.quiet?"Muted":meter.manual?"Drag up or down":""
            color:meter.quiet?"#ffb997":house.pine
        }
        Item {
            anchors.fill:parent;visible:meter.level>=0
            rotation:-116+2.32*house.pct(meter.level)
            Behavior on rotation {
                enabled:house.moving && !sweep.pressed
                NumberAnimation {duration:174;easing.type:Easing.OutQuad}
            }
            Rectangle {
                x:120;y:19;width:16;height:16;rotation:45;border.width:1.5
                color:"#ffe39d";border.color:"#6c320d"
            }
            Rectangle {x:125;y:24;width:6;height:6;rotation:45;color:"#9c351c"}
        }
        MouseArea {
            id:sweep;anchors.fill:parent
            enabled:meter.manual && !house.world.hiddenForLock
            cursorShape:Qt.SizeVerCursor
            property var held:null
            property real startY:0
            property real original:0
            onPressed:e=>{held=meter.selection;startY=e.y;original=held.node.audio.volume}
            onPositionChanged:e=>{
                if(!pressed || held!==meter.selection || !house.valid(held) || house.world.hiddenForLock)return
                const change=Math.round((startY-e.y)/2)
                if(!change && Math.abs(e.y-startY)<1 && held.node.audio.volume===original)return
                const amount=Math.round(original*100+change)/100
                if(original>1 && amount>1){
                    if(amount<held.node.audio.volume)held.node.audio.volume=amount
                }else house.volume(held,amount)
            }
            onReleased:held=null
            onCanceled:held=null
        }
    }
    Item {
        id:leaf
        x:976;y:98;width:655;height:714
        Heading {
            width:parent.width;height:65;y:17
            text:house.margins[house.tab]??"";font.pixelSize:32
        }
        Line {y:89}
        Line {y:616}
        Note {
            width:parent.width;y:104;height:56;font.pixelSize:24
            color:house.pine;text:house.summary
        }
        ListView {
            id:items
            visible:!house.measuring
            x:2;width:leaf.width-4;y:163;height:432
            clip:true;spacing:4;boundsBehavior:Flickable.StopAtBounds
            model:house.rows;currentIndex:house.cursor
            delegate:Item {
                id:pageRow
                required property var modelData
                required property int index
                readonly property bool level:house.slider(modelData)
                readonly property var channel:level?modelData.node?.audio:null
                readonly property real amount:channel?.volume??0
                readonly property bool confirm:house.pending!=="" && modelData.key===house.pending
                readonly property bool selected:index===house.cursor
                readonly property bool hot:selected||hit.containsMouse
                width:items.width-8;height:level?104:72
                Rectangle {anchors.fill:parent;color:pageRow.confirm?"#593f1c0d":pageRow.selected?"#39397579":"#26685421";visible:pageRow.hot;radius:3}
                Rectangle {x:10;y:18;width:9;height:9;border.color:house.wine;color:pageRow.hot?house.wine:"transparent";rotation:45}
                Glyph {
                    id:title
                    x:32;y:0;width:parent.width-65-badge.implicitWidth;height:42
                    font.pixelSize:28;font.bold:pageRow.selected
                    text:pageRow.modelData.name;color:pageRow.hot?house.wine:house.ink
                }
                Heading {
                    id:badge
                    anchors.right:parent.right;anchors.rightMargin:10;y:3;height:37;font.pixelSize:17
                    text:pageRow.confirm?"Confirm":pageRow.level?(pageRow.channel?.muted?"Muted  ·  ":"")+Math.round(pageRow.amount*100)+"%":pageRow.modelData.state??""
                    color:pageRow.confirm || pageRow.channel?.muted?house.wine:house.pine
                    font.bold:true
                }
                Glyph {
                    x:32;y:36;width:parent.width-46;height:31;font.pixelSize:22;color:house.umber
                    text:pageRow.level?(pageRow.modelData.op==="output"?"Output":"Microphone")+"   ·   "+(pageRow.channel?.muted?"Unmute":"Mute"):pageRow.modelData.detail
                }
                MouseArea {
                    id:hit;anchors.fill:parent;hoverEnabled:true
                    cursorShape:pageRow.modelData.current?Qt.ArrowCursor:Qt.PointingHandCursor
                    onClicked:house.invoke(pageRow.index)
                }
                Item {
                    id:track
                    visible:pageRow.level;x:35;y:65;width:parent.width-61;height:35
                    readonly property real filled:width*Math.min(1,pageRow.amount)
                    Rectangle {anchors.verticalCenter:parent.verticalCenter;width:parent.width;height:3;color:house.line}
                    Rectangle {anchors.verticalCenter:parent.verticalCenter;width:track.filled;height:5;color:pageRow.channel?.muted?house.umber:house.pine}
                    Rectangle {anchors.verticalCenter:parent.verticalCenter;x:track.filled-7;width:14;height:14;rotation:45;color:house.wine;border.color:"#f3d796"}
                    MouseArea {
                        anchors.fill:parent;cursorShape:Qt.PointingHandCursor
                        onPressed:e=>{house.move(pageRow.index);house.volume(pageRow.modelData,e.x/width)}
                        onPositionChanged:e=>{if(pressed)house.volume(pageRow.modelData,e.x/width)}
                    }
                }
            }
            Rectangle {
                parent:items;anchors.right:parent.right;width:3;radius:1
                y:items.visibleArea.yPosition*items.height;height:items.visibleArea.heightRatio*items.height
                color:house.umber;visible:items.contentHeight>items.height
            }
        }
        Note {
            y:241;width:parent.width;height:74;wrapMode:Text.WordWrap
            visible:!items.count && !house.measuring && (!house.system||house.collected)
            text:"No controls available here.\nOpen Omarchy for more options."
        }
        Column {
            y:185;width:parent.width
            visible:house.measuring && !!house.dataNow.ok
            spacing:13
            Item {
                width:parent.width;height:109
                Rectangle {width:parent.width;y:98;height:1;color:house.line}
                Repeater {
                    model:44
                    Rectangle {
                        required property int index
                        readonly property int load:house.history[index+house.history.length-44]??-1
                        visible:load>=0;width:12;x:index*14.89;y:98-height
                        height:Math.max(1,load*.95)
                        color:load>=86?house.wine:house.pine
                    }
                }
            }
            Repeater {
                model:house.stats
                Item {
                    required property var modelData
                    width:leaf.width;height:47
                    Glyph {height:parent.height;text:parent.modelData[0]}
                    Glyph {anchors.right:parent.right;height:parent.height;text:parent.modelData[1];color:house.pine}
                    Rectangle {anchors.bottom:parent.bottom;width:parent.width;height:2;color:house.line}
                    Rectangle {anchors.bottom:parent.bottom;width:parent.width*parent.modelData[2]/100;height:3;color:house.wine}
                }
            }
        }
        Note {
            width:parent.width;y:646;height:57;font.pixelSize:23
            text:house.guide;color:house.pending?house.wine:house.umber
        }
    }
    readonly property var stats:{
        if(!measuring||!dataNow.ok)return []
        const s=dataNow
        const info=s.memory
        const gb=x=>(x/1073741824).toFixed(1)
        const mem=info.MemTotal*1024
        const used=mem-info.MemAvailable*1024
        return [
            ["Processor",cpu<0?"Sampling…":cpu+"%",Math.max(0,cpu)],
            ["Graphics",s.gpu==null?"No reading":s.gpu+"%",s.gpu??0],
            ["Memory",mem>0 && used>=0?gb(used)+" of "+gb(mem)+" GiB":"No reading",mem>0 && used>=0?pct(100*used/mem):0],
            ["Home storage",gb(s.free)+" GiB free",s.capacity?pct(100*(1-s.free/s.capacity)):0]
        ]
    }
}
