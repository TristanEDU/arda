import QtQuick
import Quickshell
import Quickshell.Io

// Private content is present only during a deliberate visit. Release the
// whole component, its filter and its in-memory preview on close or lock.
Item {
    id:drawer
    readonly property var book:gateway
    readonly property var world:book.world
    readonly property bool mail:book.page==="letters"
    readonly property string section:mail?"letters":"memory"
    property var corpus:[]
    property bool ready:false
    property string problem:""
    property int cursor:0
    property string pending:""
    property string notice:""
    property string request:""
    property string operation:""
    property string selectedKey:""
    property string filter:""
    property bool editing:false
    property bool unanswered:false
    property bool firstPage:false
    property bool tried:false
    property bool paste:false
    property string imageKey:""
    property string preview:""
    property bool missed:false
    property bool unreadOnly:false
    property bool refreshAgain:false
    property var delayed:null
    readonly property var rows:{
        let q=filter.trim().toLocaleLowerCase()
        if(!q && !unreadOnly)return corpus
        return corpus.filter(v=>{
            if(mail && unreadOnly && v.read)return false
            return !q || [v.app,v.title,v.body,!mail&&v.kind==="image"?"image":""].filter(Boolean).join(" ").toLocaleLowerCase().includes(q)
        })
    }
    readonly property var choice:rows[cursor]??null
    property bool canMoveCards:false
    Binding {
        target:drawer.world;property:"pageKey"
        value:{
            if(!drawer.visible || !drawer.ready)return ""
            // Only the free edge crosses from Clippings. No clipboard data or key.
            if(!drawer.mail)return drawer.book.toLeft?"r/":"l/"
            // Old services still receive the original anonymous history key.
            return (drawer.canMoveCards?"l/":"")+(drawer.choice?.key??"")
        }
    }
    readonly property bool picture:!mail && choice?.kind==="image"
    readonly property bool busy:io.running && operation!=="list"
    readonly property string summary:{
        if(problem)return problem
        if(!ready)return "Opening…"
        if(!rows.length && filter)return "Nothing matches that search"
        if(!rows.length && unreadOnly)return "No unread letters"
        if(!rows.length)return mail?"No letters yet":"Nothing saved yet"
        return ""
    }
    function announce(s){notice=s;clearNotice.restart()}
    function reset(){
        corpus=[];ready=false;canMoveCards=false;tried=false;pending="";cursor=0;delayed=null;refresh.stop()
        query.text="";editing=false;filter="";problem="";notice="";unreadOnly=false
        preview="";missed=false;imageKey="";refreshAgain=false
        Qt.callLater(drawer.openSection)
    }
    function openSection(){if(visible && !ready)fetch()}
    // The initial section binding is evaluated during construction. Calling
    // reset there as well scheduled a second read during the first selection.
    property bool constructed:false
    Component.onCompleted:{constructed=true;reset()}
    onSectionChanged:if(constructed)reset()
    function fetch(action="list",key=""){
        if(!visible || world.hiddenForLock)return
        if(io.running){
            if(action==="list")refreshAgain=true
            else if(operation==="list" && !delayed)
                delayed={action:action,key:key,page:section,at:Date.now(),paste:paste}
            else announce("One moment…")
            return
        }
        operation=action
        request=section
        selectedKey=key
        unanswered=true
        // Only the initial, unfiltered letter can be handed over by
        // its sender. Subsequent reads must preserve a manual selection.
        firstPage=mail && action==="list" && !tried && !ready && !filter && !unreadOnly &&
                cursor===0 && world.notificationReady
        if(firstPage)tried=true
        io.command=firstPage?["timeout","-k","1","1","omarchy-shell","notify-center","westlandsUnseal"]:
            ["python3","-I",world.project+"/desktop/post.py",section,action,key]
        io.running=true
    }
    function replay(){
        const next=delayed
        delayed=null
        if(!visible || world.hiddenForLock || !next || next.page!==section)return
        const bound=["copy","invoke","remove"].includes(next.action)
        if(next.at+1080<Date.now() || (bound && choice?.key!==next.key)){
            announce("History changed. Choose again.")
            return
        }
        paste=next.paste
        fetch(next.action,next.key)
    }
    function present(response){
        if(!response || typeof response!=="object" || request!==section || !visible || world.hiddenForLock)return
        if(firstPage && (response.westlands!==1 || !Array.isArray(response.rows)))return
        unanswered=false
        if(response.error){
            if(operation==="list"){
                corpus=[];problem=mail?"History unavailable":"No clipboard history available"
            }else{
                announce(response.error==="changed"?"History changed. Choose again.":"Unavailable. Open Omarchy with O.")
                refreshAgain=true
            }
            return
        }
        if(operation==="list"){
            const before=choice?.key
            const pos=cursor
            if(firstPage)canMoveCards=response.beside===true
            ready=true
            problem=""
            corpus=response.rows||[]
            const idx=rows.findIndex(record=>record.key===before)
            if(idx<0)pending=""
            pick(idx<0?Math.min(pos,rows.length-1):idx)
        }else if(response.copied){
            if(paste)world.pasteFromBook()
            else{world.tell("interaction");world.council=false}
        }else if(response.updated){
            world.requestNotices()
            if(operation==="invoke"){world.yieldToApp(false,true);return}
            refreshAgain=true
            announce(operation==="remove"?"Letter removed":operation==="readAll"?"Marked as read":selectedKey==="true"?"Do not disturb on":"Do not disturb off")
        }else{
            announce("The entry has changed")
            refreshAgain=true
        }
    }
    Process {
        id:io
        environment:drawer.world.childEnv
        stdout:SplitParser { onRead: line=>{try{drawer.present(JSON.parse(line))}catch(e){}} }
        stderr:SplitParser {onRead:line=>{}}
        onExited:{
            if(drawer.unanswered && drawer.request===drawer.section && drawer.firstPage &&
                    drawer.visible && !drawer.world.hiddenForLock) {
                // Omarchy can keep the earlier service until the next login.
                drawer.firstPage=false
                Qt.callLater(drawer.openSection)
                return
            }
            if(drawer.unanswered && drawer.request===drawer.section){
                drawer.problem="Could not open this page"
                drawer.corpus=[]
            }
            if(drawer.delayed)Qt.callLater(drawer.replay)
            else if(drawer.refreshAgain || drawer.request!==drawer.section){
                drawer.refreshAgain=false
                refresh.restart()
            }
        }
    }
    Timer {id:refresh;interval:135;onTriggered:drawer.fetch()}
    Timer {id:clearNotice;interval:3800;onTriggered:drawer.notice=""}
    Timer {id:clearPending;interval:5500;onTriggered:drawer.pending=""}
    Connections {
        target:drawer.world
        function onPaperChanged(){if(drawer.mail && drawer.visible)refresh.restart()}
        function onLettersChanged(){if(drawer.mail && drawer.visible)refresh.restart()}
    }
    function pick(index){
        cursor=Math.max(0,Math.min(index,rows.length-1))
        if(choice?.key!==pending)pending=""
        const row=cursor
        Qt.callLater(()=>{if(drawer.visible && row<drawer.rows.length)entries.positionViewAtIndex(row,ListView.Contain)})
    }
    function step(n){
        if(rows.length)pick((cursor+n+rows.length)%rows.length)
    }
    onChoiceChanged:{
        preview="";missed=false
        sheet.contentY=0
        imageTimer.stop()
        if(choice && !mail && choice.kind==="image")imageTimer.restart()
    }
    Timer {
        id:imageTimer
        interval:127
        onTriggered:{
            if(!drawer.picture || !drawer.visible)return
            if(pictureReader.running){restart();return}
            drawer.imageKey=drawer.choice.key
            pictureReader.command=["python3","-I",drawer.world.project+"/desktop/post.py","memory","image",drawer.imageKey]
            pictureReader.running=true
        }
    }
    Process {
        id:pictureReader
        environment:drawer.world.childEnv
        stdout:StdioCollector {
            onStreamFinished:{
                if(!drawer.picture || !drawer.visible || drawer.choice?.key!==drawer.imageKey)return
                try{drawer.preview=JSON.parse(text).preview??""}catch(e){drawer.preview=""}
                drawer.missed=!drawer.preview
            }
        }
    }
    function confirmDelete(){
        if(!mail || !choice || busy)return
        if(choice.key===pending){
            pending=""
            fetch("remove",choice.key)
        }else{
            pending=choice.key
            clearPending.restart()
        }
    }
    function use(follow){
        if(!choice || busy || world.hiddenForLock)return
        pending=""
        paste=!mail && follow && !!world.paperTarget
        fetch(mail?"invoke":"copy",choice.key)
    }
    function edit(){
        editing=true;pending=""
        query.forceActiveFocus()
        query.selectAll()
    }
    function leaveFilter(){
        editing=false
        query.focus=false
        book.forceActiveFocus()
    }
    function dismiss(){
        if(pending){pending="";return true}
        if(editing || filter){
            query.text="";leaveFilter();return true
        }
        if(unreadOnly){unreadOnly=false;pick(0);return true}
        return false
    }
    function original(){
        world.openService(mail?["omarchy-shell","notify-center","toggle"]:["omarchy-menu-clipboard"])
    }
    function handle(e){
        const k=e.key
        if(k===Qt.Key_Down || k===Qt.Key_Tab)step(1)
        else if(k===Qt.Key_Up || k===Qt.Key_Backtab)step(-1)
        else if(k===Qt.Key_Return || k===Qt.Key_Enter){
            if(!e.isAutoRepeat)use(!!(e.modifiers&Qt.ShiftModifier))
        }else if(editing)return false
        else if(!mail && (k===Qt.Key_Left || k===Qt.Key_Right)){if(!e.isAutoRepeat)moveTo(k===Qt.Key_Left)}
        else if(k===Qt.Key_Home)pick(0)
        else if(k===Qt.Key_End)pick(rows.length-1)
        else if(k===Qt.Key_PageDown || k===Qt.Key_PageUp)
            sheet.contentY=Math.max(0,Math.min(sheet.contentHeight-sheet.height,sheet.contentY+(k===Qt.Key_PageDown?1:-1)*sheet.height*.82))
        else if(k===Qt.Key_Slash)edit()
        else if(k===Qt.Key_O)original()
        else if(k===Qt.Key_I && mail){if(!e.isAutoRepeat)fetch("readAll")}
        else if(k===Qt.Key_Q && mail){if(!e.isAutoRepeat)fetch("dnd",world.quiet?"false":"true")}
        else if(k===Qt.Key_U && mail){unreadOnly=!unreadOnly;pick(0)}
        else if(k===Qt.Key_Delete && mail){if(!e.isAutoRepeat)confirmDelete()}
        else if(k===Qt.Key_F5)fetch()
        else return false
        return true
    }
    function when(row,whole=false){
        if(!row?.at)return ""
        const d=new Date(row.at)
        return Qt.formatDateTime(d,whole?"ddd d MMM    ·    h:mm AP":d.toDateString()===world.clockDate.toDateString()?"h:mm AP":"d MMM")
    }
    function firstLine(s){return (s??"").trim().replace(/\s+/g," ")}
    // The clipboard moves with the reader's chosen side. Changing sides
    // never recreates the reader, selection, preview or destination.
    readonly property color cream:"#fff3d6"
    readonly property color gold:"#ffca83"
    readonly property color pale:"#e5d0aa"
    readonly property color pen:"#281c13"
    readonly property color red:"#712114"
    readonly property color pine:"#103637"
    readonly property color russet:"#503019"
    readonly property bool moving:visible && world.turnPages && !world.still && !world.hiddenForLock
    function moveTo(left){
        if(mail || book.toLeft===left)return
        book.toLeft=left
        world.tell("navigation")
    }
    component Hand:Text {
        textFormat:Text.PlainText;renderType:Text.QtRendering
        font.family:drawer.book.bodyFace;font.pixelSize:26
        color:drawer.pen;elide:Text.ElideRight
        verticalAlignment:Text.AlignVCenter
    }
    component Caps:Hand {
        horizontalAlignment:Text.AlignHCenter
        font.family:drawer.book.face;color:drawer.red
        font.pixelSize:19;font.letterSpacing:.9
    }
    component InkLink:Caps {
        signal press()
        property bool dark:false
        font.pixelSize:18;font.bold:true;height:44
        color:dark?(tap.containsMouse?drawer.gold:drawer.cream):(tap.containsMouse?drawer.red:drawer.pine)
        opacity:enabled?1:.59
        MouseArea {
            id:tap;anchors.fill:parent;anchors.margins:-2;hoverEnabled:true
            cursorShape:Qt.PointingHandCursor;onClicked:parent.press()
        }
        Rectangle {height:1;visible:tap.containsMouse;width:parent.width;color:parent.color;anchors.bottom:parent.bottom}
    }
    // A click off this board puts it away. Do not send that click
    // through the overlay to the editor.
    MouseArea {
        anchors.fill:parent;visible:!drawer.mail
        onClicked:drawer.world.council=false
    }
    Rectangle {
        id:surface
        x:drawer.mail?0:drawer.book.boardX
        y:drawer.mail?0:12
        width:drawer.mail?drawer.width:drawer.book.boardWidth
        height:drawer.mail?drawer.height:900
        color:"#071f1d"
        MouseArea {anchors.fill:parent}
        Rectangle {
            visible:painting.status!==Image.Ready
            color:"#f8dfb2"
            x:drawer.mail?830:18
            y:drawer.mail?40:485
            width:drawer.mail?730:parent.width-36
            height:drawer.mail?847:393
        }
        Image {
            id:painting;anchors.fill:parent;smooth:true;mipmap:true
            asynchronous:true
            source:"file://"+drawer.world.project+"/art/"+(drawer.mail?"sender":"copyist")+".png"
        }
    }
    Item {
        id:leftPage
        x:drawer.mail?46:surface.x+48;y:drawer.mail?465:44
        width:drawer.mail?572:surface.width-96
        height:drawer.mail?397:419
        Caps {
            x:drawer.mail?0:94;y:0
            width:drawer.mail?334:parent.width-188;height:49
            color:drawer.cream;font.pixelSize:drawer.mail?30:32
            horizontalAlignment:drawer.mail?Text.AlignLeft:Text.AlignHCenter
            text:drawer.mail?"The Messenger":"Clippings"
        }
        Caps {
            x:334;width:parent.width-x;height:48
            visible:drawer.mail
            color:drawer.gold
            horizontalAlignment:Text.AlignRight
            font.pixelSize:19
            text:!drawer.world.notificationReady?"History":drawer.world.quiet?"Do not disturb":
                drawer.unreadOnly?"Unread only":drawer.world.letters+" unread"
        }
        // Use the same familiar left and right arrows as the Council.
        // Only the central title can drag. The search field owns its caret.
        MouseArea {
            id:handle
            visible:!drawer.mail
            x:105;width:parent.width-210;height:61
            hoverEnabled:true
            cursorShape:pressed?Qt.ClosedHandCursor:Qt.OpenHandCursor
            property real startX:0
            onPressed:event=>{startX=mapToItem(drawer,event.x,event.y).x}
            onReleased:event=>{
                const delta=mapToItem(drawer,event.x,event.y).x-startX
                if(Math.abs(delta)>62)drawer.moveTo(delta<0)
            }
        }
        InkLink {
            dark:true;visible:!drawer.mail
            anchors.horizontalCenter:parent.horizontalCenter;y:48;height:35
            text:drawer.book.toLeft?"Move right   →":"←   Move left"
            onPress:drawer.moveTo(!drawer.book.toLeft)
        }
        Rectangle {
            id:filterRow
            x:1;y:drawer.mail?49:91;width:parent.width-2;height:46
            color:drawer.editing?"#df071515":"#95031012";radius:3
            Hand {
                x:10;height:parent.height;color:drawer.pale;visible:!query.text
                text:drawer.mail?"/     Search letters":"/     Search the clipboard"
            }
            TextInput {
                id:query;anchors.fill:parent;anchors.leftMargin:10;anchors.rightMargin:48
                verticalAlignment:TextInput.AlignVCenter;clip:true
                font.family:drawer.book.bodyFace;font.pixelSize:26;color:drawer.cream
                selectionColor:drawer.gold;selectedTextColor:drawer.pen
                selectByMouse:true
                onActiveFocusChanged:drawer.editing=activeFocus
                onTextChanged:{drawer.filter=text;drawer.pick(0)}
                Keys.onEscapePressed:e=>{e.accepted=true;drawer.leaveFilter()}
                Keys.onDownPressed:e=>{e.accepted=true;drawer.step(1)}
                Keys.onUpPressed:e=>{e.accepted=true;drawer.step(-1)}
                function submit(e){
                    if(inputMethodComposing){e.accepted=false;return}
                    e.accepted=true
                    if(!e.isAutoRepeat)drawer.use(!!(e.modifiers&Qt.ShiftModifier))
                }
                Keys.onReturnPressed:e=>submit(e)
                Keys.onEnterPressed:e=>submit(e)
            }
            InkLink {
                dark:true;anchors.right:parent.right;anchors.rightMargin:11;y:1;text:"×";font.pixelSize:28
                visible:!!query.text;onPress:{query.text="";drawer.leaveFilter()}
            }
            Rectangle {anchors.bottom:parent.bottom;width:parent.width;height:1;color:drawer.gold}
        }
        ListView {
            id:entries
            y:filterRow.y+filterRow.height+9;width:parent.width;height:parent.height-54-y;clip:true
            spacing:2;model:drawer.rows;currentIndex:drawer.cursor
            boundsBehavior:Flickable.StopAtBounds
            delegate:Item {
                id:record
                required property int index
                required property var modelData
                width:entries.width-8;height:drawer.mail?76:52
                readonly property bool selected:drawer.cursor===index
                readonly property bool unread:drawer.mail && !modelData.read
                Rectangle {
                    anchors.fill:parent;visible:record.selected || selectRow.containsMouse
                    color:record.selected?"#653720":"#3a6f7b72"
                    border.width:1;border.color:record.selected?"#cda262":"#625c746e"
                    radius:3
                }
                Rectangle {
                    x:13;y:drawer.mail?18:21;width:10;height:10;rotation:45
                    color:record.unread || !drawer.mail && record.selected?drawer.gold:"transparent"
                    border.color:drawer.gold
                }
                Hand {
                    x:37;y:drawer.mail?1:0;width:parent.width-63-stamp.implicitWidth
                    height:drawer.mail?39:parent.height
                    text:drawer.mail?record.modelData.app:record.modelData.kind==="image"?"Image":drawer.firstLine(record.modelData.body)
                    font.pixelSize:drawer.mail?26:25;font.bold:record.selected || record.unread
                    color:record.selected?drawer.gold:drawer.cream
                }
                Hand {
                    id:stamp;anchors.right:parent.right;anchors.rightMargin:12
                    height:drawer.mail?40:parent.height
                    text:drawer.mail?drawer.when(record.modelData):record.modelData.kind==="image"?"PNG":String(record.index+1)
                    font.pixelSize:21;color:drawer.pale
                }
                Hand {
                    x:37;y:34;width:parent.width-48;height:35
                    visible:drawer.mail
                    text:drawer.mail?drawer.firstLine(record.modelData.title || record.modelData.body):""
                    font.pixelSize:23;color:drawer.pale
                }
                MouseArea {
                    id:selectRow;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor
                    onClicked:{drawer.pick(record.index);drawer.leaveFilter()}
                    onDoubleClicked:{drawer.pick(record.index);drawer.use(false)}
                }
            }
            Rectangle {
                parent:entries;width:3;color:drawer.gold;anchors.right:parent.right
                visible:entries.contentHeight>entries.height
                height:entries.visibleArea.heightRatio*entries.height;y:entries.visibleArea.yPosition*entries.height
            }
        }
        Hand {
            text:drawer.summary;color:drawer.pale;horizontalAlignment:Text.AlignHCenter
            width:parent.width;y:entries.y+72;visible:!!drawer.summary
            wrapMode:Text.Wrap
        }
        InkLink {dark:true;x:8;anchors.bottom:parent.bottom;text:"O  ·  Omarchy";onPress:drawer.original()}
        InkLink {
            dark:true;anchors.bottom:parent.bottom;anchors.horizontalCenter:parent.horizontalCenter
            text:"F5  ·  Refresh";onPress:drawer.fetch()
        }
        InkLink {
            dark:true;anchors.bottom:parent.bottom;anchors.right:parent.right;anchors.rightMargin:8
            text:drawer.pending?"Esc  ·  Cancel":"Esc  ·  Return"
            onPress:if(!drawer.dismiss())drawer.world.back()
        }
    }
    // The courier brings a full-size loose sheet. Clippings sit under
    // the brass leaf on a narrower board. They share a single preview.
    Item {
        id:paper
        x:drawer.mail?907:surface.x+54;y:drawer.mail?76:517
        width:drawer.mail?579:surface.width-108;height:drawer.mail?768:349
        readonly property bool sealed:drawer.mail && !!drawer.choice && !drawer.choice.read
        Item {
            x:3;y:3
            width:86;height:86;visible:drawer.mail
            Image {
                anchors.fill:parent;smooth:true;mipmap:true
                source:parent.visible && !paper.sealed?"file://"+drawer.world.project+"/art/household.png":""
                sourceClipRect:Qt.rect(1024,512,512,512)
            }
            Image {
                anchors.fill:parent;visible:paper.sealed
                source:visible?"file://"+drawer.world.project+"/art/kingseal.png":""
                sourceSize:Qt.size(232,232);smooth:true;mipmap:true;fillMode:Image.PreserveAspectFit
                scale:openSeal.containsMouse?1.07:1
                Behavior on scale {enabled:drawer.moving;NumberAnimation{duration:121;easing.type:Easing.OutCubic}}
            }
            MouseArea {
                id:openSeal;anchors.fill:parent;hoverEnabled:true
                enabled:!!drawer.choice && !drawer.busy
                cursorShape:Qt.PointingHandCursor
                onClicked:drawer.use(false)
            }
        }
        Caps {
            x:drawer.mail?115:0;y:drawer.mail?5:0
            width:drawer.mail?357:261;height:40
            horizontalAlignment:Text.AlignLeft
            font.pixelSize:drawer.mail?25:18
            text:drawer.mail?(drawer.choice?.app||"Rivendell"):
                (drawer.choice?(drawer.picture?"Picture":"Clipping")+"   ·   "+(drawer.cursor+1)+" of "+drawer.rows.length:"Clippings")
        }
        Hand {
            x:drawer.mail?115:parent.width-244;y:drawer.mail?42:0
            width:drawer.mail?390:244;height:40;font.pixelSize:drawer.mail?23:21
            color:drawer.russet
            horizontalAlignment:drawer.mail?Text.AlignLeft:Text.AlignRight
            text:!drawer.choice?"":drawer.mail?drawer.when(drawer.choice,true):drawer.picture?"PNG image":
                (drawer.choice.length>drawer.choice.body.length?"Preview   ·   ":"")+drawer.choice.length+" characters"
        }
        Hand {
            id:title;visible:drawer.mail;y:111;width:parent.width;height:89
            text:drawer.mail?(drawer.choice?.title || drawer.choice?.app || (drawer.ready?"The post is quiet.":"")):""
            wrapMode:Text.Wrap;maximumLineCount:2
            font.bold:true;font.pixelSize:31;color:drawer.red
        }
        Flickable {
            id:sheet;width:parent.width
            y:drawer.mail?216:44;height:drawer.mail?305:167
            visible:drawer.choice!==null && !drawer.picture
            contentWidth:width
            contentHeight:copyText.implicitHeight
            clip:true;boundsBehavior:Flickable.StopAtBounds
            Hand {
                id:copyText;width:parent.width-15
                text:drawer.choice?.body??""
                font.pixelSize:drawer.mail?27:24
                wrapMode:Text.Wrap
            }
            Rectangle {
                parent:sheet;width:3;color:drawer.russet;anchors.right:parent.right
                visible:sheet.contentHeight>sheet.height
                height:sheet.visibleArea.heightRatio*sheet.height;y:sheet.visibleArea.yPosition*sheet.height
            }
        }
        Image {
            id:paperPicture
            visible:drawer.picture && !!drawer.preview
            x:8;y:sheet.y;width:parent.width-16;height:sheet.height
            cache:false;asynchronous:true;sourceSize:Qt.size(700,480)
            source:drawer.preview;fillMode:Image.PreserveAspectFit
        }
        Hand {
            y:111;width:parent.width;text:"Preview unavailable";horizontalAlignment:Text.AlignHCenter
            visible:drawer.picture && (drawer.missed || paperPicture.status===Image.Error)
        }
        Hand {
            y:drawer.mail?527:212;height:drawer.mail?54:42;width:parent.width
            horizontalAlignment:Text.AlignHCenter
            color:drawer.pending || drawer.notice?drawer.red:drawer.russet
            font.pixelSize:drawer.mail?22:21
            text:drawer.notice || (drawer.mail?(drawer.pending?"Delete again to remove this letter":
                drawer.choice?(drawer.choice.read?"Read":"Unread")+(drawer.choice.quiet?"   ·   Silenced":""):""):
                drawer.world.paperTarget?"Paste into "+drawer.world.windowKind(drawer.world.paperTarget):"Open from a window to paste into it.")
        }
        Rectangle {y:drawer.mail?582:253;width:parent.width;height:1;color:drawer.book.line}
        InkLink {
            x:9;y:drawer.mail?593:255;text:drawer.mail?"Enter  ·  Open":"Enter  ·  Copy"
            enabled:!!drawer.choice && !drawer.busy
            onPress:drawer.use(false)
        }
        InkLink {
            anchors.right:parent.right;anchors.rightMargin:9;y:593
            visible:drawer.mail;enabled:!!drawer.choice && !drawer.busy
            text:drawer.pending?"Del  ·  Confirm":"Del  ·  Remove"
            onPress:drawer.confirmDelete()
        }
        InkLink {
            anchors.right:parent.right;anchors.rightMargin:9;y:255
            visible:!drawer.mail;enabled:!!drawer.world.paperTarget && !!drawer.choice && !drawer.busy
            text:"Shift Enter  ·  Paste";onPress:drawer.use(true)
        }
        InkLink {
            x:9;y:651;text:drawer.unreadOnly?"U  ·  All letters":"U  ·  Unread"
            visible:drawer.mail;onPress:{drawer.unreadOnly=!drawer.unreadOnly;drawer.pick(0)}
        }
        InkLink {
            anchors.right:parent.right;anchors.rightMargin:9;y:651
            text:"I  ·  Mark all read";visible:drawer.mail;enabled:!!drawer.world.letters
            onPress:drawer.fetch("readAll")
        }
        InkLink {
            x:9;y:706;text:drawer.world.quiet?"Q  ·  Allow alerts":"Q  ·  Quiet"
            visible:drawer.mail
            onPress:drawer.fetch("dnd",drawer.world.quiet?"false":"true")
        }
        InkLink {
            x:9;y:300;text:"/  ·  Search";visible:!drawer.mail
            onPress:drawer.edit()
        }
        InkLink {
            y:drawer.mail?706:300;anchors.right:parent.right;anchors.rightMargin:9
            text:drawer.mail?"P  ·  Clipboard":"N  ·  Letters"
            onPress:drawer.world.action(drawer.mail?"clipboard":"notifications")
        }
    }
}
