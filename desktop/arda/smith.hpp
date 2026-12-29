// Dimensions of the clockwork are shared with the release kinematics.
// Every moving ring has an even number of independent shoes. Each tooth
// can dock on the north/south cut. The shutters carry their own half of
// the arbor, jewel, bearings and locking combs when the joint parts.
#pragma once
#include "stone.hpp"
#include <array>
#include <initializer_list>

namespace arda {
struct Lip {float r,z; int surface;};
struct Smith {
    Mesh& m;
    explicit Smith(Mesh& mesh):m(mesh){}

    // Turn a finite piece of metal on a lathe. Separate vertices at the
    // shoulders retain the sharp change of polish at a chamfer.
    void turn(float a,float b,int steps,std::initializer_list<Lip> profile,V origin={}){
        for(auto i=profile.begin()+1;i!=profile.end();++i){
            auto l=*(i-1),r=*i;
            float dz=l.z-r.z,dr=r.r-l.r;
            for(int j=0;j<=steps;j++){
                float t=lerp(a,b,j/float(steps));
                V n=polar(dz,t,dr).unit();
                auto v=m.add(origin+polar(l.r,t,l.z),n,r.surface);
                m.add(origin+polar(r.r,t,r.z),n,r.surface);
                if(j)m.quad(v-2,v-1,v+1,v);
            }
        }
    }
    void bead(V c,float r,int kind,int detail=9){
        turn(0,tau,detail,{{.01f,r*.75f,kind},{.59f*r,r*.57f,kind},{r,.11f*r,kind},
                            {r,-.45f*r,Bronze}},c);
    }
    void ridge(V a,V b,float half,int kind){
        V d=(b-a).unit(),side=V{-d.y,d.x,0}*half,h={0,0,half*.82f};
        m.face(a-side,b-side,b+h,a+h,kind);
        m.face(a+h,b+h,b+side,a+side,kind);
    }
    // Filaments on the night-blue dial. The inscriptions are invented
    // combinations of branched strokes, tied rings and pin pricks.
    void signet(float t,float r,float z,unsigned index){
        auto at=[&](float x,float y){return polar(r+y,t+x/r,z);};
        auto stroke=[&](float x,float y,float u,float v){
            ridge(at(x,y),at(u,v),.74f,Honey);
        };
        index=(index*41+17)%73;
        float x=index&1?2:-2;
        stroke(0,-6,0,6);
        stroke(0,6,x*2,index&2?3:0);
        if(index&4)stroke(0,6,-x*2,2);
        if(index&8)stroke(-x*2,2,x*2,-3);
        if(index&16)stroke(0,-5,x*2,-2);
        else stroke(0,-5,-x*2,-2);
        if(index&32)stroke(0,2,-x*2,-3);
        else bead(at(-x*2,4),1,Silver,6);
    }
    // Two counterweights ride with the planet wheel. Pierced rays on
    // one, a bright crescent and a dark disc in its own cup on the other.
    void orb(V c,float a,bool day){
        turn(0,tau,44,{{.01f,3,Niello},{10,3,Niello},{11,5,Bronze},{12,6,Honey},
                        {13,4,Silver},{13,-1,Bronze}},c);
        if(day){
            for(int j=0;j<14;j++){
                float ang=a+j*tau/14.f;
                V tip=c+polar(j%2?15.5f:19.f,ang,5);
                V l=c+polar(7,ang+.21f,4),r=c+polar(7,ang-.21f,4);
                V ridge=c+polar(10,ang,9);
                m.face(l,tip,ridge,Gold);
                m.face(ridge,tip,r,Honey);
            }
            bead(c+V{0,0,6},7.1f,Honey,20);
            bead(c+V{0,0,9},5.4f,Gold,24);
        }else{
            for(int j=0;j<40;j++){
                float f=j/39.f;
                float t=lerp(.34f*pi,1.66f*pi,f);
                float inner=lerp(.59f*pi,1.41f*pi,f);
                auto outside=c+polar(9.75f,t+a,6);
                auto rim=c+polar(7.95f,t+a,7.2f);
                auto inside=c+polar(7.38f,a,6)+polar(8.9f,inner+a,6.8f);
                auto id=m.add(outside,{0,0,1},Silver);
                m.add(rim,{.1f,.48f,.96f},Silver);
                m.add(inside,{0,0,1},Silver);
                if(j){
                    m.quad(id-3,id-2,id+1,id);
                    m.quad(id-2,id-1,id+2,id+1);
                }
            }
            bead(c+polar(6.2f,a,5.1f),1.7f,Glow);
        }
    }
    void bezel(){
        m.group=Dial;
        for(int h:{0,1}){
            float a=pi*.5f+h*pi+.004f,b=a+pi-.008f;
            turn(a,b,116,{{.2f,7,Black},{125,7,Niello},{147,8,Iron},{149,15,Bronze},
                {151,17,Honey},{153,15,Gold},{155,11,Bronze},{157,14,Bronze},
                {159,14,Silver},{162,7,Bronze},{166,5,Iron},{168,1,Bronze},{169,-2,Black}});
            turn(a,b,98,{{10,22,Iron},{68,22,Niello},{71,26,Bronze},{74,26,Honey},
                {76,23,Bronze},{76,19,Iron},{78,24,Gold},{79,22,Silver},{80,12,Iron}});
            turn(a,b,91,{{11,26,Niello},{12,26,Silver},{13,23,Iron},{31,23,Niello},
                {32,24,Honey},{33,22,Bronze},{45,22,Niello},{46,24,Bronze},{47,22,Honey}});
        }
        for(int i=0;i<144;i++){
            float a=i*tau/144+tau/288;
            ridge(polar(150,a,16.3f),polar(i%3?153:156,a,i%3?15:12),i%3?.6f:1.1f,i%3?Bronze:Honey);
        }
        for(int i=0;i<24;i++){
            float a=(i+.5f)*tau/24;
            V c=polar(160,a,12);
            bead(c,2.9f,Bronze);
            bead(c+V{0,0,1.7f},1.6f,Silver);
        }
        // Outer constellation circle, 24 locking shoes carrying 48 inscriptions.
        m.group=Seasons;
        for(int i=0;i<24;i++){
            float a=i*tau/24,b=(i+1)*tau/24,t=(a+b)*.5f;
            turn(a+.003f,b-.003f,10,{{116,9,Iron},{116,18,Bronze},{118,21,Silver},
                {120,22,Honey},{122,19,Bronze},{140,19,Niello},{142,22,Bronze},
                {144,22,Honey},{146,19,Bronze},{147,11,Iron}});
            for(int k:{-1,1})signet(t+k*.062f,131,19.2f,i*2+(k+1)/2);
            ridge(polar(121,t,20),polar(141,t,20),.65f,Bronze);
            V c=polar(131,t,20);
            bead(c,i%3?2.7f:5.2f,Bronze);
            bead(c+V{0,0,1.4f},i%3?1.65f:3.8f,i%3?Honey:Jewel,10);
            if(i%3==0)bead(c+V{0,0,3.7f},1.4f,Glow);
        }
        // Exposed escape wheel, fine vernier teeth, raised moonstones.
        m.group=Planets;
        for(int i=0;i<12;i++){
            float a=i*tau/12,b=(i+1)*tau/12,t=(a+b)*.5f;
            turn(a+.007f,b-.007f,17,{{92,10,Iron},{93,17,Bronze},{96,18,Bronze},
                 {98,23,Gold},{99,23,Silver},{101,20,Iron},{106,19,Iron},
                 {108,24,Bronze},{110,25,Honey},{111,21,Bronze},{112,13,Iron}});
            for(int j=0;j<10;j++){
                float u=a+(j+.5f)*tau/120;
                turn(u-.015f,u+.015f,1,{{110,16,Iron},{111,21,Bronze},{114,21,Gold},{115,14,Bronze}});
                ridge(polar(99,u,22),polar(107,u,22),.6f,j%5?Bronze:Silver);
            }
            V c=polar(103,t,22);
            if(i==1||i==7){orb(c+V{0,0,6},t,i==1);continue;}
            turn(0,tau,18,{{4,24,Black},{6,27,Gold},{8,26,Honey},{9,21,Bronze}},
                {c.x,c.y,0});
            bead(c+V{0,0,3},5.7f,i%3?Glass:Gold,13);
            if(!(i%3))bead(c+V{0,0,6},2,Glow);
        }
        // The innermost ring carries paired cusps and seven-point tracks.
        m.group=Astrolabe;
        for(int i=0;i<16;i++){
            float a=i*tau/16,b=(i+1)*tau/16,t=(a+b)*.5f;
            turn(a+.006f,b-.006f,11,{{81,12,Iron},{81,25,Gold},{82,28,Silver},
                {84,26,Bronze},{89,26,Niello},{90,25,Honey},{92,17,Bronze}});
            for(int j=0;j<7;j++){
                float u=a+(j+.5f)*tau/112;
                ridge(polar(j==3?82:85,u,26.5f),polar(90,u,26.5f),.69f,Silver);
            }
            if(i%2)bead(polar(86,t,27),2.4f,Glow);
        }
    }
    void star(){
        m.group=Dial;
        for(int i=0;i<32;i++){
            float a=(i+.5f)*tau/32;
            auto p=polar(34,a,23),tip=polar((i%4==1||i%4==2)?66:56,a,24);
            ridge(p,tip,i%4==1?1.6f:.95f,i%4==1?Honey:Bronze);
        }
        // A split North Star. Each ray is forged as two triangular
        // hollow-ground flutes with a stepped gilded edge.
        for(int i=0;i<16;i++){
            float a=i*tau/16;
            float r=i%2?43.f:(i%4?57.f:(i%8?79.f:68.f));
            for(float s:{-1.f,1.f}){
                V foot=polar(i%2?17:14,a+s*(i%2?.12f:.29f),28);
                V inner=polar(14,a,38);
                V peak=polar(r*.4f,a,38.5f);
                V tip=polar(r,a,30);
                V lip=polar(i%2?23:29,a+s*(i%2?.084f:.24f),29);
                V rim=polar(i%2?23:29,a+s*(i%2?.13f:.32f),26);
                m.face(inner,peak,lip,foot,i%2?Gold:Silver);
                m.face(peak,tip,lip,i%2?Honey:Silver);
                m.face(foot,lip,rim,Bronze);
                m.face(lip,tip,rim,i%2?Bronze:Honey);
                m.face(rim,tip,V{tip.x,tip.y,23},V{rim.x,rim.y,23},Iron);
            }
        }
        for(int i:{0,1}){
            float a=pi*.5f+i*pi+.025f,b=a+pi-.05f;
            turn(a,b,32,{{11,37,Gold},{12,40,Silver},{14,40,Honey},{15,38,Bronze},
                {17,35,Honey},{19,32,Bronze},{19,25,Iron}});
            turn(a,b,14,{{.2f,46,Glow},{4,45,Glow},{9,43,Jewel},{11.5f,39,Glass},{12,31,Niello}});
        }
    }
    void bolt(){
        // A full-width key runs through two saddles. A stop at each end
        // and the visible slot make both its travel and its home legible.
        for(float s:{-1.f,1.f}){
            auto at=[&](float x,float y,float z){return V{s*x,s*(y+171),z};};
            auto spar=[&](float x,float y,float z,float to,float half,int kind){
                ridge(at(x,y,z),at(to,y,z),half,kind);
            };
            auto shoe=[&](float x,float y,float w,float h,float z,int kind){
                auto p=[&](float i,float j,float k){return at(x+i,y+j,k);};
                float b=std::min(w*.46f,3.5f);
                V a=p(-w,-h,z),c=p(w,h,z),d=p(-w,h,z),e=p(w,-h,z);
                V a1=p(-w+b,-h+b,z+b),c1=p(w-b,h-b,z+b),d1=p(-w+b,h-b,z+b),e1=p(w-b,-h+b,z+b);
                m.face(a,e,e1,a1,kind);m.face(e,c,c1,e1,kind);
                m.face(c,d,d1,c1,kind);m.face(d,a,a1,d1,kind);m.face(a1,e1,c1,d1,kind);
                m.face(a,e,p(w,-h,0),p(-w,-h,0),Iron);
                m.face(a,d,p(-w,h,0),p(-w,-h,0),Iron);
                m.face(e,c,p(w,h,0),p(w,-h,0),Iron);
                m.face(c,d,p(w,h,0),p(-w,h,0),Iron);
            };
            m.group=Dial;
            for(float x:{-35.f,35.f,147.f}){
                float sign=x<0?-1:1;
                V c=at(x,0,10);
                for(float k:{-1.f,1.f}){
                    ridge(at(2*sign,0,6),at(x,19*k,7),4,Bronze);
                    ridge(at(x,19*k,7),at(x+38*sign,0,6),4,Bronze);
                    V q=at(x,16*k,13);
                    bead(q,6.3f,Bronze);
                    bead(q+V{0,0,3.4f},2.6f,Silver);
                }
                turn(0,tau,28,{{9,3,Iron},{12,9,Iron},{16,8,Honey},{18,1,Bronze}},c);
                shoe(x,0,12,15,24,Bronze);
                for(float j:{-1.f,1.f})
                    ridge(at(x+6*j,-12,27),at(x+6*j,12,27),1.5f,Silver);
                bead(at(x,0,27),5,Honey);
                bead(at(x,0,29),3.7f,Niello);
            }
            for(float k:{-1.f,1.f}){
                spar(5,10*k,10,147,2.6f,Honey);
                spar(-5,10*k,10,-47,2.6f,Honey);
            }
            // The slider finishes before the last saddle, clear of the
            // keeper. A blued bed and toothed guides enclose the travel.
            shoe(91,0,54,9,4,Niello);
            for(int j=0;j<13;j++){
                float x=58.f+j*6.f;
                ridge(at(x,-6,8),at(x,6,8),1.32f,j%3?Bronze:Honey);
            }
            shoe(-55,0,8,10,19,Bronze);
            bead(at(-55,0,20),5.8f,Gold);
            m.group=Bar;
            shoe(9,0,56,7,17,Iron);
            spar(-46,0,20,66,3.2f,Silver);
            spar(-45,4,20,65,1,Honey);
            spar(-45,-4,20,65,1,Honey);
            shoe(66,0,7,10,24,Bronze);
            bead(at(66,0,27),5,Honey);
            bead(at(66,0,29),3.4f,Glow);
        }
    }
    void build(){bezel();star();bolt();}
};
}
