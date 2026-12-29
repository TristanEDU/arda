#include "scene.hpp"
#include "stone.hpp"
#include "hall.hpp"
#include "smith.hpp"
#include "dust.hpp"
#include <png.h>
#include <fstream>
#include <sstream>
#include <stdexcept>

namespace arda {
namespace {
GLuint shader(GLenum kind,const fs::path& path){
    std::ifstream f(path);
    if(!f)throw std::runtime_error("missing shader");
    std::ostringstream buf;
    buf<<f.rdbuf();
    auto code=buf.str();
    const char* src=code.c_str();
    GLuint id=glCreateShader(kind);
    glShaderSource(id,1,&src,nullptr);
    glCompileShader(id);
    GLint ok=0;
    glGetShaderiv(id,GL_COMPILE_STATUS,&ok);
    if(!ok){
        char log[2048]={};
        glGetShaderInfoLog(id,sizeof log,nullptr,log);
        throw std::runtime_error(log);
    }
    return id;
}
std::vector<unsigned char> readPlate(const fs::path& file){
    png_image p={};
    p.version=PNG_IMAGE_VERSION;
    if(!png_image_begin_read_from_file(&p,file.c_str()))throw std::runtime_error("missing material");
    if(p.width!=W||p.height!=H)throw std::runtime_error("material size");
    p.format=PNG_FORMAT_RGBA;
    std::vector<unsigned char> pixels(PNG_IMAGE_SIZE(p));
    if(!png_image_finish_read(&p,nullptr,pixels.data(),0,nullptr))throw std::runtime_error("material decode");
    png_image_free(&p);
    // Low-frequency displacement of raised inlay, in addition to the
    // high-frequency normals and roughness evaluated under the moving light.
    for(int y=0;y<H;y++){
        int rolling=0;
        auto row=&pixels[y*int(W)*4];
        auto relief=[&](int x){
            const auto p=row+std::clamp(x,0,int(W)-1)*4;
            return std::clamp((int(p[0])+p[1]+p[2]-162)*2/3,0,255);
        };
        for(int x=-5;x<=5;x++)rolling+=relief(x);
        for(int x=0;x<W;x++){
            row[x*4+3]=rolling/11;
            rolling+=relief(x+6)-relief(x-5);
        }
    }
    return pixels;
}
void cut(Mesh& m){
    // On the joint there are two vertices even when the lapped halves
    // share an exact position. Keep them attached to their respective leaf.
    for(unsigned i=0;i<m.e.size();i+=3){
        float side=0;
        for(int j=0;j<3;j++)side+=m.v[m.e[i+j]].p.x;
        for(int j=0;j<3;j++){
            auto& n=m.e[i+j];
            Vertex v=m.v[n];
            if((int(v.group)==Dial||int(v.group)==Hinge) && std::abs(v.p.x)<.06f){
                v.p.x=std::copysign(.018f,side);
                n=unsigned(m.v.size());
                m.v.push_back(v);
            }
        }
    }
}
float ease(float x){x=clamp(x);return sq(x)*(3-2*x);}
float smooth(float a,float b,float t){return ease((t-a)/(b-a));}
// During loading each independent wheel coasts at its own rate. At an
// arbitrary Ready instant fit a Hermite curve from *that angle and speed*
// to the next aligned set of shoes. Never wait for a particular phase.
float registerAngle(float t,float start,int count,float rpm,float offset,float duration){
    const float speed=tau*rpm/60, step=tau/count;
    auto angle=[&](float now){return offset*step+now*speed;};
    if(start<0 || t<=start)return angle(t);
    const float before=angle(start);
    const float target=(speed>0?std::ceil(before/step+.44f):std::floor(before/step-.44f))*step;
    const float x=clamp((t-start)/duration);
    return lerp(before,target,ease(x))+duration*speed*x*sq(1-x);
}
}
Scene::Scene(const fs::path& assets,const fs::path& material,bool timber):oak(timber){
    auto link=[&](const char* fragment,const char* vertex="gate.vert"){
        GLuint program=glCreateProgram();
        for(auto [type,file]:{std::pair{GL_VERTEX_SHADER,vertex},std::pair{GL_FRAGMENT_SHADER,fragment}}){
            auto id=shader(type,assets/file);
            glAttachShader(program,id);
            glDeleteShader(id);
        }
        glLinkProgram(program);
        GLint ok=0;
        glGetProgramiv(program,GL_LINK_STATUS,&ok);
        if(!ok){
            char log[2048]={};
            glGetProgramInfoLog(program,sizeof log,nullptr,log);
            throw std::runtime_error(log);
        }
        return program;
    };
    program=link("light.frag");
    lightPass=link("depth.frag");
    polish=link("finish.frag","finish.vert");
    glGenFramebuffers(1,&detail);
    glGenTextures(1,&metal);
    glGenRenderbuffers(1,&depth);
    Mesh m;
    m.v.reserve(140000);m.e.reserve(420000);
    Portal portal(oak);
    auto pixels=readPlate(material);
    portal.build(m,pixels.data());
    Vestibule{m,portal}.build();
    hardware=unsigned(m.e.size());
    Smith(m).build();
    cut(m);
    solids=unsigned(m.e.size());
    effects(m,portal);
    total=unsigned(m.e.size());
    glGenTextures(1,&texture);
    glBindTexture(GL_TEXTURE_2D,texture);
    glTexImage2D(GL_TEXTURE_2D,0,GL_RGBA8,int(W),int(H),0,GL_RGBA,GL_UNSIGNED_BYTE,pixels.data());
    glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_MIN_FILTER,GL_LINEAR_MIPMAP_LINEAR);
    glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_MAG_FILTER,GL_LINEAR);
    glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_WRAP_S,GL_CLAMP_TO_EDGE);
    glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_WRAP_T,GL_CLAMP_TO_EDGE);
    glGenerateMipmap(GL_TEXTURE_2D);
    glGenTextures(1,&shadow);
    glActiveTexture(GL_TEXTURE1);
    glBindTexture(GL_TEXTURE_2D,shadow);
    glTexStorage2D(GL_TEXTURE_2D,1,GL_DEPTH_COMPONENT24,768,768);
    glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_MIN_FILTER,GL_LINEAR);
    glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_MAG_FILTER,GL_LINEAR);
    glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_WRAP_S,GL_CLAMP_TO_EDGE);
    glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_WRAP_T,GL_CLAMP_TO_EDGE);
    glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_COMPARE_MODE,GL_COMPARE_REF_TO_TEXTURE);
    glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_COMPARE_FUNC,GL_LEQUAL);
    glGenFramebuffers(1,&occluders);
    glBindFramebuffer(GL_FRAMEBUFFER,occluders);
    glFramebufferTexture2D(GL_FRAMEBUFFER,GL_DEPTH_ATTACHMENT,GL_TEXTURE_2D,shadow,0);
    const GLenum depthOnly[]={GL_NONE};
    glDrawBuffers(1,depthOnly);
    glReadBuffer(GL_NONE);
    if(glCheckFramebufferStatus(GL_FRAMEBUFFER)!=GL_FRAMEBUFFER_COMPLETE)
        throw std::runtime_error("shadow map");
    glBindFramebuffer(GL_FRAMEBUFFER,0);
    glActiveTexture(GL_TEXTURE0);
    glGenVertexArrays(1,&vao);
    glBindVertexArray(vao);
    glGenBuffers(1,&vertices);
    glBindBuffer(GL_ARRAY_BUFFER,vertices);
    glBufferData(GL_ARRAY_BUFFER,m.v.size()*sizeof(Vertex),m.v.data(),GL_STATIC_DRAW);
    glGenBuffers(1,&elements);
    glBindBuffer(GL_ELEMENT_ARRAY_BUFFER,elements);
    glBufferData(GL_ELEMENT_ARRAY_BUFFER,m.e.size()*sizeof(unsigned),m.e.data(),GL_STATIC_DRAW);
    glVertexAttribPointer(0,3,GL_FLOAT,GL_FALSE,sizeof(Vertex),nullptr);
    glVertexAttribPointer(1,3,GL_FLOAT,GL_FALSE,sizeof(Vertex),reinterpret_cast<void*>(offsetof(Vertex,n)));
    glVertexAttribPointer(2,4,GL_FLOAT,GL_FALSE,sizeof(Vertex),reinterpret_cast<void*>(offsetof(Vertex,u)));
    for(int i=0;i<3;i++)glEnableVertexAttribArray(i);
    if(glGetError()!=GL_NO_ERROR)throw std::runtime_error("mesh upload");
    glEnable(GL_DEPTH_TEST);
    glDepthFunc(GL_LEQUAL);
    glBlendFuncSeparate(GL_ONE,GL_ONE_MINUS_SRC_ALPHA,GL_ONE,GL_ONE_MINUS_SRC_ALPHA);
}
Scene::~Scene(){
    glDeleteProgram(program);
    glDeleteProgram(lightPass);
    glDeleteProgram(polish);
    glDeleteTextures(1,&metal);
    glDeleteFramebuffers(1,&detail);
    glDeleteRenderbuffers(1,&depth);
    glDeleteTextures(1,&shadow);
    glDeleteFramebuffers(1,&occluders);
    glDeleteBuffers(1,&vertices);
    glDeleteBuffers(1,&elements);
    glDeleteTextures(1,&texture);
    glDeleteVertexArrays(1,&vao);
}
// Sixteen million subsamples per frame are unnecessary for two tiny moving
// gears. Project a conservative box around each half of the mechanism,
// render only that geometry at twice the linear resolution and composite
// over the stone. The two volumes are wholly in front of their own leaves.
void Scene::drawMetal(int w,int h,float pixel,float yaw,float pupil){
    const float pivot=oak?512:491;
    float left=w,right=0,bottom=h,top=0;
    for(float x:{0.f,194.f})for(float z:{-3.f,47.f}){
        float ax=pivot+(x-pivot)*std::cos(yaw)-(z-46)*std::sin(yaw);
        float az=46+(x-pivot)*std::sin(yaw)+(z-46)*std::cos(yaw);
        if(az>=pupil)return;
        float k=eye/(pupil-az)/pixel;
        left=std::min(left,(ax-15)*k);
        right=std::max(right,(ax+15)*k);
        bottom=std::min(bottom,h*.5f+((oak?-19.5f:9.5f)-218)*k);
        top=std::max(top,h*.5f+((oak?-19.5f:9.5f)+218)*k);
    }
    if(left>w*.5f+2)return;
    // At closest approach 436 units of metal project to just under
    // 500 units at the gate plane. Fit the closed dial in one
    // draw. Keep the original sample grid once the leaves separate.
    int size=std::min(std::max(w,h),int(std::ceil(502/pixel))+8);
    if(size!=tile){
        tile=size;
        glActiveTexture(GL_TEXTURE2);
        glBindTexture(GL_TEXTURE_2D,metal);
        glTexImage2D(GL_TEXTURE_2D,0,GL_RGBA8,2*size,2*size,0,GL_RGBA,GL_UNSIGNED_BYTE,nullptr);
        glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_MIN_FILTER,GL_LINEAR);
        glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_MAG_FILTER,GL_LINEAR);
        glBindRenderbuffer(GL_RENDERBUFFER,depth);
        glRenderbufferStorage(GL_RENDERBUFFER,GL_DEPTH_COMPONENT24,2*size,2*size);
        glBindFramebuffer(GL_FRAMEBUFFER,detail);
        glFramebufferTexture2D(GL_FRAMEBUFFER,GL_COLOR_ATTACHMENT0,GL_TEXTURE_2D,metal,0);
        glFramebufferRenderbuffer(GL_FRAMEBUFFER,GL_DEPTH_ATTACHMENT,GL_RENDERBUFFER,depth);
        if(glCheckFramebufferStatus(GL_FRAMEBUFFER)!=GL_FRAMEBUFFER_COMPLETE)
            throw std::runtime_error("detail buffer");
        glActiveTexture(GL_TEXTURE0);
    }
    const int stride=yaw>0?std::min(tile,int(std::ceil(448/pixel))+8):tile;
    const int low=std::max(0,int(bottom)-2),high=std::min(h,int(top)+3);
    auto draw=[&](int lo,int hi){
        for(int y=low;y<high;y+=stride)for(int x=lo;x<hi;x+=stride){
            glBindFramebuffer(GL_FRAMEBUFFER,detail);
            glViewport(-2*x,-2*y,2*w,2*h);
            glClear(GL_COLOR_BUFFER_BIT|GL_DEPTH_BUFFER_BIT);
            glDrawElements(GL_TRIANGLES,solids-hardware,GL_UNSIGNED_INT,
                           reinterpret_cast<void*>(hardware*sizeof(unsigned)));
            glBindFramebuffer(GL_FRAMEBUFFER,0);
            glViewport(x,y,std::min(hi-x,stride),std::min(high-y,stride));
            glUseProgram(polish);
            glUniform1i(glGetUniformLocation(polish,"detail"),2);
            glUniform2f(glGetUniformLocation(polish,"corner"),x,y);
            glDisable(GL_DEPTH_TEST);
            glEnable(GL_BLEND);
            glBlendFunc(GL_ONE,GL_ONE_MINUS_SRC_ALPHA);
            glDrawArrays(GL_TRIANGLES,0,3);
            glDisable(GL_BLEND);
            glEnable(GL_DEPTH_TEST);
            glUseProgram(program);
        }
    };
    const int lo=std::max(0,int(w*.5f-right)-3);
    if(left<4)draw(lo,w-lo);
    else{
        int hi=std::min(w/2,int(w*.5f-left)+3);
        draw(lo,hi);
        draw(w-hi,w-lo);
    }
    glBlendFuncSeparate(GL_ONE,GL_ONE_MINUS_SRC_ALPHA,GL_ONE,GL_ONE_MINUS_SRC_ALPHA);
    glViewport(0,0,w,h);
}
void Scene::draw(int w,int h,const Passage& shot){
    const float t=shot.t, u=shot.u();
    // On departure the aligned mechanism travels in with the doors. The
    // independent crowns turn back to different detents after the bolts
    // are home. A deliberate return after the last stop takes up the play.
    auto gear=[&](int count,float rpm,float phase,float seconds){
        if(!shot.leaving && shot.offset<=0.f)return registerAngle(t,shot.trigger,count,rpm,phase,seconds/shot.rate);
        float r=clamp(u/seconds);
        return tau/count*std::copysign(1.f,rpm)*(1+phase*.47f)*(1-ease(r));
    };
    const float x=gear(24,1.66f,.23f,aligned);
    const float y=gear(12,-2.18f,.12f,.86f);
    const float z=gear(16,3.34f,.43f,.624f);
    // Each bar has a separate seat. Neither leaf can turn on one bar.
    const float north=std::abs(std::sin(12*x))+std::abs(std::sin(6*y))+std::abs(std::sin(8*z));
    const bool freed=u>=aligned && north<.001f;
    auto bolt=[&](float delay){
        float a=clamp((u-aligned-delay)/.514f);
        return freed?ease(a)+.052f*std::sin(tau*a)*sq(std::sin(pi*a)):0.f;
    };
    const float slide=bolt(.0f),lower=bolt(.136f);
    const bool unlatched=slide>=.99999f && lower>=.99999f;
    float r=unlatched?clamp((u-opened)/2.46f):0;
    float yaw=1.586f*ease(r)*(.79f+.21f*r)+.064f*sq(std::sin(pi*r));
    const float q=clamp((u-1.51f)/(end-1.51f));
    // The eye eases forward to inspect the dial, then moves through its
    // plane and under the inner arch. A slight change of height is real
    // parallax on all three sets of stone, including the lamps.
    const float lift=smooth(0,1.67f,u);
    const float pulse=shot.leaving?1.f:smooth(0,1.77f,t);
    // Ease slowly towards the silver even on a long, empty cache.
    // The clock can take over at any point without resetting the lens.
    const float move=shot.leaving?0.f:42.f*smooth(.14f,18.1f,t);
    const float lean=(10.f+move)*pulse*(1-lift);
    const float travel=sq(q)*(1.87f-.87f*q);
    const float pupil=eye-lean-78*lift-1230*travel;
    const float shoulder=std::sin(q*2*pi)*5.65f+std::sin(t*.54f)*2.34f*pulse*(1-q);
    const float rise=4.2f*lift+q*8+std::sin(4*pi*q)*5.4f*std::sin(pi*q);
    // Light follows the physical motion, including a late second bolt.
    const float phase=!shot.begun()?-1:(u<aligned?.34f*u/aligned:
                           u<opened?.34f+.185f*(u-aligned)/(opened-aligned):
                           .525f+(u-opened)*.481f);
    const float power=shot.leaving?.37f+.63f*smooth(-.47f,.73f,u):pulse;
    const float span=std::min(W/w,H/h)*.5f;
    auto setup=[&](GLuint pass){
        glUseProgram(pass);
        auto loc=[&](const char* s){return glGetUniformLocation(pass,s);};
        glUniform1i(loc("lightPass"),pass==lightPass);
        glUniform4f(loc("lens"),eye/(span*w),eye/(span*h),pupil,oak?-19.5f:9.5f);
        glUniform4f(loc("clockwork"),std::cos(yaw),std::sin(yaw),slide,oak?1:0);
        glUniform4f(loc("phase"),t,phase,power,freed?1:0);
        glUniform4f(loc("dolly"),shoulder,rise,lower,shot.warmth);
        glUniform4f(loc("stage"),u,r,travel,shot.opacity);
        glUniform3f(loc("spins"),x,y,z);
    };
    setup(lightPass);
    glBindFramebuffer(GL_FRAMEBUFFER,occluders);
    glViewport(0,0,768,768);
    glClear(GL_DEPTH_BUFFER_BIT);
    glDrawElements(GL_TRIANGLES,solids-hardware,GL_UNSIGNED_INT,reinterpret_cast<void*>(hardware*sizeof(unsigned)));
    glBindFramebuffer(GL_FRAMEBUFFER,0);
    setup(program);
    glUniform1i(glGetUniformLocation(program,"occlusion"),1);
    glViewport(0,0,w,h);
    glClearColor(0,0,0,0);
    glClear(GL_COLOR_BUFFER_BIT|GL_DEPTH_BUFFER_BIT);
    glDrawElements(GL_TRIANGLES,hardware,GL_UNSIGNED_INT,nullptr);
    if(pupil>63)drawMetal(w,h,span*2,yaw,pupil);
    glEnable(GL_BLEND);
    glDepthMask(GL_FALSE);
    glDrawElements(GL_TRIANGLES,total-solids,GL_UNSIGNED_INT,reinterpret_cast<void*>(solids*sizeof(unsigned)));
    glDepthMask(GL_TRUE);
    glDisable(GL_BLEND);
    // Fade the finished premultiplied frame exactly once. Independent
    // fades on the silver and the stone would expose doubled edges.
    if(shot.opacity<1){
        glDisable(GL_DEPTH_TEST);
        glEnable(GL_BLEND);
        glBlendColor(0,0,0,shot.opacity);
        glBlendFunc(GL_ZERO,GL_CONSTANT_ALPHA);
        glUseProgram(polish);
        glDrawArrays(GL_TRIANGLES,0,3);
        glDisable(GL_BLEND);
        glBlendFuncSeparate(GL_ONE,GL_ONE_MINUS_SRC_ALPHA,GL_ONE,GL_ONE_MINUS_SRC_ALPHA);
        glEnable(GL_DEPTH_TEST);
    }
    if(glGetError()!=GL_NO_ERROR)throw std::runtime_error("draw");
}
}
