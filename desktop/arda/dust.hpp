// Small additive sprites in set space. All light belongs to its emitting
// surface and clears the view with it. No particles over the revealed room.
#pragma once
#include "stone.hpp"
namespace arda {
inline void effects(Mesh& m,const Portal& gate){
    unsigned seed=83;
    auto random=[&](){
        seed=seed*1664525u+1013904223u;
        return float(seed>>8)/16777216.f;
    };
    auto glow=[&](V p,float w,float h,int kind){
        float id=random();
        auto v=m.add(p,{w,h,id},kind,-1,-1);
        m.add(p,{w,h,id},kind,1,-1);
        m.add(p,{w,h,id},kind,1,1);
        m.add(p,{w,h,id},kind,-1,1);
        m.quad(v,v+1,v+2,v+3);
    };
    m.group=Set;
    // A short, depth-tested strip casts a contact shadow into the
    // aperture. It passes below the eye with the last flagstone.
    Portal::sheet(m,12,1,[&](float u,float v){
        return m.add({(2*u-1)*510,gate.sill-3,-752-174*v},{0,1,0},32,2*u-1,v);
    });
    for(float s:{-1.f,1.f}){
        auto lamp=project(s*(gate.oak?751:715),gate.oak?61:-217,152);
        glow(lamp,148,172,Coal);
        for(int i=0;i<34;i++)glow(lamp,2,3,Spark);
        for(int j=0;j<27;j++)
            glow(project(s*(212+random()*488),gate.sill+random()*20,188),180+random()*74,27+random()*35,Smoke);
        for(int j=0;j<138;j++){
            float size=(.3f+sq(random())*2.8f);
            glow(project(s*random()*846,random()*780-394,104+random()*250),size,size,Mote);
        }
        m.group=Dial;
        glow({s*.7f,0,48},67,72,Beam);
        glow({s*1.f,0,49},87,4,Filament);
        for(float y:{-78.f,78.f,-128.f,128.f,-171.f,171.f})
            glow({s*1.f,y,36},24,25,Beam);
        m.group=Set;
    }
    // Cool light from beyond the arch catches dust at different depths.
    // The leaves themselves occlude it, and all of it clears before the
    // last moulding leaves the view.
    for(float s:{-1.f,1.f}){
        glow({s*565,-38,-556},155,193,30);
        glow({s*565,-36,-559},87,119,30);
        glow({s*334,215,-634},267,548,29);
        for(int i=0;i<65;i++){
            float r=.7f+2.8f*sq(random());
            glow({s*(54+random()*457),-334+778*random(),-584+random()*365},r,r,31);
        }
    }
}
}
