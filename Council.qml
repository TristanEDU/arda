import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Mpris

ShellRoot {
    id: world
    readonly property var childEnv: Quickshell.env("WESTLANDS_PAPER_ONLY")==="1"
        ? ({WESTLANDS_PAPER_ONLY:null,QT_QUICK_BACKEND:null}) : ({})
    property bool council: false
    GlobalShortcut {
        appid:"westlands"
        name:"council"
        description:"Open the Council"
        onPressed:if(!world.hiddenForLock)world.council=!world.council
    }
    property int land: 0
    property bool still: false
    property bool live: false
    readonly property var worldRef: world
    readonly property var clockDate:time.date
    // Window references stay in memory and disappear when the client closes.
    // No window contents, command lines or titles cross the renderer bridge.
    property var recent: []
    readonly property var windows: {
        const live=ToplevelManager.toplevels.values.filter(w=>w && !w.parent)
        return recent.filter(w=>w && live.includes(w)).concat(live.filter(w=>!recent.includes(w)))
    }
    readonly property var foreground:ToplevelManager.activeToplevel
    onForegroundChanged: {
        const w=foreground
        if(w && !w.parent) recent=[w].concat(recent.filter(v=>v && v!==w)).slice(0,96)
    }
    // A tray invitation lasts until that one drawer closes. A closed slot
    // stays empty. Fresh clients are appended and can never take its place.
    // The renderer sees only a generation and numbered wax impressions.
    property QtObject tray: QtObject {
        property int ticket:0
        property var slots:[]
        property var lines:[]
        property int first:0
        property int choice:-1
        property string notice:""
        // Hyprland can clear the seat when a move removes a workspace.
        // Reclaim it only in the requesting drawer, on the original empty
        // workspace and after the exact native client has arrived.
        property var transit:null
        readonly property bool arrived:!!transit && Hyprland.toplevels.values.some(
            t=>t.wayland===transit.client && t.workspace?.id===transit.to)
        property Timer expiry:Timer {interval:300;onTriggered:world.tray.transit=null}
        onArrivedChanged:if(arrived)Qt.callLater(confirmArrival,transit)
        function confirmArrival(sent){
            if(!arrived || transit!==sent)return
            const source=sent.from
            transit=null
            expiry.stop()
            if(ticket && world.inRoom && world.current===source)world.tell("enter-room")
        }
        readonly property var chosen:selected(choice)
        function companion(w){
            return w && world.inRoom?world.agentRows.find(a=>a.target===w):null
        }
        function help(w){
            return !world.quiet && !world.hiddenForLock && ["approval","error"].includes(companion(w)?.task)
        }
        readonly property string stampLine:{
            const who=companion(chosen)
            if(!who || world.quiet || world.hiddenForLock)return ""
            return ({running:"Running",approval:"Needs approval",finished:"Finished",error:"Error"})[who.task]??""
        }
        readonly property bool showing:ticket>0 && world.inRoom && lines.length===6
        readonly property var figures:ticket>0 && world.inRoom?slots.map(function(w){
            if(!w || !world.windows.includes(w))return -1
            if(world.agentRows.some(a=>a.target===w))return 5
            const app=String(w.appId??"").toLowerCase()
            if(/editor|westlands.pen|nvim|zed|gedit|code-oss|vscode|kate|emacs|writer/.test(app))return 1
            if(/ghostty|foot|alacritty|kitty|term|wezterm|westlands\.(fire|shell)/.test(app))return 0
            if(/browser|chrom(e|ium)|firefox|librewolf|vivaldi|brave|zen-browser|epiphany/.test(app))return 2
            if(/nautilus|folio|dolphin|thunar|nemo|files|pcmanfm/.test(app))return 3
            if(/mail|signal|slack|discord|element|telegram|chat|whatsapp/.test(app))return 4
            if(/spotify|rhythmbox|mpv|vlc|music|audacious|podcast/.test(app))return 6
            if(/settings|monitor|pavucontrol|blueman|network|control-center/.test(app))return 7
            if(/brush|photo|image|figma|gimp|krita|inkscape|pinta|blender/.test(app))return 8
            if(/calendar|agenda|reminder/.test(app))return 9
            if(/map|atlas|compass/.test(app))return 10
            return 11
        }):[]
        function selected(i){
            if(!ticket || !world.inRoom || i<0 || i>=slots.length)return null
            const w=slots[i]
            return w && world.windows.includes(w)?w:null
        }
        function clear(){
            transit=null;expiry.stop()
            ticket=0;choice=-1;first=0;slots=[];lines=[];notice=""
        }
        function refresh(){
            if(!ticket || !world.inRoom)return
            const old=slots
            const live=world.windows
            let next=old.map(w=>w && live.includes(w)?w:null)
            for(const w of live)if(w && !next.includes(w))next.push(w)
            if(old.length!==next.length || next.some((w,i)=>w!==old[i])){
                const lost=old.some((w,i)=>w && !next[i])
                slots=next
                // Closing the last focused toplevel on another workspace may
                // leave a blank compositor seat. Only restore the open drawer.
                if(lost && ticket && world.inRoom)world.tell("enter-room")
            }
        }
        onFiguresChanged:{
            if(ticket && world.inRoom && figures.length===slots.length)
                world.tell("slips "+ticket+" "+figures.join(" "))
        }
        function trace(line){
            const parts=line.split(" ")
            const generation=Number(parts[1])
            if(!Number.isInteger(generation)||generation<1||generation>2147483647)return
            const verb=parts[2]
            if(verb==="open"){
                if(!world.inRoom)return
                clear()
                slots=world.windows.slice()
                ticket=generation
                return
            }
            if(generation!==ticket || !world.inRoom)return
            if(verb==="close"){clear();return}
            if(verb==="place"){
                try{
                    const values=JSON.parse(parts.slice(3).join(" "))
                    const start=values[0], current=values[1], labels=values[2]
                    if(!Number.isInteger(start)||start<0||start%6||start>slots.length||
                       !Number.isInteger(current)||current!==-1&&(current<start||current>=start+6||current>=slots.length)||
                       !Array.isArray(labels)||labels.length!==6||
                       !labels.every(l=>Array.isArray(l)&&(!l.length||l.length===4&&l.every(n=>Number.isInteger(n)&&Math.abs(n)<=11000))))return
                    if(choice!==current && current>=0)notice=""
                    if(!lines.length)world.tell("check-room")
                    first=start;choice=current;lines=labels
                }catch(error){}
                return
            }
            if(verb==="vacant"){
                choice=-1;notice="That window closed. Choose another letter."
                if(showing)world.tell("enter-room")
                return
            }
            if(!["resume","move","desk"].includes(verb) || delivery.running)return
            const i=Number(parts[3])
            if(!Number.isInteger(i))return
            const w=selected(i)
            if(!w){notice="That window closed. Choose another letter.";return}
            if(verb==="move"){
                const town=Number(parts[4])
                const t=Hyprland.toplevels.values.find(v=>v.wayland===w)
                const address=String(t?.address??"")
                if(!/^(0x)?[0-9a-f]+$/i.test(address) || !Number.isInteger(town)||town<1||town>10)return
                const hex=address.startsWith("0x")?address:"0x"+address
                notice=""
                if(t.workspace?.id===town)return
                if(town!==world.current){
                    transit={from:world.current,to:town,client:w}
                    expiry.restart()
                }
                Hyprland.dispatch('hl.dsp.window.move({ workspace = "'+town+'", window = "address:'+hex+'", follow = false })')
                world.tell("navigation")
            }else{
                if(verb==="desk" && world.reading.open){
                    notice="The desk is in use. Press Enter to resume this window."
                    return
                }
                if(verb==="desk"){delivery.begin(w,ticket);return}
                world.tell("stow "+ticket)
                clear()
                world.bring(w)
            }
        }
    }
    onWindowsChanged:if(tray)tray.refresh()
    function returnWork() {
        const chosen=windows[0]
        if (chosen) bring(chosen)
        else chapter("find")
    }
    // A layer with exclusive keyboard focus can swallow a focus request
    // on the compositor socket. Keep the actual client object only until
    // the compositor acknowledges that this book has released the seat.
    Timer {
        id:selection
        interval:360
        property var client:null
        property var previous:null
        property int place:0
        // Releasing an exclusive surface can restore the selected window
        // on its own workspace before Qt reports loss of keyboard focus.
        // Close only after both native signals agree on that exact client.
        readonly property bool landed:running && world.council && !!client &&
            world.current!==place && client.activated && world.foreground===client &&
            world.ws?.toplevels.values.some(t=>t.wayland===client)===true
        onLandedChanged:if(landed)Qt.callLater(arrived)
        function arrived(){
            if(!landed)return
            world.council=false
            forget()
        }
        function forget(){stop();client=null;previous=null;place=0}
        function release(){
            if(!running || leaf.holdsSeat)return
            const w=client
            const available=world.council && world.current===place &&
                (!world.foreground || world.foreground===previous || world.foreground===w)
            if(available)world.focusWindow(w)
            world.council=false
            forget()
        }
        onTriggered:{world.council=false;forget()}
    }
    function bring(w){
        if(!w || hiddenForLock || !windows.includes(w))return
        selection.forget()
        if(council && leaf.holdsSeat){
            selection.client=w
            selection.previous=foreground
            selection.place=current
            selection.start()
            Qt.callLater(selection.release)
            return
        }
        council=false
        focusWindow(w)
    }
    function focusWindow(w){
        if(!w || hiddenForLock || stopping || !windows.includes(w))return
        const top=Hyprland.toplevels.values.find(t=>t.wayland===w)
        const wsId=top?.workspace?.id??0
        let addr=String(top?.address??"")
        if(!/^(0x)?[0-9a-f]+$/i.test(addr)){ w.activate();return }
        if(!addr.startsWith("0x"))addr="0x"+addr
        if(wsId>0 && wsId!==current){
            // Send both requests while the original book is still mapped.
            // Closing it also wakes the visible work controls.
            tell("navigation")
            Hyprland.dispatch('hl.dsp.focus({ workspace = "'+wsId+'" })')
        }
        Hyprland.dispatch('hl.dsp.focus({ window = "address:'+addr+'" })')
    }
    // Private launcher ids distinguish two editors. Never print the random
    // suffix or a transient launcher title in place of the user's work.
    function placedWindow(){return deskVisible?readingWindow():null}
    function readingWindow(address=reading.address){
        if(!reading.open || !address)return null
        const t=Hyprland.toplevels.values.find(v=>"0x"+String(v.address??"").replace(/^0x/,"")===address)
        return t?.wayland && windows.includes(t.wayland)?t.wayland:null
    }
    property bool pairing:false
    property var otherPages:[]
    property int pairIndex:0
    property bool fromClasp:false
    function facingKey(e){
        const key=e.key
        let i=pairIndex
        if(key===Qt.Key_Escape || key===Qt.Key_P){
            if(!e.isAutoRepeat)back()
        }else if(key===Qt.Key_Return || key===Qt.Key_Enter || key===Qt.Key_Space){
            if(!e.isAutoRepeat)choosePaper(otherPages[i])
        }else{
            const count=otherPages.length
            if(!count)return
            if(key===Qt.Key_Home)i=0
            else if(key===Qt.Key_End)i=count-1
            else if(key===Qt.Key_Up || key===Qt.Key_Backtab)i=(i+count-1)%count
            else if(key===Qt.Key_Down || key===Qt.Key_Tab)i=(i+1)%count
            else return
            deskProblem=""
            pairIndex=i
        }
    }
    readonly property bool hasClasp:!!reading.open && (!!reading.beside || windows.length>1)
    readonly property string claspLabel:reading.away?"Keep in "+(roads[reading.settlement-1]??"place"):
        reading.beside?(reading.reversed?"Return left page":"Return right page"):"Side by side"
    function crown(width,height){
        const a=atDesk?reading.box:[0,0,0,0],unit=height/1000
        const w=Math.max(1,Math.round(Math.min(245*unit,width*a[2]*.000033)))
        const h=Math.max(1,Math.round(42*unit))
        const x=Math.max(0,Math.round(width*(a[0]+a[2]*.5)/10000-w*.5))
        const y=Math.max(0,Math.round(unit*(a[1]*.1-31)-h*.5))
        return Qt.rect(x,y,w,h)
    }
    function openBinding(){
        if(!reading.open || deskWaiting)return
        deskProblem=""
        if(pairing){
            if(fromClasp)council=false
            pairing=false
            otherPages=[]
            return
        }
        if(reading.beside){deskAction("unpair",reading.away??"");return}
        fromClasp=!deskVisible
        if(!deskVisible)chapter("deskwork")
        if(reading.full){deskProblem="Leave full screen to set two windows together.";return}
        if(!reading.box?.length && !reading.crowded){deskProblem="Return this window to the desk first.";return}
        const first=readingWindow()
        // A closing window leaves its place vacant until the reader
        // opens this list again. A later window cannot inherit a choice.
        otherPages=windows.filter(w=>w && w!==first)
        if(!first || !otherPages.length){deskProblem="Open a second window, then choose Side by side.";otherPages=[];return}
        pairIndex=0
        pairing=true
        tell("navigation")
    }
    function choosePaper(client){
        if(pairing){
            if(!client || !otherPages.includes(client) || !windows.includes(client)){
                deskProblem="This window has closed. Esc returns to your work."
                return
            }
            deskAction("pair",client)
        }else if(reading.open)deskAction("resume")
        else deskAction("attach",client)
    }
    function inFrame(area){
        return fitted+area.join(" ")+(hasClasp?" "+(reading.gap??0)+(reading.spine?" "+reading.spine:""):"")
    }
    function deskKind(win){
        const id=String(win?.appId??"")
        if(id.startsWith("org.omarchy.westlands.pen"))return "Editor"
        if(id.startsWith("org.omarchy.westlands.fire") || id.startsWith("org.omarchy.westlands.shell"))return "Terminal"
        return ""
    }
    function windowKind(win){
        const id=String(win?.appId??"")
        const desk=deskKind(win)
        if(desk || !id)return desk || "Window"
        const last=id.split(".").pop() || "Window"
        return DesktopEntries.byId(id)?.name || last.charAt(0).toUpperCase()+last.slice(1)
    }
    function windowTitle(win){
        const title=String(win?.title??"").replace(/[\r\n\t]/g," ").trim()
        if(!title || title===win?.appId)return windowKind(win)
        if(deskKind(win) && /^omarchy-launch-(editor|terminal)$/.test(title))return deskKind(win)
        return title
    }
    function windowPlace(win){
        const kind=windowKind(win)
        const place=spaceOf(win)
        return place && kind!==windowTitle(win)?place+"   ·   "+kind:place||kind
    }
    function spaceOf(win){
        const id=Hyprland.toplevels.values.find(w=>w.wayland===win)?.workspace?.id
        return id>0 ? (roads[id-1] ?? String(id)) : ""
    }
    property bool composeWhenOpen:false
    function action(name) {
        switch(name) {
        case "red-ribbon":followRibbon(0);break
        case "gold-ribbon":followRibbon(1);break
        case "home": study();break
        case "last": returnWork();break
        case "write": case "shell":
            // A tool already in the room can open straight onto the
            // writing stand. Keep the Council's interruptible keyboard
            // handoff underneath, with no other page over the desk.
            fromTool=inRoom && !council && !reading.open
            chapter("deskwork")
            if(fromTool)prepareDesk(standOn(map.screen?.width??0,map.screen?.height??0))
            if(!reading.open)deskAction(name)
            else deskProblem="Put the current work back to free the desk."
            break
        case "editor": openService(["omarchy-launch-editor"]);break
        case "reminder": composeWhenOpen=true;chapter("days");break
        case "classicReminder": openService(["omarchy-reminder","-i"]);break
        case "clipboard": chapter("memory");break
        case "notifications": chapter("letters");break
        case "bar": openService(["omarchy-toggle-bar"]);break
        case "menu": openService(["omarchy-menu","summon","root"]);break
        case "control": openService(["omarchy-menu","summon","setup"]);break
        case "clock": chapter("days");break
        case "bluetooth": case "audio": case "network": case "monitor": case "power":
            chapter(name); break
        case "system": launch(4);break
        case "agents": launch(0);break
        case "browser": launch(1);break
        case "files": chapter("archives");break
        case "folio": launch(2);break
        case "terminal": launch(3);break
        case "apps": launch(5);break
        case "mute": tell("mute");break
        case "rest": studyMode();break
        case "profile": setRenderer();break
        case "options": chapter("settings");break
        case "drawer": case "spyglass":
        case "threshold": case "cabinet": case "observatory": case "desk": case "valley": case "hearth": case "stacks": case "entrance": case "atlas": case "choir": case "loft": case "doors":
            study(name)
            break
        default: chapter(name)
        }
    }
    // Let the drawer hand work directly to the stand. The helper reserves
    // no window and changes no geometry until the scene has drawn the stand.
    Process {
        id:delivery
        environment:world.childEnv
        stdinEnabled:true
        property int number:0
        property int origin:0
        property var client:null
        property string preview:""
        property bool permitted:false
        function begin(w,token){
            if(running || !world.inRoom || world.tray.ticket!==token)return
            const top=Hyprland.toplevels.values.find(t=>t.wayland===w)
            const raw=String(top?.address??"")
            if(!/^(0x)?[0-9a-f]+$/i.test(raw)){world.tray.notice="That window is unavailable.";return}
            origin=world.current
            client=w
            number=token
            permitted=false
            command=["python3","-IB",world.project+"/desktop/desk.py","mount",raw.startsWith("0x")?raw:"0x"+raw]
            running=true
        }
        function waiting(){
            return world.inRoom && world.current===origin && !world.reading.open &&
                !!client && world.windows.includes(client) && !world.stopping
        }
        function confirm(token,drawn){
            if(!running || token!==number || !preview || permitted)return
            permitted=drawn && waiting()
            write(permitted?"place\n":"cancel\n")
        }
        function explain(reason){
            if(!world.inRoom || world.current!==origin)return
            if(world.tray.ticket===number)world.tray.notice=reason
            else if(preview && !world.tray.ticket) {
                world.chapter("deskwork")
                world.deskProblem=reason
            }
        }
        stdout:SplitParser { onRead: line=>{
            let packet
            try{packet=JSON.parse(line)}catch(e){return}
            if(packet.layout){
                if(delivery.waiting() && world.tray.ticket===delivery.number &&
                   packet.layout.length===4 && packet.layout.every(n=>Number.isInteger(n)&&n>=0&&n<=10000))
                    delivery.preview="fit "+delivery.number+" "+packet.layout.join(" ")
                else delivery.write("cancel\n")
                return
            }
            if(packet.error)delivery.explain(packet.error)
            else if(packet.open && delivery.permitted){
                world.reading=packet
                world.finishDesk()
            }
        }}
        onExited:code=>{
            if(code!==0)explain("Desk unavailable. Your window is still in Hyprland.")
            preview="";client=null;number=0;permitted=false
            checkDesk.restart()
        }
    }
    property var reading:({open:false})
    property string deskProblem:""
    property string requested:"status"
    readonly property bool aloneAtDesk:{
        if(!world.atDesk)return false
        const current=map.openedLeaf?world.paperTarget:world.foreground
        const clients=world.ws?.toplevels.values??[]
        // Never place lettering or hit regions over an ordinary
        // window that has covered the physical wood.
        if(!clients.length || clients.some(v=>{
            const id="0x"+String(v.address??"").replace(/^0x/,"")
            return id!==world.reading.address && id!==world.reading.beside
        }))return false
        const t=clients.find(v=>v.wayland===current)
        if(!t)return false
        const addr=String(t.address??"").replace(/^0x/,"")
        return "0x"+addr===world.reading.address || "0x"+addr===world.reading.beside
    }
    readonly property bool atDesk:!!reading.open && reading.here===current && reading.box?.length===4 && !reading.full && !hiddenForLock
    // D in an empty room takes out the folding stand on this bearing.
    // Latch the choice until the handoff ends. A new map event from the
    // editor itself must not move us away from the hearth or the balcony.
    property bool onSite:false
    readonly property bool hereWithTools:onSite || fromTool
    property int standSerial:0
    property int drawnSerial:-1
    readonly property bool previewFitted:onSite && deskVisible && live &&
        frameCommand.startsWith("blot ") && drawnSerial===standSerial
    property string draftFrame:""
    property var deskLayout:[]
    readonly property var marginBox:{
        const r=Hyprland.focusedMonitor?.lastIpcObject?.reserved
        return r?.length===4 && r.every(n=>Number.isFinite(n) && n>=0)?r:[0,0,0,0]
    }
    onDraftFrameChanged:if(!draftFrame)deskLayout=[]
    readonly property bool showingDraft:council && (page==="deskwork" || page==="archives") && !hiddenForLock
    onShowingDraftChanged:if(!showingDraft)draftFrame=""
    // A visual guide for the fold before the helper supplies its actual
    // rectangle. Only desk.py positions the native window. Round half to
    // even just like its compositor geometry.
    function standOn(sw,sh) {
        if(!(sw>0 && sh>0))return []
        const round=x=>Math.round(x)-(x%2===.5?1:0)
        const r=marginBox, width=sw-r[0]-r[2], height=sh-r[1]-r[3]
        const textWidth=round(Math.min(width*.78,height*1.19))
        return [round((r[0]+(width-textWidth)*.5))/sw,round(r[1]+height*.104)/sh,
                textWidth/sw,round(height*.66)/sh].map(v=>round(10000*v))
    }
    function prepareDesk(layout){
        if(showingDraft && layout?.length===4 && layout.every(n=>Number.isInteger(n) && n>=0 && n<=10000) &&
               Math.min(layout[2],layout[3])>=2410 && Math.max(layout[2],layout[3])<=9100){
            const box=layout.join(" ")
            if(onSite && deskLayout.join(" ")===box && draftFrame.startsWith("blot "))return
            deskLayout=layout
            if(onSite){
                standSerial=standSerial===2147483647?1:standSerial+1
                drawnSerial=-1
                draftFrame="blot "+standSerial+" "+box
            }else draftFrame=(directDesk?(turnPages && !still?"lift ":"rest "):"lectern ")+box
        }
    }
    function finishDesk(){
        tell("interaction")
        if(showingDraft)council=false
        checkDesk.restart()
    }
    // When the editor fills the output the camera can keep its last pose
    // behind it. Only the smaller, measured surface gets an input rail.
    readonly property bool behindEditor:reading.full===true && reading.here===current &&
        reading.behind?.length===4 && !hiddenForLock
    readonly property string fitted:reading.nearby?(turnPages && !still?"carry ":"stay "):"lectern "
    // Backspace can restore the wooden surround on that very frame. Only
    // the geometry may cross this boundary, never a title or an address.
    readonly property string returnStand:!hiddenForLock && reading.open && !reading.full &&
        reading.box?.length===4 && windows.length &&
        (windows[0]===readingWindow() || (!!reading.beside && windows[0]===readingWindow(reading.beside))) ?
        inFrame(reading.box):"off"
    onReturnStandChanged:tell("mark-stand "+returnStand)
    // While a full-size reference covers the room, the empty stand can
    // open behind it. On an exposed desk wait until a page is chosen.
    // The lettering and every hit region still require two real tiles.
    readonly property string spreadPreview:{
        if(!deskVisible || deskProblem || hiddenForLock || !live || !reading.upcoming)return ""
        if(deskHelper.passing){
            if(requested==="resume" && reading.box?.length===4)return inFrame(reading.box)
            if(!pairing || requested!=="pair")return ""
        }else if(Quickshell.screens.length!==1 || reading.here===current ||
                 !coversDesk || windows.length<2)return ""
        const a=reading.upcoming
        if(a.length!==5 || !a.every(v=>Number.isInteger(v) && v>=0 && v<=10000))return ""
        return fitted+a.join(" ")
    }
    readonly property string frameCommand:spreadPreview?spreadPreview:atDesk?inFrame(reading.box):
        behindEditor?inFrame(reading.behind):delivery.preview||draftFrame||"lectern off"
    onFrameCommandChanged:{
        const homeward=entryFocus?.running && !entryFocus.destination
        const fold=frameCommand==="lectern off" && !hiddenForLock && turnPages && !still && (!realWindows || homeward)
        tell(fold?"fold-stand":frameCommand)
    }
    property bool deskReturned:true
    readonly property bool deskStarting:!deskReturned && deskHelper.running && (requested==="write" || requested==="shell")
    readonly property bool deskWaiting:deskStarting || (pendingDesk.running && (pendingDesk.next==="write" || pendingDesk.next==="shell"))
    readonly property bool requestedWriting:(pendingDesk.running?pendingDesk.next:requested)==="write"
    property bool fromTool:false
    readonly property bool directDesk:fromTool && deskVisible && live && deskProblem===""
    readonly property bool deskVisible:council && page==="deskwork" && !hiddenForLock
    onDeskVisibleChanged:{
        if(deskVisible){
            onSite=live && wantsStudy && !stopping && !realWindows && !reading.open &&
                !fromTool && Quickshell.screens.length===1
            // The page changed in this signal. Let showingDraft update before
            // measuring. A fast Escape, lock or application still wins.
            if(onSite)Qt.callLater(()=>{
                if(onSite && deskVisible && !draftFrame && !deskProblem)
                    prepareDesk(standOn(map.screen?.width??0,map.screen?.height??0))
            })
        }else{
            onSite=false
            drawnSerial=-1
            pairing=false
            otherPages=[]
            fromClasp=false
            fromTool=false
            pendingDesk.stop()
            if(deskHelper.waiting || deskStarting || (deskHelper.passing && !deskHelper.running)){
                deskHelper.withdraw()
            }
        }
    }
    // While the traveller has the room, prepare the same one-use helper
    // as the Desk page. No terminal, window, lock or client list survives
    // this wait. It goes away with the empty workspace.
    readonly property bool emptyDesk:live && wantsStudy && !realWindows &&
        !reading.open && !hiddenForLock && !stopping && !vitals.onBattery
    onEmptyDeskChanged:if(!emptyDesk && !deskVisible && deskHelper?.waiting)deskHelper.withdraw()
    Timer {
        running:world.emptyDesk && !world.council
        interval:480
        onTriggered:if(world.emptyDesk && !world.council && !deskHelper.running)world.deskAction("status")
    }
    // Start Python as a pointer approaches Put back. No compositor
    // request is made until release. Other actions keep the same path.
    function approachStand(active){
        if(!active){
            if(deskHelper.poised)deskHelper.withdraw()
            return
        }
        if(!atDesk || !aloneAtDesk || reading.beside || !reading.address ||
           council || stopping || deskHelper.running || pendingDesk.running || deskHelper.passing)return
        deskHelper.clearRequest()
        deskHelper.command=["python3","-IBS",project+"/desktop/desk.py","clasp",reading.address]
        deskHelper.poised=true
        deskHelper.running=true
    }
    function deskAction(name,client=null) {
        if(deskHelper.passing || deskStarting || ((name==="write" || name==="shell") && !deskVisible))return
        if(deskHelper.running){
            if(deskHelper.poised){
                if(name==="restore" && atDesk && aloneAtDesk && !council && !stopping &&
                        !reading.beside && reading.address===deskHelper.command[4]){
                    deskHelper.poised=false
                    requested=name
                    deskProblem=""
                    deskReturned=false
                    deskHelper.write("u")
                }else{
                    deskHelper.withdraw()
                    if(name==="status")checkDesk.restart()
                    else if(name!=="restore")retryDesk(name,client)
                }
                return
            }
            if(name==="status")return
            if(deskHelper.waiting){
                deskHelper.waiting=false
                if((name==="write" || name==="shell") && deskVisible && !reading.open){
                    deskProblem=""
                    deskHelper.clearRequest()
                    requested=name
                    deskReturned=false
                    const letter=name==="write"?"w":"s"
                    deskHelper.write(hereWithTools?letter.toUpperCase():letter)
                    return
                }
                deskHelper.write("leave\n")
            }
            retryDesk(name,client)
            return
        }
        if(name!=="status")deskProblem=""
        const w=client && name!=="unpair"?Hyprland.toplevels.values.find(t=>t.wayland===client):null
        let address=String(w?.address??"")
        if(name==="attach" && !address){deskProblem="Choose a window to bring to the desk";return}
        if(address && !address.startsWith("0x"))address="0x"+address
        if(name==="unpair")address=String(client??"")
        if(name==="pair"){
            const pid=w?.lastIpcObject?.pid??0
            if(!pairing || !otherPages.includes(client) || !address || pid<=0){
                deskProblem="Choose an open window on this display."
                return
            }
            address+=":"+pid
        }
        deskHelper.clearRequest()
        requested=name
        deskReturned=false
        const op=name==="status" && (deskVisible || emptyDesk)?"prepare":name
        const local=hereWithTools && (name==="write" || name==="shell" || name==="attach")
        deskHelper.command=["python3","-IB",project+"/desktop/desk.py",op,address].concat(local?["--nearby"]:[])
        if(deskVisible && ["attach","resume","expand","restore","pair","unpair"].includes(name)){
            // Actions on a window that already exists enter by the same
            // door. Outside the book the controls already have a free seat.
            deskHelper.passing=true
            Qt.callLater(deskHelper.passSeat)
        }else deskHelper.running=true
    }
    function prepDesk(){
        if(deskVisible && !reading.open && !pendingDesk.running)deskAction("status")
    }
    function retryDesk(name,client){
        pendingDesk.next=name
        pendingDesk.client=client
        pendingDesk.restart()
    }
    Timer {
        id:pendingDesk
        property string next
        property var client
        interval:65;onTriggered:world.deskAction(next,client)
    }
    Process {
        environment:world.childEnv
        id:deskHelper
        property bool poised:false
        property bool waiting:false
        property bool withdrawn:false
        property string pendingSurface:""
        property var observed:[]
        property bool accepted:false
        property bool passing:false
        property bool delivered:false
        stdinEnabled:true
        function clearRequest(){
            poised=false
            pendingSurface=""
            observed=[]
            passing=false
            delivered=false
            accepted=false
            withdrawn=false
        }
        function withdraw(){
            poised=false
            waiting=false
            if(withdrawn)return
            withdrawn=true
            passing=false
            pendingSurface=""
            observed=[]
            if(running)write("leave\n")
        }
        function currentRequest(){
            return running && !withdrawn && world.deskVisible && world.deskStarting && !world.stopping
        }
        function permit(){
            if(!currentRequest() || !pendingSurface || accepted || !observed.includes(pendingSurface))return
            accepted=true
            observed=[]
            write("+")
        }
        function mapped(event){
            if(accepted || !currentRequest())return
            // Keep only a temporary address. The helper checks the random
            // app id, workspace, PID and visibility before and after this.
            const match=/^(?:0x)?([0-9a-f]{1,16}),/i.exec(event.data)
            if(match)observed=observed.slice(-15).concat("0x"+match[1].toLowerCase())
            write(".")
            if(pendingSurface)Qt.callLater(deskHelper.permit)
        }
        function arrive(address){
            if(!currentRequest() || !/^0x[0-9a-f]{1,16}$/.test(address)){withdraw();return}
            pendingSurface=address
            Qt.callLater(deskHelper.permit)
        }
        function receive(state){
            if(!currentRequest() || !accepted || state.address!==pendingSurface){
                withdraw()
                return false
            }
            // Hyprland declines a window focus request while this layer
            // owns the keyboard. Let go while the marked surface is still
            // offscreen. The helper rechecks the origin before revealing it.
            passing=true
            Qt.callLater(passSeat)
            return true
        }
        function passSeat(){
            if(!passing || delivered || leaf.holdsSeat)return
            if(!world.deskVisible || world.stopping || withdrawn){withdraw();return}
            delivered=true
            if(running){
                if(!currentRequest() || !accepted || !pendingSurface){withdraw();return}
                write("!")
            }else if(["attach","resume","expand","restore","pair","unpair"].includes(world.requested))running=true
            else withdraw()
        }
        onExited:{
            waiting=false
            clearRequest()
            // A status read can overlap the next opening. Prepare the
            // one-use launcher only if this page still needs it.
            if(world.deskVisible && world.requested==="status" && command?.[3]==="status" &&
                    !world.reading.open && !pendingDesk.running)Qt.callLater(world.prepDesk)
        }
        stdout:SplitParser { onRead: line=>{
            try{
                const state=JSON.parse(line)
                if(state.arriving){deskHelper.arrive(state.arriving);return}
                if(state.delivered){
                    deskHelper.receive(state.delivered)
                    return
                }
                if(state.layout){if(world.deskVisible)world.prepareDesk(state.layout);return}
                world.deskReturned=true
                if(state.cancelled){
                    world.draftFrame=""
                    if(world.deskVisible && !deskHelper.withdrawn)
                        world.deskProblem="Placement stopped. Select the window to bring it here."
                    return
                }
                if(state.error){
                    if(!world.deskVisible && ["unpair"].includes(world.requested) && !world.hiddenForLock && !world.council)world.chapter("deskwork")
                    world.draftFrame=""
                    world.deskProblem=state.error
                    if(world.reading.open)checkDesk.restart()
                }
                else{
                    const prior=world.reading
                    if(state.open && state.full && state.address && state.address===prior.address &&
                            state.here===prior.here && prior.open){
                        const geometry=prior.full?prior.behind:prior.box
                        if(geometry?.length===4 && state.beside===prior.beside){
                            state.behind=geometry
                            if(prior.gap)state.gap=prior.gap
                            if(prior.spine)state.spine=prior.spine
                            state.reversed=prior.reversed
                        }
                    }
                    world.reading=state
                    if(world.pairing && (state.address!==prior.address || !!state.beside)){
                        world.pairing=false
                        world.otherPages=[]
                    }
                    if(state.waiting){
                        if((world.deskVisible || world.emptyDesk) && !deskHelper.withdrawn)deskHelper.waiting=true
                        else deskHelper.write("leave\n")
                    }
                    if(world.requested!=="status" && world.deskVisible)world.finishDesk()
                }
            }catch(error){world.deskProblem="Desk unavailable. Windows remain in Hyprland."}
        }}
    }
    // Hyprland rearranges the same surface. Keep its position under native control.
    Timer {
        id:checkDesk
        running:true;interval:380
        onTriggered:world.deskAction("status")
    }
    // Refresh the input rail soon after a return from fullscreen. Retain the
    // delayed check for compositors that report geometry in a later event.
    Timer { id:refit;interval:47;onTriggered:if(world.reading.open)world.deskAction("status") }
    Connections {
        target:Hyprland
        function onRawEvent(event) {
            // Hyprland may announce a new surface between polls.
            // The reply contains only a wakeup or a single decision byte.
            if(event.name==="openwindow" && world.deskVisible && world.deskStarting)deskHelper.mapped(event)
            if(event.name==="configreloaded" && (world.lampOn || world.lampLeaf))lantern.request("look")
            if(event.name==="custom" && event.data==="westlands-refit" && world.reading.beside)refit.restart()
            if(["fullscreen","openwindow","closewindow","movewindow","changefloatingmode"].includes(event.name) && world.reading.open)refit.restart()
            if(["openwindow","fullscreen","changefloatingmode","movewindow","closewindow","monitoradded","monitorremoved","configreloaded"].includes(event.name)){
                refreshIDs.restart()
                if(world.reading.open)checkDesk.restart()
            }
        }
    }
    Timer {interval:3400;running:!world.council && !world.hiddenForLock && !world.reading.full &&
            (world.atDesk || (!!world.reading.beside && world.reading.here===world.current))
        repeat:true;onTriggered:world.deskAction("status")}
    // Only five known folders can have a shelf. Refresh when returning to
    // the room or beginning a search. The Archives recheck at open time.
    readonly property var archiveShelves:["Work","Downloads","Documents","Pictures","Music"]
    readonly property var shelfObjects:["Writing case","Incoming letters","Deeds","Kingfisher","Harp"]
    property int shelves:0
    property string beginInFolder:""
    function countShelves(places){
        if(Array.isArray(places))
            shelves=archiveShelves.reduce((mask,folder,i)=>places.includes(folder)?mask|(1<<i):mask,0)
    }
    function checkShelves(){if(!hiddenForLock)shelfProbe.running=true}
    onShelvesChanged:tell("shelves "+shelves)
    Process {
        id:shelfProbe
        environment:world.childEnv
        command:["timeout","3","python3","-IB",world.project+"/desktop/archive.py","--shelves"]
        stdout:SplitParser {onRead:line=>{
            if(/^\d{1,2}$/.test(line) && Number(line)<32)world.shelves=Number(line)
        }}
    }
    // Keep the path list in the file browser. The room receives at most
    // three paper markers to show in the travelling bag.
    property bool beginInSatchel:false
    property int keptCues:-1
    function markSatchel(count){
        if(Number.isInteger(count) && count>=0)keptCues=Math.min(count,3)
    }
    onKeptCuesChanged:if(live && keptCues>=0)tell("satchel "+keptCues)
    Process {
        environment:world.childEnv
        command:["python3","-IB",world.project+"/desktop/satchel.py","--markers"]
        running:true
        stdout:SplitParser {onRead:line=>{
            if(world.keptCues<0 && /^[0-3]$/.test(line))world.markSatchel(Number(line))
        }}
    }
    // Remember only a pair of built-in chapter names. No drafts,
    // filenames, selections, text or commands enter this preference.
    readonly property var leaves:({"council":"Council","roads":"The Roads","istari":"The Istari",
        "house":"Household","mix":"World sound","realms":"The study","find":"Find","settings":"By lamplight","lamplight":"Reading light",
        "deskwork":"Writing desk","days":"Book of Days","memory":"Clippings","letters":"Letters",
        "archives":"Archives","satchel":"Satchel","audio":"System audio","network":"Network",
        "bluetooth":"Bluetooth","monitor":"The Forge","power":"Power"})
    property var ribbons:["roads","days"]
    readonly property string boundLeaves:"ribbons "+JSON.stringify(ribbons.map(k=>leaves[k]))
    onBoundLeavesChanged:if(live)tell(boundLeaves)
    function isLeaf(name){
        return typeof name==="string" && Object.prototype.hasOwnProperty.call(leaves,name)
    }
    function markPage(i,name){
        if(hiddenForLock || !council || !loadedPrefs || !isLeaf(name) || (i!==0 && i!==1))return false
        const next=ribbons.slice()
        if(next[1-i]===name)next[1-i]=next[i]
        next[i]=name
        if(next[i]!==ribbons[i]){
            ribbons=next
            savePrefs()
        }
        tell("interaction")
        return true
    }
    function followRibbon(i){
        if(i!==0 && i!==1)return
        chapter(ribbons[i])
    }
    property string page:"council"
    function chapter(name) {
        if(hiddenForLock)return
        const shelf=/^shelf-([0-4])$/.exec(name)
        const folder=shelf?archiveShelves[Number(shelf[1])]:""
        if(folder)name="archives"
        if(!isLeaf(name))return
        if(selection.running)selection.forget()
        if (council && name!==page) tell("navigation")
        beginInFolder=folder
        if(name==="find")checkShelves()
        beginInSatchel=name==="satchel"
        page=beginInSatchel?"archives":name
        council=true
        if(name==="deskwork"){deskProblem="";if(!fromTool)deskAction("status")}
    }
    property var companions:[]
    property var taskSignals:({})
    property var pendingSignals:({})
    readonly property var events:{
        // A completion from one terminal must never clear another one's request.
        const leaders={}
        for(const event of Object.values(taskSignals)){
            const prev=leaders[event.id]
            const delta=rank(event.kind)-rank(prev?.kind)
            if(!prev || delta>0 || (delta===0 && event.at>=prev.at))leaders[event.id]=event
        }
        return leaders
    }
    function rank(kind){
        return ({approval:4,error:3,running:2,finished:1})[kind]??0
    }
    property var vitals:({})
    property int cpu:-1
    property var levels:[78,33,42,14,23,25]
    property string piece:""
    property bool duck:true
    property int musicGain:100
    property bool ambience:false
    property bool hints:true
    property int hour:0
    property int scale3D:70
    property int weather:0
    property string skyState:"Clear"
    property string skyPhase:""
    property string fromStudy:""
    property string ribbonVisit:""
    property int ribbonSeat:0
    onPageChanged:ribbonVisit=""
    // Reading light is a reversible display choice. Never copy pixels,
    // keep a color preference on disk or modify a running app.
    property string lampState:"day"
    property var lampSource:null
    readonly property bool lampLeaf:council && page==="lamplight" && !hiddenForLock
    readonly property bool lampOn:lampState==="warm"
    readonly property bool lampBusy:lantern.running && lantern.mode!=="look"
    onLampOnChanged:if(live)tell(lampOn?"lamp high":"lamp low")
    onLampLeafChanged:{
        if(!lampLeaf)lampSource=null
        if(lampLeaf)lantern.request("look")
        else if(lantern.mode==="read" && lantern.running)lantern.request("clear")
        else if(lantern.next==="read")lantern.next=""
    }
    // The bookmark is a native pointer-only surface. Its miniature must
    // not take the keyboard from the page on which the light will fall.
    function edgeLamp(){
        if(hiddenForLock || stopping || council || lampBusy)return
        if(lampState==="warm")lantern.request("lower")
        else if(lampState==="day")lantern.request("raise")
        else chapter("lamplight")
    }
    function changeLamp(){
        if(!lampLeaf || lampBusy)return
        if(lampState==="warm")lantern.request("clear")
        else if(lampState==="day")lantern.request("read")
        else lantern.request("look")
    }
    Process {
        id:lantern
        environment:world.childEnv
        property string next:""
        property string mode:""
        property string answer:""
        function request(name){
            if(running){
                if(next!=="clear" && name!=="look")next=name
                return
            }
            if(name==="read" && !world.lampLeaf)return
            if(name==="raise" && (world.council || world.hiddenForLock || world.stopping))return
            const verb=name==="raise"?"read":name==="lower"?"clear":name
            mode=name
            answer=""
            command=["python3","-IB",world.project+"/desktop/page.py",verb]
            running=true
        }
        stdout:SplitParser { onRead:line=>{
            if(["day","warm","other","unavailable","unknown"].includes(line))lantern.answer=line
        }}
        onExited:code=>{
            const task=mode, pending=next
            mode="";next=""
            const value=code===0 && answer?answer:"unknown"
            world.lampState=value
            if((world.hiddenForLock && value==="warm" && task!=="clear") || pending==="clear")
                Qt.callLater(()=>lantern.request("clear"))
            else if((pending==="read" || pending==="raise") && value==="day")
                Qt.callLater(()=>lantern.request(pending))
            else if(pending==="lower" && value==="warm")
                Qt.callLater(()=>lantern.request("lower"))
            else if((task==="raise" && value==="warm") || (task==="lower" && value==="day"))
                world.tell("interaction")
            else if(world.lampLeaf && ((task==="read" && value==="warm") || (task==="clear" && value==="day"))){
                world.tell("interaction")
                world.council=false
            }
        }
    }
    property bool hiddenForLock:false
    onHiddenForLockChanged:{
        if(hiddenForLock){
            selection.forget()
            if(lampOn || ["read","raise"].includes(lantern.mode) || ["read","raise"].includes(lantern.next))lantern.request("clear")
            invitation++
            awaitingWorkspace=false
            // The compositor revokes the seat at lock. Offer it back on
            // unlock only in this same vacant room. The workspace and
            // window guards also apply while the display sleeps.
            wakingHere=ws && live && wantsStudy && !stopping && !realWindows && !handoff.running ? current : 0
            entryFocus.stop()
            council=false
        }
        tell(hiddenForLock?"hibernate":"awaken")
    }
    readonly property bool needsHelp: Object.values(events).some(a=>a.kind==="approval"||a.kind==="error")
    readonly property string townSummary: "towns "+current+" "+roads.map((_,index)=>
        Hyprland.workspaces.values.find(ws=>ws.id===index+1)?.toplevels.values.length??0).join(" ")
    onTownSummaryChanged:tell(townSummary)
    // Only the ten bits cross into the landscape. A task with no single
    // known window cannot truthfully be assigned to a place.
    readonly property int callsForHelp: {
        if(quiet || hiddenForLock || !needsHelp)return 0
        let mask=0
        for(const row of agentRows){
            if(!row.target || !["approval","error"].includes(row.task))continue
            const town=Hyprland.toplevels.values.find(w=>w.wayland===row.target)?.workspace?.id
            if(town>=1 && town<=10)mask|=1<<(town-1)
        }
        return mask
    }
    onCallsForHelpChanged:tell("alarms "+callsForHelp)
    signal inspectRequested(int town)
    function back(){
        if(deskVisible && pairing){openBinding();return}
        if(page==="council" || page===fromStudy)council=false
        else if(["audio","network","bluetooth","monitor","power"].includes(page))chapter("house")
        else chapter(fromStudy || "council")
    }
    function choosePreference(name){
        if(!live)return
        tell(name)
        tell("interaction")
    }
    function owner(w) {
        const pid=Hyprland.toplevels.values.find(t=>t.wayland===w)?.lastIpcObject?.pid??0
        return pid>1?(vitals.owners??{})[String(pid)]:null
    }
    function directAgent(w){
        const app=String(w?.appId??"").toLowerCase()
        if(app==="grok-bot")return "grokbot"
        if(app==="cursor-agent")return "cursor"
        const parts=app.match(/^org\.omarchy\.(?:agent\.)?([a-z]{2,16})$/)
        if (parts && parts[1]!=="agent")return parts[1]
        return ["codex","claude","grok","opencode","gemini","copilot"].includes(app)?app:""
    }
    readonly property var agentCandidates:{
        const result=[]
        for (const t of Hyprland.toplevels.values){
            const w=t.wayland
            if(!w)continue
            const id=directAgent(w)
            const tagged=/^(codex|claude|grok|grokbot|cursor|opencode|gemini|copilot|agy|kimi|qwen|pi|hermes|muse|vibe|devin)$/.test(id)
            if(!tagged && w.appId!=="org.omarchy.agent")continue
            const pid=t.lastIpcObject?.pid??0
            if(Number.isSafeInteger(pid) && pid>1)result.push(String(pid))
            if(tagged)result.push(id)
        }
        return result
    }
    onAgentCandidatesChanged:scanAgents.restart()
    readonly property int windowCount:Hyprland.toplevels.values.length
    onWindowCountChanged:refreshIDs.restart()
    Timer {id:refreshIDs;interval:195;onTriggered:Hyprland.refreshToplevels()}
    // A newly mapped native client can arrive without its Hyprland details,
    // even after the first refresh. Query again only while they are missing.
    readonly property bool incomplete:realWindows && ws.toplevels.values.some(t=>{
        const info=t.lastIpcObject
        return !info?.pid || info?.size?.length!==2 || info?.mapped===undefined
    })
    Timer {
        id:completeIDs
        property int attempts:0
        interval:340*(1<<attempts)
        repeat:true
        running:world.incomplete && !world.hiddenForLock && attempts<4
        onTriggered:{
            Hyprland.refreshToplevels()
            attempts++
        }
    }
    Connections {
        target:world
        function onIncompleteChanged(){completeIDs.attempts=0}
        function onCurrentChanged(){completeIDs.attempts=0}
    }
    Timer { id:scanAgents;interval:430;onTriggered:usage.running=true }
    function belongs(w,id) {
        const actual=owner(w)
        if(actual)return actual.id===id
        return directAgent(w)===id
    }
    // Carry short-lived signals through an upgrade in memory. A worker
    // must still have its original start tick and dedicated agent terminal.
    function workerIdentity(id,worker){
        if(!Number.isSafeInteger(worker) || worker<=1)return ""
        for(const w of windows){
            const info=owner(w)
            if(info?.worker===worker && info?.id===id)return info.birth??""
        }
        return ""
    }
    property var inherited:[]
    property var seenHere:({})
    property bool accepting:true
    Timer {
        interval:90000;running:true
        onTriggered:{world.accepting=false;world.seenHere={};world.inherited=[]}
    }
    function carry(){
        const fresh=[]
        for(const event of Object.values(taskSignals)){
            if(!event.birth || event.birth!==workerIdentity(event.id,event.worker))continue
            if(Date.now()-event.at>=1800000)continue
            fresh.push([event.id,event.worker,event.birth,event.kind,event.at])
        }
        return JSON.stringify(fresh.slice(0,96))
    }
    function acceptHandoff(raw){
        if(!accepting || raw.length>32000 || !raw.startsWith("v1-"))return
        let events
        try {events=JSON.parse(decodeURIComponent(raw.slice(3)))} catch(error){return}
        if(!Array.isArray(events) || events.length>96)return
        const signals=[]
        for(const row of events){
            if(!Array.isArray(row) || row.length!==5)continue
            const [id,worker,birth,kind,at]=row
            if(typeof id!=="string" || !sigils.includes(id) || !Number.isSafeInteger(worker) || worker<=1)continue
            if(typeof birth!=="string" || !/^[1-9][0-9]{0,18}$/.test(birth))continue
            if(!["running","approval","finished","error"].includes(kind))continue
            if(!Number.isSafeInteger(at) || at>Date.now() || Date.now()-at>=1800000)continue
            signals.push({id:id,worker:worker,birth:birth,kind:kind,at:at})
        }
        inherited=signals
        accepting=false
        // Re-sample after clients have been enumerated. A newer event,
        // including an interrupt, always outranks the old copy.
        Hyprland.refreshToplevels()
        scanAgents.restart()
        retireHandoff.restart()
    }
    Timer {
        id:retireHandoff;interval:5500
        onTriggered:{world.inherited=[];world.seenHere={}}
    }
    function inheritSignals(fresh){
        for(const e of inherited){
            const key=e.id+"@"+e.worker
            if(fresh[key] || pendingSignals[key] || seenHere[key] || Date.now()-e.at>=1800000)continue
            if(workerIdentity(e.id,e.worker)===e.birth && companions.some(a=>a.id===e.id))fresh[key]=e
        }
    }
    function hasWorker(id,worker) {
        return worker>1 && windows.some(w=>owner(w)?.worker===worker && owner(w)?.id===id)
    }
    function agentSignal(id,state,worker=0) {
        if(!["running","approval","finished","error","unknown"].includes(state))return
        const key=id+"@"+worker
        if(worker && (accepting || inherited.length) && sigils.includes(id))seenHere[key]=true
        if(worker && !hasWorker(id,worker)){
            // One bounded refresh handles the first prompt of a newly opened terminal.
            if(worker<=1 || id!=="codex")return
            const waiting=Object.assign({},pendingSignals)
            if(Object.keys(waiting).length>=16)return
            waiting[key]={id:id,kind:state,worker:worker,at:Date.now()}
            pendingSignals=waiting
            Hyprland.refreshToplevels()
            scanAgents.restart()
            return
        }
        if(!companions.some(a=>a.id===id))return
        const copy=Object.assign({},taskSignals)
        if(copy[key]?.kind!==state && ["approval","error"].includes(state) && !quiet && !hiddenForLock)tell("notification")
        if(state==="unknown")delete copy[key]
        else copy[key]={id:id,kind:state,at:Date.now(),worker:worker,birth:workerIdentity(id,worker)}
        taskSignals=copy
        syncAgents()
    }
    function agentWindow(id) {
        const worker=events[id]?.worker
        if(worker){
            const target=windows.find(w=>owner(w)?.worker===worker && owner(w)?.id===id)
            if(target)return target
        }
        return windows.find(w=>belongs(w,id))
    }
    readonly property var agentRows:{
        const rows=[]
        for(const agent of companions){
            const matches=windows.filter(w=>belongs(w,agent.id))
            for(const w of matches.length?matches:[null]){
                const worker=w?(owner(w)?.worker??0):0
                const event=taskSignals[agent.id+"@"+worker]??(matches.length<=1?taskSignals[agent.id+"@0"]:null)
                const label=agent.label+(matches.length>1?"   ·   "+spaceOf(w):"")
                rows.push({id:agent.id,label:label,used:agent.used,installed:agent.installed,
                           task:event?.kind??"unknown",target:w})
            }
        }
        return rows.sort((a,b)=>rank(b.task)-rank(a.task))
    }
    function visitAgent(row) {
        if(row.target && windows.includes(row.target))bring(row.target)
        else openAgent(row.id)
    }
    function openAgent(id) {
        const agent=companions.find(a=>a.id===id)
        if(!agent)return
        const w=agentWindow(id)
        if (w)bring(w)
        else if(agent.installed && id==="grokbot")openService(["grok-bot"])
        else if(agent.installed)openService(["omarchy-launch-tui","--app-id=org.omarchy."+id,id==="cursor"?"cursor-agent":id])
        else launch(0)
    }
    readonly property var sigils:["codex","claude","grok","opencode","copilot","grokbot","cursor","gemini",
                                  "hermes","vibe","agy","qwen","muse","pi","devin","kimi"]
    function emblem(id){return Math.max(0,sigils.indexOf(id))}
    function syncAgents(){
        if(live)tell("agents "+JSON.stringify(companions.map(a=>[a.id,a.label,a.used,events[a.id]?.kind??"unknown",emblem(a.id)])))
    }
    function acceptStatus(status) {
        companions=status.agents
        peakUsage=Math.max(-1,...companions.map(a=>a.used))
        if(vitals.ticks>0 && status.ticks>vitals.ticks)
            cpu=Math.max(0,Math.min(100,Math.round(100*(1-(status.idle-vitals.idle)/(status.ticks-vitals.ticks)))))
        vitals=status
        const fresh={}
        for(const key in taskSignals){
            const event=taskSignals[key]
            if(Date.now()-event.at<1800000 && (!event.birth || workerIdentity(event.id,event.worker)===event.birth)
                && companions.some(a=>a.id===event.id)
                && (!event.worker || hasWorker(event.id,event.worker)))fresh[key]=event
        }
        if(inherited.length)inheritSignals(fresh)
        taskSignals=fresh
        for(const event of Object.values(pendingSignals)){
            if(Date.now()-event.at<3000 && hasWorker(event.id,event.worker))
                agentSignal(event.id,event.kind,event.worker)
        }
        pendingSignals={}
        syncAgents()
        tell("machine "+[cpu,status.ram,status.battery,status.onBattery?1:0,status.link?1:0].join(" "))
    }
    function mix(channel,pct) {
        if(!live)return
        const updated=levels.slice()
        updated[channel]=Math.round(Math.max(0,Math.min(100,pct)))
        levels=updated
        tell("gain "+channel+" "+updated[channel])
    }

    signal unbolt()
    signal throughGate()
    signal reflectedLight(bool valley)
    property bool cinematic: false
    readonly property bool playing:Mpris.players.values.some(p=>p.isPlaying)
    onPlayingChanged:tell(playing?"playing":"paused")
    onLiveChanged:if(!live)watchingDial=false;else {
        if(reading.open){refit.restart();checkDesk.restart()}
        tell(playing?"playing":"paused")
        tell("letters "+postmark)
        tell(lampOn?"lamp high":"lamp low")
        tell(boundLeaves)
        if(keptCues>=0)tell("satchel "+keptCues)
        tell("shelves "+shelves)
        tell(townSummary)
        tell("alarms "+callsForHelp)
        tell(frameCommand)
        tell("mark-stand "+returnStand)
        if(hiddenForLock)tell("hibernate")
        tell("usage "+peakUsage)
        syncAgents()
        usage.running=true
        tell(viewState)
        tell(canHold?"hold":"draw")
    }
    property bool stopping:false
    property bool loadedPrefs:false
    property bool showStars:true
    property bool turnPages:true
    function togglePages(){turnPages=!turnPages;savePrefs()}
    function toggleStars(){showStars=!showStars;savePrefs()}
    function savePrefs(){
        if(loadedPrefs)preferences.setText(JSON.stringify({cinema:cinematic,still:still,rest:suspended,stars:showStars,ribbons:ribbons,turnPages:turnPages})+"\n")
    }
    FileView {
        id:preferences
        path:Quickshell.env("HOME")+"/.local/state/omarchy/westlands.json"
        atomicWrites:true
        printErrors:false
        onLoaded:{
            if(world.loadedPrefs)return
            try{
                const saved=JSON.parse(text())
                world.cinematic=saved.cinema===true
                world.still=saved.still===true
                world.suspended=saved.rest===true
                world.showStars=saved.stars!==false
                world.turnPages=saved.turnPages!==false
                const marks=saved.ribbons
                if(Array.isArray(marks) && marks.length===2 && marks[0]!==marks[1] && marks.every(k=>world.isLeaf(k)))world.ribbons=marks.slice()
            }catch(e){console.warn("Using default study settings")}
            world.loadedPrefs=true
        }
        onLoadFailed: world.loadedPrefs=true
    }
    function stopLayer(){
        if(!engine.running || stopping)return
        stopping=true
        engine.write(parking && live && !hiddenForLock && !vitals.onBattery && !cinematic?"shelve\n":"stop\n")
    }
    function setRenderer() {
        if(stopping)return
        cinematic=!cinematic
        savePrefs()
        failed=false
        if(engine.running)stopLayer()
        else reconcile()
    }

    property bool suspended: false
    property bool muted: false
    property int peakUsage:-1
    property int letters: 0
    property bool notificationReady: false
    readonly property bool realWindows:(ws?.toplevels.values.length??0)>0
    // Going straight from the Council to the study must not reconstruct
    // the last workspace's heavy inlay on its way out. Entry is bounded
    // and cancels immediately if the new seat already has a window.
    readonly property bool showWork:realWindows && !council && !hiddenForLock && !entryFocus.running
    // Release the study keyboard while a selected app is still starting.
    // Quickshell learns of the new toplevel after Hyprland has chosen focus.
    // A direct file-manager request can also be handled without
    // mapping a new window. Leave an already focused shelf on demand
    // until the compositor maps a client. Never request exclusive focus.
    Timer { id:handoff; interval:1300; property bool shelf:false;property int volume:0 }
    onRealWindowsChanged:if(realWindows){wakingHere=0;awaitingWorkspace=false;handoff.stop()}
    // A managed renderer starts without a seat. Remember only the empty
    // workspace on which it was started. A client, lock or workspace
    // change cancels the invitation even if it goes away before READY.
    property int wakingHere:0
    // The very first monitor event can arrive after we have started
    // rendering. Record the first real empty workspace in that case,
    // never the fallback number shown before a monitor exists.
    property bool awaitingWorkspace:false
    function firstWorkspace(){
        if(!awaitingWorkspace || !ws)return
        awaitingWorkspace=false
        if(!wantsStudy || realWindows || hiddenForLock || handoff.running || stopping)return
        wakingHere=current
        if(inRoom)Qt.callLater(welcome)
    }
    onWsChanged:if(awaitingWorkspace && ws)Qt.callLater(firstWorkspace)
    onCurrentChanged:{invitation++;if(wakingHere!==current)wakingHere=0;if(handoff.volume!==current)handoff.volume=0}
    function welcome(){
        if(!wakingHere || !ws || current!==wakingHere || !inRoom || !wantsStudy || stopping)return
        wakingHere=0
        if(!entryFocus.running)tell("check-room")
    }
    readonly property string viewState:outgoing.running && gatesOut>sealed?"withdraw":outgoing.running || realWindows || (handoff.running && !handoff.shelf)
        ?"covered":council?"veiled":handoff.running?"shelf":"uncovered"
    readonly property bool occupied:viewState!=="uncovered"
    property bool bookHadRoom:false
    onViewStateChanged:{
        invitation++
        const leftBook=bookHadRoom
        // A requested visit can coincide with the first frame after a long
        // pause. Queue input before that frame gets in line for the GPU.
        if(viewState==="uncovered" && entryFocus?.running && live && !stopping &&
           wantsStudy && !hiddenForLock && !council && ws && current===entryFocus.requested){
            entryFocus.asked=true
            tell("uncovered\nenter-room")
        }else {
            tell(viewState)
            // Closing the book and re-enabling on-demand input use
            // different sockets too. If Hyprland found nobody to focus
            // at close, check again on this empty seat. A client, lock
            // or another shortcut invalidates the invitation.
            if(leftBook && viewState==="uncovered" && !hiddenForLock && wantsStudy && ws)
                tell("check-room")
        }
        // Only now may the listening surface consider taking focus. A new
        // receipt must already be pending before the binding becomes true.
        // A new window briefly occupies the room before the desk moves
        // it to its own workspace. The very same book is still open.
        // Another release request here can hand focus back to this layer
        // after the native terminal was already given the keyboard.
        bookHadRoom=viewState==="veiled" || (leftBook && council && viewState==="covered")
    }
    readonly property bool inRoom:live && !occupied && !hiddenForLock
    onInRoomChanged:{
        if(inRoom){letSettle.restart();if(wakingHere)Qt.callLater(welcome)}
        else {
            if(tray)tray.clear()
            letSettle.stop()
            tell("boiling 0")
        }
    }
    // A label never goes to the room. No timer polling while the book, a
    // lock or another window covers the study. Let rapid workspace hops pass.
    Timer {id:letSettle;interval:460;onTriggered:if(world.inRoom){boiler.running=true;world.checkShelves()}}
    Timer {interval:22000;repeat:true;running:world.inRoom;onTriggered:boiler.running=true}
    Process {
        id:boiler
        command:["timeout","4","python3","-IB",world.project+"/desktop/bell.py","steam"]
        environment:world.childEnv
        property int seconds:0
        onStarted:seconds=0
        stdout:SplitParser {
            onRead: line=>{
                try {boiler.seconds=Math.max(0,Math.min(2147483647,JSON.parse(line).seconds??0))}
                catch(error) {boiler.seconds=0}
            }
        }
        onExited:code=>{if(world.inRoom)world.tell("boiling "+(code===0?seconds:0))}
    }
    // Keep drawing only where the reader has left the room in view.
    // A veiled surface still owns no keyboard, no pointer and no audio focus.
    readonly property bool roomInSight:council && !realWindows && !hiddenForLock &&
        (page==="settings" || page==="lamplight" || page==="memory" || (deskVisible && onSite))
    readonly property bool canHold:outgoing.running || hiddenForLock || (council && !roomInSight) || tileCover>.63
    readonly property bool coversDesk:tileCover>.90
    readonly property real tileCover:{
        if(!occupied || !ws)return 0
        const mon=Hyprland.focusedMonitor?.lastIpcObject
        const scale=Number(mon?.scale??1)
        const area=(mon?.width??0)*(mon?.height??0)/(scale*scale)
        let tiledArea=0
        for(const top of ws.toplevels.values){
            const w=top.lastIpcObject
            if(top.wayland?.fullscreen || (w?.mapped && !w.hidden && w.fullscreen>0))return 1
            if(w && w.mapped && !w.hidden && !w.floating && w.size)tiledArea+=w.size[0]*w.size[1]
        }
        return area>0?tiledArea/area:0
    }
    onCanHoldChanged:tell(canHold?"hold":"draw")
    onPeakUsageChanged:tell("usage "+peakUsage)
    Process {
        environment:world.childEnv
        id:usage
        command:["python3","-IB",world.project+"/desktop/usage.py"].concat(world.agentCandidates)
        stdout:SplitParser { onRead: line=>{
            try {world.acceptStatus(JSON.parse(line))}catch(error){console.warn("System snapshot unavailable",error)}
        } }
    }
    property bool watchingDial:false
    readonly property bool nearDial:watchingDial && live && !occupied && !canHold && !hiddenForLock
    onNearDialChanged:if(nearDial)usage.running=true
    Timer {interval:world.nearDial?1650:(world.council?4000:30000);running:world.live||world.council;triggeredOnStart:true;repeat:true;onTriggered:usage.running=true}
    property bool quiet: false
    property bool failed: false
    property bool graphicsUnavailable:false
    property bool retryingStart: false
    onFailedChanged:if(failed)retryingStart=false
    property bool confirmed: false
    readonly property string project: Quickshell.env("WESTLANDS_RELEASE") || Quickshell.env("HOME")+"/.local/state/omarchy/westlands/active"
    readonly property bool wantsStudy: loadedPrefs && confirmed && land===4 && !suspended
    onWantsStudyChanged: reconcile()
    function reconcile() {
        if(!wantsStudy){wakingHere=0;awaitingWorkspace=false;retryingStart=false}
        if(wantsStudy && !engine.running && !failed) {
            awaitingWorkspace=!ws && !hiddenForLock && !handoff.running
            wakingHere=ws && !realWindows && !hiddenForLock && !handoff.running ? current : 0
            invitation++
            seatDone=seatRequest
            graphicsUnavailable=false
            engine.unmapped=engine.committed=engine.drawn=false
            returningRoom=false
            finalDraw.seen=false
            engine.running=true
            startLimit.restart()
            // Keep the previous pre-device retry ceiling. Only a room
            // that has initialized graphics needs the cold shader budget.
            displayLimit.interval=retryingStart?40000:10000
            displayLimit.restart()
        }
        if(!wantsStudy && engine.running)stopLayer()
    }
    // Order the two keyboard requests even though they reach Hyprland
    // on separate connections. Hyprland can give an overlay the seat
    // and take it away in one dispatch while an older room commit is
    // pending. Wait for a real leave. Work over a client stays immediate.
    property int invitation:0
    property int seatRequest:0
    property int seatDone:0
    readonly property bool yielding:live && !stopping && seatDone!==seatRequest
    property bool openingFromRoom:false
    // The direction and sampled route stay in the open model. A late
    // reply cannot select an item, open a destination or move the view.
    property int surveyNumber:0
    signal footpath(int number, var points)
    function survey(stop) {
        if(!live || !council || stopping || hiddenForLock || page!=="realms")return 0
        surveyNumber=surveyNumber===2147483647?1:surveyNumber+1
        tell("floorpath "+surveyNumber+" "+stop)
        return surveyNumber
    }
    function receivePath(line) {
        if(!live || !council || stopping || hiddenForLock || page!=="realms" || line.length>5200)return
        const parts=line.split(" ")
        if(parts.length!==3 || parts[1]!==String(surveyNumber))return
        function point(p){
            return Array.isArray(p) && p.length===3 && p.every(n=>Number.isInteger(n) && Math.abs(n)<=960)
        }
        try {
            const a=JSON.parse(parts[2])
            if(Array.isArray(a) && a.length===3 && point(a[0]) &&
               Number.isInteger(a[1]) && Math.abs(a[1])<=3142 &&
               Array.isArray(a[2]) && a[2].length<=129 && a[2].every(point))
                footpath(surveyNumber,a)
        } catch(e) {}
    }
    function tell(action) {
        if(!live || stopping)return
        if(action==="check-room"){
            invitation++
            action+=" "+invitation
        }else if((action==="veiled" && !bookHadRoom) || action==="enter-room" || action.endsWith("\nenter-room")){
            if(action==="veiled" && openingFromRoom)action="open-book"
            seatRequest++
            action+="\nsettle-seat "+seatRequest
        }
        engine.write(action+"\n")
    }
    // The book must remain available if the adapter itself is stalled.
    Timer {
        interval:185
        running:world.council && world.yielding
        onTriggered:world.seatDone=world.seatRequest
    }
    function yieldToApp(shelf=false,returnIfEmpty=false,volume=false) {
        if(!realWindows && live){
            handoff.volume=volume && council && ws?current:0
            handoff.shelf=shelf && inRoom
            handoff.restart()
            // A notification action may acknowledge a sender without
            // opening a client. Wait out the handoff before taking input.
            if(returnIfEmpty && ws && wantsStudy && !hiddenForLock)wakingHere=current
        }
        council=false
    }
    function openService(args) {
        const files=args.length===1 && args[0]==="omarchy-launch-files"
        yieldToApp(files)
        const route=files?["python3","-IB",world.project+"/desktop/archive_client.py","files"]:args
        Quickshell.execDetached({command:route,environment:childEnv})
    }
    function openDesktopEntry(app) {
        if(!app?.command?.length)return
        const command=Array.from(app.command)
        if(app.runInTerminal)command.unshift("xdg-terminal-exec","--")
        yieldToApp()
        Quickshell.execDetached({command:command,workingDirectory:app.workingDirectory??"",environment:childEnv})
    }
    function showPanel(name) {
        openService(["omarchy-shell","shell","toggle","omarchy."+name])
    }
    function studyMode() {
        if(failed) { failed=false; reconcile(); return }
        if(land!==4) { travel(4); return }
        suspended=!suspended
        savePrefs()
    }
    Process {
        environment:world.childEnv
        id:engine
        property bool lostDisplay:false
        property bool unmapped:false
        property bool committed:false
        property bool drawn:false
        function expire(){
            if(!world.live && engine.running){world.failed=true;world.stopLayer()}
        }
        function reveal(){
            if(!finalDraw.seen || !committed || !drawn || world.stopping || world.failed || world.live)return
            finalDraw.stop()
            displayLimit.stop()
            startLimit.stop()
            world.retryingStart=false
            // All three receipts are in. Start the lock on this turn,
            // before the rest of the shell publishes the new view.
            world.unbolt()
            world.live=true
        }
        command:["python3","-IB",world.project+"/desktop/layer.py","--managed","--entrance"].concat(world.cinematic?["--ultra"]:[])
        stdinEnabled:true
        stdout: SplitParser {
            onRead: line=>{
                if(line==="WESTLANDS_UNMAPPED" && world.stopping){
                    engine.unmapped=true
                    world.live=false
                }
                if(line==="WESTLANDS_GRAPHICS_UNAVAILABLE")world.graphicsUnavailable=true
                if(line==="WESTLANDS_THROUGH")world.throughGate()
                if(line==="WESTLANDS_BEYOND valley" || line==="WESTLANDS_BEYOND hearth")
                    world.reflectedLight(line.endsWith("valley"))
                if(line==="WESTLANDS_RETURN")world.returningRoom=true
                if(line.startsWith("WESTLANDS_TRAY "))world.tray.trace(line)
                if(line.startsWith("WESTLANDS_FOOTPATH "))world.receivePath(line)
                if(world.onSite && world.deskVisible && world.live &&
                   line==="WESTLANDS_BLOT "+world.standSerial)world.drawnSerial=world.standSerial
                if(line.startsWith("WESTLANDS_FITTED ")){
                    const sent=line.split(" ")
                    const token=Number(sent[1])
                    if(sent[2]==="1" && delivery.number===token && delivery.waiting())
                        world.tell("stand-frame "+token)
                    else delivery.confirm(token,false)
                }
                if(line.startsWith("WESTLANDS_FRAME "))delivery.confirm(Number(line.split(" ")[1]),true)
                if(line.startsWith("Vulkan ") || line.startsWith("OpenGL "))displayLimit.stop()
                // A check can be old by the time Wayland responds. Only
                // this shell can authorize the actual keyboard request.
                if(line==="WESTLANDS_INVITE "+world.invitation && world.inRoom && world.wantsStudy && !world.stopping){
                    world.invitation++
                    world.tell("enter-room")
                }
                if(line==="WESTLANDS_SEATED "+world.seatRequest)world.seatDone=world.seatRequest
                if(line==="WESTLANDS_RESTORED" && startLimit.running && !finalDraw.seen && !world.stopping){
                    finalDraw.seen=true
                    startLimit.stop()
                    finalDraw.start()
                    engine.reveal()
                }
                if(line==="WESTLANDS_READY"){engine.drawn=true;engine.reveal()}
                if(line==="WESTLANDS_COMMITTED"){engine.committed=true;engine.reveal()}
                if(line.startsWith("WESTLANDS_DIAL "))world.watchingDial=line.endsWith("1")
                if(line.startsWith("WESTLANDS_FOLD ") && world.ribbonVisit &&
                   line==="WESTLANDS_FOLD "+world.ribbonVisit &&
                   world.ribbonSeat===world.invitation && world.council && world.live &&
                   !world.stopping && !world.hiddenForLock && world.viewState==="veiled" &&
                   world.page===world.fromStudy){
                    world.ribbonVisit=""
                    leaf.returnFromMark()
                }
                if(line.startsWith("WESTLANDS_TURN_WICK ") && world.lampSource &&
                        line==="WESTLANDS_TURN_WICK "+world.lampSource.visit &&
                        world.invitation===world.lampSource.seat && world.lampLeaf &&
                        world.viewState==="veiled" && world.fromStudy==="lamplight" &&
                        world.live && !world.stopping && !world.realWindows)world.changeLamp()
                if(line.startsWith("WESTLANDS_OPEN ")) {
                    // The seat can move to a new app, lock or Council before
                    // the room finishes processing the previous frame.
                    if(!world.inRoom || world.stopping || !world.wantsStudy)return
                    const name=line.split(" ")[1]
                    if(name.startsWith("agent-"))world.openAgent(name.slice(6))
                    else if(/^inspect-([1-9]|10)$/.test(name)){
                        world.chapter("roads")
                        world.fromStudy="roads"
                        world.inspectRequested(Number(name.slice(8))-1)
                    }
                    else if(/^settlement-([1-9]|10)$/.test(name))world.go(Number(name.slice(11)))
                    else if(/^shelf-[0-4]$/.test(name) || ["red-ribbon","gold-ribbon","audio","network","bluetooth","monitor","power","last","roads","istari","house","mix","find","council","clock","loft","doors","reminder","classicReminder","editor","write","shell","deskwork","clipboard","notifications","files","satchel","folio","agents","terminal","browser","settings","lamplight"].includes(name)){
                        world.openingFromRoom=true
                        try{world.action(name)}
                        finally{world.openingFromRoom=false}
                        if(world.council){
                            world.fromStudy=world.page
                            if(name==="lamplight" && world.lampLeaf){
                                const wick=/^WESTLANDS_OPEN lamplight (\d{1,5}) (\d{1,5}) (\d{1,5}) ([1-9]\d*)$/.exec(line)
                                if(wick && +wick[1]<=10000 && +wick[2]<=10000 && +wick[3]>0){
                                    world.lampSource={x:wick[1]/10000,y:wick[2]/10000,r:wick[3]/10000,visit:wick[4],seat:world.invitation}
                                    leaf.toLeft=world.lampSource.x>.5
                                }
                            }
                            const ticket=/^WESTLANDS_OPEN (?:red|gold)-ribbon ([1-9][0-9]*)$/.exec(line)
                            if(ticket){world.ribbonVisit=ticket[1];world.ribbonSeat=world.invitation}
                        }
                    }
                }
                if(line.startsWith("WESTLANDS_FADE "))world.musicGain=parseInt(line.split(" ")[1])
                if(line.startsWith("WESTLANDS_MIX ")) {
                    try {
                        const state=JSON.parse(line.slice(14))
                        if(state.levels.length===6)world.levels=state.levels
                        world.piece=state.piece??""
                        world.duck=state.duck
                        world.ambience=state.background
                        world.hour=state.clock??0
                        world.scale3D=state.scale??70
                        world.hints=state.hints??true
                        world.weather=state.weather??0
                        world.skyState=state.sky??"Clear"
                        world.skyPhase=state.phase??""
                    } catch(err){console.warn("Invalid audio status")}
                }
                if(line.startsWith("WESTLANDS_MUTE ")) world.muted=line.endsWith("1")
            }
        }
        stderr: SplitParser {onRead: line=>{
            // A registry error can arrive from libdecor before WaylandThread
            // finishes. Only a following exit before device selection qualifies
            // for the same single retry as the Wayland startup diagnostic.
            if(displayLimit.running && (line.startsWith("ERROR: Could not initialize the Wayland thread.") ||
               line.trim()==="ERROR: libdecor error 0: Compositor is missing required interfaces"))
                engine.lostDisplay=true
            if(line.includes("ERROR")||line.includes("Error"))console.warn(line)
        }}
        onExited: (code, status)=>{
            // A child aborted by SIGABRT before the first graphics device
            // can leave no complete diagnostic line. Python exits with
            // the low byte of -6. Do not retry any post-device failure.
            const lost=engine.lostDisplay || (code===250 && status===0)
            const reconnect=lost && displayLimit.running && !world.live &&
                            !engine.committed && !engine.drawn && !world.retryingStart
            engine.lostDisplay=false
            finalDraw.stop()
            startLimit.stop()
            displayLimit.stop()
            world.live=false
            if(world.wantsStudy && !world.stopping){
                if(reconnect){
                    console.warn("Wayland connection failed. Retrying the study once.")
                    world.retryingStart=true
                }else world.failed=true
            }
            world.stopping=false
            if(world.wantsStudy && !world.failed) restartLayer.restart()
        }
    }
    // Occasionally Godot waits indefinitely before announcing a graphics
    // device on Wayland. Close the adapter and wait for its child to exit
    // before one fresh attempt. Never restart a live or crashed study here.
    Timer {
        id:displayLimit;interval:10000
        onTriggered:{
            if(!world.wantsStudy || world.live || world.stopping || !engine.running)return
            if(world.retryingStart){engine.expire();return}
            world.retryingStart=true
            startLimit.stop()
            console.warn("No graphics device reported. Retrying the study once.")
            world.stopLayer()
        }
    }
    Timer {
        id:startLimit;interval:60000
        onTriggered:if(!finalDraw.running)engine.expire()
    }
    // Separate ceilings, never a minimum. Near 40s to restore then
    // another 11s to present on a cold cache under recording load. Only
    // the first restoration receipt starts the final submission budget.
    Timer {
        id:finalDraw;interval:20000
        property bool seen:false
        onTriggered:if(!startLimit.running)engine.expire()
    }
    // Read only the lock state from the trusted Omarchy lock service.
    Process {
        environment:world.childEnv
        id:lockState
        command:["omarchy-shell","lock","isLocked"]
        stdout:SplitParser { onRead: line=>{
            if(line==="true"||line==="false")world.hiddenForLock=line==="true"
        }}
    }
    Timer {
        interval:world.hiddenForLock?1400:3500
        running:world.live||engine.running||world.council;triggeredOnStart:true;repeat:true
        onTriggered:lockState.running=true
    }
    Timer { id:restartLayer; interval:1000;onTriggered:world.reconcile() }
    // Only the count and cue state may reach the room. An inaccessible
    // service must invalidate the old unread count. Do not replay a cue
    // after reconnect, a lock or the end of Do Not Disturb.
    readonly property string postmark: !notificationReady?"unknown":hiddenForLock || quiet?"quiet":String(letters)
    onPostmarkChanged:tell("letters "+postmark)
    function readSeal(available,n,dnd){
        const sound=available && !dnd && !quiet && !hiddenForLock && notificationReady && n>letters
        if(!available){
            notificationReady=false
            letters=0
            return
        }
        // Apply Quiet before a new count and clear it after the count.
        // This avoids one-frame arrivals on a simultaneous state change.
        if(dnd)quiet=true
        letters=n
        quiet=dnd
        notificationReady=true
        if(sound)tell("notification")
    }
    Process {
        environment:world.childEnv
        id:messages
        property int pending:-1
        property bool silence:false
        property bool again:false
        command:["timeout","-k","1","3","omarchy-shell","notify-center","status"]
        onStarted:pending=-1
        stdout:SplitParser {onRead: line=>{
            try {
                const stats=JSON.parse(line)
                if(!Number.isInteger(stats?.unread) || stats.unread<0 || stats.unread>2147483647 ||
                   typeof stats?.dnd!=="boolean" || messages.pending!==-1){messages.pending=-2;return}
                messages.pending=stats.unread
                messages.silence=stats.dnd
            }catch(err){messages.pending=-2}
        }}
        onExited:code=>{
            world.readSeal(code===0 && pending>=0,pending,silence)
            if(again){again=false;sealDelay.restart()}
        }
    }
    // Watch directory entries only. No file or message content, filename
    // or application identity leaves the watcher. An occasional status
    // check also covers missing directories and notification service restarts.
    signal paperChanged()
    Timer {
        id:sealDelay;interval:79
        onTriggered:{
            // A sender can replace a card without changing the counter.
            if(world.council && world.page==="letters" && !world.hiddenForLock)world.paperChanged()
            world.requestNotices()
        }
    }
    Process {
        id:letterBell
        readonly property string home:Quickshell.env("HOME")
        command:["inotifywait","-mq","-e","moved_to,close_write,delete","--include",
            "(^|/)(config[.]toml|history[.]json)$","--format","changed",
            home+"/.local/state/omarchy-notify-center",home+"/.config/omarchy-notify-center"]
        environment:world.childEnv
        running:world.live || world.council
        stdout:SplitParser {onRead:line=>{if(line==="changed" && !sealDelay.running)sealDelay.start()}}
        stderr:SplitParser {onRead:line=>{}}
    }
    // Only an anonymous history key and the free edge cross back to the
    // service. New, urgent and interactive popups remain within reach.
    property string pageKey:""
    readonly property string selectedPost:council && (page==="letters" || page==="memory") && !hiddenForLock && notificationReady?pageKey:""
    onSelectedPostChanged:foldPrompt()
    function foldPrompt(){
        extendPage.stop()
        if(postWindow.running)return
        if(!selectedPost && !postWindow.sent)return
        postWindow.sent=selectedPost
        postWindow.command=["timeout","-k","1","2","omarchy-shell","notify-center","westlandsReading",selectedPost || "closed"]
        postWindow.running=true
    }
    Timer {id:extendPage;interval:1900;onTriggered:world.foldPrompt()}
    Process {
        id:postWindow
        property string sent:""
        property bool folded:false
        environment:world.childEnv
        onStarted:folded=false
        stdout:SplitParser {onRead:line=>postWindow.folded=line==="folded" || line==="beside"}
        stderr:SplitParser {onRead:line=>{}}
        onExited:code=>{
            if(sent!==world.selectedPost)Qt.callLater(world.foldPrompt)
            else if(code===0 && folded && sent)extendPage.restart()
        }
    }
    property var paperTarget:null
    function requestNotices(){
        if(messages.running)messages.again=true
        else messages.running=true
    }
    // Only an explicit Shift + Enter or Paste can ask the same native
    // client for a paste after focus returns.
    function pasteFromBook(){
        const target=paperTarget
        tell("interaction")
        council=false
        if(target && !hiddenForLock){
            resumePaste.targetWindow=target
            resumePaste.attempts=0
            resumePaste.restart()
        }
    }
    Timer {
        id:resumePaste
        property int attempts:0
        property var targetWindow:null
        interval:63
        onTriggered:{
            const target=targetWindow
            if(!world.council && !world.hiddenForLock && target && world.windows.includes(target)){
                if(world.foreground===target)Hyprland.dispatch("o.universal_paste")
                else if(!world.foreground && ++attempts<5){ restart();return }
            }
            targetWindow=null
        }
    }
    onCouncilChanged:{
        ribbonVisit=""
        selection.forget()
        if(!council && viewState==="covered")bookHadRoom=false
        if(council){
            handoff.volume=0
            resumePaste.stop();resumePaste.targetWindow=null
            paperTarget=realWindows?foreground:null
            requestNotices();usage.running=true;tell("navigation")
        }else {composeWhenOpen=false;paperTarget=null;page="council";fromStudy="";beginInFolder="";beginInSatchel=false}
    }
    Timer {interval:world.council?3600:9500;repeat:true;triggeredOnStart:true;running:world.council||world.live;onTriggered:world.requestNotices()}
    readonly property var places: ["Rivendell","The Shire","Gondor","Mordor","Study"]
    readonly property var files: ["1-rivendell","2-shire","3-gondor","4-mordor","0-study"]
    readonly property color light: ["#a2e6df","#ffdd84","#ffe4ae","#ff732c","#f9d48d"][land]
    readonly property color gold: "#f6d697"
    readonly property string home: Quickshell.env("HOME")+"/.config/omarchy/themes/lord-of-the-rings"
    readonly property var ws: Hyprland.focusedMonitor?.activeWorkspace
    readonly property int current: ws?.id ?? 1
    readonly property var roads: ["Bag End","Bree","Rivendell","Moria","Lórien","Rohan","Gondor","Osgiliath","Mordor","Grey Havens"]
    readonly property var commands: [
        ["The Istari","Agents",["omarchy-shell","shell","toggle","omarchy.agents"]],
        ["Palantír","Browser",["omarchy-launch-browser"]],
        ["Archives","Files",["omarchy-launch-files"]],
        ["The Forge","Terminal",["xdg-terminal-exec"]],
        ["The Realm","System",["omarchy-menu","summon","system"]],
        ["The Gate","All apps",["omarchy-shell","omarchy.dock","apps"]]
    ]
    SystemClock { id: time; precision: SystemClock.Minutes }
    FontLoader { id: faceFont; source: "fonts/Cinzel.ttf" }
    FontLoader { id: body; source: "fonts/Junicode-Regular.ttf" }
    IpcHandler {
        target: "fellowship"
        function toggle(): void { if(!world.hiddenForLock)world.council = !world.council }
        function routes(): void {world.chapter("roads")}
        function chapter(name: string): void {world.chapter(name)}
        function agent(id: string,state: string): void {world.agentSignal(id,state)}
        function carry(): string {return world.carry()}
        function receive(signals: string): void {world.acceptHandoff(signals)}
        function signalFor(id: string,state: string,worker: int): void {world.agentSignal(id,state,worker)}
        function resume(): void {world.returnWork()}
        function page(): string {return world.council?world.page:"closed"}
        function study(): void { world.study() }
        function health(): string {return JSON.stringify({live:world.live,occupied:world.occupied,cinema:world.cinematic,mute:world.muted,notifications:world.notificationReady,media:world.playing,hasUsage:world.peakUsage>=0,agents:world.companions.length,windows:world.windows.length,hold:world.canHold,onBattery:!!world.vitals.onBattery})}
        function mode(): string {return world.live?"live":world.failed?"failed":world.suspended?"resting":"idle"}
        function controls(): void {world.studyMode()}
        function profile(): void {world.setRenderer()}
        function signals(): string {return JSON.stringify({unread:world.notificationReady?world.letters:null,dnd:world.notificationReady?world.quiet:null,hidden:world.hiddenForLock,signals:Object.keys(world.taskSignals).length,agentWindows:world.agentRows.filter(a=>!!a.target).length,attention:world.needsHelp,agentsHere:world.companions.filter(a=>world.agentWindow(a.id)).length})}
        function desk(): string {return JSON.stringify({open:!!world.reading.open,here:world.reading.here,origin:world.reading.origin,full:world.reading.full,framed:world.atDesk,away:world.reading.settlement??0,spine:world.reading.spine??0,reversed:!!world.reading.reversed,error:world.deskProblem})}
        function sound(): string {return JSON.stringify({levels:world.levels,mute:world.muted,duck:world.duck,musicGain:world.musicGain,piece:world.piece,background:world.ambience,playing:world.playing})}
        function silent(): void {world.tell("mute")}
        function departure(): string {return world.leavingStudy()?"hold":"clear"}
        function stay(): void {world.returnHome()}
        function discharge(): string {return world.finishDeparture()}
        function retreat(): void {world.suspended=true;world.council=false}
        function settings(): void {world.chapter("settings")}
        function status(): string { return world.places[world.land]+" "+world.current+" "+world.council }
    }
    // A departing room yields the seat immediately. Each output must
    // have presented a closed pair of leaves before the scene is detached.
    property bool parking:false
    property bool returningRoom:false
    property int gatesOut:0
    property int sealed:0
    signal withdraw()
    signal fadeGate()
    signal revisit()
    signal abortGate()
    function leavingStudy(){
        if(outgoing.running || parking)return true
        if(!live || stopping || hiddenForLock)return false
        // An open editor keeps the seat and should not trigger a show.
        // Still let the changing theme complete the clean detach.
        if(!occupied && !council && !still)withdraw()
        outgoing.start()
        return true
    }
    function returnHome(){
        const active=outgoing.running || parking
        parking=false
        outgoing.stop()
        if(active){
            if(live && !stopping)revisit()
            else abortGate()
        }
        readBg.running=true
    }
    function finishDeparture(){
        if(outgoing.running && sealed<gatesOut)return "closing"
        if(!parking){
            parking=true
            confirmed=false
        }
        const waiting=engine.running && !engine.unmapped
        if(!waiting && gatesOut)fadeGate()
        return waiting || gatesOut?"closing":"done"
    }
    Timer {
        id:outgoing
        // The hook normally finishes first. If it vanished, do not leave
        // an untouchable room over a newly chosen wallpaper.
        interval:7900
        onTriggered:{
            world.abortGate()
            world.parking=false
            readBg.finalCheck=true
            readBg.running=true
        }
    }
    Process {
        environment:world.childEnv
        id: readBg
        property bool finalCheck:false
        command: ["readlink","-f",Quickshell.env("HOME")+"/.local/state/omarchy/current/background"]
        running: true
        stdout: SplitParser { onRead: line => {
            if(world.parking)return
            const i=world.files.findIndex(f=>line.endsWith(f+".jpg"))
            if(i<0 && !readBg.finalCheck && world.leavingStudy())return
            readBg.finalCheck=false
            if(i>=0){world.land=i;if(outgoing.running){outgoing.stop();world.revisit()}}
            world.confirmed=i>=0
            outgoing.stop()
        }}
    }
    Timer { interval: 4500; repeat: true; running: true; onTriggered: readBg.running=true }
    function landscape(i) {
        return home+"/backgrounds/"+files[i]+".jpg"
    }
    function travel(i) {
        world.suspended=false
        world.failed=false
        world.land=i
        savePrefs()
        Quickshell.execDetached({command:["omarchy-theme-bg-set",landscape(i)],environment:childEnv})
    }
    function go(i) {
        tell("navigation")
        council=false
        Hyprland.dispatch('hl.dsp.focus({ workspace = "'+i+'" })')
    }
    Timer {
        id:entryFocus
        interval:29
        property string destination:""
        property bool reached:false
        property bool asked:false
        property int requested:0
        property int attempts:0
        onTriggered:{
            if(world.council || world.hiddenForLock || !world.wantsStudy || world.failed || !requested)return
            // The workspace event and closing the book are independent.
            // Enter only the requested, empty workspace, never its neighbour.
            if(!world.ws || world.current!==requested){
                if(!reached && ++attempts<16)restart()
                return
            }
            reached=true
            if(world.occupied)return
            // Keep the request through a cold start. Stop as soon as the
            // requested workspace is no longer vacant or in front.
            if(!world.live || world.stopping){
                if(++attempts<1500)restart()
                return
            }
            if(!asked)world.tell("enter-room")
            if(destination)world.tell(destination)
            destination=""
        }
    }
    function study(destination="",fromPlate=false) {
        entryFocus.destination=destination
        entryFocus.reached=false
        entryFocus.asked=false
        entryFocus.requested=current
        entryFocus.attempts=0
        handoff.stop()
        entryFocus.restart()
        council=false
        if(failed) failed=false
        if(land!==4) travel(4)
        suspended=false
        savePrefs()
        reconcile()
        if((ws?.toplevels.values.length ?? 0)>0){
            const occupied=Hyprland.workspaces.values.filter(w=>w.toplevels.values.length>0).map(w=>w.id)
            const free=[6,1,2,3,4,5,7,8,9,10,11,12].find(n=>!occupied.includes(n))
            entryFocus.requested=free??0
            if(free){
                if(fromPlate && atDesk && !council)tell("visit-room")
                go(free)
            }
        }
    }
    function launch(i) {
        openService(commands[i][2])
    }
    component Inscription: Text {
        color: world.gold
        font.family: faceFont.name
        font.pixelSize: 16
        font.letterSpacing: 2
        style: Text.Outline
        styleColor: "#b0040c0b"
    }
    component Seal: Item {
        id: seal
        width: 100; height: width
        scale: touch.containsMouse ? 1.12 : 1
        Behavior on scale { NumberAnimation {duration: 260; easing.type: Easing.OutCubic} }
        Rectangle {
            anchors.fill: parent; radius: width/2; color: "#de071717"
            border.color: world.gold
            Rectangle {
                anchors.centerIn: parent; width: parent.width*.88; height: width; radius: width/2
                color: "transparent"; border.color: "#af7e3a"; border.width: 2
            }
            Item {
                anchors.fill: parent
                RotationAnimator on rotation { from:0; to:360; duration:80000; loops:Animation.Infinite; running: seal.visible && !world.still && !world.live && !world.suspended && !world.occupied && !world.hiddenForLock }
                Repeater {
                    model: 40
                    Item {
                        required property int index
                        anchors.fill: parent; rotation: index*9
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 3; width: index%5===0?4:1; height:4; rotation:45; color:world.gold
                        }
                    }
                }
            }
            Image {anchors.centerIn:parent;width:75;height:75;source:"star.svg"}
            Rectangle { anchors.centerIn: parent; width:13;height:13;rotation:45;color:world.light;border.color:world.gold }
        }
        MouseArea {
            id: touch; anchors.fill:parent; hoverEnabled:true; cursorShape:Qt.PointingHandCursor
            onClicked: world.council=!world.council
        }
    }
    Variants {
        model: Quickshell.screens
        delegate: Scope {
            required property var modelData
            id: output
            PanelWindow {
                id:ink
                screen:output.modelData
                visible:world.tray.showing && Hyprland.monitorFor(output.modelData)?.activeWorkspace?.id===world.current
                anchors {left:true;right:true;top:true;bottom:true}
                exclusionMode:ExclusionMode.Ignore
                WlrLayershell.layer:WlrLayer.Top
                WlrLayershell.namespace:"westlands-drawer"
                WlrLayershell.keyboardFocus:WlrKeyboardFocus.None
                mask:Region {width:0;height:0}
                color:"transparent"
                readonly property real unit:height/1000
                readonly property var rack:world.tray
                readonly property var selected:rack.chosen
                readonly property string place:selected?world.spaceOf(selected):""
                function heading(w){
                    if(!w)return ""
                    const id=String(w.appId??"")
                    const kind=world.deskKind(w)
                    if(kind)return kind
                    const a=rack.companion(w)
                    if(a?.label)return a.label.split("   ·   ")[0]
                    if(id && rack.slots.filter(t=>t && t.appId===id).length>1 && w.title)return w.title
                    return id?world.windowKind(w):world.windowTitle(w)
                }
                // The mask is empty. Even the names written on the flaps pass
                // the pointer through to the actual sheets under the camera.
                Repeater {
                    model:ink.visible?6:0
                    Text {
                        required property int index
                        readonly property var penLine:ink.rack.lines[index]??[]
                        readonly property var client:ink.rack.selected(ink.rack.first+index)
                        readonly property bool raised:ink.rack.choice===ink.rack.first+index
                        visible:!!client && penLine.length===4
                        width:ink.width*(penLine[2]??0)/10000
                        x:ink.width*(penLine[0]??0)/10000-width*.5
                        y:ink.height*(penLine[1]??0)/10000-height*.5
                        rotation:(penLine[3]??0)/10
                        textFormat:Text.PlainText
                        text:(ink.rack.help(client)?"!   ":"")+(index+1)+"   ·   "+ink.heading(client)
                        font.family:body.name
                        font.pixelSize:Math.max(12, Math.min(29,Math.round(width*.111)))
                        font.bold:true
                        font.italic:true
                        color:ink.rack.help(client)?"#861509":raised?"#691f10":"#442113"
                        horizontalAlignment:Text.AlignHCenter
                        elide:Text.ElideRight
                    }
                }
                Rectangle {
                    visible:ink.visible
                    anchors {left:parent.left;right:parent.right;bottom:parent.bottom}
                    height: Math.max(112,ink.unit*162)
                    gradient:Gradient {
                        GradientStop{position:0;color:"#00100c09"}
                        GradientStop{position:.51;color:"#df100c09"}
                        GradientStop{position:1;color:"#fe100c09"}
                    }
                    Column {
                        width:parent.width*.91
                        anchors {horizontalCenter:parent.horizontalCenter;bottom:parent.bottom;bottomMargin:Math.max(9,ink.unit*16)}
                        spacing:Math.max(1,ink.unit*3)
                        Text {
                            width:parent.width
                            horizontalAlignment:Text.AlignHCenter
                            font.family:body.name
                            font.pixelSize:Math.max(18,Math.round(ink.unit*32))
                            elide:Text.ElideRight
                            color:"#ffeac6"
                            textFormat:Text.PlainText
                            text:ink.rack.notice || (ink.selected?
                                (ink.rack.stampLine?ink.rack.stampLine+"    ·    ":"")+(ink.place?ink.place+"    ·    ":"")+world.windowTitle(ink.selected):
                                world.windows.length?"Choose a letter":"No open windows")
                        }
                        Text {
                            width:parent.width
                            horizontalAlignment:Text.AlignHCenter
                            font.family:body.name
                            font.pixelSize:Math.max(15,Math.round(ink.unit*22))
                            color:"#eac587"
                            textFormat:Text.PlainText
                            fontSizeMode:Text.HorizontalFit;minimumPixelSize:12
                            text:(world.windows.length?"Tab   Choose      ·      Enter   Resume      ·      D   To desk      ·      Shift + 1–0   Move      ·      ":"/   Find an app      ·      ")+
                                  (ink.rack.slots.length>6?"PgUp / PgDn   "+(1+ink.rack.first/6)+" of "+Math.ceil(ink.rack.slots.length/6)+"      ·      ":"")+"Esc   Close"
                        }
                    }
                }
            }
            PanelWindow {
                id:slip
                screen:output.modelData
                // Artwork and the plate recesses are in the camera. This
                // transparent input surface carries native-resolution type.
                readonly property real unit:output.modelData.height/1000
                readonly property var area:world.atDesk?world.reading.box:[0,0,0,0]
                readonly property real cx:output.modelData.width*(area[0]+area[2]*.5)/10000
                readonly property real cy:unit*((area[1]+area[3])*.1+46)
                readonly property real span:Math.min(unit*846,output.modelData.width*area[2]*.000082)
                // Closing a layer can refocus the window under the pointer,
                // just after a new terminal has taken the keyboard. Leave
                // no pixels and no input region while the desk is obscured.
                visible:world.reading.open && world.reading.here===world.current && !world.hiddenForLock && !world.reading.full && world.live &&
                    Hyprland.monitorFor(output.modelData)?.activeWorkspace?.id===world.current
                readonly property bool engraved:visible && world.aloneAtDesk && !world.foreground?.fullscreen && (!world.council || map.openedLeaf)
                mask:Region {width:slip.engraved?slip.width:0;height:slip.engraved?slip.height:0}
                anchors {left:true;top:true}
                implicitWidth:Math.max(1,Math.round(span))
                implicitHeight:Math.max(1,Math.round(57*unit))
                margins.left:Math.max(0,Math.round(cx-width*.5))
                margins.top:Math.max(0,Math.round(cy-height*.5))
                exclusionMode:ExclusionMode.Ignore
                WlrLayershell.layer: WlrLayer.Bottom
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
                WlrLayershell.namespace:"westlands-reading"
                color:"transparent"
                property int over:0
                property int down:0
                readonly property bool nearReturn:engraved && over===2
                onNearReturnChanged:world.approachStand(nearReturn)
                readonly property int ornament:engraved?(down>0?down+3:over):0
                onOrnamentChanged:world.tell("inlay "+ornament)
                onEngravedChanged:if(!engraved){over=0;down=0}
                Row {
                    visible:slip.engraved
                    anchors.fill:parent
                    Repeater {
                        model:[["Full screen","expand"],[world.reading.beside?"Put both back":"Put back","restore"],["Visit study","study"]]
                        Item {
                            id:plate
                            required property int index
                            required property var modelData
                            readonly property bool chosen:slip.over===index+1
                            height:parent.height;width:parent.width/3
                            Inscription {
                                anchors.centerIn:parent
                                anchors.verticalCenterOffset:shelfTap.pressed?1:0
                                width:parent.width*.78
                                font.pixelSize:Math.min(29,Math.max(13,Math.round(parent.height*.378)))
                                minimumPixelSize:10
                                fontSizeMode:Text.HorizontalFit
                                horizontalAlignment:Text.AlignHCenter
                                font.letterSpacing:.73;text:plate.modelData[0]
                                color:shelfTap.pressed?"#f8b466":plate.chosen?"#fffbe3":"#f4d398"
                                style:Text.Raised
                                styleColor:"#df130b04"
                            }
                            MouseArea {
                                id:shelfTap;anchors.fill:parent;anchors.margins:2
                                hoverEnabled:true;cursorShape:Qt.PointingHandCursor
                                onEntered:slip.over=plate.index+1
                                onExited:if(slip.over===plate.index+1)slip.over=0
                                onPressed:slip.down=plate.index+1
                                onCanceled:slip.down=0
                                onReleased:slip.down=0
                                onClicked:{
                                    world.tell("interaction")
                                    if(plate.modelData[1]==="study")world.study("",true)
                                    else world.deskAction(plate.modelData[1])
                                }
                            }
                        }
                    }
                }
            }
            PanelWindow {
                id:clasp
                screen:output.modelData
                // A second recess at the crown. Keep it entirely outside
                // the client, even with fractional monitor coordinates.
                visible:slip.visible
                readonly property bool engraved:slip.engraved && world.hasClasp
                mask:Region {width:clasp.engraved?clasp.width:0;height:clasp.engraved?clasp.height:0}
                anchors {left:true;top:true}
                readonly property rect box:world.crown(output.modelData.width,output.modelData.height)
                implicitWidth:box.width
                implicitHeight:box.height
                margins.left:box.x
                margins.top:box.y
                exclusionMode:ExclusionMode.Ignore
                WlrLayershell.layer: WlrLayer.Bottom
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
                WlrLayershell.namespace:"westlands-binding"
                color:"transparent"
                readonly property int ornament:!engraved?0:topTap.pressed?8:topTap.containsMouse?7:0
                onOrnamentChanged:world.tell("inlay "+ornament)
                Inscription {
                    anchors.centerIn:parent
                    visible:clasp.engraved
                    anchors.verticalCenterOffset:topTap.pressed?1:0
                    width:parent.width*.92
                    font.letterSpacing:.7
                    font.pixelSize:Math.min(27,Math.max(13,Math.round(parent.height*.458)))
                    minimumPixelSize:10;fontSizeMode:Text.HorizontalFit
                    horizontalAlignment:Text.AlignHCenter
                    text:world.claspLabel
                    color:topTap.pressed?"#f8b466":topTap.containsMouse?"#fffbe3":"#f4d398"
                    style:Text.Raised;styleColor:"#df130b04"
                }
                MouseArea {
                    id:topTap;anchors.fill:parent;enabled:clasp.engraved
                    hoverEnabled:true;cursorShape:Qt.PointingHandCursor
                    onClicked:world.openBinding()
                }
            }
            PanelWindow {
                id: sky
                readonly property bool bridging:threshold.released && !threshold.shown && threshold.running && !threshold.leaving
                readonly property bool opening:world.land===4 && !world.suspended && (!world.live || bridging) && !world.failed
                readonly property bool glints: visible && !opening && !world.suspended && !world.still && !world.hiddenForLock &&
                    !world.council && (Hyprland.monitorFor(output.modelData)?.activeWorkspace?.toplevels.values.length ?? 0)===0
                visible: world.confirmed && (!world.live || bridging) && !world.hiddenForLock
                screen: output.modelData
                anchors { left:true; right:true; top:true; bottom:true }
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.layer: WlrLayer.Bottom
                WlrLayershell.namespace: "westlands"
                color: "transparent"
                mask: Region {
                    item: shrine
                    Region {item: orb}
                    Region {item: book}
                    Region {item: sphere}
                    Region {item: hearth}
                    Region {item: view}
                    Region {item: binding}
                }
                // This sits below all ordinary application windows. Until
                // the first real scene, the binding opens the keyboard book.
                Image {
                    anchors.fill:parent
                    visible:world.land===4
                    fillMode:Image.PreserveAspectCrop
                    source:visible && sky.visible ? "file://"+world.project+(sky.opening ? "/desktop/first-leaf.jpg" : "/desktop.jpg") : ""
                    cache:false
                }
                // The cover exists before the optional renderer. It keeps
                // Council available, and disappears on the same receipt as
                // an unanimated start. Arda is click-through at all times.
                Process {
                    id:threshold
                    environment:world.childEnv
                    stdinEnabled:true
                    property bool shown:false
                    property bool spawned:false
                    onStarted:spawned=true
                    Component.onDestruction:if(leaving)clearCount()
                    property bool leaving:false
                    property bool solid:false
                    property bool fading:false
                    property bool released:false
                    readonly property bool eligible:world.wantsStudy && (!world.stopping || world.retryingStart) &&
                        !world.failed && !world.hiddenForLock && !world.still && !world.occupied
                    readonly property bool loading:eligible && !world.live
                    readonly property bool interrupted:world.hiddenForLock || world.still || world.council || world.realWindows
                    onInterruptedChanged:if(interrupted && running)running=false
                    onEligibleChanged:if(!eligible && running && !leaving)running=false
                    onLoadingChanged:{
                        if(loading){
                            if(!running)launch(false)
                        }else if(running && !leaving && !released)running=false
                    }
                    function launch(outbound){
                        shown=false
                        released=false
                        const first=output.modelData===Quickshell.screens[0] || Quickshell.screens.length===1
                        const gains=[0,1,2,4].map(i=>world.levels[i]).join(",")
                        const voice=!first?"quiet":(outbound?(world.muted?"quiet":gains):"profile")
                        command=[world.project+"/runtime/bin/arda",outbound?"--depart":"--output",
                                 output.modelData.name,world.project+"/desktop/arda",voice]
                        running=true
                    }
                    function release(){
                        if(!eligible || !running || leaving)return
                        released=true
                        write(world.returningRoom?">":"+")
                        uncover.restart()
                    }
                    function depart(){
                        if(interrupted || leaving)return
                        leaving=true
                        world.gatesOut++
                        solid=fading=released=false
                        if(running)write("-")
                        else launch(true)
                        uncover.restart()
                    }
                    function clearCount(){
                        if(!leaving)return
                        leaving=false
                        world.gatesOut--
                        if(solid)world.sealed--
                        solid=fading=false
                    }
                    function receive(line){
                        if(line==="shown")shown=true
                        else if(line==="sealed" && leaving && !solid){solid=true;world.sealed++}
                        else if(line==="gate-busy" && !leaving && released &&
                                (output.modelData===Quickshell.screens[0] || Quickshell.screens.length===1)){
                            world.tell("gate-busy")
                        }
                        else if(line.startsWith("passage ")){
                            const p=line.split(" ")
                            if(p.length===5 && leaving===(p[1]==="o") &&
                               (output.modelData===Quickshell.screens[0] || Quickshell.screens.length===1)){
                                world.tell("passage "+line.slice(8))
                            }
                        }
                        if(Quickshell.env("WESTLANDS_LAB")==="1" && Quickshell.env("WESTLANDS_ENTRY_PROFILE")==="1"){
                            if(line.startsWith("submits "))console.log("Gate",line)
                            else console.log("Arda",Date.now(),line)
                        }
                    }
                    stdout:SplitParser { onRead:line=>threshold.receive(line) }
                    onExited:{
                        if(uncover.running && !leaving)world.tell("gates-clear")
                        clearCount()
                        spawned=false
                        shown=false
                        released=false
                        uncover.stop()
                    }
                }
                Connections {
                    target:world
                    function onUnbolt(){threshold.release()}
                    function onMutedChanged(){if(world.muted && threshold.running)threshold.write("m")}
                    function onWithdraw(){threshold.depart()}
                    function onReflectedLight(valley){if(threshold.running)threshold.write(valley?"v":"h")}
                    function onFadeGate(){
                        if(threshold.leaving && threshold.running && !threshold.fading){
                            threshold.fading=true
                            threshold.write(".")
                        }
                    }
                    function onRevisit(){
                        if(!threshold.leaving)return
                        threshold.clearCount()
                        if(threshold.running && !threshold.interrupted){
                            threshold.released=true
                            threshold.write(">")
                            uncover.restart()
                        }
                    }
                    function onAbortGate(){threshold.running=false;threshold.clearCount()}
                    function onThroughGate(){if(world.live && !threshold.leaving)threshold.running=false}
                }
                // A failed exec emits no exited signal. Never count a
                // missing executable or a removed screen as a closed door.
                Timer {
                    interval:400
                    running:threshold.leaving && !threshold.spawned
                    onTriggered:{
                        threshold.running=false
                        threshold.clearCount()
                    }
                }
                Timer {
                    id:uncover
                    interval:threshold.leaving?7600:6500
                    onTriggered:threshold.running=false
                }
                MouseArea {
                    id:binding
                    width:sky.opening && !world.live?parent.width:0;height:sky.opening && !world.live?parent.height:0
                    enabled:sky.opening
                    cursorShape:Qt.PointingHandCursor
                    onClicked:world.council=true
                }
                Rectangle {
                    visible:!sky.opening
                    anchors.fill: parent
                    opacity:world.land===4 ? .63:1
                    gradient: Gradient {
                        GradientStop { position:0.32; color:"#00071415" }
                        GradientStop { position:0.78; color:"#99041416" }
                        GradientStop { position:1; color:"#ee041011" }
                    }
                }
                // Keep the alternate landscapes alive on software Qt. Suspending
                // the study leaves a truly still view with the same object links.
                Item {
                    id:motes
                    anchors.fill:parent
                    visible:sky.glints
                    property real seconds:0
                    Timer {running:sky.glints;interval:87;repeat:true;onTriggered:motes.seconds+=.087}
                    Repeater {
                        model:sky.glints?41:0
                        Image {
                            required property int index
                            property real phase:(motes.seconds/(6+index%9)+.618*index)%1
                            source:"spark.svg"
                            sourceSize.width:18;sourceSize.height:18
                            width:5+index%10;height:width
                            x:parent.width*((.371*index+.065)%1)+19*Math.sin(phase*7.4+index)
                            y:parent.height*(.39+(.447*index)% .66)-phase*137
                            opacity:Math.sin(phase*Math.PI)*.55
                        }
                    }
                }
                // Use the same center crop as Omarchy's landscape wallpaper.
                Item {
                    id: scene
                    width: Math.max(sky.width, sky.height*16/9)
                    height: width*9/16
                    anchors.centerIn:parent
                    visible:world.land===4 && !sky.opening
                    component ObjectLink: Item {
                        required property string title
                        required property real u
                        required property real v
                        required property real span
                        required property real depth
                        required property int action
                        width: world.land===4 ? parent.width*span:0
                        height: world.land===4 ? parent.height*depth:0
                        x: parent.width*u-width/2
                        y: parent.height*v-height/2
                        Rectangle {
                            anchors.horizontalCenter:parent.horizontalCenter
                            anchors.bottom:parent.top; anchors.bottomMargin:5
                            width:caption.implicitWidth+28; height:35
                            color:"#ec0c191b"; border.color:world.gold;radius:16
                            opacity:hit.containsMouse?1:0
                            Behavior on opacity {NumberAnimation {duration:160}}
                            Inscription { id:caption; anchors.centerIn:parent; text:title; font.pixelSize:14 }
                        }
                        MouseArea {
                            id:hit; anchors.fill:parent; hoverEnabled:true
                            cursorShape:Qt.PointingHandCursor
                            onClicked:action===-1?world.study():world.launch(action)
                        }
                    }
                    ObjectLink {id:orb;u:.409;v:.554;span:.069;depth:.135;title:"Seeing stone   ·   Agents";action:0}
                    ObjectLink {id:book;u:.5;v:.599;span:.105;depth:.077;title:"Chronicle   ·   Files";action:2}
                    ObjectLink {id:sphere;u:.589;v:.542;span:.077;depth:.144;title:"Armillary   ·   Browser";action:1}
                    ObjectLink {id:hearth;u:.072;v:.612;span:.14;depth:.33;title:"Hearth   ·   Terminal";action:3}
                    ObjectLink {id:view;u:.5;v:.315;span:.16;depth:.33;title:"Walk through the study";action:-1}
                    Repeater {
                        model:[[.395,.49,.075,"#45efff"],[.068,.653,.23,"#ff8730"],[.327,.494,.088,"#ffc071"],[.676,.492,.09,"#ffc071"]]
                        Item {
                            required property var modelData
                            width:parent.width*modelData[2];height:width
                            x:modelData[0]*parent.width-width/2; y:modelData[1]*parent.height-height/2
                            opacity:.09
                            Image { anchors.fill:parent;source:"spark.svg";sourceSize.width:256;sourceSize.height:256;opacity:.57 }
                            SequentialAnimation on opacity {
                                running:scene.visible && sky.glints
                                loops:Animation.Infinite
                                NumberAnimation {from:.07;to:.27;duration:modelData[0]>.35?1740:430;easing.type:Easing.InOutSine}
                                NumberAnimation {to:.11;duration:640;easing.type:Easing.InOutSine}
                                NumberAnimation {to:.19;duration:360;easing.type:Easing.InOutSine}
                                NumberAnimation {to:.07;duration:870;easing.type:Easing.InOutSine}
                            }
                        }
                    }
                }
                Item {
                    id: shrine
                    visible:!sky.opening && !world.council
                    anchors.horizontalCenter:parent.horizontalCenter
                    y: world.land===4?parent.height-height-30:Math.max(40,parent.height*.68-height/2)
                    width:Math.min(parent.width,730); height:world.land===4?132:250
                    Seal { anchors.horizontalCenter:parent.horizontalCenter;scale:world.land===4 ? .62:1;visible:world.land!==4 }
                    Rectangle {
                        visible:world.land===4 && world.failed
                        anchors.horizontalCenter:parent.horizontalCenter
                        width:Math.min(parent.width-18,fallbackHint.implicitWidth+38)
                        height:fallbackHint.height+16
                        y:-height-18
                        color:"#e90c191b";border.color:"#8fd6b679";radius:8
                        Text {
                            id:fallbackHint
                            anchors.centerIn:parent
                            width:Math.min(parent.parent.width-56,implicitWidth)
                            text:(world.graphicsUnavailable?"Vulkan unavailable":"The live room could not open")+
                                 "   ·   Run ./arda doctor in the preview folder"
                            wrapMode:Text.Wrap
                            horizontalAlignment:Text.AlignHCenter
                            font.family:body.name;font.pixelSize:18
                            color:"#f9e7bb"
                        }
                    }
                    Row {
                        visible:world.land===4
                        anchors.horizontalCenter:parent.horizontalCenter;spacing:44
                        Repeater {
                            model:[world.failed?"Wake the study":"Walk the study","The Council"]
                            Inscription {
                                required property int index
                                required property string modelData
                                text:"✦   "+modelData
                                color:activate.containsMouse?"white":world.gold
                                MouseArea {id:activate;anchors.fill:parent;anchors.margins:-10;hoverEnabled:true;cursorShape:Qt.PointingHandCursor;onClicked:index===0?world.study():world.council=true}
                            }
                        }
                    }
                    Inscription { visible:world.land!==4; y:112; anchors.horizontalCenter:parent.horizontalCenter; text:world.places[world.land]; font.pixelSize:34; font.letterSpacing:6 }
                    Row {
                        y:world.land===4?55:179; anchors.horizontalCenter:parent.horizontalCenter
                        Repeater {
                            model:world.places
                            Item {
                                required property int index
                                required property string modelData
                                width:shrine.width/world.places.length; height:56
                                Rectangle { width:parent.width; height:1; y:9; color:"#a9d8b573" }
                                Rectangle {
                                    anchors.horizontalCenter:parent.horizontalCenter; y:3; width:13;height:13;rotation:45
                                    color:link.containsMouse||index===world.land?world.light:"#0c191b";border.color:world.gold
                                    scale:link.containsMouse?1.45:1
                                    Behavior on scale {NumberAnimation {duration:180}}
                                }
                                Inscription { y:24; anchors.horizontalCenter:parent.horizontalCenter; text:modelData; font.pixelSize:14; color:link.containsMouse||index===world.land?world.light:world.gold }
                                MouseArea {id:link; anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor;onClicked:world.travel(index)}
                            }
                        }
                    }
                }
            }
            PanelWindow {
                id:margin
                screen:output.modelData
                anchors {left:true;right:true;top:true;bottom:true}
                exclusionMode:ExclusionMode.Ignore
                WlrLayershell.layer:WlrLayer.Bottom
                WlrLayershell.namespace:"westlands-inlay"
                WlrLayershell.keyboardFocus:WlrKeyboardFocus.None
                mask:Region {width:0;height:0}
                color:"transparent"
                readonly property bool fitted:world.showStars && world.live && chain.atHome && world.showWork && world.canHold &&
                    world.current>=1 && world.current<=10 &&
                    !wing.full && !world.atDesk && !world.tray.showing &&
                    !world.stopping && output.modelData.width>=640 && output.modelData.height>=380
                visible:fitted
                Loader {
                    anchors.fill:parent
                    active:margin.fitted
                    property var book:world
                    property string face:faceFont.name
                    property real clearance:chain.visible?chain.implicitWidth:0
                    source:"file://"+world.project+"/desktop/Rail.qml"
                }
            }
            PanelWindow {
                id:chain
                screen:output.modelData
                // The ten stars are set below all normal clients. The input
                // region ends at the existing gap and reserves no new space.
                anchors.bottom:true
                exclusionMode:ExclusionMode.Ignore
                WlrLayershell.layer:WlrLayer.Bottom
                WlrLayershell.namespace:"westlands-stars"
                WlrLayershell.keyboardFocus:WlrKeyboardFocus.None
                color:"transparent"
                readonly property real pitch:Math.floor(Math.min(51,(screen.width-124)/10))
                implicitWidth:Math.round(pitch*10+92)
                implicitHeight:13
                mask:Region {x:46;y:0;width:Math.round(chain.pitch*10);height:13}
                readonly property bool atHome:Hyprland.monitorFor(output.modelData)?.activeWorkspace?.id===world.current
                visible:world.showStars && world.live && atHome && !wing.full && !world.atDesk &&
                    world.showWork &&
                    world.current>=1 && world.current<=10 && pitch>=25
                property int hovered:-1
                property int detail:-1
                property var captured:null
                property bool carrying:false
                onVisibleChanged:if(!visible)fold()
                function fold(){
                    waitForReader.stop()
                    detail=-1
                    hovered=-1
                    captured=null
                    carrying=false
                }
                function aim(n){
                    if(n===hovered)return
                    hovered=n
                    if(n<0 || (!world.hints && !carrying)){waitForReader.stop();detail=-1}
                    else if(detail>=0 || carrying)detail=n
                    else waitForReader.restart()
                }
                function act(n,right,drop){
                    const target=captured
                    if(n<0 || n>=10 || n!==hovered || !visible || world.hiddenForLock){fold();return}
                    const town=n+1
                    if(!drop && (right || town===world.current)){
                        fold()
                        world.chapter("roads")
                        world.fromStudy="roads"
                        world.inspectRequested(n)
                    }else if(drop){
                        carrying=false
                        captured=null
                        if(!target || target!==world.foreground || town===world.current ||
                                !world.windows.includes(target))return
                        const top=Hyprland.toplevels.values.find(w=>w.wayland===target)
                        const address=String(top?.address??"")
                        if(top?.workspace?.id!==world.current || top.lastIpcObject?.pinned ||
                                !/^(0x)?[a-f0-9]+$/i.test(address))return
                        const hex=address.startsWith("0x")?address:"0x"+address
                        Hyprland.dispatch('hl.dsp.window.move({ workspace = "'+town+'", window = "address:'+hex+'", follow = false })')
                        world.tell("navigation")
                    }else if(town!==world.current){fold();world.go(town)}
                }
                Connections {
                    target:world
                    function onCurrentChanged(){chain.fold()}
                    function onHintsChanged(){chain.fold()}
                }
                Timer {
                    id:waitForReader;interval:380
                    onTriggered:if(chain.visible && world.hints)chain.detail=chain.hovered
                }
                Loader {
                    id:braid
                    anchors.fill:parent
                    active:chain.visible
                    property var book:world
                    property var strip:chain
                    source:"file://"+world.project+"/desktop/Starband.qml"
                }
            }
            PanelWindow {
                id:plate
                screen:output.modelData
                anchors.bottom:true
                implicitHeight:174
                implicitWidth:Math.min(output.modelData.width,1024)
                exclusionMode:ExclusionMode.Ignore
                visible:chain.visible && chain.detail>=0
                WlrLayershell.layer:WlrLayer.Top
                WlrLayershell.namespace:"westlands-nameplate"
                WlrLayershell.keyboardFocus:WlrKeyboardFocus.None
                mask:Region {width:0;height:0}
                color:"transparent"
                Loader {
                    anchors.fill:parent
                    active:plate.visible
                    property var book:world
                    property var strip:chain
                    property string face:faceFont.name
                    property string letters:body.name
                    source:"file://"+world.project+"/desktop/Nameplate.qml"
                }
            }
            PanelWindow {
                id:wing
                screen:output.modelData
                anchors.left:true
                readonly property bool full:(Hyprland.monitorFor(output.modelData)?.activeWorkspace?.toplevels.values??[]).some(t=>t?.wayland?.fullscreen || t?.lastIpcObject?.fullscreen>0)
                readonly property real ratio:Math.min(1,(screen?.height??552)/552,(screen?.width??714)/714)
                readonly property real h:Math.round(504*ratio)
                readonly property real w:Math.round(336*ratio)
                property bool opened:false
                property bool manualClose:false
                onVisibleChanged:if(!visible)fold()
                visible:!world.hiddenForLock && !world.council && !full
                implicitWidth:opened?w+11:14
                // Keep the top edge stationary. A click without pointer motion
                // still has the old *local* coordinates on some compositors.
                implicitHeight:h
                mask:Region {
                    y:wing.opened?0:Math.floor((wing.height-98)*.5)
                    width:wing.width
                    height:wing.opened?wing.height:98
                }
                exclusionMode:ExclusionMode.Ignore
                WlrLayershell.namespace:"west-gate"
                WlrLayershell.layer:WlrLayer.Top
                WlrLayershell.keyboardFocus:WlrKeyboardFocus.None
                color:"transparent"
                function fold(){
                    dwell.stop()
                    depart.stop()
                    opened=false
                }
                function openCard(){
                    if(!visible || world.council || world.hiddenForLock)return
                    opened=true
                    depart.restart()
                    world.requestNotices()
                    lantern.request("look")
                    usage.running=true
                }
                Connections {
                    target:world
                    function onCurrentChanged(){wing.fold()}
                    function onHiddenForLockChanged(){wing.fold()}
                    function onCouncilChanged(){wing.fold()}
                }
                Item {
                    anchors.fill:parent
                    HoverHandler {
                        id:presence
                        onHoveredChanged:if(hovered)depart.stop();else if(wing.opened)depart.restart()
                    }
                    Timer {id:dwell;interval:486;onTriggered:if(gate.containsMouse && !gate.pressed && !wing.manualClose)wing.openCard()}
                    Timer {id:rearm;interval:175;onTriggered:if(!gate.containsMouse)wing.manualClose=false}
                    Timer {id:depart;interval:267;onTriggered:if(!presence.hovered && !gate.containsMouse)wing.fold()}
                    Loader {
                        id:pocket
                        property var book:world
                        property string face:faceFont.name
                        property string letters:body.name
                        function dismiss(){wing.fold()}
                        active:wing.opened
                        x:10
                        width:336;height:504;scale:wing.ratio
                        transformOrigin:Item.TopLeft
                        source:"file://"+world.project+"/desktop/Bookmark.qml"
                        onStatusChanged:if(status===Loader.Error){wing.fold();world.chapter("council")}
                    }
                    Item {
                        anchors.left:parent.left;anchors.verticalCenter:parent.verticalCenter
                        width:14;height:98
                        Repeater {
                            model:2
                            Item {
                                required property int index
                                x:2;y:index?59:4;width:10;height:35
                                Rectangle {x:4;y:0;width:2;height:35;color:"#aa221405"}
                                Rectangle {x:4;y:1;width:1;height:33;color:"#e4c589"}
                                Rectangle {x:3;y:index?25:7;width:4;height:4;rotation:45;color:"#c2924f";border.color:"#edcf90"}
                            }
                        }
                        Rectangle {
                            anchors.centerIn:parent;width:10;height:16;rotation:45;radius:4
                            color:"#a37a41";border.color:"#392616"
                        }
                        Rectangle {
                            id:gemstone
                            anchors.centerIn:parent;width:gate.containsMouse?9:7;height:width;rotation:45
                            color:world.needsHelp&&!world.quiet?"#ff6837":world.letters>0&&!world.quiet?"#ffba5c":"#1f5855"
                            border.color:world.gold
                            SequentialAnimation on scale {
                                running:wing.visible && world.needsHelp && !world.quiet && !world.still
                                loops:Animation.Infinite
                                NumberAnimation{to:1.51;duration:861;easing.type:Easing.InOutSine}
                                NumberAnimation{to:1.;duration:900;easing.type:Easing.InOutSine}
                                onStopped:gemstone.scale=1.
                            }
                        }
                        MouseArea {
                            id:gate;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor
                            acceptedButtons:Qt.LeftButton|Qt.RightButton
                            onEntered:{
                                rearm.stop()
                                if(!wing.opened && !wing.manualClose && world.hints)dwell.restart()
                            }
                            onExited:{dwell.stop();rearm.restart()}
                            onPressed:dwell.stop()
                            onClicked:mouse=>{
                                if(mouse.button===Qt.RightButton){
                                    if(wing.opened){
                                        wing.manualClose=true
                                        wing.fold()
                                    }else wing.openCard()
                                }else world.chapter(world.needsHelp&&!world.quiet?"istari":"council")
                            }
                        }
                    }
                }
            }
        }
    }
    PanelWindow {
        id: map
        // Keep a tiny input-free surface while closed so the next shortcut
        // doesn't have to create a native window or load new fonts.
        visible:!world.hiddenForLock
        // Commit keyboard interactivity to the existing one-pixel surface
        // before asking the compositor to allocate a full-size buffer.
        property bool spread:false
        Connections {target:world;function onCouncilChanged(){if(!world.council)map.spread=false}}
        // Large sheet allocation can hold the event loop on a cold GPU.
        // Keep the one-pixel listener until the keyboard request is sent.
        Timer {interval:21;running:world.council && !world.yielding;onTriggered:map.spread=world.council}
        // Crossing from an empty study into Files. Keep the engraving
        // in this same surface while the client starts. No visible or
        // invisible control receives a key or pointer event here.
        readonly property bool crossing:!spread && !world.council && !world.hiddenForLock &&
            !world.realWindows && world.live && !!world.ws && world.current>0 &&
            handoff.volume===world.current && handoff.running && archiveGate.status===Image.Ready
        implicitWidth: spread || crossing?(screen?.width??1):1
        implicitHeight: spread || crossing?(screen?.height??1):1
        Rectangle {
            id:inkCrossing
            anchors.fill:parent;visible:map.crossing;color:"#0c191b"
            opacity:1
            Image {
                id:archiveGate
                anchors {right:parent.right;bottom:parent.bottom;rightMargin:16;bottomMargin:16}
                width:Math.max(1,parent.width-231)
                height:Math.max(1,Math.min(parent.height-93,width*1.16))
                fillMode:Image.PreserveAspectCrop;clip:true
                horizontalAlignment:Image.AlignRight;verticalAlignment:Image.AlignBottom
                asynchronous:true;mipmap:true
                source:!world.hiddenForLock && !world.realWindows &&
                       ((world.council && world.page==="archives") || (handoff.running && handoff.volume>0))?
                       "file://"+world.project+"/art/archive-door.png":""
                opacity:.41
            }
            onVisibleChanged:{
                arrive.stop()
                opacity=1
                if(visible && world.turnPages && !world.still)arrive.start()
            }
            NumberAnimation {id:arrive;target:inkCrossing;property:"opacity";from:.21;to:1;duration:147;easing.type:Easing.OutCubic}
        }
        // While this card is open the same piece of brass can dismiss
        // it. Keep the actual button underneath the pointer. Otherwise
        // a stationary pointer can stay assigned to the shrinking sheet
        // until the next motion, dropping the next press on the clasp.
        readonly property rect topButton:world.crown(width,height)
        readonly property bool overStand:spread && openedLeaf && world.fromClasp &&
            world.hasClasp && world.aloneAtDesk && width>height*1.49
        // As the reader places a page, let both pointer and sight pass
        // through the departing sheet. Keep it alive until the helper
        // confirms the placement so an error can be shown in place.
        // Let the first single window through on the same release as its
        // keyboard. A pausing helper can still return its error to this sheet.
        readonly property bool writingHere:world.onSite && world.deskVisible && deskHelper.passing &&
            ["write","shell","attach"].includes(world.requested) && !world.deskProblem
        readonly property bool settingDown:writingHere || (openedLeaf && deskHelper.passing && world.requested==="pair" && !world.deskProblem)
        mask:Region{
            width:map.spread && !map.settingDown?map.width:0
            height:map.spread && !map.settingDown?map.height:0
            Region {
                intersection:Intersection.Subtract
                x:map.topButton.x;y:map.topButton.y
                width:map.overStand?map.topButton.width:0
                height:map.overStand?map.topButton.height:0
            }
        }
        screen: Quickshell.screens.find(s=>s.name===Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
        anchors {left:true;top:true}
        exclusionMode:ExclusionMode.Ignore
        WlrLayershell.layer:WlrLayer.Overlay
        WlrLayershell.namespace:"westlands-council"
        WlrLayershell.keyboardFocus:world.council && !selection.running && !deskHelper.passing && (world.bookHadRoom || world.viewState==="covered") &&
            !world.yielding ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        readonly property bool openedLeaf:world.pairing && world.deskVisible && reference.status===Loader.Ready
        color:settingDown?"transparent":leaf.archivePage && spread?"#65120804":openedLeaf || leaf.folded || leaf.standPage || leaf.clippings || leaf.weatherPage || leaf.lanternPage?"#200e0805":spread && !world.directDesk?"#c2070a0b":world.council?"#01070a0b":"transparent"
        MouseArea {anchors.fill:parent; onClicked:world.council=false}
        // The launcher can take another moment after the stand has
        // arrived. Keep its way out visible until the editor has the seat.
        Text {
            visible:map.spread && world.directDesk && !deskHelper.passing && world.deskWaiting && pendingHint.onDesk
            Timer {
                id:pendingHint
                property bool onDesk:false
                running:world.directDesk && !onDesk
                interval:920
                onTriggered:onDesk=true
            }
            Connections {target:world;function onDirectDeskChanged(){if(!world.directDesk)pendingHint.onDesk=false}}
            readonly property var area:world.deskLayout.length===4?world.deskLayout:[0,1040,10000,6600]
            x:parent.width*(area[0]+area[2]*.5)/10000-width*.5
            y:parent.height*(area[1]+area[3]+460)/10000-height*.5
            font.family:body.name
            font.pixelSize:Math.max(12,Math.min(23,parent.height*.024))
            text:"Esc  ·  Return"
            color:"#f2dca7"
            style:Text.Outline
            styleColor:"#200e06"
        }
        // Keep the glyphs, art and layout prepared out of frame. A closed
        // book has neither a keyboard nor a pointer region on this seat.
        Folio {
            id:leaf
            readonly property bool holdsSeat:Window.active
            onHoldsSeatChanged:{
                // The Council can open above an app before the room is visible.
                // When moving the last app off this workspace, keep this same
                // seat. Relinquishing it briefly lets Hyprland follow the app.
                if(holdsSeat){
                    if(world.council && world.viewState==="covered")world.bookHadRoom=true
                }else {
                    if(deskHelper?.passing)Qt.callLater(deskHelper.passSeat)
                    if(selection?.running)Qt.callLater(selection.release)
                }
            }
            width:1672;height:941
            canFold:(map.screen?.height??0)>=680 && (map.screen?.width??0)>=975
            spread:map.spread
            opacity:map.writingHere?0:1
            x:map.spread && !world.directDesk && !map.openedLeaf && !folded?(map.width-width)*.5:-(width*3)
            y:(map.height-height)*.5
            scale:Math.min((map.screen?.width??1)/width,(map.screen?.height??1)/height,1.8)
            world:worldRef
            face:faceFont.name
            bodyFace:body.name
        }
        Loader {
            id:reference
            anchors.fill:parent
            property var reader:worldRef
            property bool fromDesk:leaf.beside && !world.fromClasp
            property var handbook:leaf
            property string headings:faceFont.name
            property string lettering:body.name
            active:world.deskVisible && world.pairing
            visible:map.openedLeaf && map.spread
            opacity:map.settingDown?0:1
            Behavior on opacity {
                enabled:map.settingDown && world.turnPages && !world.still
                NumberAnimation {duration:108;easing.type:Easing.OutQuad}
            }
            source:"file://"+world.project+"/desktop/Reference.qml"
        }
    }
}
