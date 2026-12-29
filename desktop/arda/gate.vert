#version 300 es
precision highp float;
layout(location=0) in vec3 pos;
layout(location=1) in vec3 normal;
layout(location=2) in vec4 finish;
uniform vec4 lens,clockwork,phase,dolly,stage;
uniform vec3 spins;
uniform bool lightPass;
out vec3 shadow;
out vec3 local,world,slope;
out vec2 uv;
out float life;
flat out int kind;

void main(){
    vec3 p=pos,n=normal;
    kind=int(finish.z);
    int group=int(finish.w);
    uv=finish.xy;
    local=p;
    life=1.;
    float t=phase.x, s=normal.z;
    vec2 flare=vec2(0.);
    if(kind>=13&&kind<=18){
        float seed=61.*s;
        if(kind==14){ // cold air moving along the floor
            p.x+=52.*sin(.28*t+seed);
            p.y+=7.*sin(2.2*seed+t*.49);
            life=.010+.007*sin(.61*t+seed);
        }
        if(kind==15){
            p.x+=26.*sin(seed+.19*t)+11.*cos(3.11*seed+t*.71);
            p.y+=32.*sin(seed*2.2+t*.32)+18.*sin(5.*seed+.6*t);
            life=pow(max(0.,sin(seed*4.+t*(.53+s*.48))),3.)*(.1+.35*s);
        }
        if(kind==16){
            float q=fract((.43+s*.35)*t+seed);
            p.y+=q*(60.+77.*s);
            p.x+=(s*2.-1.)*27.+11.*q*sin(seed+q*6.)+q*q*14.;
            life=pow(1.-q,2.)*(.43+.36*cos(48.*q+seed));
        }
        if(kind==17)life=.077+.022*sin(13.*t+seed)+.017*sin(21.*t-seed);
        if(kind==18||kind==13){
            float fire=smoothstep(.0,.26,phase.y)*(1.-smoothstep(.39,.86,phase.y));
            life=abs(p.y)<.1?.25+phase.z*(.07+.04*sin(2.5*t))+.68*fire:
                 .72*exp(-pow(abs(phase.y-length(p.xy)*.0015-.12)*8.,2.));
            if(kind==13)life*=.5+fire;
        }
        if(group==0)life*=1.-smoothstep(.45,1.18,phase.y);
        flare=uv*normal.xy;
        if(group>0)life*=1.-smoothstep(.38,.72,phase.y);
        n=vec3(0.,0.,1.);
    }
    if(kind>=29 && kind<=31){
        float seed=61.*s;
        if(kind==31){
            p.x+=12.*sin(.84*t+seed)+t*.7;
            p.y+=29.*sin(.31*t+4.7*seed);
            life=.071+.32*pow(.5+.5*sin(t*.72+seed),3.);
        }else if(kind==29){
            p.x+=19.*sin(.31*t+seed);
            life=.055+.015*cos(t*.8+seed);
        }else{
            life=.273+.026*sin(t*11.2+sign(p.x));
        }
        life*=smoothstep(.04,.58,stage.y)*(1.-smoothstep(.55,.79,stage.z));
        flare=uv*normal.xy;
        n=vec3(0.,0.,1.);
    }
    if(group>=2 && group<=6){
        if(group>=3&&group<=5){
            float a=spins[group-3];
            mat2 align=mat2(cos(a),sin(a),-sin(a),cos(a));
            p.xy=align*p.xy;
            n.xy=align*n.xy;
        }
        if(group==6)p.x+=sign(p.y)*(p.y>0.?clockwork.z:dolly.z)*58.;
        p.y+=lens.w;
    }
    // Sun projection in door space. The map contains only the mechanism.
    vec3 sun=vec3((p.xy-p.z*vec2(-.36,.58))/246.,-p.z/80.);
    shadow=sun*.5+.5;
    if(lightPass){
        gl_Position=vec4(sun,1.);
        return;
    }
    if(group>0){
        // The pivot stands proud of the skin, clear of the deepest boss.
        // Each half turns away from the viewer around its own outer stile.
        float side=group==7?-1.:(group==8?1.:sign(p.x));
        // cut() encodes a different hinge for each coincident joint vertex.
        // Restore their shared axis even at an odd number of framebuffer pixels.
        if(group<=2 && abs(p.x)<.03)p.x=0.;
        vec2 axis=vec2(side*mix(491.,512.,clockwork.w),46.);
        mat2 swing=mat2(clockwork.x,side*clockwork.y,-side*clockwork.y,clockwork.x);
        p.xz=axis+swing*(p.xz-axis);
        n.xz=swing*n.xz;
    }
    p.xy+=flare;
    world=p;
    slope=n;
    float d=lens.z-p.z;
    gl_Position=vec4((p.xy-dolly.xy)*lens.xy,d*1.0005-2.,d);
}
