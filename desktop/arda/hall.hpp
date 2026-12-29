// The leaves turn into a deep stone vestibule. The far arch has a clear
// radius for the latch, a row of voussoirs and a recessed bronze edge.
#pragma once
#include "stone.hpp"

namespace arda {
enum Inner { Paving=19, Ashlar, Flute, Parcel, Lamps, Piers, Vein, Vault, LeafGold, Burnished };
struct Vestibule {
    Mesh& m;
    const Portal& door;

    // Tubular mouldings, including the spiral reed around each lantern.
    void cane(V a,V b,float r,int kind,int count=8){
        V axis=(b-a).unit();
        V x=cross(axis,std::abs(axis.z)>.75f?V{0,1,0}:V{0,0,1}).unit();
        V y=cross(axis,x);
        for(int i=0;i<=count;i++){
            float angle=i*tau/count;
            V n=x*std::cos(angle)+y*std::sin(angle);
            unsigned j=m.add(a+n*r,n,kind);
            m.add(b+n*r,n,kind);
            if(i)m.quad(j-2,j-1,j+1,j);
        }
    }
    // A square chased frame, lobed lamp and eight raised calyx leaves.
    // A bracket with two curved brass arms lets the
    // eye see the mounting socket as it passes below.
    void lamp(float side){
        const V c{side*566,-31,-592};
        const float y[]={-126,-116,-109,-104,-101,-98,-95,-92,-79,-74,-69,-67,-64,-58,-54,-51,-46,-33,28,44,48,52,58,62,65,68,71,73,99,101,107,116};
        const float r[]={0,5,7,5,7,7,4,9,15,21,22,28,28,25,26,25,22,25,25,23,26,29,32,32,28,26,25,21,8,10,9,1};
        const int mat[]={LeafGold,Burnished,Burnished,Flute,LeafGold,Burnished,Flute,
                         Burnished,Burnished,LeafGold,Flute,Burnished,Flute,LeafGold,
                         Burnished,Flute,Lamps,Lamps,Lamps,Flute,LeafGold,Burnished,
                         LeafGold,Flute,Burnished,LeafGold,Flute,Burnished,Flute,LeafGold,Burnished};
        constexpr int cuts=32;
        for(unsigned l=0;l<sizeof(mat)/sizeof(mat[0]);l++)for(int k=0;k<cuts;k++){
            auto p=[&](int i,int j){
                float q=j*tau/cuts;
                float radius=r[i]*(1+((i>=7&&i<10)||(i>=26&&i<=28)?.08f*std::cos(8*q):0));
                return c+V{radius*std::cos(q),y[i],radius*std::sin(q)};
            };
            m.face(p(l,k),p(l+1,k),p(l+1,k+1),p(l,k+1),mat[l]);
        }
        for(int k=0;k<8;k++){
            float phi=k*tau/8;
            auto turn=[&](float r,float y,float t){return c+V{r*std::cos(t),y,r*std::sin(t)};};
            for(float s:{-1.f,1.f}){
                V a{};
                for(int j=0;j<=20;j++){
                    float f=j/20.f;
                    float t=phi+s*(.355f*std::sin(pi*f)+.08f*std::sin(3*pi*f));
                    V b=turn(26.2f,-55+108*f,t);
                    if(j)cane(a,b,.87f+.8f*sq(std::cos(pi*f)),Burnished,5);
                    a=b;
                }
                for(float end:{-1.f,1.f}){
                    for(int j=0;j<=9;j++){
                        float f=j/9.f;
                        float t=phi+s*(.046f+.213f*std::sin(pi*f));
                        V b=turn(26.75f+1.3f*std::sin(pi*f),end*(50-27*f),t);
                        if(j)cane(a,b,.82f,LeafGold,5);
                        a=b;
                    }
                }
            }
            cane(turn(25,-53,phi),turn(25,51,phi),.79f,Burnished,6);
            cane(turn(29,58,phi),turn(34,58,phi),1.65f,LeafGold,6);
            cane(turn(26,-66,phi),turn(30,-66,phi),1.96f,LeafGold,6);
        }
        V stem=c+V{0,0,-61};
        cane(stem+V{0,-88,0},stem+V{0,154,0},5,Burnished,10);
        for(float y:{-86.f,116.f,148.f}){
            V plate=stem+V{0,y,-14};
            cane(plate,plate+V{0,0,9},14,Flute,12);
            cane(plate+V{0,0,9},plate+V{0,0,13},11,LeafGold,12);
            cane(plate+V{0,0,13},plate+V{0,0,18},7,Burnished,12);
        }
        for(float s:{-1.f,1.f}){
            V a{};
            for(int j=0;j<=21;j++){
                float f=j/21.f;
                auto b=c+V{std::sin(pi*f)*s*6,110+16*f+28*std::sin(pi*f),-61*f};
                if(j)cane(a,b,2.5f,Burnished);
                a=b;
            }
            for(int j=0;j<=19;j++){
                float f=j/19.f;
                V b=c+V{s*32*std::sin(pi*f),-89-24*std::sin(pi*f),-60*f};
                if(j)cane(a,b,1.6f,LeafGold);
                a=b;
            }
        }
        cane(c+V{0,105,0},c+V{0,120,0},3,LeafGold);
    }
    // Normalised distance along the inner archivolt, from foot to key.
    V arch(float s,float u,float h,float z){
        constexpr float radius=507, spring=195, rise=328, elbow=.485f;
        if(u<=elbow)return {s*(radius+h),lerp(door.sill-8,spring,u/elbow),z};
        float a=(u-elbow)*(.5f*pi)/(1-elbow);
        V normal=V{s*rise*std::cos(a),radius*std::sin(a),0}.unit();
        return V{s*radius*std::cos(a),spring+rise*std::sin(a),z}+normal*h;
    }
    void build(){
        m.group=Set;
        for(float s:{-1.f,1.f}){
            // The front sill has no gap, including at oblique angles.
            Portal::sheet(m,20,16,[&](float a,float f){
                return m.add({s*a*756,door.sill-1.7f*f,-f*746},{0,1,0},Paving,a*756,f);
            });
            // Worn stone nosing at the back of the passage. Its top
            // catches light from the room. Two bevels sit above the floor.
            constexpr float run[]={669,674,679,684,744,750,755,756};
            constexpr float up[]={-3,0,1,5,5,4,2,-5};
            for(int k=0;k<7;k++){
                Portal::sheet(m,24,1,[&](float a,float f){
                    float z=lerp(run[k],run[k+1],f),height=lerp(up[k],up[k+1],f);
                    float wear=1.8f*sq(1-a)*sq(std::sin((z-669)*pi/87));
                    V normal=V{0,run[k+1]-run[k],up[k+1]-up[k]}.unit();
                    return m.add({s*a*520,door.sill+height-wear,-z},normal,Paving,a,1);
                });
            }
            Portal::sheet(m,32,20,[&](float a,float f){
                return m.add({s*740,lerp(door.sill-9,758,f),-a*707},{-s,0,0},Piers,a,f);
            });
            Portal::sheet(m,32,12,[&](float a,float f){
                float y=742-83*a*a;
                return m.add({s*a*750,y,-f*711},{0,-1,0},Vault,a,f);
            });
            // A broad stone pocket receives the free edges. The door's
            // arched silhouette is kept all the way through the recess.
            Portal::sheet(m,84,1,[&](float a,float f){
                float y=lerp(door.sill,door.spring,a);
                return m.add({s*lerp(door.span(y),750,f),y,-44*f},{-s,0,0},Piers,a,f);
            });
            Portal::sheet(m,84,1,[&](float a,float f){
                return m.add({s*a*lerp(door.top,750,f),lerp(door.crown(a),755,f),-44*f},{0,-1,0},Vault,a,f);
            });
            constexpr float depth[]={-744,-718,-699,-690,-676,-661,-655,-652,-647,-646,-642,-645,-655,-659,-658,-651,-645,-648,-684,-695,-701};
            constexpr float relief[]={5,5,5,1,1,5,7,12,17,20,26,34,41,46,54,61,69,74,88,90,420};
            constexpr int surface[]={Ashlar,Vein,Flute,Parcel,Flute,Ashlar,Vein,Flute,LeafGold,Flute,Ashlar,Flute,Parcel,Flute,Ashlar,Vein,Flute,Ashlar,Parcel,Ashlar};
            for(int k=0;k<20;k++){
                Portal::sheet(m,148,1,[&](float a,float f){
                    float h=lerp(relief[k],relief[k+1],f),d=lerp(depth[k],depth[k+1],f);
                    V p=arch(s,a,h,d);
                    V along=arch(s,a+.0002f,h,d)-p;
                    V across=arch(s,a,relief[k+1],depth[k+1])-arch(s,a,relief[k],depth[k]);
                    V n=cross(across,along).unit()*s;
                    return m.add(p,n,surface[k],a,h);
                });
            }
            // Staggered cuts in the voussoirs. Each block has its own two
            // bevels. The joints run perpendicular to the curved intrados.
            for(int j=0;j<12;j++){
                constexpr float edge[]={95,102,143,151,218,228};
                constexpr float offset[]={-691,-683,-681,-675,-677,-696};
                for(int k=0;k<5;k++){
                    for(int i=0;i<9;i++){
                        auto corner=[&](int index,int l){
                            float u=(j+.014f+index*.108f)/12.f;
                            float z=offset[l]+(index==0||index==9?-7:0)+(j%3)*1.9f;
                            return arch(s,u,edge[l],z);
                        };
                        m.face(corner(i,k),corner(i+1,k),corner(i+1,k+1),corner(i,k+1),k==2?Parcel:Ashlar);
                    }
                }
            }
            // Interleaved stems and palmettes. The raised edge and the
            // return illuminate in opposite directions as the lamp passes.
            for(int j=0;j<21;j++){
                for(float hand:{-1.f,1.f}){
                    V a{};
                    for(int k=0;k<=12;k++){
                        float f=k/12.f;
                        float shoulder=std::sin(pi*f);
                        float h=31.f+hand*6.f*shoulder;
                        V b=arch(s,(j+f)/21.f,h,-639.f+hand*std::cos(pi*f));
                        if(k)cane(a,b,1.07f,LeafGold,5);
                        a=b;
                        if(k==12)continue;
                        auto blade=[&](float t,bool rib){
                            float tip=std::sin(pi*t);
                            float h=31.f+hand*(rib?.65f*tip:4.3f*tip*tip);
                            return arch(s,(j+t)/21.f,h,rib?-636.8f:-640.5f);
                        };
                        float z=(k+1)/12.f;
                        m.face(blade(f,true),blade(f,false),blade(z,false),blade(z,true),Burnished);
                    }
                }
                float station=(j+.506f)/21.f;
                auto b=arch(s,station,31,-637.2f);
                cane(b,b+V{0,0,1.6f},2.41f,LeafGold,8);
            }
            // Bronze caps, each with two small cable mouldings.
            for(int i=0;i<3;i++){
                float x=563+i*37.f;
                cane({s*x,door.sill,-655},{s*x,188,-655},i==1?20:13,Flute,14);
                cane({s*x,door.sill,-655},{s*x,door.sill+83,-655},i==1?28:20,Ashlar,14);
                for(float y:{-336.f,-317.f,142.f,160.f,187.f})
                    cane({s*x,y,-655},{s*x,y+5,-655},i==1?23:16,Parcel,14);
            }
            lamp(s);
        }
    }
};
}
