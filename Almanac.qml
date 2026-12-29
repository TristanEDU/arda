import QtQuick
import Quickshell.Io

// Calendar dates use local noon, including the two daylight-saving weekends.
// Pending reminder labels live here only while the book is open.
Item {
    id: calendar
    required property var world
    required property string face
    required property string bodyFace
    required property bool reading
    readonly property color ink:"#302316"
    readonly property color wine:"#812a1c"
    readonly property color pine:"#16443f"
    readonly property color umber:"#644828"
    readonly property color line:"#706e431c"
    readonly property date today:day(world.clockDate)
    property date picked:day(world.clockDate)
    property bool following:true
    property var pending:[]
    property bool available:false
    property bool requested:false
    property bool ready:false
    property int serial:0
    readonly property int firstWeekday:Qt.locale().firstDayOfWeek%7
    readonly property date start:{
        const d=new Date(picked.getFullYear(),picked.getMonth(),1,12)
        return advance(d,-((d.getDay()-firstWeekday+7)%7))
    }
    readonly property var marks:{
        const result={}
        for(const r of pending)result[stamp(r.date)]=true
        return result
    }
    readonly property var appointments:pending.filter(r=>same(r.date,picked))
    readonly property var next:pending.find(r=>r.date>world.clockDate)
    function day(d){return new Date(d.getFullYear(),d.getMonth(),d.getDate(),12)}
    function stamp(d){return Qt.formatDate(d,"yyyy-MM-dd")}
    function same(a,b){return a.getDate()===b.getDate() && a.getMonth()===b.getMonth() && a.getFullYear()===b.getFullYear()}
    function advance(d,n){return new Date(d.getFullYear(),d.getMonth(),d.getDate()+n,12)}
    function select(d,sound=true){
        if(saving)return
        receipt=""
        if(d.getFullYear()<100 || d.getFullYear()>9999)return
        const flip=d.getMonth()!==picked.getMonth() || d.getFullYear()!==picked.getFullYear()
        following=same(d,today)
        picked=day(d)
        if(sound)world.tell(flip?"navigation":"interaction")
        entries.positionViewAtBeginning()
    }
    function month(step){
        const end=new Date(picked.getFullYear(),picked.getMonth()+step+1,0,12)
        select(new Date(end.getFullYear(),end.getMonth(),Math.min(picked.getDate(),end.getDate()),12))
    }
    property bool composing:false
    property bool saving:false
    property var preview:null
    property string warning:""
    property string receipt:""
    property int version:0
    readonly property bool usable:!!preview?.minutes && !!message.text.trim() && !saving
    readonly property string schedule:preview?.minutes
        ? Qt.formatDateTime(new Date(preview.due*1000),"ddd d MMM  ·  h:mm AP")+(preview.zone?" "+preview.zone:"")
        : preview?.error??"Checking the time…"
    function takeFocus(){
        if(!reading)return
        if(composing)message.forceActiveFocus()
        else calendar.forceActiveFocus()
    }
    function compose(){
        if(!reading || saving || composing)return
        world.composeWhenOpen=false
        composing=true
        receipt=""
        warning=""
        message.text=""
        whenField.text=same(picked,today)?"15m":"9:00 am"
        refreshTime()
        world.tell("interaction")
        Qt.callLater(takeFocus)
    }
    function dismiss(){
        if(!composing)return false
        composing=false
        debounce.stop()
        version++
        // Assignment clears the TextInput undo history, including on lock.
        message.text=""
        whenField.text=""
        warning=""
        preview=null
        takeFocus()
        return true
    }
    function refreshTime(){
        if(!composing || saving)return
        version++
        preview=null
        warning=""
        debounce.restart()
    }
    function runCheck(){
        if(!composing || saving)return
        if(reader.running){debounce.restart();return}
        reader.step=version
        reader.running=true
    }
    function params(op){
        return {day:stamp(picked),when:whenField.text,action:op}
    }
    function save(){
        if(!reading || !composing || saving || setter.running)return
        if(!message.text.trim()){warning="Write a message first.";message.forceActiveFocus();return}
        if(!preview?.minutes){whenField.forceActiveFocus();return}
        warning=""
        saving=true
        debounce.stop()
        setter.step=version
        setter.reply=null
        setter.running=true
    }
    function inputKey(e){
        if(!composing)return
        if(e.key===Qt.Key_Escape){
            if(!saving)dismiss()
            else world.back()
        }else if(e.key===Qt.Key_Return || e.key===Qt.Key_Enter){
            if(!e.isAutoRepeat && !saving){
                if(e.modifiers & Qt.ShiftModifier)world.action("classicReminder")
                else save()
            }
        }else if(e.key===Qt.Key_Tab || e.key===Qt.Key_Backtab){
            const field=message.activeFocus?whenField:message
            field.forceActiveFocus()
            field.selectAll()
        }else return
        e.accepted=true
    }
    onPickedChanged:refreshTime()
    Timer {id:debounce;interval:120;onTriggered:calendar.runCheck()}
    Timer {
        running:calendar.composing && !calendar.saving
        interval:15000;repeat:true
        onTriggered:if(!reader.running && !debounce.running)calendar.runCheck()
    }
    Process {
        id:reader
        property int step:0
        environment:calendar.world.childEnv
        command:["timeout","3","python3","-IB",calendar.world.project+"/desktop/bell.py"]
        stdinEnabled:true
        onStarted:write(JSON.stringify(calendar.params("preview"))+"\n")
        stdout:SplitParser {
            onRead: line=>{
                if(reader.step!==calendar.version || calendar.saving)return
                try {calendar.preview=JSON.parse(line)} catch(error) {}
            }
        }
        onExited:if(step===calendar.version && !calendar.preview)calendar.preview={error:"Time unavailable. Try Shift + Enter."}
    }
    Process {
        id:setter
        property int step:0
        property var reply:null
        environment:calendar.world.childEnv
        command:["timeout","12","python3","-IB",calendar.world.project+"/desktop/bell.py"]
        stdinEnabled:true
        onStarted:{
            if(step!==calendar.version || !calendar.composing){running=false;return}
            const request=calendar.params("save")
            request.label=message.text
            request.due=calendar.preview.due
            write(JSON.stringify(request)+"\n")
        }
        stdout:SplitParser {
            onRead: line=>{
                try {setter.reply=JSON.parse(line)} catch(error) {}
            }
        }
        onExited:{
            calendar.saving=false
            if(calendar.reading)calendar.read()
            if(step!==calendar.version || !calendar.composing)return
            if(reply?.saved){
                calendar.dismiss()
                const due=new Date(reply.due*1000)
                calendar.select(due,false)
                calendar.receipt="Set for "+Qt.formatDateTime(due,"ddd d MMM  ·  h:mm AP")
                calendar.world.tell("interaction")
            }else calendar.warning=reply?.error??"Unconfirmed. Check the book before retrying."
        }
    }
    function handle(e){
        switch(e.key){
        case Qt.Key_Left:select(advance(picked,-1));break
        case Qt.Key_Right:select(advance(picked,1));break
        case Qt.Key_Up:select(advance(picked,-7));break
        case Qt.Key_Down:select(advance(picked,7));break
        case Qt.Key_PageUp:month((e.modifiers&Qt.ShiftModifier)?-12:-1);break
        case Qt.Key_PageDown:month((e.modifiers&Qt.ShiftModifier)?12:1);break
        case Qt.Key_Home:select(today);break
        case Qt.Key_J:if(next)select(next.date);break
        case Qt.Key_O:world.showPanel("clock");break
        case Qt.Key_Return:case Qt.Key_Enter:case Qt.Key_Insert:
            if(!e.isAutoRepeat){
                if(e.modifiers & Qt.ShiftModifier)world.action("classicReminder")
                else compose()
            }
            break
        case Qt.Key_Tab:case Qt.Key_Backtab:
            if(appointments.length){
                const step=e.key===Qt.Key_Tab?1:-1
                entries.currentIndex=(entries.currentIndex+step+appointments.length)%appointments.length
            }
            break
        default:return false
        }
        return true
    }
    function read(){
        if(!reading)return
        requested=true
        if(probe.running)return
        probe.request=serial
        probe.received=false
        requested=false
        probe.running=true
    }
    onTodayChanged:if(reading && following)select(today,false)
    onReadingChanged:{
        serial++
        pending=[]
        available=false
        ready=false
        requested=false
        receipt=""
        if(reading){
            select(today,false)
            read()
            if(world.composeWhenOpen)compose()
        }else {
            dismiss()
            if(probe.running)probe.running=false
        }
    }
    Process {
        environment:calendar.world.childEnv
        id:probe
        property int request:-1
        property bool received:false
        command:["timeout","4","omarchy-reminder","show","--json"]
        stdout:SplitParser {
            onRead: line=>{
                if(!calendar.reading || probe.request!==calendar.serial)return
                try {
                    const data=JSON.parse(line)
                    if(!Array.isArray(data.reminders))return
                    const listing=[]
                    for(const item of data.reminders) {
                        const when=new Date(Number(item.at)*1000)
                        if(!isFinite(when.getTime()) || typeof item.label!=="string")continue
                        listing.push({date:when,label:item.label})
                    }
                    calendar.pending=listing.sort((a,b)=>a.date-b.date)
                    probe.received=true
                    calendar.available=true
                    calendar.ready=true
                } catch(error) { /* Never echo reminder contents. */ }
            }
        }
        onExited:(code,status)=>{
            if(calendar.reading && request===calendar.serial && (code!==0 || !received)){
                calendar.available=false
                calendar.pending=[]
                calendar.ready=true
            }
            if(calendar.requested && calendar.reading)Qt.callLater(calendar.read)
        }
    }
    Timer {running:calendar.reading;interval:20000;repeat:true;onTriggered:calendar.read()}

    component Plain: Text {
        font.family:calendar.bodyFace;font.pixelSize:26
        color:calendar.ink
        textFormat:Text.PlainText
        elide:Text.ElideRight
        horizontalAlignment:Text.AlignHCenter
        verticalAlignment:Text.AlignVCenter
        renderType:Text.QtRendering
    }
    component Title: Plain {
        font.family:calendar.face;font.letterSpacing:.74;font.pixelSize:36
        color:calendar.wine
    }
    component Hint: Title {
        font.pixelSize:17; font.letterSpacing:1.6;color:calendar.umber
    }
    component Action: Plain {
        id:link
        signal press()
        height:46;font.pixelSize:26
        color:hit.containsMouse?calendar.wine:calendar.pine
        font.underline:hit.containsMouse
        MouseArea {id:hit;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor;onClicked:link.press()}
    }
    component Field: Item {
        id:field
        required property string hint
        required property string title
        required property int limit
        property alias entry:edit
        anchors.horizontalCenter:parent.horizontalCenter
        width:parent.width-28;height:102
        Hint {height:33;width:parent.width;text:field.title}
        Rectangle {
            y:36;width:parent.width;height:62;radius:4
            color:edit.activeFocus?"#181c5947":"#0f522611"
            Rectangle {anchors.bottom:parent.bottom;width:parent.width;height:edit.activeFocus?2:1;color:edit.activeFocus?calendar.pine:calendar.line}
            Plain {anchors.fill:parent;anchors.leftMargin:12;horizontalAlignment:Text.AlignLeft;color:calendar.umber;visible:!edit.text;text:field.hint;font.italic:true}
            TextInput {
                id:edit
                anchors.fill:parent;anchors.margins:10;verticalAlignment:TextInput.AlignVCenter
                font.family:calendar.bodyFace;font.pixelSize:29;color:calendar.ink
                clip:true;selectByMouse:true;maximumLength:field.limit
                readOnly:calendar.saving
                selectionColor:calendar.pine;selectedTextColor:"#f4dfb4"
                Accessible.name:field.title
                Keys.onPressed:e=>calendar.inputKey(e)
            }
        }
    }
    property alias message:words.entry
    property alias whenField:hour.entry
    Connections {
        target:hour.entry
        function onTextChanged(){calendar.refreshTime()}
    }
    Connections {
        target:words.entry
        function onTextChanged(){calendar.warning=""}
    }
    component Stitch: Item {
        height:12;width:parent.width
        Rectangle {width:parent.width;height:1;anchors.centerIn:parent;color:calendar.line}
        Repeater {
            model:3
            Rectangle {
                required property int index
                anchors.verticalCenter:parent.verticalCenter
                x:parent.width*.5-width*.5+(index-1)*14
                width:index===1?9:5;height:width;rotation:45;color:index===1?calendar.wine:calendar.umber
            }
        }
    }
    Item {
        x:181;y:98;width:572;height:672
        Hint {width:parent.width;text:"The Book of Days"}
        Title {x:63;width:parent.width-126;y:25;height:70;text:Qt.formatDate(calendar.picked,"MMMM yyyy");font.pixelSize:38;fontSizeMode:Text.Fit;minimumPixelSize:24}
        Action {x:2;y:29;width:58;height:63;text:"‹";font.pixelSize:53;onPress:calendar.month(-1)}
        Action {x:parent.width-60;y:29;width:58;height:63;text:"›";font.pixelSize:53;onPress:calendar.month(1)}
        Stitch {y:98}
        Row {
            y:132;anchors.horizontalCenter:parent.horizontalCenter
            Repeater {
                model:7
                Hint {
                    required property int index
                    width:79;height:35
                    text:Qt.formatDate(calendar.advance(calendar.start,index),"ddd")
                }
            }
        }
        Grid {
            y:178;columns:7;anchors.horizontalCenter:parent.horizontalCenter
            Repeater {
                model:42
                Item {
                    id:dateCell
                    required property int index
                    width:79;height:60
                    readonly property date value:calendar.advance(calendar.start,index)
                    readonly property bool selected:calendar.same(value,calendar.picked)
                    readonly property bool current:calendar.same(value,calendar.today)
                    readonly property bool thisMonth:value.getMonth()===calendar.picked.getMonth()
                    readonly property bool marked:!!calendar.marks[calendar.stamp(value)]
                    Rectangle {
                        anchors.centerIn:parent;width:49;height:49;radius:25
                        color:dateCell.selected?calendar.wine:tap.containsMouse?"#306e461d":"transparent"
                        border.width:dateCell.current?2:0
                        border.color:calendar.pine
                    }
                    Rectangle {
                        anchors.centerIn:parent;width:43;height:43;radius:22
                        visible:dateCell.selected;color:"transparent";border.color:"#98dfbc74"
                    }
                    Plain {
                        anchors.fill:parent;text:dateCell.value.getDate()
                        color:dateCell.selected?"#f7e4bc":dateCell.current?calendar.pine:calendar.ink
                        opacity:dateCell.thisMonth||dateCell.current?1.:.46
                        font.bold:dateCell.selected||dateCell.current;font.pixelSize:27
                    }
                    Rectangle {
                        anchors.horizontalCenter:parent.horizontalCenter;y:46;width:6;height:6;rotation:45
                        visible:dateCell.marked;color:dateCell.selected?"#edcd77":calendar.wine
                    }
                    MouseArea {id:tap;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor;onClicked:calendar.select(dateCell.value)}
                }
            }
        }
        Plain {width:parent.width;height:39;y:552;font.pixelSize:22;color:calendar.umber;text:calendar.composing?"Click a day to change the date     ·     Tab to switch fields":"Arrows change day     ·     PgUp / PgDn change month"}
        Stitch {y:605}
        Action {x:0;width:parent.width*.5;y:624;text:calendar.composing?"Today":"Home   ·   Today";onPress:calendar.select(calendar.today)}
        Action {x:parent.width*.5;width:parent.width*.5;y:624;text:calendar.composing?"Omarchy clock":"O   ·   Omarchy clock";onPress:world.showPanel("clock")}
    }
    Item {
        x:924;y:98;width:566;height:672
        Hint {width:parent.width;text:Qt.formatDateTime(world.clockDate,"ddd d MMM   ·   h:mm AP")}
        Title {y:27;height:68;width:parent.width;text:Qt.formatDate(calendar.picked,"dddd, d MMMM");fontSizeMode:Text.Fit;minimumPixelSize:25}
        Stitch {y:98}
        Item {
            anchors.fill:parent
            visible:!calendar.composing
            Hint {y:131;width:parent.width;text:"Reminders"}
            ListView {
                id:entries
                y:183; width:parent.width;height:235;spacing:5;clip:true
                boundsBehavior:Flickable.StopAtBounds
                model:calendar.appointments
                delegate: Item {
                    id:appointment
                    required property var modelData
                    height:74;width:entries.width
                    Rectangle {anchors.fill:parent;radius:4;color:"#21684a21";visible:appointment.ListView.isCurrentItem && entries.count>1}
                    Title {x:9;y:0;width:132;height:parent.height;font.pixelSize:21;text:Qt.formatTime(appointment.modelData.date,"h:mm AP")}
                    Plain {
                        x:152;width:parent.width-166;height:parent.height;horizontalAlignment:Text.AlignLeft
                        maximumLineCount:2;wrapMode:Text.Wrap;clip:true
                        text:appointment.modelData.label
                    }
                    MouseArea {anchors.fill:parent;onClicked:entries.currentIndex=index}
                    required property int index
                }
            }
            Item {
                y:178;width:parent.width;height:242;visible:!calendar.appointments.length
                // The same illustrated leaves are open on the writing desk.
                Row {
                    anchors.horizontalCenter:parent.horizontalCenter;y:6;height:155;spacing:7
                    Repeater {
                        model:[Qt.rect(3,5,506,757),Qt.rect(515,5,506,757),Qt.rect(515,772,506,758)]
                        Item {
                            required property rect modelData
                            required property int index
                            width:102;height:153;rotation:4*(index-1)
                            Rectangle {x:3;y:4;width:parent.width;height:parent.height;color:"#4f291c10"}
                            Image {
                                anchors.fill:parent
                                source:"file://"+world.project+"/study/vellum.png"
                                sourceClipRect:parent.modelData
                                smooth:true;mipmap:true;asynchronous:true
                            }
                            Rectangle {anchors.fill:parent;color:"transparent";border.color:calendar.umber;border.width:1}
                        }
                    }
                }
                Plain {
                    width:parent.width;y:185;height:45;color:calendar.umber
                    text:!calendar.ready?"Reading reminders…":calendar.available?"No reminders for this day":"Reminders are unavailable"
                }
            }
            Action {
                y:428;width:parent.width;height:46;font.pixelSize:23
                visible:!!calendar.next && !calendar.same(calendar.next.date,calendar.picked)
                text:calendar.next?"J   ·   Next reminder   ·   "+Qt.formatDateTime(calendar.next.date,"d MMM  h:mm AP"):""
                onPress:if(calendar.next)calendar.select(calendar.next.date)
            }
            Plain {
                y:428;width:parent.width;height:46;font.pixelSize:22;color:calendar.umber
                visible:calendar.appointments.length>1 && (!calendar.next || calendar.same(calendar.next.date,calendar.picked))
                text:"Tab   ·   "+(entries.currentIndex+1)+" of "+calendar.appointments.length
            }
            Stitch {y:485}
            Action {y:505;width:parent.width;height:49;text:"Enter   ·   New reminder";font.pixelSize:29;onPress:calendar.compose()}
            Plain {width:parent.width;y:551;font.pixelSize:22;color:calendar.umber;text:calendar.receipt||"Shift + Enter opens Omarchy’s reminder dialog."}
            Stitch {y:605}
            Action {x:0;width:parent.width*.5;y:624;text:"/   ·   Find";onPress:world.chapter("find")}
            Action {x:parent.width*.5;width:parent.width*.5;y:624;text:"Esc   ·   Return";onPress:world.back()}
        }
        Item {
            visible:calendar.composing
            anchors.fill:parent
            Field {id:words;y:127;title:"Remind me to";hint:"A few words…";limit:160}
            Field {id:hour;y:247;title:"When";hint:"15m, 1h 30m or 9:30 pm";limit:25}
            Plain {
                y:357;height:41;width:parent.width;font.pixelSize:23;color:calendar.umber
                text:"15m or 1h 30m from now  ·  9:30 pm on the chosen day"
            }
            Stitch {y:414}
            Plain {
                y:438;height:53;width:parent.width;font.pixelSize:29;minimumPixelSize:20;fontSizeMode:Text.Fit
                color:calendar.warning||calendar.preview?.error?calendar.wine:calendar.pine
                text:calendar.warning||calendar.schedule
            }
            Action {
                y:499;width:parent.width;height:53;text:calendar.saving?"Setting reminder…":"Enter   ·   Set reminder"
                font.pixelSize:31;opacity:calendar.usable?1:.61;onPress:calendar.save()
            }
            Plain {width:parent.width;y:554;font.pixelSize:22;color:calendar.umber;text:"Omarchy counts awake minutes in this session."}
            Stitch {y:605}
            Action {x:0;width:parent.width*.62;y:624;text:"Shift + Enter   ·   Omarchy";onPress:if(!calendar.saving)world.action("classicReminder")}
            Action {x:parent.width*.62;width:parent.width*.38;y:624;text:calendar.saving?"Esc   ·   Return":"Esc   ·   Cancel";onPress:calendar.saving?world.back():calendar.dismiss()}
        }
    }
}
