import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland

// Keep the binding and index still. Change only the leaf under the reader's hand.
Item {
    id: book
    required property var world
    required property string face
    required property string bodyFace
    // Keep one book, its original keyboard path, and one native search
    // field. The small page is another view onto those same choices.
    property bool byWindow:false
    property bool toLeft:false
    function dockAt(left){
        if(!beside || left===toLeft || world.hiddenForLock)return
        toLeft=left
        world.tell("navigation")
    }
    property bool entire:false
    property bool canFold:false
    property bool spread:false
    readonly property bool beside:open && byWindow && !entire && canFold && !world.directDesk &&
        margin.status===Loader.Ready && !!margin.item?.painted
    readonly property bool folded:beside && !world.pairing &&
        (page==="council" || page==="deskwork" || page==="find")
    function unroll(){
        if(!byWindow || !canFold || !open)return
        entire=!entire
        if(page!=="council")world.chapter("council")
        else world.tell("navigation")
    }
    Loader {
        id:margin
        // A sibling of the original pages, outside their scale transform.
        parent:book.parent
        anchors.fill:parent
        visible:book.folded && book.spread
        property var ledger:book
        property var choices:papers
        active:book.world.realWindows || book.byWindow
        asynchronous:true
        source:"file://"+book.world.project+"/desktop/Folded.qml"
    }
    readonly property color ink: "#302316"
    readonly property color wine: "#812a1c"
    readonly property color pine: "#16443f"
    readonly property color umber: "#644828"
    readonly property color line: "#766e431c"
    readonly property string page: world.page
    readonly property bool isMap: page==="roads"
    readonly property bool valleyPage:page==="council" || page==="find"
    readonly property bool inValley:valleyPage && !folded && !!valley.item?.painted
    readonly property bool atStrings:page==="mix" && !!zither.item?.painted
    readonly property bool atStone:page==="istari" && !!palantir.item?.painted
    readonly property bool insideCase:page==="house" && !!timepiece.item?.painted
    readonly property bool surveyPage:page==="realms" && !!section.item?.painted
    readonly property bool standPage:page==="deskwork" && paperFlight.visible
    readonly property bool onBrass:standPage && world.previewFitted && paperFlight.settled
    readonly property bool artifact:standPage || surveyPage || inValley || atStrings || atStone || insideCase || devicePage || archivePage || paperPage || weatherPage || lanternPage
    readonly property var deviceKeys: ["audio","network","bluetooth","monitor","power"]
    readonly property bool archivePage:page==="archives"
    readonly property bool paperPage:page==="letters" || page==="memory"
    readonly property int boardWidth:720
    readonly property real boardX:toLeft?16:width-boardWidth-16
    readonly property bool clippings:page==="memory"
    readonly property bool lanternPage:page==="lamplight" && !!lantern.item?.painted
    readonly property bool weatherPage:page==="settings" && !!weatherGlass.item?.painted
    readonly property bool devicePage:deviceKeys.includes(page)
    readonly property bool open: world.council
    readonly property var agentStates: ({running:"Running",approval:"Needs approval",finished:"Finished",error:"Error",unknown:"No task signal"})
    readonly property var chapters: [
        ["council","The Council","Open work and applications","C"],
        ["roads","The Roads","Travel and move windows","R"],
        ["istari","The Istari",world.needsHelp?"An agent needs attention":"Agents and usage limits","A"],
        ["house","Household","System, messages and calendar","H"],
        ["mix","Sound of the valley","Music, ambience and effects","V"],
        ["realms","Light and landscape","Study views and performance","L"]
    ]
    readonly property var quick: [
        ["files","Files","F"],["browser","Browser","B"],
        ["terminal","Terminal","T"],["editor","Editor","E"],
        ["notifications","Letters"+(world.letters?"  ·  "+world.letters:""),"N"],["clipboard","Clipboard","P"],
        ["apps","All apps","Enter"],["find","Find","/"]
    ]
    readonly property var utilities: [
        ["clock","Calendar","Book of Days"],["reminder","Reminder","Set a reminder"],
        ["notifications","Letters",!world.notificationReady?"History":world.quiet?"Quiet · DND":world.letters+" unread"],
        ["clipboard","Clippings","Clipboard history"],["network","Beacons",world.vitals.link?"Network link up":"Network"],
        ["bluetooth","Devices","Bluetooth"],["audio","System audio","Output and volume"],
        ["monitor","The Forge","System monitor"],["power","Power","Energy and battery"],
        ["control","Settings","Omarchy setup"],["bar","Reveal or hide bar","Original widgets"],
        ["system","Session","Lock and power menu"]
    ]
    property string query:""
    // Keep an explicit keyboard selection on that exact client even if
    // a worker's status changes the order of otherwise equal matches.
    property var pickedResult:null
    readonly property int selected:pickedResult?results.findIndex(a=>
        a.kind===pickedResult.kind && a.target===pickedResult.target):0
    function moveMatch(step){
        const match=results[Math.max(0,Math.min(selected+step,results.length-1))]
        pickedResult=match?{kind:match.kind,target:match.target}:null
    }
    readonly property var results: {
        if(page!=="find" || !open)return []
        const q=query.toLowerCase().trim()
        const items=[]
        function consider(key, name, desc, value, alternate="", extra="", rank=0) {
            const low=name.toLowerCase(), other=alternate.toLowerCase()
            const score=low===q || (q && other===q) ? 0 :
                        low.startsWith(q) || other.startsWith(q) ? 1 :
                        low.includes(q) || other.includes(q) ? 2 :
                        (desc+" "+extra).toLowerCase().includes(q) ? 3 : 4
            if(score<4)items.push({kind:key, title:name, desc:desc, target:value,
                                    score:score,rank:q?rank:0})
        }
        // A running agent and its window have the same destination. Keep
        // every real client, both search names and the separate app launcher.
        const agents=world.agentRows
        for (const w of world.windows){
            const a=agents.find(row=>row.target===w)
            const title=world.windowTitle(w), place=world.windowPlace(w)
            if(!a){consider("window",title,"Window    "+place,w);continue}
            const label=world.companions.find(c=>c.id===a.id)?.label??a.id
            const tag=title.toLowerCase()===label.toLowerCase()?"Agent":label
            const summary=[world.spaceOf(w),agentStates[a.task],tag].filter(Boolean).join("   ·   ")
            consider("window",title,summary,w,label,"Window Agent "+place+" "+a.id,world.rank(a.task))
        }
        for (const row of chapters.concat(utilities))consider("action",row[1],row[2],row[0],row[0]==="clipboard"?"Book of Memory":"")
        for (const row of quick)if(row[0]!=="find" && !utilities.some(a=>a[0]===row[0]))consider("action",row[1],"Command",row[0])
        consider("action","Reading light","Lamp · warm paper, original colors on every display","lamplight")
        for (const row of [["files","The Archives","Browse folders, search files or read a document"],["satchel","Traveller’s satchel","Saved files and folders, bookmarks, pins and favourites"],["folio","File manager","Original Omarchy Files"],["drawer","Writing drawer","Find open windows as sealed letters"],["deskwork","Work at the desk","Bring a window here, work side by side or put both back"],["settings","Study settings","Light, weather, resolution and movement"],["last","Resume work","Last window"],["home","Wizard’s study","Return to the study"],["desk","Writing desk","Walk to the desk"],["loft","Upper gallery","Climb the spiral stair to the stars"],["observatory","Observatory","Clock and telescope in the upper gallery"],["spyglass","Telescope","Look through the spyglass at real workspaces"],["doors","Carved doors","Walk to the entrance"],["atlas","Map table","Walk to the workspace pins"],["choir","Agent table","Walk to the Istari"],["cabinet","Instrument cabinet","Walk to the Household controls"],["threshold","Window dials","Hours, light and weather at the arches"],["valley","Balcony","Look out over the valley"],["hearth","Hearth","Walk to the fire"],["stacks","Bookshelves","Walk to the shelves"],["mute",world.muted?"Unmute world":"Mute world","Independent sound"]])consider("action",row[1],row[2],row[0])
        world.archiveShelves.forEach((name,i)=>{
            if(world.shelves & (1<<i))consider("action",name+" folder","Archives    "+world.shelfObjects[i],"shelf-"+i)
        })
        for(let i=0;i<2;++i)consider("action",i?"Gold ribbon":"Red ribbon",
            "Bookmark    F"+(i+1)+"   ·   "+world.leaves[world.ribbons[i]],i?"gold-ribbon":"red-ribbon")
        for (const a of agents)if(!a.target)consider("agent",a.label,"Agent",a.id)
        for (const entry of DesktopEntries.applications.values)if(entry && entry.name && !entry.noDisplay)consider("app",entry.name,"Application",entry)
        return items.sort((a,b)=>a.score-b.score || b.rank-a.rank).slice(0,90)
    }
    function choose(item) {
        if(!item || !item.target)return
        switch(item.kind){
        case "action":world.action(item.target);break
        case "agent":world.openAgent(item.target);break
        case "window":world.bring(item.target);break
        case "app":world.openDesktopEntry(item.target);break
        }
    }
    readonly property var channels:[["Master",0],["Ambience",1],["Interactions",2],["Navigation",4],["Notifications",5],["Music",3]]
    readonly property var landmarks:[["desk","Writing desk"],["valley","Balcony"],["hearth","Hearth"],["stacks","Shelves"],["entrance","Entrance"],["home","Your place"],["loft","Upper gallery"],["doors","Carved doors"],["atlas","Map table"],["choir","The Istari"],["observatory","Observatory"],["spyglass","Telescope"],["threshold","Window dials"],["cabinet","Instrument cabinet"]]
    readonly property var options:["time","weather","scale","hints"]
    property int cursor:0
    property var windowChoice:null
    function openView(){
        cursor=0
        windowChoice=null
        if(!open)return
        // Clear the previous question only at the change of page. A
        // second focus request can land after typing has already begun.
        query=""
        search.text=""
        pickedResult=null
        if(page==="istari")spirits.currentIndex=world.agentRows.length?0:-1
        if(page==="find")search.forceActiveFocus()
        else if(page!=="days")book.forceActiveFocus()
    }
    function chooseRegion(){
        if(world.live)world.action("options")
        else{world.still=!world.still;world.savePrefs()}
    }
    function keys(e){
        const k=e.key
        const up=k===Qt.Key_Up, down=k===Qt.Key_Down, left=k===Qt.Key_Left, right=k===Qt.Key_Right
        const next=k===Qt.Key_Tab, prev=k===Qt.Key_Backtab
        const enter=k===Qt.Key_Return || k===Qt.Key_Enter || k===Qt.Key_Space
        const first=k===Qt.Key_Home, last=k===Qt.Key_End
        if(lanternPage && (left||right)){
            if(!e.isAutoRepeat)lantern.item.move(left)
            return true
        }
        if(page==="lamplight" && enter){
            if(!e.isAutoRepeat)world.changeLamp()
            return true
        }
        if(isMap)return mapLeaf.keys(e)
        if(archivePage && library.item)return library.item.handle(e)
        if(paperPage && post.item)return post.item.handle(e)
        if(devicePage && devices.item)return devices.item.handle(e)
        if(page==="days")return days.handle(e)
        if(page==="council"){
            const items=world.windows
            if(enter && items.includes(windowChoice)){
                world.bring(windowChoice)
                return true
            }
            if(!(items.length && (up||down||next||prev||first||last)))return false
            let i=items.indexOf(windowChoice)
            if(first)i=0
            else if(last)i=items.length-1
            else if(up||prev)i=i<=0?items.length-1:i-1
            else i=(i+1)%items.length
            windowChoice=items[i]
            if(inValley)valley.item.reachWindow(i)
            else openWindows.positionViewAtIndex(i,ListView.Contain)
            return true
        }
        const count=({house:utilities.length,mix:channels.length+4,settings:8,realms:3+landmarks.length})[page]
        if(!count)return false
        if(page==="mix" && cursor<channels.length && (left||right||first||last)){
            const channel=channels[cursor][1]
            const step=(e.modifiers&Qt.ShiftModifier)?1:5
            world.mix(channel,first?0:last?100:world.levels[channel]+(right?step:-step))
            return true
        }
        if(enter || page==="mix" && (left||right)){
            if(page==="house")world.action(utilities[cursor][0])
            else if(page==="settings"){
                if(cursor<4)world.choosePreference(options[cursor])
                else if(cursor===4)world.toggleStars()
                else if(cursor===5)world.togglePages()
                else if(cursor===6)world.chapter("mix")
                else world.study()
            }else if(page==="realms"){
                if(cursor===0)world.studyMode()
                else if(cursor===1 && !world.stopping)world.setRenderer()
                else if(cursor===2)chooseRegion()
                else if(cursor>2)world.action(landmarks[cursor-3][0])
            }else if(page==="mix" && world.live){
                if(e.isAutoRepeat)return true
                if(cursor===6)world.action("mute")
                else if(cursor===7)world.tell("duck")
                else if(cursor===8)world.tell("background")
                else if(cursor===9)world.tell("piece")
                else if(atStrings)zither.item.touch(cursor)
                else world.tell("hear "+channels[cursor][1])
            }
            return true
        }
        if(!(up||down||left||right||next||prev||first||last))return false
        let step=1
        if(page==="house" || page==="realms" && (cursor>=3 && down || cursor>=5 && up))step=2
        let i=cursor+(down?step:up?-step:(left||prev?-1:1))
        if(first)i=0
        if(last)i=count-1
        cursor=(i+count)%count
        return true
    }
    property int sealedRibbon:-1
    readonly property bool markerBusy:(page==="days" && (days.composing || days.saving)) ||
        (archivePage && (!library.item?.ready || library.item?.busy)) ||
        (paperPage && !!post.item?.busy) || (devicePage && !!devices.item?.pending)
    readonly property string here:archivePage && library.item?.packed?"satchel":page
    function ribbon(i,placing=false) {
        if(!open || world.hiddenForLock || !world.loadedPrefs || markerBusy)return
        if(placing){
            if(world.markPage(i,book.here)){
                sealedRibbon=i
                tied.restart()
            }
            return
        }
        sealedRibbon=-1
        const target=world.ribbons[i]
        if(target===here){
            if(page==="council")world.back()
            else world.chapter("council")
        }else if(archivePage && (target==="archives" || target==="satchel"))library.item.bag()
        else world.followRibbon(i)
    }
    Timer { id:tied;interval:1700;onTriggered:book.sealedRibbon=-1 }
    // Window scope only. Never reserve keys on a running application.
    Shortcut { sequence:"F1";autoRepeat:false; enabled:book.open;onActivated:book.ribbon(0) }
    Shortcut { sequence:"F2";autoRepeat:false; enabled:book.open;onActivated:book.ribbon(1) }
    Shortcut { sequence:"Shift+F1";autoRepeat:false; enabled:book.open;onActivated:book.ribbon(0,true) }
    Shortcut { sequence:"Shift+F2";autoRepeat:false; enabled:book.open;onActivated:book.ribbon(1,true) }
    function returnFromMark(){
        if(!open || world.hiddenForLock || world.pairing || (page==="days" && days.composing))return
        if(page==="find"){world.chapter("council");return}
        dismissPage()
    }
    function dismissPage(){
        if(!(isMap && mapLeaf.back()) && !(archivePage && library.item?.dismiss()) &&
           !(devicePage && devices.item?.dismiss()) && !(paperPage && post.item?.dismiss()))world.back()
    }
    function focusPage(){
        if (!open)return
        if(page==="find")search.forceActiveFocus()
        else if(page==="days")days.takeFocus()
        else book.forceActiveFocus()
    }
    onPageChanged:{sealedRibbon=-1;openView();turnPage();Qt.callLater(focusPage)}
    onOpenChanged:{
        if(!open)prepare=false
        if(open) {
            toLeft=false
            byWindow=world.realWindows && !world.directDesk
            entire=false
            openView()
            if(!world.directDesk && world.turnPages && !world.still)entrance.restart()
            Qt.callLater(()=>{if(open){reading=true;focusPage()}})
        }else {
            finishTurn();entrance.stop();opacity=1;reading=false
            sealedRibbon=-1;query="";search.text=""
            byWindow=false;entire=false
        }
    }
    focus:true
    Keys.onPressed: e=>{
        if (!book.open || (e.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)))return
        if(beside && !world.fromClasp && !world.deskWaiting &&
           (page==="council" || page==="deskwork") &&
           (e.key===Qt.Key_Left || e.key===Qt.Key_Right)){
            if(!e.isAutoRepeat)dockAt(e.key===Qt.Key_Left)
            e.accepted=true
            return
        }
        if(page==="deskwork" && world.pairing){
            world.facingKey(e)
            e.accepted=true
            return
        }
        // Starting to type before the native surface arrives must not open
        // a different chapter. Never record or replay those keystrokes.
        if(page==="deskwork" && world.deskWaiting && e.key!==Qt.Key_Escape &&
           (e.text.length>0 || e.key===Qt.Key_Return || e.key===Qt.Key_Enter)){
            e.accepted=true
            return
        }
        if(page==="days" && days.composing){
            days.inputKey(e)
            e.accepted=true
            return
        }
        if (e.key===Qt.Key_Escape) {
            dismissPage()
        } else if (page==="find")return
        else if(e.key===Qt.Key_F && (e.modifiers&Qt.ShiftModifier))world.launch(2)
        else if(page==="council" && e.key===Qt.Key_C && byWindow && canFold){
            if(!e.isAutoRepeat)unroll()
        }
        else if(keys(e)){}
        else if(e.key===Qt.Key_G && page==="council")world.action("satchel")
        else if(e.key===Qt.Key_J && page==="council")world.action("drawer")
        else if(e.key===Qt.Key_J && page==="house")world.action("cabinet")
        else if(e.key===Qt.Key_I && ["council","settings","deskwork","realms"].includes(page))world.chapter("lamplight")
        else if(e.key===Qt.Key_Y)world.chapter(page==="days"?"council":"days")
        else if(e.key===Qt.Key_D)world.chapter("deskwork")
        else if(page==="deskwork" && !world.reading.open && (e.key===Qt.Key_E || e.key===Qt.Key_T)){
            if(!e.isAutoRepeat)world.deskAction(e.key===Qt.Key_E?"write":"shell")
        }
        else if(page==="deskwork" && (e.key===Qt.Key_Return || e.key===Qt.Key_Enter))world.choosePaper(papers.currentItem?.modelData)
        else if(page==="deskwork" && world.reading.open && e.key===Qt.Key_P){if(!e.isAutoRepeat)world.openBinding()}
        else if(page==="deskwork" && world.reading.open && e.key===Qt.Key_X)world.deskAction("expand")
        else if(page==="deskwork" && world.reading.open && e.key===Qt.Key_U)world.deskAction("restore")
        else if(page==="deskwork" && e.key===Qt.Key_Down)papers.incrementCurrentIndex()
        else if(page==="deskwork" && e.key===Qt.Key_Up)papers.decrementCurrentIndex()
        else if(isMap && (e.modifiers&Qt.ShiftModifier) && "!@#$%^&*()".includes(e.text) && e.text)mapLeaf.moveSelected("!@#$%^&*()".indexOf(e.text)+1)
        else if(e.key>=Qt.Key_0 && e.key<=Qt.Key_9){
            const dest=e.key===Qt.Key_0?10:e.key-Qt.Key_0
            if(isMap && (e.modifiers&Qt.ShiftModifier))mapLeaf.moveSelected(dest)
            else world.go(dest)
        }
        else if(page==="istari" && (e.key===Qt.Key_Return || e.key===Qt.Key_Enter || e.key===Qt.Key_Space)){
            const row=world.agentRows[spirits.currentIndex]
            if(row)world.visitAgent(row)
            else if(e.key!==Qt.Key_Space)world.launch(5)
        }
        else if(page==="istari" && e.key===Qt.Key_Down)spirits.pick(1)
        else if(page==="istari" && e.key===Qt.Key_Up)spirits.pick(-1)
        else if(e.key===Qt.Key_Return||e.key===Qt.Key_Enter)world.launch(5)
        else if(e.key===Qt.Key_Backspace)world.returnWork()
        else if(e.key===Qt.Key_S)world.study()
        else if(e.key===Qt.Key_W)world.chapter("settings")
        else if(e.key===Qt.Key_M){if(!e.isAutoRepeat)world.action("mute")}
        else if(e.key===Qt.Key_Slash)world.chapter("find")
        else {
            const label=e.text.toUpperCase()
            const row=chapters.concat(quick).find(r=>r[r.length-1]===label)
            if (!row)return
            world.action(row[0]===page?"council":row[0])
        }
        e.accepted=true
    }

    // The new chapter accepts input at once. A sheet can never hold a
    // client, delayed search, old page, or cached picture of a letter.
    property real turn:1
    property bool backwards:false
    property bool reading:false
    function turnPage() {
        // Signals on 'page' can beat its derived properties on the same event.
        if(deviceKeys.includes(page) || ["roads","council","find","mix","istari","house","archives","memory","letters","settings","lamplight"].includes(page)){finishTurn();return}
        if(folded || !open || !reading || !world.turnPages || world.hiddenForLock || world.still || sheet.running)return
        backwards=page==="council" || page===world.fromStudy
        sheet.restart()
    }
    function finishTurn(){
        sheet.stop()
        turn=1
    }
    Connections {
        target:book.world
        function onTurnPagesChanged(){if(!book.world.turnPages)book.finishTurn()}
        function onHiddenForLockChanged(){if(book.world.hiddenForLock)book.finishTurn()}
    }
    NumberAnimation { id:entrance;target:book;property:"opacity";from:.31;to:1;duration:156;easing.type:Easing.OutCubic }
    NumberAnimation { id:sheet;target:book;property:"turn";from:0;to:1;duration:242;easing.type:Easing.InOutSine }
    MouseArea {anchors.fill:parent}
    Image {visible:!book.isMap && !book.artifact;source:"file://"+world.project+"/art/folio.png";anchors.fill:parent;smooth:true;mipmap:true}
    // The original index remains available if the illustration or
    // companion component is unavailable during recovery.
    // Share decoded art for as long as the open Council can lead to it.
    // A user who immediately starts typing does not pay for other surfaces.
    property bool prepare:false
    Timer {
        interval:book.folded?260:104
        running:book.open && book.page==="council" && !book.prepare &&
                !book.world.hiddenForLock && !book.world.vitals.onBattery
        onTriggered:book.prepare=true
    }
    Repeater {
        // Tied ribbons lead straight here without a visit to the Council.
        // Keep each marked illustration ready while the desk owns the room.
        // A fixed set of delegates keeps the cache alive across that handoff.
        model:[
            ["art/household.png","house","letters","days"],
            ["art/sender.png","letters"],
            ["art/weatherglass.png","settings"],
            ["art/copyist.png","memory"],
            ["art/archive.png","house","archives","satchel"],
            ["art/cote.png","archives"],
            ["art/tally.png","archives"],
            ["art/slats.png","archives"],
            ["art/overland.png","satchel"],
            ["desktop/instruments.png","house"],
            ["art/timekeeper.png","house"],
            ["art/starglass.png","istari"],
            ["art/nightingales.png","mix"],
            ["art/places.png","realms"],
            ["art/surveyor.png","realms"],
            ["art/mainfloor.png","realms"],
            ["art/upperfloor.png","realms"],
            ["art/workings.png","audio","network","bluetooth","monitor","power"]
        ]
        Image {
            required property var modelData
            readonly property bool marked:book.world.live && !book.world.realWindows &&
                (modelData.includes("archives") || book.world.ribbons.some(name=>modelData.includes(name)))
            visible:false;asynchronous:true;mipmap:true
            source:!book.world.hiddenForLock && (marked || (book.prepare && book.open))?
                "file://"+book.world.project+"/"+modelData[0]:""
        }
    }
    Loader {
        id:valley
        anchors.fill:parent
        property var gateway:book
        source:"file://"+book.world.project+"/desktop/Moonrise.qml"
        visible:book.inValley && book.open && !book.world.hiddenForLock
    }

    component Type: Text {
        font.family:book.bodyFace
        font.pixelSize:27
        color:book.ink
        textFormat:Text.PlainText
        elide:Text.ElideRight
        verticalAlignment:Text.AlignVCenter
        renderType:Text.QtRendering
    }
    component Name: Type {
        font.family:book.face
        font.pixelSize:23
        font.letterSpacing:1
        color:book.wine
    }
    component Caption: Name { font.pixelSize:17; font.letterSpacing:1.9; color:book.umber }
    component Ruling: Item {
        width:parent.width;height:13
        Rectangle {anchors.centerIn:parent;height:1;width:parent.width;color:book.line}
        Rectangle {anchors.centerIn:parent;width:8;height:8;rotation:45;color:book.wine}
        Repeater {
            model:2
            Rectangle {
                required property int index
                x:parent.width*.5+(index?11:-15);y:4
                width:4;height:4;color:book.umber;rotation:45
            }
        }
    }
    component Entry: Item {
        id:link
        required property string title
        property string description:""
        property string keyName:""
        property bool chosen:false
        property bool small:false
        readonly property bool hot: chosen || tap.containsMouse
        signal press()
        width:parent.width
        height:small?52:71
        opacity:enabled?1.:.48
        Rectangle {
            anchors.fill:parent;anchors.leftMargin:1;anchors.rightMargin:1
            color:link.chosen?"#23894c16":"#1c685421";radius:3;opacity:link.hot?1:0
            Behavior on opacity {NumberAnimation {duration:92}}
        }
        Rectangle {x:6;y:parent.height*.5-4;width:8;height:8;rotation:45;color:link.hot?book.wine:"transparent";border.color:book.wine}
        Type {
            x:29;y:0;height:link.description?parent.height*.58:parent.height
            width:parent.width-49-(link.keyName?tag.implicitWidth+22:0)
            text:link.title;color:link.hot?book.wine:book.ink
            font.pixelSize:link.small?25:29
            font.bold:link.chosen
        }
        Type {
            x:29;y:parent.height*.50;width:parent.width-49-(link.keyName?tag.implicitWidth+22:0)
            visible:link.description!=="";text:link.description;color:book.umber;font.pixelSize:21
        }
        Caption {id:tag;anchors.right:parent.right;anchors.rightMargin:12;anchors.verticalCenter:parent.verticalCenter;text:link.keyName;color:link.hot?book.wine:book.pine}
        MouseArea {id:tap;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor;onClicked:link.press()}
    }
    component Link: Name {
        id:item
        signal press()
        height:42
        font.pixelSize:19
        color:tap.containsMouse?book.wine:book.pine
        MouseArea {id:tap;anchors.fill:parent;anchors.margins:-4;hoverEnabled:true;cursorShape:Qt.PointingHandCursor;onClicked:item.press()}
        Rectangle {visible:tap.containsMouse;anchors.bottom:parent.bottom;anchors.bottomMargin:4;width:parent.width;height:1;color:book.wine}
    }
    component CenterTitle: Name {
        width:parent.width
        horizontalAlignment:Text.AlignHCenter
        font.pixelSize:40
        font.letterSpacing:1.2
        y:26;height:68
    }
    Item {
        id:indexPage
        visible:!paperFlight.settled && !book.artifact && !isMap && !book.archivePage && book.page!=="days" && !book.devicePage && !book.paperPage
        x:181;y:98;width:572;height:675
        Link {
            anchors.horizontalCenter:parent.horizontalCenter;y:-10
            font.pixelSize:17;font.letterSpacing:1.5
            text:Qt.formatDateTime(world.clockDate,"ddd d MMM  ·  h:mm AP")+"   ·   Y"
            onPress:world.chapter("days")
        }
        CenterTitle {text:"Rivendell";font.pixelSize:49}
        Ruling {y:98}
        Column {
            y:122;width:parent.width;spacing:2
            Repeater {
                model:book.chapters
                Entry {
                    required property var modelData
                    width:indexPage.width
                    title:modelData[1];description:book.byWindow && book.canFold && book.entire && modelData[0]==="council" && book.page==="council"?"Fold beside your work":modelData[2];keyName:modelData[3]
                    chosen:book.page===modelData[0]
                    onPress:if(book.byWindow && book.canFold && book.entire && modelData[0]==="council" && book.page==="council")book.unroll();else world.chapter(modelData[0])
                }
            }
        }
        Ruling {y:569}
        Entry { y:594; title:"The Wizard’s Study";description:world.live?"Walk the study or return to your place":"Enter the study";keyName:"S";onPress:world.study() }
    }
    Item {
        id:leaf
        x:924;y:98;width:566;height:671
        visible:!paperFlight.settled && !book.artifact && !isMap && !book.archivePage && book.page!=="days" && !book.devicePage && !book.paperPage
        Caption {anchors.horizontalCenter:parent.horizontalCenter;text:(world.roads[world.current-1]??"Beyond the map")+"   ·   "+world.current}
        CenterTitle {text:({council:"Open work",deskwork:"The writing desk",istari:"The Istari",house:"Household",mix:"World sound",realms:"The study",settings:"By lamplight",lamplight:"The reading light",find:"The Archives"})[book.page]??""}
        Ruling {y:98}
        Item {
            anchors.fill:parent;visible:book.page==="council"
            Type {
                y:165;width:parent.width;text:"No open windows"
                horizontalAlignment:Text.AlignHCenter
                visible:world.windows.length===0;color:book.umber
            }
            ListView {
                id:openWindows
                y:116;width:parent.width;height:203;clip:true
                model:world.windows
                boundsBehavior:Flickable.StopAtBounds
                delegate: Entry {
                    required property var modelData
                    required property int index
                    width:openWindows.width;height:65
                    title:modelData?world.windowTitle(modelData):"Window closed"
                    description:modelData?world.windowPlace(modelData):""
                    chosen:book.windowChoice!==null && modelData===book.windowChoice
                    keyName:chosen?"Enter":index===0&&!modelData?.activated?"Resume":""
                    onPress:world.bring(modelData)
                }
            }
            Ruling {y:330}
            Row {
                y:337;anchors.horizontalCenter:parent.horizontalCenter;spacing:39
                Link {text:world.reading.open?"D  ·  At desk":"D  ·  Desk";onPress:world.chapter("deskwork")}
                Link {text:"J  ·  Drawer";onPress:world.action("drawer")}
                Link {text:"G  ·  Satchel";onPress:world.action("satchel")}
            }
            Grid {
                y:389;columns:2;columnSpacing:17;rowSpacing:2
                Repeater {
                    model:book.quick
                    Entry {
                        required property var modelData
                        width:274;small:true;height:50
                        title:modelData[1];keyName:modelData[2];onPress:world.action(modelData[0])
                    }
                }
            }
        }
        Item {
            anchors.fill:parent;visible:book.page==="deskwork"
            Type {
                visible:world.reading.open || (!world.deskWaiting && papers.count>0)
                y:121;width:parent.width;height:80
                font.pixelSize:24;color:book.pine;wrapMode:Text.WordWrap
                horizontalAlignment:Text.AlignHCenter
                text:world.pairing?"Choose a window for the right page.":world.reading.away?"One page has moved. Keep it there or put both back.":world.reading.beside?"Two windows at the desk. Put both back to restore their original places.":world.reading.open?"A native window in "+(world.roads[world.reading.here-1]??"workspace "+world.reading.here)+"  ·  from "+(world.roads[world.reading.origin-1]??world.reading.origin):
                     "Start writing or bring an open window here. Put it back to return to its original workspace."
            }
            ListView {
                id:papers;y:196;width:parent.width;height:222
                visible:(!world.reading.open || world.pairing) && !world.deskWaiting
                clip:true;model:world.pairing?world.otherPages:world.windows
                Binding on currentIndex {value:world.pairIndex;when:world.pairing}
                delegate: Entry {
                    required property var modelData
                    width:papers.width;height:68
                    title:world.windowTitle(modelData)
                    description:world.windowPlace(modelData)
                    keyName:ListView.isCurrentItem?"Enter":""
                    chosen:ListView.isCurrentItem
                    onPress:world.choosePaper(modelData)
                }
            }
            // The paper at the centre of this miniature aligns with the
            // writing stand. A single flourish is written when work begins.
            // Placement and input do not wait for the last stroke.
            Image {
                id:miniature
                y:127;width:411;height:274;anchors.horizontalCenter:parent.horizontalCenter
                readonly property bool scribing:world.deskVisible && world.deskWaiting
                visible:!world.reading.open && (papers.count===0 || world.deskWaiting)
                source:"file://"+world.project+"/art/lectern.png"
                sourceSize:Qt.size(822,548)
                asynchronous:true;smooth:true;mipmap:true
                Item {
                    x:156;y:151;height:69
                    width:100;visible:miniature.scribing
                    Shape {
                        width:100;height:69
                        ShapePath {
                            strokeColor:book.wine;strokeWidth:2.1;fillColor:"transparent"
                            PathSvg {path:"M 24,28 C 14,5 55,6 38,19 C 33,24 24,24 29,19 C 36,13 35,30 43,42 Q 45,44 47,35 L 51,21 L 58,41 C 60,35 61,23 68,16 C 76,7 80,18 74,21 Q 70,23 68,18"}
                        }
                    }
                    // The flourish arrives when the window placement is measured.
                    // A frame timer here competes with the terminal's own first draw.
                    Shape {
                        width:100;height:69
                        visible:world.still || world.draftFrame!==""
                        ShapePath {
                            strokeColor:book.pine;strokeWidth:1.46;fillColor:"transparent"
                            PathSvg {path:"M 14,45 Q 21,39 27,42 C 23,35 16,39 12,47 Q 20,43 26,45 C 44,48 57,55 72,46 Q 87,37 78,33 C 65,27 69,57 85,43 Q 91,37 87,29 C 82,32 82,36 85,39 M 24,45 C 33,54 38,47 41,49 M 25,45 Q 29,49 26,53 M 34,45 Q 36,40 32,35 M 64,50 Q 73,53 76,56"}
                        }
                    }
                }
            }
            Type {
                y:410;width:parent.width;height:52;horizontalAlignment:Text.AlignHCenter
                visible:world.deskWaiting
                color:book.pine
                text:world.requestedWriting?"Opening your editor…":"Opening your terminal…"
            }
            Link {
                y:485;anchors.horizontalCenter:parent.horizontalCenter
                visible:world.deskWaiting
                text:"Esc   ·   Leave the desk";onPress:world.back()
            }
            Row {
                y:435;anchors.horizontalCenter:parent.horizontalCenter;spacing:26
                visible:!world.reading.open && !world.deskWaiting
                Link {text:"E   ·   New editor";onPress:world.deskAction("write")}
                Link {text:"T   ·   New terminal";onPress:world.deskAction("shell")}
            }
            Column {
                visible:!!world.reading.open && !world.pairing
                y:190;width:parent.width;spacing:3
                Entry {height:62;title:"Resume work";description:"Return to the active window";keyName:"Enter";onPress:world.deskAction("resume")}
                Entry {height:62;title:world.reading.full?"At the desk":"Full screen";description:"Use the same keyboard and clipboard";keyName:"X";onPress:world.deskAction("expand")}
                Entry {height:62;title:world.claspLabel;description:world.reading.away?"Leave the other window at the desk":world.reading.beside?(world.reading.reversed?"Keep the right page at your desk":"Keep the left page at your desk"):"Bring a second window to the stand";keyName:"P";onPress:world.openBinding()}
                Entry {height:62;title:world.reading.beside?"Put both back":"Put back";description:"Restore the original workspace and window mode";keyName:"U";onPress:world.deskAction("restore")}
                Entry {height:62;title:"Stay here";description:"Leave windows on their current workspaces";onPress:world.deskAction("forget")}
            }
            Type {
                y:522;width:parent.width;height:66;wrapMode:Text.WordWrap
                horizontalAlignment:Text.AlignHCenter;color:world.deskProblem?book.wine:book.umber;font.pixelSize:22
                visible:!world.deskWaiting
                text:world.deskProblem || (world.pairing?"↑ ↓   Choose   ·   Enter   Set beside   ·   Esc   Return":world.reading.open?"Super + F also toggles full screen.":papers.count?"↑ ↓   Choose an open window    ·    Enter   Bring here":"Your window will open in a free settlement.\nPut it back to return to this one.")
            }
        }
        Item {
            anchors.fill:parent;visible:book.page==="house"
            Type {
                y:121;width:parent.width;horizontalAlignment:Text.AlignHCenter
                font.pixelSize:24;color:book.pine
                text:["CPU   "+(world.cpu>=0?world.cpu+"%":"…"),"Memory   "+(world.vitals.ram>=0?world.vitals.ram+"%":"…"),
                       world.vitals.battery>=0?"Battery   "+world.vitals.battery+"%":"Power"].join("     ·     ")
            }
            Grid {
                y:175;columns:2;columnSpacing:12;rowSpacing:1
                Repeater {
                    model:book.utilities
                    Entry {
                        required property var modelData
                        required property int index
                        chosen:index===book.cursor
                        width:277;height:70;title:modelData[1];description:modelData[2];small:true
                        keyName:index===0?"Y":""
                        onPress:world.action(modelData[0])
                    }
                }
            }
        }
        Item {
            anchors.fill:parent;visible:book.page==="istari"
            Type {y:122;width:parent.width;text:"↑ ↓ choose     ·     Enter open     ·     Usage on the right";font.pixelSize:22;color:book.umber;horizontalAlignment:Text.AlignHCenter}
            Type {y:211;visible:world.companions.length===0;text:"No recent records";color:book.umber}
            ListView {
                id:spirits;y:167;width:parent.width;height:309;clip:true;spacing:8
                property var preferred:null
                property string preferredId:""
                function pick(step) {
                    if(step>0)incrementCurrentIndex()
                    else decrementCurrentIndex()
                    const row=world.agentRows[currentIndex]
                    preferred=row?.target??null
                    preferredId=row?.id??""
                }
                function keepSelection(){
                    if(book.page!=="istari")return
                    const saved=world.agentRows.findIndex(a=>a.target===preferred && a.id===preferredId)
                    currentIndex=saved>=0?saved:world.agentRows.length?0:-1
                }
                onModelChanged:Qt.callLater(keepSelection)
                Connections {
                    target:book
                    function onPageChanged(){spirits.preferred=null;spirits.preferredId=""}
                }
                model:world.agentRows
                delegate: Item {
                    required property var modelData
                    width:spirits.width;height:90
                    Rectangle {anchors.fill:parent;color:"#187a4214";radius:6;visible:parent.ListView.isCurrentItem}
                    readonly property string eventKind: modelData.task
                    Canvas {
                        id:medal
                        property url atlas:"file://"+world.project+"/art/guild.png"
                        readonly property int emblem:world.emblem(parent.modelData.id)
                        x:7;y:8;width:59;height:59
                        function showSeal(){
                            if(!visible || !available)return
                            if(!isImageLoaded(atlas))loadImage(atlas)
                            else requestPaint()
                        }
                        onVisibleChanged:showSeal()
                        onAvailableChanged:showSeal()
                        onEmblemChanged:if(visible)requestPaint()
                        onImageLoaded:requestPaint()
                        onPaint:{
                            if(!isImageLoaded(atlas))return
                            const ctx=getContext("2d"), unit=1254/4
                            ctx.clearRect(0,0,width,height)
                            ctx.save()
                            ctx.beginPath()
                            ctx.arc(width/2,height/2,width*.481,0,2*Math.PI)
                            ctx.clip()
                            ctx.drawImage(atlas,unit*(emblem%4),unit*Math.floor(emblem/4),unit,unit,0,0,width,height)
                            ctx.restore()
                        }
                        MouseArea {anchors.fill:parent;cursorShape:Qt.PointingHandCursor;onClicked:world.visitAgent(medal.parent.modelData)}
                    }
                    Entry {
                        x:70;width:parent.width-70;height:76
                        title:parent.modelData.label
                        description:(book.agentStates[parent.eventKind]??"No task signal")+"   ·   "+(parent.modelData.target?"Return to window":parent.modelData.installed?"Open agent":"Usage panel")
                        keyName:parent.modelData.used>=0?parent.modelData.used+"%":"Unknown"
                        onPress:world.visitAgent(parent.modelData)
                    }
                    Rectangle {
                        y:77;x:99;height:4;width:parent.width-117
                        visible:parent.modelData.used>=0;color:"#38665222"
                        Rectangle {width:parent.width*Math.max(0,parent.parent.modelData.used)*.01;height:4;color:parent.parent.modelData.used>=90?book.wine:book.pine}
                    }
                }
            }
            Ruling {y:488}
            Entry {y:516;title:"All agents";description:"Usage, accounts and local models";keyName:"Super Ctrl X";onPress:world.launch(0)}
        }
        Item {
            anchors.fill:parent;visible:book.page==="realms"
            Flow {
                x:0;y:109;width:parent.width;spacing:14
                Repeater {
                    model:world.places
                    Link {
                        required property string modelData
                        required property int index
                        text:modelData;font.pixelSize:16;font.letterSpacing:.36
                        color:index===world.land?book.wine:book.pine
                        onPress:{world.travel(index);world.council=false}
                    }
                }
            }
            Entry {chosen:book.cursor===0;y:146;height:60;title:world.land!==4?"Study desktop":world.failed?"Retry study":world.suspended?"Wake study":world.live?"Rest study":"Starting…";description:world.live?"Pause rendering and keep your place":"Open the live room";onPress:world.studyMode()}
            Entry {chosen:book.cursor===1;y:207;height:60;title:"Light   ·   "+(world.cinematic?"Cinema":"Balanced");description:"Switch the renderer and retain your view";enabled:!world.stopping;onPress:world.setRenderer()}
            Entry {chosen:book.cursor===2;y:268;height:60;title:world.live?"World settings":world.still?"Resume light":"Still the light";description:world.live?"Time, weather and resolution":"Landscape motion";keyName:world.live?"W":"";onPress:book.chooseRegion()}
            Caption {y:327;text:world.live?"In the study":"Wake the study and visit";anchors.horizontalCenter:parent.horizontalCenter}
            Grid {
                y:357;columns:2;columnSpacing:15
                Repeater {
                    model:book.landmarks
                    Entry {
                        required property var modelData
                        required property int index
                        chosen:index+3===book.cursor
                        width:274;height:34;small:true
                        title:modelData[1];onPress:world.action(modelData[0])
                    }
                }
            }
        }
        Item {
            anchors.fill:parent;visible:book.page==="lamplight"
            readonly property string stateName:world.lampState
            readonly property bool clear:stateName==="day" || stateName==="warm"
            id:shade
            Image {
                width:492;height:180;y:108
                source:shade.visible && book.open ? "file://"+world.project+"/desktop/cresset.png" : ""
                anchors.horizontalCenter:parent.horizontalCenter
                fillMode:Image.PreserveAspectFit;smooth:true;mipmap:true
                sourceSize.width:1152
            }
            Caption {
                y:307;horizontalAlignment:Text.AlignHCenter;width:parent.width
                color:book.wine
                text:world.lampBusy?"Turning the wick":stateNameText()
                function stateNameText(){
                    if(shade.stateName==="warm")return "By lamplight"
                    if(shade.stateName==="day")return "Original colors"
                    return "Reading light unavailable"
                }
            }
            Type {
                y:348;width:parent.width;height:104
                font.pixelSize:25;color:book.ink;lineHeight:1.09
                horizontalAlignment:Text.AlignHCenter;wrapMode:Text.WordWrap
                text:shade.stateName==="other"?"Another display filter is in use. The lamp will leave it in place.":
                    !shade.clear?"The lamp could not reach the display. Check again in a moment.":
                    "Warms pale areas on all displays until you lock or turn it off. Files keep their original colors."
            }
            Ruling {y:464}
            Entry {
                y:483;height:79;chosen:true;enabled:!world.lampBusy
                title:!shade.clear?"Check again":world.lampOn?"Restore original colors":"Read by lamplight"
                description:!shade.clear?"Check display settings":world.lampOn?"Use original colors for artwork and photos":"Return to your work with the light on"
                keyName:"Enter";onPress:world.changeLamp()
            }
            Type {
                y:573;height:39;width:parent.width
                horizontalAlignment:Text.AlignHCenter;font.pixelSize:22;color:book.pine
                text:"Super + R     ·     I     ·     Enter"
            }
        }
        Item {
            anchors.fill:parent;visible:book.page==="settings"
            Column {
                y:118;width:parent.width;spacing:2
                Entry {height:58;chosen:book.cursor===0;enabled:world.live;title:"Hour of the day";keyName:["Local time","Morning","Sunset","Midnight"][world.hour];description:"Follow the clock or choose an hour";onPress:world.choosePreference("time")}
                Entry {height:58;chosen:book.cursor===1;enabled:world.live;title:"Weather";keyName:(world.weather===0?"Auto · ":"")+world.skyState;description:"Valley weather or a fixed sky";onPress:world.choosePreference("weather")}
                Entry {height:58;chosen:book.cursor===2;enabled:world.live;title:"Detail";keyName:world.scale3D+"%";description:"Render scale   ·   55%, 70% or full size";onPress:world.choosePreference("scale")}
                Entry {height:58;chosen:book.cursor===3;enabled:world.live;title:"Hints and bookmark";keyName:world.hints?"On":"Off";description:"Room hints and hover guides at the edges";onPress:world.choosePreference("hints")}
                Entry {height:58;chosen:book.cursor===4;title:"Stars of the Roads";keyName:world.showStars?"On":"Off";description:"Show the settlement name and travel from the lower edge";onPress:world.toggleStars()}
                Entry {height:58;chosen:book.cursor===5;title:"Turn the pages";keyName:world.turnPages?"On":"Off";description:"Switch off for instant page changes";onPress:world.togglePages()}
                Entry {height:58;chosen:book.cursor===6;title:"Sound of the valley";description:"Music, navigation, letters and ambience";keyName:"V";onPress:world.chapter("mix")}
                Entry {height:58;chosen:book.cursor===7;title:"Return to your place";description:"WASD to walk, wheel or Z to look closer";keyName:"S";onPress:world.study()}
            }
        }
        Item {
            anchors.fill:parent;visible:book.page==="mix"
            Type { y:119;width:parent.width;font.pixelSize:22;text:world.live?"↑ ↓ choose   ·   ← → adjust   ·   Shift for 1%":"Wake the study for world sound.";color:book.umber;horizontalAlignment:Text.AlignHCenter }
            Column {
                width:parent.width;y:158;spacing:1;enabled:world.live;opacity:world.live?1:.46
                Repeater {
                    model:book.channels
                    Item {
                        required property var modelData
                        required property int index
                        width:leaf.width;height:39
                        Rectangle {anchors.fill:parent;visible:book.cursor===parent.index;color:"#23894c16";radius:4}
                        readonly property int channel:modelData[1]
                        readonly property int volume:world.levels[channel]
                        Type {text:parent.modelData[0];height:parent.height;font.pixelSize:25}
                        Item {
                            x:186;width:291;height:parent.height
                            Rectangle {height:3;width:parent.width;anchors.verticalCenter:parent.verticalCenter;color:book.line}
                            Rectangle {height:4;width:parent.width*parent.parent.volume/100;anchors.verticalCenter:parent.verticalCenter;color:book.pine}
                            Rectangle {x:parent.width*parent.parent.volume/100-7;anchors.verticalCenter:parent.verticalCenter;rotation:45;width:14;height:14;color:book.wine;border.color:book.umber}
                            MouseArea {
                                anchors.fill:parent;cursorShape:Qt.PointingHandCursor
                                onPressed:e=>{book.cursor=parent.parent.index;world.mix(parent.parent.channel,100*e.x/width)}
                                onPositionChanged:e=>{if(pressed)world.mix(parent.parent.channel,100*e.x/width)}
                            }
                        }
                        Type {anchors.right:parent.right;height:parent.height;text:parent.volume+"%";font.pixelSize:25;color:book.pine}
                    }
                }
            }
            Entry {chosen:book.cursor===6;y:400;height:48;enabled:world.live;small:true;title:world.muted?"Unmute the world":"Mute the world";keyName:"M";onPress:world.action("mute")}
            Entry {chosen:book.cursor===7;y:449;height:48;enabled:world.live;small:true;title:"Quiet music during playback";keyName:world.duck?"On":"Off";onPress:world.tell("duck")}
            Entry {chosen:book.cursor===8;y:498;height:48;enabled:world.live;small:true;title:"Keep ambience while working";keyName:world.ambience?"On":"Off";onPress:world.tell("background")}
            Entry {chosen:book.cursor===9;y:547;height:48;enabled:world.live;small:true;title:world.live?world.piece:"Music";keyName:"Next piece";onPress:world.tell("piece")}
        }
        Item {
            id:wideSearch
            anchors.fill:parent;visible:book.page==="find"
            Type {x:15;y:122;visible:!search.text;text:"Find an application, window or action";color:book.umber}
            TextInput {
                id:search
                readonly property bool atEdge:book.folded && book.page==="find"
                readonly property bool across:book.inValley && book.page==="find"
                parent:atEdge?margin.item.field:across?valley.item.field:wideSearch
                x:atEdge || across?0:15;y:atEdge || across?0:121
                width:atEdge || across?parent.width:parent.width-30;height:49
                verticalAlignment:TextInput.AlignVCenter
                onParentChanged:if(book.open && book.page==="find"){
                    search.forceActiveFocus()
                    Qt.callLater(()=>{if(book.open && book.page==="find")search.forceActiveFocus()})
                }
                clip:true;selectByMouse:true;color:across || atEdge?"#fff1cb":book.pine
                selectionColor:across || atEdge?"#85481f":"#38645a"
                selectedTextColor:"#fffbe9"
                font.family:book.bodyFace;font.pixelSize:atEdge?23:29
                onTextChanged:{
                    book.query=text
                    book.pickedResult=null
                    if(across)valley.item.firstResult()
                    else found.positionViewAtBeginning()
                }
                Keys.onEscapePressed:world.chapter("council")
                Keys.onDownPressed:book.moveMatch(1)
                Keys.onUpPressed:book.moveMatch(-1)
                // A selection can synchronously close the book and reset its
                // page. Consume Return here so the index cannot also launch Apps.
                function submit(e) {
                    if(inputMethodComposing){ e.accepted=false;return }
                    e.accepted=true
                    if(!e.isAutoRepeat)book.choose(book.results[book.selected])
                }
                Keys.onReturnPressed:e=>submit(e)
                Keys.onEnterPressed:e=>submit(e)
                onAccepted:{
                    const result=book.results[book.selected]
                    Qt.callLater(()=>{if(book.open && book.page==="find")book.choose(result)})
                }
            }
            Rectangle {y:169;width:parent.width;height:1;color:book.umber}
            Type {y:204;visible:!book.results.length;text:"No matches";color:book.umber}
            ListView {
                id:found;y:179;width:parent.width;height:415;clip:true;spacing:3
                currentIndex:book.selected
                model:book.results
                delegate:Entry {
                    required property var modelData
                    required property int index
                    width:found.width;height:62
                    title:modelData.title;description:modelData.desc;chosen:index===book.selected
                    onPress:book.choose(modelData)
                }
            }
        }
        Ruling {y:605}
        Link {
            visible:(["council","settings","realms"].includes(book.page) ||
                (book.page==="deskwork" && !world.deskWaiting))
            y:625;anchors.horizontalCenter:parent.horizontalCenter
            text:world.lampOn?"I  ·  Lamp lit":"I  ·  Reading light"
            onPress:world.chapter("lamplight")
        }
        Link {visible:book.page==="house";y:625;anchors.horizontalCenter:parent.horizontalCenter;text:"J  ·  Cabinet";onPress:world.action("cabinet")}
        Link {visible:book.page!=="deskwork" || !world.deskWaiting;x:26;y:625;text:book.page==="find"?"Index":"/  ·  Search";onPress:world.chapter(book.page==="find"?"council":"find")}
        Link {visible:book.page!=="deskwork" || !world.deskWaiting;y:625;anchors.right:parent.right;anchors.rightMargin:27;text:(book.page==="council"||book.page===world.fromStudy)?"Esc  ·  Close":"Esc  ·  Return";onPress:world.back()}
    }
    Loader {
        id:section
        property var gateway:book
        anchors.fill:parent
        active:book.open && book.page==="realms" && !book.world.hiddenForLock
        visible:active && book.surveyPage
        source:"file://"+book.world.project+"/desktop/Survey.qml"
    }
    Loader {
        id:lantern
        property var gateway:book
        anchors.fill:parent
        active:book.open && book.page==="lamplight" && !book.world.hiddenForLock
        visible:active && book.lanternPage
        source:"file://"+book.world.project+"/desktop/Sconce.qml"
    }
    Loader {
        id:weatherGlass
        property var gateway:book
        anchors.fill:parent
        active:book.open && book.page==="settings" && !book.world.hiddenForLock
        visible:active && book.weatherPage
        source:"file://"+book.world.project+"/desktop/WeatherGlass.qml"
    }
    Loader {
        id:timepiece
        property var gateway:book
        anchors.fill:parent
        active:book.open && book.page==="house" && !book.world.hiddenForLock
        visible:active && book.insideCase
        source:"file://"+book.world.project+"/desktop/Clockcase.qml"
    }
    Loader {
        id:palantir
        property var gateway:book
        property var roster:spirits
        anchors.fill:parent
        active:book.open && book.page==="istari" && !book.world.hiddenForLock
        visible:active && book.atStone
        source:"file://"+book.world.project+"/desktop/Starglass.qml"
    }
    Loader {
        id:zither
        property var gateway:book
        anchors.fill:parent
        active:book.open && book.page==="mix" && !book.world.hiddenForLock
        visible:active && book.atStrings
        source:"file://"+book.world.project+"/desktop/Zither.qml"
        onActiveChanged:if(!active && book.world?.live)book.world.tell("hear -1")
    }
    Loader {
        id:library
        property var gateway:book
        anchors.fill:parent
        active:book.open && book.archivePage && !book.world.hiddenForLock
        visible:active
        source:"file://"+book.world.project+"/desktop/Archive.qml"
        onStatusChanged:if(status===Loader.Error && active)Qt.callLater(()=>{if(active && status===Loader.Error)book.world.launch(2)})
    }
    Loader {
        id:post
        property var gateway:book
        anchors.fill:parent
        active:book.open && book.paperPage && !book.world.hiddenForLock
        visible:active
        source:"file://"+book.world.project+"/desktop/Post.qml"
        onStatusChanged:if(status===Loader.Error && active)book.world.openService(book.page==="letters"?
            ["omarchy-shell","notify-center","toggle"]:["omarchy-menu-clipboard"])
    }
    Loader {
        id:devices
        anchors.fill:parent
        property var gateway:book
        active:book.open && book.devicePage && !book.world.hiddenForLock
        visible:active
        source:"file://"+book.world.project+"/desktop/Household.qml"
        onStatusChanged:if(status===Loader.Error && active)book.world.showPanel(book.page)
    }
    Almanac {
        id:days
        anchors.fill:parent
        world:book.world;face:book.face;bodyFace:book.bodyFace
        reading:book.open && book.page==="days" && !world.hiddenForLock
        visible:reading
    }
    Roads {
        id:mapLeaf
        anchors.fill:parent

        world:book.world;face:book.face;bodyFace:book.bodyFace
        visible:book.isMap
    }
    // Fold a free corner across the top of the book. The new words are
    // already on the page, with a small shadow moving over them.
    Item {
        id:curl
        visible:book.open && !book.isMap && !book.artifact && !world.hiddenForLock && book.turn>0 && book.turn<1
        enabled:false
        readonly property real t:book.backwards?1-book.turn:book.turn
        readonly property real rise:.795*Math.sin(Math.PI*Math.pow(t,.852))
        x:(book.backwards?101:1571)-width
        y:33
        width:504;height:440
        transform:Scale {
            origin.x:504; origin.y:0
            xScale:(book.backwards?-1:1)*curl.rise*(.488+.63*curl.t)
            yScale:curl.rise*(1.127-.716*curl.t)
        }
        opacity:Math.min(1,rise*5.)
        Shape {
            anchors.fill:parent
            ShapePath {
                strokeColor:"transparent"
                fillGradient:LinearGradient {
                    x1:330;y1:194;x2:77;y2:251
                    GradientStop {position:0;color:"#78331d08"}
                    GradientStop {position:.62;color:"#4933170a"}
                    GradientStop {position:.93;color:"#0e32170a"}
                    GradientStop {position:1;color:"#0032170a"}
                }
                PathSvg {path:"M 234,2 Q 395,154 504,346 Q 209,353 60,266 Q 117,106 234,2 Z"}
            }
            ShapePath {
                strokeColor:"transparent"
                fillColor:"#243a200c"
                PathSvg {path:"M 240,3 Q 395,152 504,346 Q 265,334 111,258 Q 178,91 240,3 Z"}
            }
            ShapePath {
                strokeColor:"#9c723d";strokeWidth:1.15
                fillGradient:LinearGradient {
                    x1:403;y1:156;x2:128;y2:255
                    GradientStop {position:0;color:"#a47040"}
                    GradientStop {position:.14;color:"#d2a364"}
                    GradientStop {position:.24;color:"#f2cb8e"}
                    GradientStop {position:.42;color:"#f7d8a0"}
                    GradientStop {position:.74;color:"#f9e9c3"}
                    GradientStop {position:1;color:"#e9c18b"}
                }
                PathSvg {path:"M 235,2 Q 393,155 504,346 C 373,336 232,299 136,250 Q 202,103 235,2 Z"}
            }
            ShapePath {
                strokeWidth:2.5;strokeColor:"#ffe9c1";fillColor:"transparent"
                PathSvg {path:"M 235,7 Q 199,117 139,249 Q 306,327 494,344"}
            }
            ShapePath {
                strokeWidth:3.8;strokeColor:"#9f9e652b";fillColor:"transparent"
                PathSvg {path:"M 250,26 Q 215,139 162,240 Q 315,306 488,326"}
            }
            ShapePath {
                strokeWidth:1.28;strokeColor:"#80a3612d";fillColor:"transparent"
                PathSvg {path:"M 257,34 Q 225,135 172,237 Q 314,297 482,318"}
            }
            ShapePath {
                strokeColor:"#75511e";strokeWidth:1.1
                fillColor:"#ca9b46"
                PathSvg {path:"M 171,237 Q 189,181 213,168 Q 203,199 186,215 Q 203,203 220,202 Q 208,219 189,224 Q 222,220 237,243 Q 191,238 171,237 Z"}
            }
            ShapePath {
                strokeColor:"#7d3c22";strokeWidth:1.2;fillColor:"#96412a"
                PathSvg {path:"M 194,220 Q 228,185 247,187 Q 238,204 194,220 Z M 193,217 Q 214,191 229,189 Q 230,203 193,217 Z M 193,218 Q 224,200 236,210 Q 214,217 193,218 Z"}
            }
            ShapePath {
                strokeColor:"#906c32";strokeWidth:1.45
                fillColor:"#698045"
                PathSvg {path:"M 233,192 C 244,173 230,162 252,152 Q 258,171 233,192 Z M 233,192 Q 248,165 266,168 Q 265,180 233,192 Z M 232,194 Q 263,182 279,189 Q 272,204 232,194 Z"}
            }
            ShapePath {
                strokeColor:"#765133";strokeWidth:2.65;fillColor:"transparent"
                PathSvg {path:"M 175,232 Q 233,189 270,161 M 193,242 Q 215,245 258,225 T 311,237 Q 321,253 292,258 M 200,204 Q 228,154 232,132 Q 242,103 258,98 Q 282,97 271,120 Q 265,128 261,120"}
            }
            ShapePath {
                strokeColor:"#844827";strokeWidth:1.8
                fillColor:"#a54529"
                PathSvg {path:"M 212,179 Q 199,138 230,123 Q 231,149 212,179 Z M 250,229 C 256,214 294,201 310,214 Q 295,233 250,229 Z M 288,236 Q 273,256 243,234 Q 273,225 288,236 Z"}
            }
            ShapePath {
                strokeColor:"#ab7033";strokeWidth:1.5;fillColor:"#cea460"
                PathSvg {path:"M 243,155 L 250,139 L 261,150 L 251,155 Z M 249,230 L 277,214 L 268,230 L 264,224 Z"}
            }
            ShapePath {
                strokeColor:"#905c25";strokeWidth:1.4;fillColor:"#dfb159"
                PathSvg {path:"M 166,229 L 176,237 168,245 158,237 Z M 198,209 L 204,215 198,221 192,215 Z"}
            }
        }
    }
    // The book has two painted silks. The chart has two removable cords.
    // Leave the entire page, its controls and its focus unobstructed.
    Repeater {
        model:2
        delegate: Item {
            id:seal
            z:paperFlight.visible && !world.deskWaiting?2:0
            required property int index
            readonly property bool red:index===0
            readonly property bool marked:book.sealedRibbon===index
            readonly property bool hot:reach.containsMouse
            readonly property bool near:hot || marked
            readonly property string key:"F"+(index+1)
            readonly property string place:book.world.leaves[book.world.ribbons[index]] ?? ""
            readonly property color foil:red?"#f3c275":"#ffdfa0"
            visible:book.open && !book.world.hiddenForLock && !book.onBrass
            readonly property real centre:book.clippings || book.weatherPage || book.lanternPage?book.boardX+book.boardWidth*.5:843
            x:red?centre-width:centre;y:843;width:330;height:94
            property real lift:near?1:0
            Behavior on lift {NumberAnimation {duration:128;easing.type:Easing.OutCubic}}
            // Two enamel brooches sit above the water where the book
            // and the map keep their corresponding markers.
            Item {
                id:brooch
                visible:book.artifact
                x:seal.red?-2:4;y:seal.near?19:29;width:328;height:seal.near?66:42
                Shape {
                    anchors.fill:parent
                    ShapePath {
                        strokeWidth:1.4;strokeColor:seal.near?"#ffda8c":"#af9356"
                        fillColor:"#f30a1a18"
                        startX:0;startY:brooch.height*.5
                        PathLine {x:15;y:0}
                        PathLine {x:313;y:0}
                        PathLine {x:328;y:brooch.height*.5}
                        PathLine {x:313;y:brooch.height}
                        PathLine {x:15;y:brooch.height}
                        PathLine {x:0;y:brooch.height*.5}
                    }
                }
            }
            // A set of brass chart weights holds the turned ends of the map.
            // Their wide grips share the same two shortcuts as the silk marks.
            Rectangle {
                visible:book.isMap
                x:seal.red?8:3;y:seal.near?18:29
                width:319;height:seal.near?65:42;radius:height/2
                border.width:2;border.color:"#3a1609"
                gradient:Gradient {
                    GradientStop {position:0;color:"#95532c"}
                    GradientStop {position:.075;color:"#f1c277"}
                    GradientStop {position:.18;color:"#804728"}
                    GradientStop {position:.83;color:"#3e2012"}
                    GradientStop {position:.91;color:"#bc854e"}
                    GradientStop {position:1;color:"#1c0c07"}
                }
                Rectangle {
                    anchors.fill:parent;anchors.margins:5
                    radius:height/2
                    color:seal.red?"#390f0a":"#302211"
                    border.width:1.1;border.color:seal.near?"#fabd6a":"#8b6938"
                }
            }
            Rectangle {
                id:eye
                x:(seal.red?parent.width-22:22)-width/2+(book.isMap?(seal.red?-4:4):0)
                y:book.isMap || book.artifact?39:26+seal.lift*5
                width:21;height:width;radius:width/2
                border.color:"#4a2612";border.width:1
                gradient:Gradient {
                    GradientStop {position:0;color:"#ffda85"}
                    GradientStop {position:.43;color:"#dfb574"}
                    GradientStop {position:.9;color:"#7b411e"}
                }
                Rectangle {
                    anchors.centerIn:parent
                    width:15;height:15;radius:8
                    color:seal.red?"#590d0b":"#754116"
                    border.width:1;border.color:"#5b2d18"
                    Repeater {
                        model:2
                        Rectangle {
                            required property int index
                            anchors.centerIn:parent
                            rotation:index*45
                            width:7;height:7
                            color:seal.near?"#fff0b6":seal.foil
                        }
                    }
                }
            }
            Name {
                id:tabName
                x:seal.red?(book.isMap?6:0):58;y:(book.isMap || book.artifact?35:41)-10*seal.lift
                width:272;height:29;font.pixelSize:19; font.letterSpacing:1
                style:Text.Outline;styleColor:"#290e02"
                horizontalAlignment:seal.red?Text.AlignRight:Text.AlignLeft
                text:seal.red?(seal.place+"  ·  "+seal.key):(seal.key+"  ·  "+seal.place)
                color:seal.near?"#ffe6a6":"#e1c297"
            }
            Type {
                x:tabName.x;y:book.isMap || book.artifact?52:57;width:tabName.width;height:26
                font.pixelSize:book.isMap || book.artifact?16:19;horizontalAlignment:tabName.horizontalAlignment
                color:"#f7ddac";opacity:seal.lift
                text:book.markerBusy?"Finish here first":seal.marked?"Marked with "+(seal.red?"red":"gold"):
                    (book.here===book.world.ribbons[index]?(book.page==="council"?"Close the Council":"Back to the Council"):"Right-click or Shift + "+seal.key+" to mark")
                style:Text.Outline;styleColor:"#290e02"
            }
            MouseArea {
                id:reach
                anchors.fill:parent
                hoverEnabled:true
                acceptedButtons:Qt.LeftButton|Qt.RightButton
                cursorShape:book.markerBusy?Qt.ArrowCursor:Qt.PointingHandCursor
                onClicked:e=>book.ribbon(index,e.button===Qt.RightButton || !!(e.modifiers&Qt.ShiftModifier))
            }
        }
    }
    // The measured sheet opens with the desk, before an app is chosen.
    // The compositor always places the real window. Use its exact slot
    // when known, or project the proportions in desktop/desk.py while the
    // helper reads the monitor. The same actions remain on the small leaf.
    Item {
        id:paperFlight
        // Let the room show between the outer rails. Both the art
        // and the simulated wood yield to the physical stand as soon
        // as the renderer confirms this exact fitting.
        readonly property bool settled:visible && looseLeaf.visible && !travel.running
        width:book.parent?.width??1;height:book.parent?.height??1
        x:(book.width-width)*.5;y:(book.height-height)*.5;scale:1./Math.max(.05,book.scale)
        visible:width>1 && world.deskVisible && !book.folded && !world.directDesk && tools.status===Loader.Ready && box[2]*width>=5200000 && box[3]*height>=3100000
        readonly property var box:{
            if(world.deskLayout.length===4)return world.deskLayout
            if(world.reading.open){
                const geom=world.reading.full?world.reading.behind:world.reading.box
                if(geom?.length===4)return geom
            }
            const shape=world.standOn(width,height)
            return shape.length===4?shape:[0,0,0,0]
        }
        readonly property real targetX:width*box[0]/10000
        readonly property real targetY:height*box[1]/10000
        property point sourcePoint:Qt.point(0,0)
        onVisibleChanged:{
            travel.stop()
            veil.opacity=0.
            looseLeaf.visible=false
            if(visible)Qt.callLater(startTravel)
        }
        function startTravel(){
            if(!visible || travel.running || !looseLeaf.width || !looseLeaf.height)return
            sourcePoint=miniature.mapToItem(paperFlight,miniature.width*.5,miniature.height*.68)
            looseLeaf.visible=true
            if(!world.onSite && !world.still && world.turnPages && !world.deskWaiting)travel.restart()
            else {veil.opacity=1.;looseLeaf.scale=1.;looseLeaf.x=0;looseLeaf.y=0}
        }
        ParallelAnimation {
            id:travel
            XAnimator {target:looseLeaf;from:paperFlight.sourcePoint.x-paperFlight.targetX-looseLeaf.width*.5;to:0;duration:179;easing.type:Easing.OutCubic}
            YAnimator {target:looseLeaf;from:paperFlight.sourcePoint.y-paperFlight.targetY-looseLeaf.height*.5;to:0;duration:179;easing.type:Easing.OutCubic}
            ScaleAnimator {target:looseLeaf;from:Math.min(1,109*book.scale/Math.max(1,looseLeaf.width));to:1;duration:179;easing.type:Easing.OutCubic}
            OpacityAnimator {target:veil;from:0;to:1;duration:179;easing.type:Easing.OutQuad}
        }
        Item {
            id:veil
            anchors.fill:parent
            MouseArea { anchors.fill:parent;onClicked:world.back() }
            Rectangle {anchors.fill:parent;color:world.onSite?"transparent":"#69100904"}
        }
        Item {
          // The animator only writes the offset. Resizing an output or
          // receiving exact bounds never breaks the live target binding.
          x:paperFlight.targetX;y:paperFlight.targetY
          width:paperFlight.width*paperFlight.box[2]/10000
          height:paperFlight.height*paperFlight.box[3]/10000
          Rectangle {
            id:looseLeaf
            width:parent.width;height:parent.height
            readonly property bool laid:world.previewFitted
            // Keep the first provisional buffer behind the ink. The helper
            // releases this sheet only when the editor has its real seat.
            readonly property bool paper:!laid || world.deskWaiting
            color:paper?"#0c191b":"transparent";radius:6
            MouseArea {anchors.fill:parent}
            Image {
                anchors.fill:parent;visible:looseLeaf.paper
                source:"file://"+world.project+"/theme/valley-ink.png"
                sourceSize:Qt.size(1104,622)
                horizontalAlignment:Image.AlignRight;verticalAlignment:Image.AlignBottom
                fillMode:Image.PreserveAspectCrop;clip:true;asynchronous:true
                smooth:true;mipmap:true;opacity:.52
            }
            // Use the very strips the joiner set into the lectern.
            // They end at the outside of the compositor's rectangle.
            readonly property real rim:Math.min(34,Math.max(9,paperFlight.height*.044))
            Repeater {
                model:4
                Item {
                    visible:!looseLeaf.laid
                    required property int index
                    readonly property bool across:index<2
                    readonly property int side:index%2?1:-1
                    width:(across?looseLeaf.width:looseLeaf.height)+2*looseLeaf.rim
                    height:looseLeaf.rim+3
                    x:(looseLeaf.width-width)*.5+(across?0:side*(looseLeaf.width+looseLeaf.rim)*.5)
                    y:(looseLeaf.height-height)*.5+(across?side*(looseLeaf.height+looseLeaf.rim)*.5:0)
                    rotation:across?(side===1?180:0):side*90
                    Rectangle {anchors.fill:parent;radius:4;color:"#3b241b";border.color:"#a28254"}
                    Repeater {
                        model:across?3:2
                        Image {
                            required property int index
                            x:index*width;y:2
                            width:parent.width/(parent.across?3:2)
                            height:parent.height-4
                            source:"file://"+world.project+"/study/willow.png"
                            sourceClipRect:parent.across && index===1?Qt.rect(4,6,1528,243):Qt.rect(4,264,1528,236)
                            asynchronous:true;smooth:true;mipmap:true
                            mirror:index===2
                        }
                    }
                }
            }
            Repeater {
                model:4
                Rectangle {
                    required property int index
                    visible:!looseLeaf.laid
                    width:looseLeaf.rim*1.39;height:width;radius:width*.5
                    x:(index%2?looseLeaf.width+looseLeaf.rim*.5:-looseLeaf.rim*.5)-width*.5
                    y:(index<2?-looseLeaf.rim*.5:looseLeaf.height+looseLeaf.rim*.5)-height*.5
                    color:"#503324";border.width:2;border.color:"#ab8658"
                    Rectangle {
                        anchors.centerIn:parent;width:parent.width*.77;height:width;radius:width*.5
                        color:"#92673d";border.width:2;border.color:"#d8b67c"
                        Rectangle {
                            anchors.centerIn:parent;width:parent.width*.51;height:width;radius:width*.5
                            gradient: Gradient {
                                GradientStop {position:0;color:"#a8cfa8"}
                                GradientStop {position:.48;color:"#305654"}
                                GradientStop {position:1;color:"#0e211f"}
                            }
                            border.width:1;border.color:"#f7d388"
                        }
                    }
                }
            }
            Rectangle {visible:!looseLeaf.laid;anchors.fill:parent;anchors.margins:-1.3;radius:7;color:"transparent";border.color:"#caa065";border.width:1.6}
            Loader {
                id:tools
                property var gateway:book
                property var choices:papers
                property real standUnit:paperFlight.height/1000
                anchors.fill:parent
                active:book.open && world.deskVisible && !book.folded
                source:"file://"+world.project+"/desktop/Stand.qml"
            }
          }
        }
    }
}
