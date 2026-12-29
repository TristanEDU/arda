// Two shells on real pintles, a vaulted return, stepped jambs and a sill.
// Set coordinates are in 1/1672 of the photographed width. Relief is
// projected from the entrance pupil, so the closed view also fits the still.
#pragma once
#include "scene.hpp"
#include <algorithm>

namespace arda {
enum Material { Wall, Leaf, Return, Iron, Bronze, Honey, Silver, Niello, Glow, Jewel,
                Gold, Glass, Black, Filament, Smoke, Mote, Spark, Coal, Beam };
enum Group { Set=0, Hinge=1, Dial=2, Seasons=3, Planets=4, Astrolabe=5, Bar=6, LeftEdge=7, RightEdge=8 };
inline V project(float x,float y,float z){
    auto f=1-z/eye;
    return {x*f,y*f,z};
}
inline float clamp(float t){return std::clamp(t,0.f,1.f);}
inline float sq(float t){return t*t;}
inline float lerp(float a,float b,float k){return a+(b-a)*k;}
inline V polar(float r,float angle,float z){return {r*std::cos(angle),r*std::sin(angle),z};}

struct Portal {
    bool oak;
    float sill,apex,spring,top,base,center;
    explicit Portal(bool timber):oak(timber),
        sill(oak?-454.f:-414.f),apex(oak?471.f:463.f),spring(oak?207.f:351.f),
        top(oak?516.f:477.f),base(oak?532.f:522.f),center(oak?-19.5f:9.5f){}
    float span(float y)const{return lerp(base,top,clamp((y-sill)/(spring-sill)));}
    float crown(float f)const{
        return oak ? spring+(apex-spring)*std::pow(std::max(0.f,1-std::abs(f*f)),.61f)
                   : apex-(apex-spring)*std::pow(std::abs(f),2.26f);
    }
    unsigned point(Mesh& m,float x,float y,float z,int kind)const {
        return m.add(project(x,y,z),{0,0,1},kind,.5f+x/W,.5f-y/H);
    }
    template<class F>
    static void sheet(Mesh& m,int nx,int ny,F put){
        for(int j=0;j<=ny;++j)
            for(int i=0;i<=nx;++i){
                auto id=put(i/float(nx),j/float(ny));
                if(i*j!=0)m.quad(id-nx-2,id-nx-1,id,id-1);
            }
    }
    float height(const unsigned char* rgba,float x,float y)const{
        int i=std::clamp(int(W/2+x),0,int(W)-1);
        int j=std::clamp(int(H/2-y),0,int(H)-1);
        auto p=rgba+(j*int(W)+i)*4;
        float bright=clamp((p[1]+p[0]*.6f+p[2]*.4f-120)/240);
        float stem=clamp((std::abs(x)-155)/75)*clamp((span(y)-std::abs(x)-10)/35);
        return stem*(4.2f*bright+6.8f*(p[3]/255.f));
    }
    void build(Mesh& m,const unsigned char* rgba)const{
        for(float s:{-1.f,1.f}){
            m.group=Set;
            // A masonry archivolt with a recessed inner lip and projecting ribs.
            sheet(m,118,18,[&](float a,float f){
                float start=crown(a),y=lerp(start,H*.55f,f);
                return point(m,s*top*a,y,11+clamp((y-start)*.02f)*47,Wall);
            });
            sheet(m,62,84,[&](float a,float f){
                float y=lerp(sill,H*.55f,f),x=lerp(span(y),W*.54f,a);
                float distance=x-span(y);
                float z=7+clamp(distance/80)*70+std::max(0.f,1-std::abs(distance-153)/70)*46;
                return point(m,s*x,y,z,Wall);
            });
            // The floor plane extends toward the camera. The recess behind
            // it and the jamb liners become visible as the doors swing.
            sheet(m,68,26,[&](float a,float f){
                float y=sill-128*f;
                return point(m,s*a*W*.55f,y,eye*(1-sill/y),Wall);
            });
            m.group=Hinge;
            sheet(m,124,203,[&](float a,float f){
                float y=lerp(sill-.5f,crown(a)+.5f,f);
                float x=s*a*(span(y)+.8f);
                float z=height(rgba,x,y)+std::max(0.f,1-(span(y)-std::abs(x))/18)*4;
                return point(m,x,y,z,Leaf);
            });
            // The two rebates extend across x=0. Keep their actual hinge
            // even for faces whose three vertices lie on the other side.
            m.group=s<0?LeftEdge:RightEdge;
            if(s<0){
                // An overlapping astragal behind the joint receives
                // the right leaf. It also seals the subpixel interval
                // when the leaves have taken up their last bit of play.
                V a{-11,sill,-72.3f},b{4.25f,sill,-72.3f};
                V up{0,apex-sill,0},back{0,0,-5.5f};
                m.face(a,b,b+up,a+up,Iron);
                m.face(b,b+back,b+back+up,b+up,Bronze);
                m.face(a+back,b+back,b+up+back,a+up+back,Iron);
            }
            // Meeting edges: a forged lip, bronze wire, a deep rabbet and
            // alternating timber core. The cross-section is real geometry.
            constexpr float depth[]={1,-2,-4,-8,-10,-21,-23,-28,-31,-49,-54,-61,-63,-68,-72};
            constexpr float bead[] ={0, 0, 2, 2, 0,  0,  2,  2,  1,  1,  4,  4,  1,  1,  4};
            constexpr int finish[]={Iron,Bronze,Honey,Bronze,Iron,Bronze,Iron,Bronze,Niello,Iron,Bronze,Iron,Honey,Bronze};
            for(int i=0;i<14;i++){
                V a{s*bead[i],sill,depth[i]},b{s*bead[i+1],sill,depth[i+1]};
                V h{0,apex-sill,0};
                m.face(a,b,b+h,a+h,finish[i]);
            }
            sheet(m,80,1,[&](float a,float f){
                return m.add({s*a*top,crown(a),-72*f},{0,1,0},Iron);
            });
            m.face({0,sill,-72},{s*base,sill,-72},{s*top,spring,-72},{0,apex,-72},Iron);
            for(int i=-5;i<=5;i++){
                float y=i*76.f;
                float r=i%2==0?7:4;
                for(int j=0;j<8;j++){
                    auto tip=[&](float a){return V{0,y+r*std::cos(a),-38+r*std::sin(a)};};
                    m.face(tip(j*tau/8),tip((j+1)*tau/8),{-s*3,y,-38},Bronze);
                }
            }
        }
    }
};
}
