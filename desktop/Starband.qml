import QtQuick

// A gold vine between the points. One coat for the shadow and one for the
// bright edge. Canvas repaints on a change of state, never on a clock.
Item {
    id:band
    readonly property var host:parent
    readonly property var world:host.book
    readonly property var strip:host.strip
    readonly property int place:world.current
    readonly property bool moving:strip.carrying
    onMovingChanged:if(engraving)engraving.requestPaint()
    readonly property int selected:strip.hovered
    readonly property int urgent:world.callsForHelp
    readonly property string rooms:world.townSummary
    onPlaceChanged:if(engraving)engraving.requestPaint()
    onSelectedChanged:if(engraving)engraving.requestPaint()
    onUrgentChanged:if(engraving)engraving.requestPaint()
    onRoomsChanged:if(engraving)engraving.requestPaint()
    Canvas {
        id:engraving
        anchors.fill:parent
        onPaint:{
            const c=getContext("2d")
            c.reset()
            const gap=band.strip.pitch
            const count=band.rooms.split(" ").slice(2).map(Number)
            const ink="#100d0a"
            const high="#f7de97"
            const bronze="#966433"
            const gold="#c6954c"
            const a=width*.5-4.5*gap
            c.translate(0,6.5)
            c.lineCap="round"
            function fill(color){c.fillStyle=color;c.fill()}
            function rule(color,w){c.strokeStyle=color;c.lineWidth=w;c.stroke()}
            function petal(len,h){
                c.beginPath();c.moveTo(0,0)
                c.bezierCurveTo(.36*len,-h,.64*len,-h,len,0)
                c.bezierCurveTo(.62*len,h,.37*len,h,0,0)
                c.closePath()
            }
            function diamond(w,h){
                c.beginPath();c.moveTo(-w,0);c.lineTo(0,-h)
                c.lineTo(w,0);c.lineTo(0,h);c.closePath()
            }
            function tendril(x,span,s){
                c.beginPath();c.moveTo(x,0)
                c.bezierCurveTo(x+span*.371,s*11,x+span*.629,-s*11,x+span,0)
            }
            c.beginPath();c.moveTo(18,0);c.lineTo(width-18,0)
            rule(ink,4.5);rule("#54341c",2.6);rule("#ab8044",.94)
            for(let j=0;j<9;j++){
                const x=a+j*gap
                for(const sign of [-1,1]){
                    tendril(x,gap,sign);rule(ink,3.4);rule(sign>0?bronze:gold,1.2)
                }
                c.save()
                c.translate(x+gap*.5,0)
                diamond(j===4?6.3:3.8,j===4?4.4:1.9)
                fill(j===4?"#8d421d":bronze);rule(gold,.76)
                if(j===4){diamond(2.35,2.9);fill(high)}
                c.restore()
            }
            for(const side of [-1,1]){
                c.save()
                c.translate(side<0?a:a+9*gap,0);c.scale(side,1)
                for(const sign of [-1,1]){
                    c.save();c.translate(6,0);c.rotate(sign*.103)
                    petal(28,2.8);fill("#573318");rule(gold,.91)
                    c.restore()
                    c.save();c.translate(37,0);c.rotate(sign*.162)
                    petal(21,1.9);fill(bronze);rule("#e2b173",.74)
                    c.restore()
                }
                c.translate(59,0);diamond(6,2.3);fill(gold)
                c.restore()
            }
            if(band.moving && band.selected>=0){
                c.beginPath();c.moveTo(a+(band.place-1)*gap,0);c.lineTo(a+band.selected*gap,0)
                rule("#e18e49",3.7);rule("#fff1b7",1.8)
            }
            for(let j=0;j<10;j++){
                c.save()
                c.translate(a+j*gap,0)
                const here=band.place===j+1, over=band.selected===j
                const help=(band.urgent&(1<<j))!==0
                const busy=count[j]>0
                if(here || over || help){
                    const glow=c.createRadialGradient(0,0,0,0,0,13)
                    glow.addColorStop(0,help?"#e45110":over?"#fff4c2":"#efa030")
                    glow.addColorStop(1,"rgba(0,0,0,0)")
                    c.fillStyle=glow;c.fillRect(-13,-6.5,26,13)
                }
                const x=over||here||help?11:busy?7.7:5.
                const y=over||here||help?6:busy?4.7:3.1
                diamond(x,y);fill("#211919");rule(ink,2.8);rule(here||over?high:gold,1.12)
                diamond(x*.69,y*.77)
                fill(help?"#fc6026":over?"#ffefbd":here?"#efaa31":busy?"#208d81":"#29251c")
                if(here || busy || over || help){
                    c.beginPath()
                    c.moveTo(-x*.63,0);c.lineTo(-1,-.89);c.lineTo(0,-y*.75);c.lineTo(.97,-.89)
                    c.lineTo(x*.63,0);c.lineTo(.97,.68);c.lineTo(0,y*.75);c.lineTo(-.83,.68);c.closePath()
                    fill(over||help?"#fff7d7":here?"#ffedaa":"#88eee2")
                }
                c.restore()
            }
        }
    }
    MouseArea {
        anchors.fill:parent
        acceptedButtons:Qt.LeftButton|Qt.RightButton
        cursorShape:band.strip.carrying?Qt.ClosedHandCursor:Qt.PointingHandCursor
        hoverEnabled:true
        property int first:-1
        property bool away:false
        function number(x){
            const n=Math.floor((x-46)/band.strip.pitch)
            return n>=0 && n<10?n:-1
        }
        function moveToPoint(x,y){
            const n=y>=0 && y<height?number(x):-1
            if(pressed && n!==first)away=true
            if(away && first+1===band.place && !!band.strip.captured)
                band.strip.carrying=true
            band.strip.aim(n)
        }
        onEntered:moveToPoint(mouseX,mouseY)
        onPositionChanged:e=>moveToPoint(e.x,e.y)
        onExited:if(pressed)band.strip.aim(-1);else band.strip.fold()
        onPressed:e=>{
            first=number(e.x)
            away=false
            band.strip.aim(first)
            band.strip.captured=e.button===Qt.LeftButton && first+1===band.place?band.world.foreground:null
        }
        onCanceled:{first=-1;band.strip.fold()}
        onReleased:e=>{
            const n=e.y>=0 && e.y<height?number(e.x):-1
            const drop=band.strip.carrying && first+1===band.place && n!==first
            const click=n===first && !away
            first=-1
            away=false
            if(drop || click)band.strip.act(n,e.button===Qt.RightButton,drop)
            else band.strip.fold()
        }
    }
}
