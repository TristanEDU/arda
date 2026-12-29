#version 300 es
precision highp float;
uniform sampler2D plate;
uniform highp sampler2DShadow occlusion;
in vec3 shadow;
uniform vec4 phase,clockwork,lens,dolly,stage;
in vec3 local,world,slope;
in vec2 uv;
in float life;
flat in int kind;
layout(location=0) out vec4 color;

const vec3 moon=vec3(.63,.854,1.), amber=vec3(1.,.56,.20);
float sq(float x){return x*x;}
float bell(float x){return exp(-x*x);}
float grain(vec2 p){
    vec3 q=fract(vec3(p.xyx)*vec3(.1031,.11369,.13787));
    q+=dot(q,q.yzx+19.19);
    return fract((q.x+q.y)*q.z);
}
vec3 safe(vec3 v){return v*inversesqrt(dot(v,v)+.0000001);}
float glint(float x,float sharp){return pow(max(0.,x),sharp);}

float shade(){
    float extent=max(abs(shadow.x-.5),abs(shadow.y-.5));
    if(extent>=.499)return 1.;
    vec3 p=shadow;
    p.z-=.004;
    vec2 o=vec2(.00092,.00055);
    float pc=texture(occlusion,p+vec3(o,0.))+texture(occlusion,p-vec3(o,0.))+
             texture(occlusion,p+vec3(-o.y,o.x,0.))+texture(occlusion,p+vec3(o.y,-o.x,0.));
    return mix(.25*pc,1.,smoothstep(.426,.5,extent));
}
vec3 masonry(){
    vec4 tex=texture(plate,uv);
    vec2 p=uv*vec2(1672.,941.);
    float t=phase.x, u=phase.y;
    float fire=sin(t*11.54)+.61*sin(t*19.31+1.)+.44*sin(t*7.9);
    float oak=clockwork.w;
    vec2 v=vec2(abs(p.x-836.),p.y);
    vec2 lamp=mix(vec2(715.,687.),vec2(751.,409.),oak);
    float a=length((v-lamp)*vec2(.9,.78));
    vec3 c=tex.rgb;
    // Broken moonlight moves across both the wall and the tree trunks
    // before the lock begins. It catches the old silver especially well.
    float high=p.x+.33*p.y+47.*sin(.015*p.y+sin(t*.36));
    float beam=bell((high-815.-633.*sin(.32*t-.72))/296.);
    float lace=.71+.19*sin(high*.032-t*.37)+.12*sin(.012*p.x+.009*p.y);
    float bore=beam*lace*phase.z;
    c+=moon*bore*(.019+.131*c);
    c+=amber*(.052*fire*bell(a/103.)+.13*fire*bell(a/29.))*c.r;
    if(kind==0){
        // Convective tongues rising behind the iron rim. Advect the
        // emissive gas upward at different rates on the two braziers.
        if(oak<.5 && abs(v.x-715.)<48. && v.y>616. && v.y<702.){
            float top=701.-v.y;
            float dt=t+step(836.,p.x)*3.44;
            float gas=0.;
            for(int i=0;i<5;i++){
                float id=float(i), f=id*10.14+dt*(4.+.6*id);
                float plume=top*.098-f;
                float reach=28.+10.*sin(id*8.)+13.*sin(f)+7.*cos(f*1.73)+6.*sin(plume);
                float height=top/max(4.,reach);
                float bend=sin(plume+id)*3.5+sin(plume*2.+id)*1.5;
                float axis=v.x-715.+(2.-id)*7.+bend*min(1.,height);
                float air=smoothstep(.02,.34,c.r);
                gas+=bell(axis/max(1.1,7.-height*4.))*(1.-smoothstep(.52,1.25,height))*air;
            }
            c+=vec3(1.,.64,.16)*min(1.,gas)*.51;
        }
        c+=vec3(.105,.052,.025)*bell((v.x-lamp.x)/51.)*smoothstep(860.,941.,v.y)*fire;
        return c;
    }
    // The chased metal is displaced and has its own anisotropic travelling
    // reflection. A wave starts in the roots and converges over the keystone.
    float y=p.y, x=abs(p.x-836.);
    vec3 luma=vec3(.26,.62,.12);
    vec2 px=vec2(1./1672.,1./941.);
    vec2 grad=vec2(dot(texture(plate,uv+vec2(px.x,0.)).rgb-c,luma),
                   dot(texture(plate,uv+vec2(0.,px.y)).rgb-c,luma));
    float value=dot(c,luma), inlay=smoothstep(.25,.69,value)*smoothstep(.14,.6,tex.a+.16*value);
    float path=y+.20*(x-230.)+18.*sin(.011*y+.015*x)+19.*sin(x*.042);
    float crest=abs(fract((path-1050.+153.*t)/1220.+.5)-.5)*1220.;
    float relay=phase.z*(bell(crest/108.)+.35*bell(crest/21.));
    float spark=pow(max(0.,sin(x*.113+y*.079+t*.81)+.31)*.76,8.);
    float rush=bell((u-.25-.00067*length(v-vec2(0.,461.)))*5.);
    float silver=dot(safe(vec3(grad*3.,1)),safe(vec3(1.1*sin(t*.91),.88,1)));
    float shine=(.07+.11*phase.z+.78*relay+.57*rush)*inlay;
    c+=(.73*moon+.21)*shine*(.56+.44*max(0.,silver)+1.46*spark)*(1.-smoothstep(.41,1.,value));
    c+=max(0.,.21*relay+.12*rush)*tex.a*moon;
    // Light finds the gap at the instant the bars come clear. Neither
    // leaf becomes transparent until the real rotation begins.
    float seam=smoothstep(1.09,1.68,stage.x)*(1.-smoothstep(1.91,2.42,stage.x));
    float lamplight=bell((p.y-567.)/270.);
    c+=mix(moon,amber,.32*lamplight)*seam*(.26*bell(v.x/2.3)+.072*bell(v.x/28.));
    // Soft contact between the mounting plate, the saddles and the skin.
    float r=length(local.xy-vec2(0.,lens.w));
    float socket=1.-smoothstep(161.,184.,r);
    float bolts=(1.-smoothstep(12.,35.,abs(abs(local.y-lens.w+5.)-171.)))*(1.-smoothstep(95.,138.,v.x));
    c*=(1.-.47*max(socket,bolts))*(.41+.59*shade());
    c+=moon*(.06+.34*rush)*bell((r-171.)/28.);
    c+=moon*pow(max(0.,value-.48),2.)*(.42+.4*sin(.012*x+.018*y+2.*t))*smoothstep(660.,845.,941.-y);
    float facing=clamp(dot(slope,safe(vec3(dolly.xy,lens.z)-world)),0.,1.);
    c*=.54+.46*smoothstep(.0,.94,facing);
    c+=moon*(.052+.145*inlay)*sq(1.-facing);
    return c;
}
vec3 metal(){
    if(kind==2){
        float s=uv.y;
        float l=sin(uv.x*.071)*.5+.5;
        float stepEdge=bell((s-.17)/.014)+bell((s-.21)/.022)+bell((s-.73)/.025);
        vec3 stone=vec3(.112,.137,.146)+.05*grain(floor(uv*vec2(.88,174.)))+l*.028;
        return stone*(.31+.58*sq(sin(s*4.1))+.48*stepEdge);
    }
    float t=phase.x;
    // Soft room reflections on the high points, blue-black fretting in the recesses.
    vec3 tool=texture(plate,fract((local.xy+vec2(506.,341.))*vec2(.00087,.00107))).rgb;
    float seed=grain(floor((local.xy+local.zz*vec2(.28,.92))*1.52));
    float wear=grain(floor(local.xy*.24+local.zz));
    vec3 n=safe(slope);
    vec3 view=safe(vec3(dolly.xy,lens.z)-world);
    if(dot(n,view)<0.)n=-n;
    n=safe(n+vec3(seed-.5,wear-.5,seed*wear-.22)*.136+(tool-.21)*.18);
    vec3 r=reflect(-view,n);
    float rim=pow(max(.0,1.-dot(n,view)),3.);
    float a=.36*sin(t*.59);
    vec3 high=safe(vec3(-.46+a,.91,.51)),low=safe(vec3(.66,-.4,.33));
    // A moonlit clerestory, dark ribs, warm sconces and a narrow reflected
    // slash of sky rotate across each bevel, with a different response per alloy.
    float sun=glint(dot(r,high),28.)+glint(dot(r,vec3(-high.x,high.y,high.z)),64.);
    float lamp=glint(dot(r,low),18.)+glint(dot(r,vec3(-low.x,low.y,low.z)),42.);
    float lancet=bell((r.x+.37*r.y-a-.20)*9.)*smoothstep(-.11,.96,r.z);
    float spec=glint(dot(safe(high+view),n),17.);
    float bevel=.55+.43*dot(n,high)+.26*dot(n,low);
    vec3 scene=textureLod(plate,r.xy*vec2(.45,-.45)+.5,3.5).rgb;
    vec3 env=vec3(.12,.14,.16)+scene*(.81+.34*r.y)+(.085+.17*r.y)*moon+amber*(.074+.13*abs(r.x)-.08*r.y);
    env+=1.56*lancet*moon+(sun*3.8+spec*.67+rim*.85)*moon+amber*lamp*2.63;
    vec3 base=vec3(.18,.197,.205);float polish=.49;
    if(kind==4){base=vec3(.395,.32,.259);polish=.68;}
    if(kind==5){base=vec3(.83,.692,.496);polish=.92;}
    if(kind==6){base=vec3(.77,.853,.87);polish=1.;}
    if(kind==7){base=vec3(.068,.122,.167);polish=.55;}
    if(kind==10){base=vec3(.69,.526,.317);polish=.87;}
    if(kind==12){base=vec3(.058,.048,.036);polish=.17;}
    float heat=phase.z*(.78+.22*sin(2.5*t));
    float burst=bell((phase.y-.28)/.175);
    if(kind==8)return moon*(.80+.37*heat+burst);
    if(kind==9||kind==11){
        float glow=kind==9?.56:.115;
        return moon*(glow*(.68+.56*heat)+.31*burst)+env*.21;
    }
    float light=smoothstep(-152.,138.,local.y);
    float gleam=bell((world.x+.24*world.y-195.*sin(.73*t))*.026);
    float edge=glint(dot(n,view),4.);
    float sweep=gleam*(.32+.54*heat)+burst*.43;
    float patina=.64+.28*wear+.21*seed+tool.r*.44;
    vec3 mass=base*(bevel*.52+.22+.13*light)*patina;
    vec3 reflected=base*env*polish;
    vec3 c=(mass*.58+reflected*.72)*patina+moon*(sweep*.4+spec*.12)*polish*(1.13-edge*.69);
    float ao=shade();
    c*=mix(.33,1.,ao)*(.78+.27*light);
    c+=vec3(.024,.033,.043)+tool*.07;
    if(kind==5)c+=vec3(.062,.049,.034)*ao;
    if(kind==6)c+=moon*.11*ao;
    // The three rows of cuts take light on the meridian as the rings
    // find their detents. A glint follows the two withdrawing pins.
    float meridian=bell(world.x/4.6)*bell((abs(world.y-lens.w)-112.)/50.);
    c+=moon*meridian*smoothstep(.12,.34,phase.y)*(1.-smoothstep(.4,.66,phase.y))*.79;
    c+=moon*bell((abs(world.y-lens.w)-171.)/8.)*bell((world.x*sign(world.y)-clockwork.z*101.)/21.)*
       smoothstep(.24,.37,phase.y)*(1.-smoothstep(.47,.63,phase.y))*.67;
    if(kind==7)c+=moon*glint(dot(r,high),11.)*.06;
    if(kind==3)c*=.73;
    c=mix(c,1.-.18*exp((.82-c)*4.),smoothstep(.75,1.1,c));
    return c;
}
// The light in the passage is two pools of oil light and a cool source
// through the far opening. All joints, gilding and reflections have a
// position in that space. The eye walks past them in either direction.
float lineAt(float x,float pitch){
    float k=abs(fract(x/pitch+.5)-.5)*pitch;
    return 1.-smoothstep(.34,1.5+fwidth(x)*.36,k);
}
vec3 passage(){
    vec3 p=world;
    vec3 v=safe(vec3(dolly.xy,lens.z)-p);
    vec3 n=safe(slope);
    if(dot(n,v)<0.)n=-n;
    vec3 q=vec3(abs(p.x),p.y,p.z);
    vec3 L=q-vec3(566.,-31.,-592.);
    float w=1.+.065*sin(9.7*phase.x+sign(p.x))+.041*sin(11.36*phase.x);
    float d=length(L);
    float lamp=w/(1.+.000032*d*d);
    float flute=sin(phase.x*.65+p.x*.011);
    vec2 st=p.xy+vec2(.31,.71)*p.z;
    if(kind==19)st=vec2(p.x,-p.z);
    if(kind==24)st=vec2(p.z,p.y);
    // Keep the strata aligned with the world, including across the
    // returns. Two scales of the actual jamb give the nearby blocks an
    // eroded grain below the broad bedding lines.
    vec2 a=st*vec2(.0036,.0027);
    vec2 b=mat2(.56,-.83,.83,.56)*a*3.21;
    a=.5-abs(fract(a)-.5);
    b=.5-abs(fract(b)-.5);
    vec3 quarry=texture(plate,vec2(.022,.27)+a*vec2(.126,.48)).rgb;
    vec3 striae=texture(plate,vec2(.03,.312)+b*vec2(.14,.352)).rgb;
    float sand=grain(floor(st*1.13));
    float fleck=grain(floor(st*.413));
    float grit=dot(quarry+.35*striae,vec3(.32,.53,.15));
    float chips=clamp(grit*.54+.16*fleck+.16*sand,.0,.63);
    n=safe(n+vec3(dFdx(grit),dFdy(grit),.0)*.27+.042*(vec3(sand,fleck,grit)-.42));
    vec3 h=reflect(-v,n);
    float facing=abs(dot(n,v));
    float pale=.12+.11*max(0.,n.y)+.11*facing+.03*flute;
    float slab=floor((st.y+32.)/138.);
    float blocks=lineAt(st.y+32.,138.);
    blocks=max(blocks,lineAt(st.x+356.*fract(slab*.5),296.));
    vec3 rock=vec3(.101,.134,.166)*(.50+1.06*grit+.095*sand+.105*fleck);
    vec3 fire=vec3(1.,.447,.135);
    vec3 metal=vec3(.79,.515,.20);
    float gilded=kind==22?.71:(kind==23?1.:(kind==27?1.:0.));
    float glint=pow(clamp(dot(h,safe(vec3(-.38,.78,-.43))),0.,1.),16.);
    if(kind==23){
        // Amber panes, dark crown, an inner blue wick and a ragged tongue.
        float y=(L.y+33.)/65.;
        float x=dot(L.xz,safe(vec3(v.z,0.,-v.x*sign(p.x))).xz);
        float heat=sin(9.5*phase.x+sign(p.x))+.41*sin(22.1*phase.x);
        x+=y*(4.*heat+3.*sin(phase.x*7.1-y*6.3));
        float foot=bell((y+.02)*12.)*bell(x/8.);
        float flame=bell(x/max(1.,7.-5.*y))*bell((y-.29)/(.34+.012*heat));
        float core=bell((y-.16)/.49)*bell(x/18.);
        float pane=smoothstep(.05,.91,facing);
        float glass=(.32+.64*pane)*(.67+.28*fleck+.19*striae.r);
        vec3 c=vec3(.39,.107,.027)*glass;
        c+=fire*glass*(.16+1.14*core)*w;
        c+=vec3(1.,.86,.51)*flame*1.31;
        c+=moon*(foot*.53+.34*pow(1.-facing,5.));
        return c*(1.-.51*smoothstep(32.,50.,abs(L.y)));
    }
    if(kind==28){
        float rim=pow(1.-min(facing,1.),4.);
        float spec=pow(max(0.,dot(h,safe(-L))),13.);
        vec3 body=vec3(.224,.168,.108)*(.56+1.24*chips)*(1.-.28*n.y);
        body+=vec3(.026,.088,.093)*smoothstep(.80,.972,fleck);
        body+=fire*lamp*(.05+.24*max(0.,dot(n,safe(-L)))+.59*spec);
        return body+moon*(.17*rim+.11*glint);
    }
    float edgeLight=pow(1.-clamp(facing,0.,1.),2.);
    if(kind==19){
        vec2 xy=vec2(p.x,-p.z);
        float join=max(lineAt(xy.y+6.,151.),lineAt(xy.x+142.*fract(floor((xy.y+6.)/151.)*.5),284.));
        float panel=smoothstep(10.,187.,xy.y)*(1.-smoothstep(545.,747.,xy.y));
        float a=abs(xy.x);
        float border=abs(a-359.);
        float line=max(bell((border-15.)*.81),bell((border-24.)*.62));
        float cord=bell((a-359.-11.*sin(xy.y*.062))*.82);
        cord+=bell((a-359.+11.*sin(xy.y*.062))*.82);
        float borderLight=panel*(.86*line+.67*cord);
        float bright=smoothstep(52.,644.,xy.y);
        float edge=1.-smoothstep(343.,706.,a);
        float wash=bright*.91*(.47+.53*edge);
        float caustic=bell((a-551.+grit*33.)/76.)*bell((xy.y-378.)/307.);
        // Broken oil and sky reflections stretch toward the observer.
        vec3 image=safe(vec3(566.*sign(p.x),-31.,-592.)-p);
        float flame=glint+pow(max(0.,dot(h,image)),62.)*(.31+grit);
        vec3 c=rock*(.52+wash+.33*grit)*(.86-.64*join);
        c+=moon*wash*(.052+.27*grit*edgeLight+.08*fleck)*edge;
        c+=metal*borderLight*(.29+.18*edgeLight+.29*lamp);
        c+=fire*(.29*caustic+.29*flame)*w*(grit+.15);
        c+=moon*bell((a-348.)/4.)*bell((xy.y-230.*(stage.x-1.7))/99.)*.77;
        c+=moon*.15*bell((p.x/(25.+.63*xy.y)))*bell((xy.y-722.)/115.);
        // The paving changes with the narrowing doors. The polished
        // footprints and inlay retain the strongest sky reflections.
        float footfall=bell((a-86.)/54.);
        float shadow=smoothstep(-95.,95.,(stage.y-.21)*789.-a+.34*xy.y);
        float chipsAtEdge=bell((abs(join-.39)+fleck*.32)/.32);
        float edgeWet=.53+.26*chips+.18*footfall;
        c+=moon*(chipsAtEdge*.073+fleck*.081*footfall)*edgeWet;
        float furrow=abs(a-147.);
        float stem=max(bell(furrow*.87),bell((furrow-6.)*.74));
        c+=metal*stem*.33*panel*(.52+chips);
        c+=fire*caustic*(.1+.18*chips);
        c*=.65+.33*shadow+.21*chips;
        // Hearth spill strengthens across the worn path. On the
        // balcony the lamp colour gives way to a blue wash of sky.
        float nearRoom=smoothstep(333.,748.,xy.y);
        float trail=bell((a-136.+35.*sin(xy.y*.009))/119.);
        float rim=bell((xy.y-715.)/34.);
        float braid=bell((xy.y-712.-6.*sin(xy.x*.078))*.66);
        braid+=bell((xy.y-712.+6.*sin(xy.x*.078))*.66);
        float rails=bell((abs(xy.y-713.)-19.)*.52);
        float reflected=.47+.33*trail+.28*grit+.11*fleck;
        c*=1.-nearRoom*(.25+.39*dolly.w);
        c+=mix(moon*.06,fire*.34,dolly.w)*nearRoom*reflected*(.67+.25*w);
        c+=metal*(rails+.45*braid)*(.28+.22*chips+.13*trail)*rim;
        c*=1.-.63*bell((xy.y-674.)*.27)-.48*smoothstep(743.,753.,xy.y);
        c+=mix(moon,fire,dolly.w)*.18*bell((xy.y-682.)*.43)*(.43+fleck);
        return c*(1.-.41*smoothstep(402.,667.,a));

    }
    if(kind==20||kind==25){
        float joint=lineAt(uv.x*1430.,119.16667);
        float stone=grain(vec2(floor(uv.x*12.),3.7));
        float track=abs(fract(uv.x*12.)-.5);
        float fillet=bell((track-.469)*121.);
        rock=rock*(.82+.23*stone-.58*joint)+moon*(.046*fillet);
        if(uv.y>12. && uv.y<62.){
            float cut=cos(uv.x*274.)*sin(uv.y*.308);
            rock*=.74+.21*cut+.13*chips;
        }
        if(uv.y>229.)rock*=1.-blocks*.42;
    }
    if(kind==24||kind==26)rock*=.66*(1.-.51*blocks);
    if(kind==21)rock*=1.08;
    float rim=smoothstep(610.,745.,-p.z);
    if(kind==25)gilded=.35;
    vec3 alloy=kind==27?metal:mix(metal,vec3(.64,.674,.73),.44);
    vec3 c=mix(rock,alloy*.42,gilded)*(.71+pale+.27*grit);
    c*=.77+.38*abs(dot(n,safe(vec3(.63,.14,.43))));
    c+=moon*rim*(edgeLight*.17+.21*glint);
    c+=moon*gilded*(.16*edgeLight+.36*glint+.065*flute);
    float gleam=bell((uv.x*1510.-540.*(stage.x-1.92))/142.);
    if(kind==25)c+=moon*(.082+.32*gleam);
    float patina=.53+grit*.98+chips*.42;
    float flicker=.65+.31*sin(atan(L.x,L.z)*8.+.3*sin(phase.x*7.8))+.16*striae.r;
    float lampFall=.84+.68*bell(L.y/95.);
    c+=fire*lamp*lampFall*(.084+.20*max(0.,dot(n,normalize(-L)))+.24*grit)*flicker;
    c+=fire*lamp*gilded*(.047+.21*edgeLight+.2*abs(n.y));
    if(kind==27 || kind==22){
        vec3 lit=vec3(.97,.766,.42);
        c+=lit*pow(max(0.,dot(h,safe(vec3(.24,.06,.66)))),31.)*.33;
        c*=.56+.63*chips;
    }
    // Leaf cutouts dapple the shafts near their springs.
    float atlas=sin(q.y*.041+q.x*.067)*sin((q.y+q.z)*.018);
    c+=moon*(.038+.032*atlas)*rim;
    float bounce=dolly.w*smoothstep(416.,704.,-p.z)*(.07+.11*max(.0,-n.z));
    return (c+fire*bounce*(.54+grit)*w)*patina;

}

