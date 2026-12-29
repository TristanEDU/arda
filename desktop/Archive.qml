import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id:drawer
    readonly property var book:gateway
    readonly property var world:book.world
    readonly property bool present:visible && book.open && book.page==="archives" && !world.hiddenForLock
    property var corpus:[]
    property var places:[]
    property int cursor:0
    property string at:""
    property string caption:""
    property string notice:""
    property string fallbackReason:""
    property bool hidden:false
    property bool atHome:true
    property bool limited:false
    property bool ready:false
    property bool packed:false
    property bool returnToShelf:false
    readonly property bool nested:packed || !!deep
    readonly property bool secondRow:places.length>3
    readonly property bool canKeep:!!choice && (choice.kept || choice.folder || choice.regular) && !busy
    readonly property bool local:!packed || (!!choice && !choice.missing)
    property bool editing:false
    property bool failed:false
    property string operation:""
    property string pending:""
    property string deep:""
    property var display:null
    property string savedKey:""
    readonly property string filter:query.text.trim()
    readonly property bool busy:!!operation
    readonly property var rows:{
        if(!filter)return corpus
        const needle=filter.toLocaleLowerCase()
        return corpus.filter(v=>v.name.toLocaleLowerCase().includes(needle))
    }
    readonly property var choice:rows[cursor]??null
    readonly property string summary:{
        if(failed)return "Press O for the file manager."
        if(!ready || operation==="search")return operation==="search"?"Searching folders…":"Opening the archives…"
        if(!rows.length)return filter||deep?"No matching entries":packed?"Nothing tucked away yet":"An empty shelf"
        return ""
    }
    readonly property string advice:{
        if(notice)return notice
        if(operation==="terminal" || operation==="write")return "Preparing the writing desk…"
        if(choice?.missing)return "Unavailable here. K removes only this shortcut."
        if(limited)return "Partial list. O opens the full folder."
        if(display?.text)return (display.shortened?"First part    ·    ":"")+"PgUp and PgDn to read"
        if(deep)return "Esc returns to the folder"
        if(choice && !choice.regular && !choice.folder)return "Use O for links and special files"
        return ""
    }
    function message(s){notice=s;erase.restart()}
    function request(action,name=""){
        if(!present)return
        if(failed){
            if(action==="original")world.launch(2)
            else if(action==="refresh"){failed=false;reader.running=true}
            return
        }
        if(busy || !reader.running)return
        operation=action
        pending=name
        savedKey=choice?.key??""
        notice=""
        timeout.restart()
        reader.write(JSON.stringify({action:action,key:savedKey,name:name})+"\n")
    }
    function received(data){
        if(!present || !busy)return
        if(data.layout){world.prepareDesk(data.layout);return}
        timeout.stop()
        const what=operation
        operation=""
        if(data.error){
            world.draftFrame=""
            if(!ready && (what==="satchel" || what==="place")){
                const source=what==="place"?pending:"Satchel"
                fallbackReason=source+" unavailable. Showing Home."
                request("refresh")
            }else{fallbackReason="";message(data.error)}
            return
        }
        if(Number.isInteger(data.count))world.markSatchel(data.count)
        if(typeof data.pinned==="boolean"){
            corpus=corpus.map(row=>row.key===data.key?Object.assign({},row,{kept:data.pinned}):row)
            if(data.key===choice?.key)message(data.message)
            world.tell("interaction")
            return
        }
        if(data.desk){
            if(data.desk.cancelled)return
            world.reading=data.desk
            world.deskProblem=""
            world.finishDesk()
            return
        }
        if(data.opened){world.tell("interaction");world.yieldToApp(false,false,what==="original" && caseOpen);return}
        if(what==="preview"){
            if(choice?.key===savedKey){display=data;sheet.contentY=0}
            return
        }
        if(!data.rows)return
        const before=!packed && (what==="refresh" || what==="hidden")?choice?.name:null
        const index=cursor
        if(what==="satchel")returnToShelf=ready
        if(!data.packed)returnToShelf=false
        packed=!!data.packed
        const retain=editing && !ready
        ready=true
        display=null
        hidden=data.hidden
        atHome=data.top
        at=data.at
        caption=data.caption
        if(!retain){query.text="";finishFilter()}
        deep=what==="search"?pending:""
        places=data.places
        world.countShelves(places)
        limited=data.limited
        corpus=data.rows
        pick(what==="release"?index:rows.findIndex(row=>before?row.name===before:row.key===data.select))
        if(fallbackReason){message(fallbackReason);fallbackReason=""}
        else if(data.message){message(data.message);world.tell("interaction")}
        if(what==="open" || what==="place" || what==="up" || what==="shelf" || (what==="satchel" && returnToShelf))
            world.tell("navigation")
    }
    Process {
        id:reader
        environment:drawer.world.childEnv
        command:["python3","-IB",drawer.world.project+"/desktop/archive.py"]
        stdinEnabled:true
        onStarted:{
            const name=drawer.world.beginInFolder
            if(name)drawer.request("place",name)
            else drawer.request(drawer.world.beginInSatchel?"satchel":"refresh")
        }
        stdout:SplitParser {
            onRead:line=>{
                try{drawer.received(JSON.parse(line))}
                catch(e){drawer.operation="";timeout.stop();drawer.message("Try the file manager with O.")}
            }
        }
        onExited:{
            if(!drawer.present)return
            timeout.stop()
            drawer.world.draftFrame=""
            drawer.failed=true
            drawer.operation=""
            drawer.corpus=[]
            drawer.display=null
        }
    }
    Component.onCompleted:reader.running=true
    Component.onDestruction:if(reader.running)reader.stdinEnabled=false
    Timer {id:erase;interval:5200;onTriggered:drawer.notice=""}
    Timer {id:timeout;interval:9400;onTriggered:reader.running=false}
    function pick(i){
        cursor=Math.max(0,Math.min(rows.length-1,i))
        const row=cursor
        Qt.callLater(()=>{if(drawer.present && row<drawer.rows.length)entries.positionViewAtIndex(row,ListView.Contain)})
    }
    function step(n){
        if(rows.length)pick((cursor+n+rows.length)%rows.length)
    }
    onChoiceChanged:{display=null;notice=""}
    function edit(){query.forceActiveFocus();query.selectAll()}
    function finishFilter(){query.focus=false;book.forceActiveFocus()}
    function dismiss(){
        if(display){display=null;return true}
        if(filter || editing){query.text="";finishFilter();return true}
        if(deep){request("refresh");return true}
        if(packed && returnToShelf){request("shelf");return true}
        return false
    }
    function bag(){request(packed?"shelf":"satchel")}
    function keep(){
        if(canKeep)request(choice.kept?"release":"keep")
    }
    function open(){
        if(choice?.missing){message("File unavailable. K removes the shortcut.");return}
        if(choice)request("open")
        else if(filter)search()
    }
    function preview(){
        if(display)display=null
        else if(choice?.regular)request("preview")
    }
    function search(){
        if(packed){edit();return}
        if(!filter){edit();return}
        request("search",filter)
    }
    function handle(e){
        const k=e.key
        if(k===Qt.Key_Down || k===Qt.Key_Tab)step(1)
        else if(k===Qt.Key_Up || k===Qt.Key_Backtab)step(-1)
        else if(k===Qt.Key_Return || k===Qt.Key_Enter){
            if(!e.isAutoRepeat){
                if(e.modifiers&Qt.ShiftModifier)search()
                else open()
            }
        }else if(editing)return false
        else if(k===Qt.Key_Home)pick(0)
        else if(k===Qt.Key_End)pick(rows.length-1)
        else if(k===Qt.Key_PageDown || k===Qt.Key_PageUp){
            const direction=k===Qt.Key_PageDown?1:-1
            if(display?.text)sheet.contentY=Math.max(0,Math.min(sheet.contentHeight-sheet.height,sheet.contentY+direction*sheet.height*.82))
            else pick(cursor+direction*6)
        }
        else if(k===Qt.Key_Slash)edit()
        else if(k===Qt.Key_Space){if(!e.isAutoRepeat)preview()}
        else if(k===Qt.Key_Backspace || k===Qt.Key_Left){if(!e.isAutoRepeat && !dismiss() && !atHome)request("up")}
        else if(k===Qt.Key_Right){if(!e.isAutoRepeat && choice?.folder)open()}
        else if(k===Qt.Key_G){if(!e.isAutoRepeat)bag()}
        else if(k===Qt.Key_K){if(!e.isAutoRepeat)keep()}
        else if(k===Qt.Key_F && packed)request("shelf")
        else if(k===Qt.Key_Period && !packed)request("hidden")
        else if(k===Qt.Key_F5)request("refresh")
        else if(k===Qt.Key_O && (local || failed))request("original")
        else if(k===Qt.Key_D){if(!e.isAutoRepeat && choice?.writing)request("write")}
        else if(k===Qt.Key_T){if(!e.isAutoRepeat && local)request("terminal")}
        else if(k>=Qt.Key_1 && k<=Qt.Key_6){
            const index=k-Qt.Key_1
            if(index<places.length)request("place",places[index])
        }
        else return false
        return true
    }
    // Both surfaces work in the same file browser, including when a
    // saved ribbon opens straight on a missing or disconnected folder.
    readonly property bool carrying:ready?packed:world.beginInSatchel
    readonly property bool moving:present && world.turnPages && !world.still
    readonly property color milk:"#fff2d9"
    readonly property color gold:"#ffcd84"
    readonly property color brass:"#e8bb80"
    readonly property color bronze:"#965f32"
    readonly property color ink:"#291a13"
    readonly property color pine:"#103937"
    readonly property color red:"#6a2412"
    readonly property color umber:"#523419"
    // Both furniture panels keep the original controls at their old
    // positions. Fit the carving and the embroidered hem separately so
    // that long captions and the action keys always fall on quiet cloth.
    readonly property bool caseOpen:!carrying
    readonly property bool exhibition:world.realWindows || !world.live
    readonly property color legend:caseOpen?milk:ink
    readonly property color details:caseOpen?"#ead0a0":umber
    readonly property color emphasis:caseOpen?gold:red
    component Band:Item {
        id:band
        property string plate
        property int first
        property int last
        property int full
        readonly property bool painted:drawing.status===Image.Ready
        clip:true
        Image {
            id:drawing;asynchronous:true;mipmap:true;smooth:true
            source:band.plate?"file://"+drawer.world.project+"/art/"+band.plate+".png":""
            width:parent.width;y:-height*band.first/band.full
            height:parent.height*band.full/(band.last-band.first)
        }
    }
    // When the archive came from an application, the engraving takes
    // the place of the open window. In the room keep the camera visible.
    Rectangle {
        anchors.fill:parent
        visible:drawer.caseOpen && drawer.exhibition
        color:"#091413"
        Image {
            anchors.fill:parent;asynchronous:true;mipmap:true;opacity:.49
            source:parent.visible?"file://"+drawer.world.project+"/art/archive-door.png":""
        }
    }
    Item {
        id:cabinet;visible:drawer.caseOpen
        width:822;height:941;x:-12;y:0
        readonly property string cover:visible?"cote":""
        Rectangle {
            visible:!face.painted || !crest.painted || !foot.painted
            x:134;y:193;width:554;height:651;radius:14;color:"#24170f"
            border.color:"#935e30";border.width:2
        }
        Band {id:crest;plate:cabinet.cover;full:1402;first:0;last:352;width:parent.width;y:2;height:204}
        Band {id:face;plate:cabinet.cover;full:1402;first:352;last:1219;width:parent.width;y:206;height:626}
        Band {id:foot;plate:cabinet.cover;full:1402;first:1219;last:1402;width:parent.width;y:832;height:106}
    }
    Item {
        id:standard;visible:drawer.caseOpen
        x:990;y:0;width:682;height:941
        readonly property string flag:visible?"tally":""
        Rectangle {
            visible:!hem.painted || !field.painted
            x:70;y:64;width:555;height:788;radius:6;color:"#071c1b";border.color:"#b38942";border.width:2
        }
        Band {id:field;plate:standard.flag;full:1536;first:0;last:1116;width:parent.width;y:4;height:713}
        Band {id:hem;plate:standard.flag;full:1536;first:1116;last:1536;width:parent.width;y:717;height:221}
    }
    Rectangle {
        anchors.fill:parent;color:"#15251d"
        visible:drawer.carrying && linen.status!==Image.Ready
        Rectangle {x:1054;y:63;width:570;height:815;color:"#f2d8a6"}
    }
    Image {
        id:linen;anchors.fill:parent;visible:drawer.carrying;asynchronous:true;mipmap:true
        source:visible?"file://"+drawer.world.project+"/art/overland.png":""
    }
    component Hand:Text {
        textFormat:Text.PlainText
        renderType:Text.QtRendering
        font.family:drawer.book.bodyFace
        font.pixelSize:26;color:drawer.ink
        elide:Text.ElideRight;verticalAlignment:Text.AlignVCenter
    }
    component Caps:Hand {
        horizontalAlignment:Text.AlignHCenter
        font.family:drawer.book.face
        color:drawer.red;font.pixelSize:19;font.letterSpacing:1.1
    }
    component InkLink:Caps {
        signal press()
        property bool dark:drawer.caseOpen
        font.pixelSize:18;font.bold:true;height:39
        color:dark?(tap.containsMouse?drawer.gold:drawer.milk):(tap.containsMouse?drawer.red:drawer.pine)
        opacity:enabled?1:.75
        MouseArea {
            id:tap;anchors.fill:parent;anchors.margins:-2
            hoverEnabled:true;cursorShape:Qt.PointingHandCursor;onClicked:parent.press()
        }
        Rectangle {height:1;visible:tap.containsMouse;width:parent.width;color:parent.color;anchors.bottom:parent.bottom}
    }
    component Rule:Item {
        height:11;width:parent.width
        property bool dark:false
        Rectangle {height:1;width:parent.width;color:parent.dark?"#7fac733d":"#765c3518";anchors.centerIn:parent}
        Repeater {
            model:3
            Rectangle {
                required property int index
                width:index===1?8:4;height:width;anchors.centerIn:parent
                anchors.horizontalCenterOffset:(index-1)*14
                rotation:45;color:parent.dark?drawer.gold:drawer.red
            }
        }
    }
    component Panel:Item {
        y:100;height:728
        property bool dark:false
        property string heading
        property string subtitle
        property bool inscriptions:true
        Caps {
            visible:parent.inscriptions
            text:parent.subtitle;x:drawer.caseOpen?59:35;width:parent.width-2*x;height:28;font.pixelSize:18
            color:parent.dark?drawer.brass:drawer.umber;elide:Text.ElideMiddle
        }
        Caps {
            visible:parent.inscriptions
            text:parent.heading;x:drawer.caseOpen?38:12;width:parent.width-2*x;height:65;y:26;font.pixelSize:36
            color:parent.dark?drawer.milk:drawer.red;elide:Text.ElideMiddle
        }
        Rule {visible:parent.inscriptions;y:98;dark:parent.dark}
        Rule {y:667;dark:parent.dark}
    }
    component Painted:Image {
        property int cell:0
        source:"file://"+drawer.world.project+"/art/archive.png"
        sourceClipRect:Qt.rect(512*(cell%3),512*Math.floor(cell/3),512,512)
        height:width;smooth:true;mipmap:true
    }
    Panel {
        x:drawer.caseOpen?134:80;width:drawer.caseOpen?532:571;dark:true;inscriptions:drawer.carrying
        heading:drawer.carrying?"The Satchel":"The Archives"
        subtitle:drawer.carrying?"Files kept for the road":drawer.deep?"Search   ·   "+drawer.deep:"Files of Rivendell"
        Row {
            id:placesRow
            y:115;width:parent.width
            readonly property int letters:Math.max(1,drawer.places.slice(0,3).reduce((n,s)=>n+s.length+4,0))
            Repeater {
                model:drawer.places.slice(0,3)
                InkLink {dark:true;
                    required property int index
                    required property string modelData
                    text:(index+1)+"   "+modelData
                    width:(placesRow.width-146)*(modelData.length+4)/placesRow.letters
                    font.pixelSize:placesRow.letters>31?16:17
                    onPress:drawer.request("place",modelData)
                }
            }
            InkLink {dark:true;width:146;text:drawer.packed?"G   Archives":"G   Satchel"
                font.pixelSize:17;onPress:drawer.bag()}
        }
        Row {
            id:further
            y:153;width:parent.width
            visible:drawer.secondRow
            readonly property var options:drawer.places.slice(3,6)
            Repeater {
                model:further.options
                InkLink {dark:true;
                    required property int index
                    required property string modelData
                    text:(index+4)+"   "+modelData
                    width:further.width/Math.max(1,further.options.length)
                    font.pixelSize:17
                    onPress:drawer.request("place",modelData)
                }
            }
        }
        Rectangle {
            x:5;y:drawer.secondRow?199:165;width:parent.width-10;height:52
            color:drawer.editing?"#70180803":"#4b140804";radius:4
            Hand {x:9;height:parent.height;color:drawer.brass;visible:!query.text;text:"/     Find by name"}
            TextInput {
                id:query;selectionColor:drawer.brass;selectedTextColor:drawer.ink;anchors.fill:parent;anchors.leftMargin:9;anchors.rightMargin:45
                verticalAlignment:TextInput.AlignVCenter;clip:true
                font.family:drawer.book.bodyFace;font.pixelSize:26;color:drawer.milk
                selectByMouse:true;maximumLength:120
                onActiveFocusChanged:drawer.editing=activeFocus
                onTextChanged:drawer.pick(0)
                Keys.onEscapePressed:e=>{e.accepted=true;drawer.finishFilter()}
                Keys.onDownPressed:e=>{e.accepted=true;drawer.step(1)}
                Keys.onUpPressed:e=>{e.accepted=true;drawer.step(-1)}
                function submit(e){
                    if(inputMethodComposing){e.accepted=false;return}
                    e.accepted=true
                    if(e.isAutoRepeat)return
                    if(e.modifiers&Qt.ShiftModifier)drawer.search()
                    else drawer.open()
                }
                Keys.onReturnPressed:e=>submit(e)
                Keys.onEnterPressed:e=>submit(e)
            }
            InkLink {dark:true;anchors.right:parent.right;anchors.rightMargin:11;y:6;text:"×";font.pixelSize:28;visible:!!query.text;onPress:{query.text="";drawer.finishFilter()}}
            Rectangle {anchors.bottom:parent.bottom;width:parent.width;height:1;color:drawer.brass}
        }
        ListView {
            id:entries
            y:drawer.secondRow?261:227;width:parent.width;height:655-y;clip:true
            visible:!drawer.summary
            spacing:1;model:drawer.rows;currentIndex:drawer.cursor
            boundsBehavior:Flickable.StopAtBounds
            delegate:Item {
                id:record
                required property int index
                required property var modelData
                width:entries.width-12;height:drawer.nested?75:57
                readonly property bool selected:drawer.cursor===index
                readonly property bool kept:!!record.modelData.kept
                // Let the selected drawer come forward without moving
                // neighbouring targets or turning the native ListView.
                Item {
                    id:slip
                    x:record.selected?10:selectRow.containsMouse?6:2
                    y:1; width:record.width-9;height:record.height-3
                    Behavior on x {enabled:drawer.moving;NumberAnimation{duration:118;easing.type:Easing.OutCubic}}
                    Rectangle {
                        anchors.fill:parent;color:"#67070000"
                        anchors.topMargin:3;anchors.bottomMargin:-2;radius:3
                    }
                    Rectangle {
                        visible:!drawer.caseOpen || !front.painted
                        anchors.fill:parent;radius:3
                        border.width:1;border.color:record.selected?drawer.gold:selectRow.containsMouse?"#bf8f5f":"#765536"
                        gradient:Gradient {
                            GradientStop {position:0;color:record.selected?"#ffe7b4":drawer.carrying?"#3b4e37":"#633621"}
                            GradientStop {position:.079;color:record.selected?"#edc389":drawer.carrying?"#243827":"#452317"}
                            GradientStop {position:.891;color:record.selected?"#e6b979":drawer.carrying?"#16291d":"#2c100a"}
                            GradientStop {position:1;color:record.selected?"#bf8a47":"#1b0c06"}
                        }
                        opacity:record.selected?0.99:selectRow.containsMouse?0.92:.69
                    }
                    Rectangle {
                        visible:!drawer.caseOpen || !front.painted
                        anchors.fill:parent;anchors.margins:drawer.carrying?5:3
                        border.color:record.selected?"#96553212":"#45edc385"
                        color:"transparent";radius:2
                    }
                    Band {
                        id:front
                        visible:drawer.caseOpen
                        anchors.fill:parent
                        full:971
                        // Keep each material attached to the same file when
                        // narrowing or sorting this view.
                        readonly property int wood:{
                            if(record.selected)return 5
                            if(selectRow.containsMouse)return 4
                            let hash=2166136261
                            const name=record.modelData.name
                            for(let i=0;i<name.length;++i)
                                hash=Math.imul(hash^name.charCodeAt(i),16777619)
                            return hash>>>30
                        }
                        plate:drawer.caseOpen?"slats":""
                        first:[0,166,327,488,648,808][wood]
                        last:[164,325,486,646,806,971][wood]
                        Rectangle {
                            x:32;y:5;width:parent.width-96;height:parent.height-10
                            gradient:Gradient {
                                orientation:Gradient.Horizontal
                                GradientStop {position:0;color:"transparent"}
                                GradientStop {position:.081;color:record.selected?"#a8ffd78c":"#9c100d09"}
                                GradientStop {position:.913;color:record.selected?"#a8ffd78c":"#9c100d09"}
                                GradientStop {position:1;color:"transparent"}
                            }
                        }
                    }
                    Painted {x:drawer.caseOpen?34:11;anchors.verticalCenter:parent.verticalCenter;width:43;cell:record.modelData.icon}
                    Hand {
                        x:drawer.caseOpen?84:67;y:drawer.nested?0:4;width:parent.width-(drawer.caseOpen?152:114);height:45
                        text:record.modelData.name
                        font.pixelSize:26;font.bold:record.selected
                        color:record.selected?drawer.ink:drawer.milk;elide:Text.ElideMiddle
                    }
                    Hand {
                        x:drawer.caseOpen?84:68;y:35;width:parent.width-(drawer.caseOpen?152:112);height:31
                        text:record.modelData.parent || drawer.at;visible:drawer.nested
                        font.pixelSize:20;color:record.selected?drawer.umber:drawer.brass;elide:Text.ElideLeft
                    }
                    Hand {
                        anchors.right:parent.right;anchors.rightMargin:17;anchors.verticalCenter:parent.verticalCenter
                        text:record.modelData.missing?"×":record.kept && !drawer.packed?"✦":"›"
                        font.pixelSize:record.modelData.folder && drawer.packed?33:25
                        color:record.selected?drawer.red:drawer.gold
                        visible:record.modelData.folder || record.modelData.missing || (record.kept && !drawer.packed)
                    }
                }
                MouseArea {
                    id:selectRow;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor
                    acceptedButtons:Qt.LeftButton|Qt.RightButton
                    onClicked:event=>{
                        drawer.pick(record.index)
                        drawer.finishFilter()
                        if(event.button===Qt.RightButton)drawer.keep()
                    }
                    onDoubleClicked:event=>{
                        if(event.button!==Qt.LeftButton)return
                        drawer.pick(record.index)
                        drawer.open()
                    }
                }
            }
            Rectangle {
                parent:entries;width:3;color:drawer.brass;anchors.right:parent.right
                visible:entries.contentHeight>entries.height
                height:entries.visibleArea.heightRatio*entries.height;y:entries.visibleArea.yPosition*entries.height
            }
        }
        Hand {
            text:drawer.summary;color:drawer.brass;horizontalAlignment:Text.AlignHCenter
            width:parent.width;y:388;visible:!!drawer.summary
        }
        InkLink {dark:true;x:24;y:685;text:drawer.packed?"←   Shelf":"←   Up";enabled:!drawer.atHome;onPress:drawer.request("up")}
        InkLink {dark:true;
            y:685;anchors.horizontalCenter:parent.horizontalCenter
            visible:!drawer.packed
            text:drawer.filter?"Shift Enter   ·   Deeper":drawer.hidden?".    Hide dotfiles":".    Show hidden"
            onPress:drawer.filter?drawer.search():drawer.request("hidden")
        }
        InkLink {dark:true;y:685;anchors.right:parent.right;anchors.rightMargin:24;text:"F5  ·  Refresh";onPress:drawer.request("refresh")}
    }
    Panel {
        x:drawer.caseOpen?1100:1088;width:drawer.caseOpen?462:498;dark:drawer.caseOpen
        heading:drawer.carrying?"On the Road":drawer.caption || "The library"
        subtitle:drawer.carrying?(drawer.choice?.parent||"Saved locations"):
                 drawer.deep?"Search   ·   "+drawer.deep:"The Archives   ·   "+drawer.at
        Item {
            id:parcel
            y:121;width:300;height:219;anchors.horizontalCenter:parent.horizontalCenter
            visible:!drawer.display && (!drawer.packed || !!drawer.choice)
            readonly property bool packet:drawer.caseOpen && !!drawer.choice?.folder
            Painted {
                visible:!parcel.packet || skin.status!==Image.Ready
                width:219;anchors.centerIn:parent;cell:drawer.choice?.icon??0
            }
            Image {
                id:skin
                width:294;height:196;anchors.centerIn:parent
                // Same four seals as Files. The mark follows the folder,
                // not its position on this shelf.
                readonly property int stamp:{
                    const name=drawer.choice?.name??""
                    if(name==="Pictures")return 1
                    if(name==="Work")return 0
                    let hash=2166136261
                    for(let i=0;i<name.length;++i)
                        hash=Math.imul(hash^name.charCodeAt(i),16777619)
                    return hash>>>30
                }
                asynchronous:true;mipmap:true;smooth:true
                source:parcel.packet?"file://"+drawer.world.project+"/art/holdings.png":""
                sourceClipRect:Qt.rect((stamp%2)*768+2,Math.floor(stamp/2)*512+2,764,508)
                visible:parcel.packet && status===Image.Ready
            }
            MouseArea {
                anchors.fill:parent
                enabled:drawer.caseOpen && !!drawer.choice && !drawer.busy && (drawer.choice.folder || drawer.choice.regular)
                cursorShape:Qt.PointingHandCursor;hoverEnabled:true
                onClicked:drawer.choice.folder?drawer.open():drawer.preview()
            }
        }
        Image {
            y:119;width:223;height:223;anchors.horizontalCenter:parent.horizontalCenter
            visible:drawer.ready && drawer.packed && !drawer.choice && !drawer.display
            source:visible?"file://"+drawer.world.project+"/art/satchel.png":""
            asynchronous:true;mipmap:true;fillMode:Image.PreserveAspectFit
        }
        Hand {
            id:title;y:drawer.display?115:337;width:parent.width;height:75
            text:drawer.choice?.name || (drawer.ready?(drawer.filter||drawer.deep?"Try a different name":drawer.packed?"Choose what to carry":"An empty shelf"):"")
            wrapMode:Text.Wrap;maximumLineCount:2
            horizontalAlignment:Text.AlignHCenter
            font.bold:true;font.pixelSize:29;color:drawer.emphasis
        }
        Flickable {
            id:sheet;width:parent.width-8
            y:194;height:290
            visible:!!drawer.display?.text
            contentWidth:width;contentHeight:copyText.implicitHeight
            clip:true;boundsBehavior:Flickable.StopAtBounds
            Hand {
                id:copyText;x:12;width:parent.width-28
                text:drawer.display?.text??"";color:drawer.legend
                font.pixelSize:24;wrapMode:Text.Wrap
            }
            Rectangle {
                parent:sheet;width:3;color:drawer.details;anchors.right:parent.right
                visible:sheet.contentHeight>sheet.height
                height:sheet.visibleArea.heightRatio*sheet.height;y:sheet.visibleArea.yPosition*sheet.height
            }
        }
        Image {
            visible:!!drawer.display?.image
            x:14;y:191;width:parent.width-28;height:292
            cache:false;asynchronous:true
            source:drawer.display?.image??""
            fillMode:Image.PreserveAspectFit
        }
        Hand {
            y:415;height:45;width:parent.width
            visible:!drawer.display && !!drawer.choice
            text:drawer.choice?[drawer.choice.kind,drawer.choice.size,drawer.choice.modified].filter(Boolean).join("    ·    "):""
            horizontalAlignment:Text.AlignHCenter;color:drawer.details;font.pixelSize:22
        }
        Hand {
            y:415;height:45;width:parent.width;visible:!drawer.choice && drawer.packed && drawer.ready
            text:drawer.filter?"Esc clears this search.":"Press G, choose a file or folder, then press K."
            horizontalAlignment:Text.AlignHCenter;color:drawer.umber;font.pixelSize:21;wrapMode:Text.Wrap;maximumLineCount:2
        }
        Hand {
            y:480;height:53;width:parent.width
            text:drawer.advice || (drawer.choice?(drawer.cursor+1)+"   of   "+drawer.rows.length+(drawer.canKeep?"     ·     Right-click to "+(drawer.choice.kept?"unpin":"keep"):""):"")
            horizontalAlignment:Text.AlignHCenter;color:drawer.notice?drawer.emphasis:drawer.details
            font.pixelSize:21;wrapMode:Text.Wrap;maximumLineCount:2
        }
        Rule {y:535;dark:drawer.caseOpen}
        InkLink {
            x:10;y:548;text:drawer.choice?.folder?"Enter  ·  Open folder":"Enter  ·  Open"
            enabled:!!drawer.choice && !drawer.busy && !drawer.choice.missing
            onPress:drawer.open()
        }
        InkLink {
            anchors.right:parent.right;anchors.rightMargin:10;y:548
            text:drawer.display?"Space  ·  Close":"Space  ·  Preview"
            enabled:!!drawer.choice?.regular && !drawer.busy
            onPress:drawer.preview()
        }
        InkLink {
            x:10;y:603;text:"D  ·  Desk"
            enabled:!!drawer.choice?.writing && !drawer.busy
            onPress:drawer.request("write")
        }
        InkLink {
            anchors.horizontalCenter:parent.horizontalCenter;y:603
            anchors.horizontalCenterOffset:-17
            text:drawer.choice?.kept?"K  ·  Unpin":"K  ·  Pin to bag"
            enabled:drawer.canKeep
            onPress:drawer.keep()
        }
        InkLink {
            y:603;anchors.right:parent.right;anchors.rightMargin:10
            text:"T  ·  Shell here";enabled:drawer.ready && !drawer.busy && drawer.local
            onPress:drawer.request("terminal")
        }
        InkLink {
            x:18;y:685;text:"O  ·  File manager";enabled:drawer.local || drawer.failed
            onPress:drawer.request("original")
        }
        InkLink {
            anchors.right:parent.right;anchors.rightMargin:18;y:685
            text:"Esc  ·  Return";onPress:if(!drawer.dismiss())drawer.world.back()
        }
    }
}
