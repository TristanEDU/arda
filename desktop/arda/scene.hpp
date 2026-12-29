// One short-lived GLES surface. No input, application state or Godot resources.
#pragma once
#include <GLES3/gl3.h>
#include <filesystem>
#include <vector>
#include <string>
#include <cmath>
#include "motion.hpp"

namespace arda {
namespace fs=std::filesystem;

constexpr float W=1672, H=941, eye=1120, pi=3.14159265359f, tau=2*pi;

struct V {
    float x=0,y=0,z=0;
    V operator+(V b)const{return {x+b.x,y+b.y,z+b.z};}
    V operator-(V b)const{return {x-b.x,y-b.y,z-b.z};}
    V operator*(float k)const{return {x*k,y*k,z*k};}
    V unit()const{return *this*(1/std::sqrt(x*x+y*y+z*z+1e-16f));}
};
inline V cross(V a,V b){return {a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x};}

struct Vertex {
    V p,n;
    float u,v,metal,group;
};
struct Mesh {
    std::vector<Vertex> v;
    std::vector<unsigned> e;
    float group=0;
    unsigned add(V p,V n,int m,float u=0,float t=0){
        v.push_back({p,n,u,t,float(m),group});
        return unsigned(v.size()-1);
    }
    void tri(unsigned a,unsigned b,unsigned c){e.insert(e.end(),{a,b,c});}
    void quad(unsigned a,unsigned b,unsigned c,unsigned d){tri(a,b,c);tri(a,c,d);}
    void face(V a,V b,V c,int m){
        const V n=cross(b-a,c-a).unit();
        const unsigned i=add(a,n,m); add(b,n,m); add(c,n,m);
        tri(i,i+1,i+2);
    }
    void face(V a,V b,V c,V d,int m){
        const V n=cross(b-a,c-a).unit();
        const unsigned i=add(a,n,m); add(b,n,m); add(c,n,m); add(d,n,m);
        quad(i,i+1,i+2,i+3);
    }
};
class Scene {
    GLuint program=0,texture=0,vao=0,vertices=0,elements=0;
    GLuint shadow=0,lightPass=0,occluders=0;
    GLuint polish=0,detail=0,metal=0,depth=0;
    int tile=0;
    void drawMetal(int w,int h,float pixel,float yaw,float pupil);
    unsigned hardware=0,solids=0,total=0;
    bool oak=false;
public:
    Scene(const fs::path& assets,const fs::path& material,bool timber);
    ~Scene();
    void draw(int w,int h,const Passage& shot);
};
}