void main(){
    if(kind==32){
        float fall=(1.-smoothstep(.0,.97,uv.y))*(1.-smoothstep(.89,1.,abs(uv.x)));
        float alpha=.67*exp(-3.7*uv.y)*fall;
        color=vec4(mix(vec3(.024,.048,.076),vec3(.08,.028,.012),dolly.w)*alpha,alpha);
        return;
    }
    if(kind>=29){
        float r2=dot(uv,uv);
        float fall=exp(-4.6*r2)*max(0.,1.-r2);
        vec3 source=kind==30?vec3(.95,.55,.199):(kind==31?vec3(.94,.87,.69):moon);
        if(kind==29){
            float shard=uv.x+.42*uv.y;
            float angle=sin(6.*shard+phase.x*.21);
            fall*=.6+.34*angle+.14*sin(28.*shard+phase.x*.19);
        }
        float alpha=clamp(life*fall,.0,.84);
        color=vec4(source*alpha,alpha);
        return;
    }
    if(kind>=19){
        color=vec4(passage(),1.);
        return;
    }
    if(kind<13){
        color=vec4(kind<=1?masonry():metal(),1.);
        return;
    }
    float r2=dot(uv,uv);
    vec3 c=moon;
    if(kind==14)c=vec3(.78,.857,.89);
    if(kind==16||kind==17)c=amber;
    if(kind==15)c=mix(amber,vec3(.91,.925,.94),.65+uv.x*.19);
    float decay=exp(-4.9*r2)*max(0.,1.-r2);
    if(kind==18)decay*=.8+.72*exp(-24.*r2);
    color=vec4(c*decay*life,0.);
}
