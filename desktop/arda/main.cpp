// The entrance has its own Wayland connection, underneath all windows.
// EOF (including a dead parent), a cancellation or a missing asset unmasks
// the static entrance/real desktop. No layer ever takes a seat or focus.
#include "scene.hpp"
#include "sound.hpp"
#include <wayland-client.h>
#include <wayland-egl.h>
#include <EGL/egl.h>
#include <EGL/eglext.h>
#include "viewporter.h"
#include "fractional-scale-v1.h"
#include "wlr-layer-shell-unstable-v1.h"
#include <array>
#include <algorithm>
#include <cerrno>
#include <chrono>
#include <csignal>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <memory>
#include <poll.h>
#include <stdexcept>
#include <unistd.h>

namespace {
using namespace arda;
using Clock=std::chrono::steady_clock;
double now(){return std::chrono::duration<double>(Clock::now().time_since_epoch()).count();}
void check(bool ok,const char* message){if(!ok)throw std::runtime_error(message);}
struct Graphics {
    EGLDisplay dpy;
    EGLSurface surface;
    EGLContext ctx;
    explicit Graphics(wl_display* display,wl_egl_window* native,int w=0,int h=0){
        dpy=display?eglGetDisplay(reinterpret_cast<EGLNativeDisplayType>(display)):
                    eglGetPlatformDisplay(EGL_PLATFORM_SURFACELESS_MESA,nullptr,nullptr);
        check(eglInitialize(dpy,nullptr,nullptr),"EGL init");
        const EGLint spec[]={EGL_RENDERABLE_TYPE,EGL_OPENGL_ES3_BIT,
            EGL_SURFACE_TYPE,native?EGL_WINDOW_BIT:EGL_PBUFFER_BIT,
            EGL_RED_SIZE,8,EGL_GREEN_SIZE,8,EGL_BLUE_SIZE,8,EGL_ALPHA_SIZE,8,
            EGL_DEPTH_SIZE,24,EGL_SAMPLE_BUFFERS,0,EGL_SAMPLES,0,EGL_NONE};
        EGLConfig config;
        EGLint n=0;
        check(eglChooseConfig(dpy,spec,&config,1,&n)&&n==1,"need RGBA8 and depth");
        const EGLint version[]={EGL_CONTEXT_CLIENT_VERSION,3,EGL_NONE};
        ctx=eglCreateContext(dpy,config,EGL_NO_CONTEXT,version);
        const EGLint size[]={EGL_WIDTH,w,EGL_HEIGHT,h,EGL_NONE};
        surface=native?eglCreateWindowSurface(dpy,config,reinterpret_cast<EGLNativeWindowType>(native),nullptr):
                       eglCreatePbufferSurface(dpy,config,size);
        check(eglMakeCurrent(dpy,surface,surface,ctx),"EGL context");
        eglSwapInterval(dpy,0);
    }
    ~Graphics(){
        eglMakeCurrent(dpy,EGL_NO_SURFACE,EGL_NO_SURFACE,EGL_NO_CONTEXT);
        eglDestroySurface(dpy,surface);
        eglDestroyContext(dpy,ctx);
        eglTerminate(dpy);
    }
};

struct Output {
    wl_output* output;
    std::string name;
    int scale=1;
};
void geometry(void*,wl_output*,int,int,int,int,int,const char*,const char*,int){}
void mode(void*,wl_output*,uint32_t,int,int,int){}
const wl_output_listener outputs={
    geometry,mode,[](void*,wl_output*){},
    [](void* data,wl_output*,int scale){static_cast<Output*>(data)->scale=scale;},
    [](void* data,wl_output*,const char* name){static_cast<Output*>(data)->name=name;},
    [](void*,wl_output*,const char*){}
};

struct Entrance {
    wl_display* display=wl_display_connect(nullptr);
    wl_compositor* compositor=nullptr;
    zwlr_layer_shell_v1* shell=nullptr;
    wp_viewporter* viewporter=nullptr;
    wp_fractional_scale_manager_v1* fractions=nullptr;
    wp_viewport* view=nullptr;
    std::vector<std::unique_ptr<Output>> list;
    wl_surface* surface=nullptr;
    zwlr_layer_surface_v1* layer=nullptr;
    int width=0,height=0,scale=120;
    bool open=true,changed=true;
    unsigned submittedFrames=0,shownFrames=0;

    template<typename T> static void bind(wl_registry* r,uint32_t id,const wl_interface& type,T*& slot){
        slot=static_cast<T*>(wl_registry_bind(r,id,&type,1));
    }
    static void global(void* data,wl_registry* r,uint32_t id,const char* name,uint32_t version){
        auto& a=*static_cast<Entrance*>(data);
        if(!strcmp(name,"wl_compositor"))bind(r,id,wl_compositor_interface,a.compositor);
        if(!strcmp(name,"zwlr_layer_shell_v1"))bind(r,id,zwlr_layer_shell_v1_interface,a.shell);
        if(!strcmp(name,"wp_viewporter"))bind(r,id,wp_viewporter_interface,a.viewporter);
        if(!strcmp(name,"wp_fractional_scale_manager_v1"))
            bind(r,id,wp_fractional_scale_manager_v1_interface,a.fractions);
        if(!strcmp(name,"wl_output")&&version>=4){
            auto& it=*a.list.emplace_back(std::make_unique<Output>());
            it.output=static_cast<wl_output*>(wl_registry_bind(r,id,&wl_output_interface,4));
            wl_output_add_listener(it.output,&outputs,&it);
        }
    }
    static void configure(void* data,zwlr_layer_surface_v1* l,uint32_t seq,uint32_t w,uint32_t h){
        auto& a=*static_cast<Entrance*>(data);
        zwlr_layer_surface_v1_ack_configure(l,seq);
        a.width=int(w);a.height=int(h);a.changed=true;
    }
    static void sizing(void* data,wp_fractional_scale_v1*,uint32_t scale){
        auto& a=*static_cast<Entrance*>(data);
        a.scale=int(scale);a.changed=true;
    }
    explicit Entrance(const std::string& target){
        check(display,"no display");
        static const wl_registry_listener globals={global,[](void*,wl_registry*,uint32_t){}};
        auto r=wl_display_get_registry(display);
        wl_registry_add_listener(r,&globals,this);
        check(wl_display_roundtrip(display)>=0 && wl_display_roundtrip(display)>=0,"output names");
        check(compositor && shell && viewporter,"no layer or viewporter");
        wl_output* chosen=nullptr;
        for(auto& it:list)if(it->name==target){chosen=it->output;scale=it->scale*120;break;}
        check(chosen,"output gone");
        surface=wl_compositor_create_surface(compositor);
        view=wp_viewporter_get_viewport(viewporter,surface);
        if(fractions){
            auto f=wp_fractional_scale_manager_v1_get_fractional_scale(fractions,surface);
            static const wp_fractional_scale_v1_listener l={sizing};
            wp_fractional_scale_v1_add_listener(f,&l,this);
        }
        auto empty=wl_compositor_create_region(compositor);
        wl_surface_set_input_region(surface,empty);
        wl_region_destroy(empty);
        layer=zwlr_layer_shell_v1_get_layer_surface(shell,surface,chosen,
                     ZWLR_LAYER_SHELL_V1_LAYER_BOTTOM,"westlands-arda");
        static const zwlr_layer_surface_v1_listener listener={
            configure,[](void* data,zwlr_layer_surface_v1*){static_cast<Entrance*>(data)->open=false;}
        };
        zwlr_layer_surface_v1_add_listener(layer,&listener,this);
        zwlr_layer_surface_v1_set_anchor(layer,15);
        zwlr_layer_surface_v1_set_exclusive_zone(layer,-1);
        zwlr_layer_surface_v1_set_keyboard_interactivity(layer,0);
        wl_surface_commit(surface);
        check(wl_display_roundtrip(display)>=0,"initial configure");
    }
    ~Entrance(){
        zwlr_layer_surface_v1_destroy(layer);
        wp_viewport_destroy(view);
        wl_surface_destroy(surface);
        wl_display_flush(display);
        wl_display_disconnect(display);
    }
    void submitted(){
        ++submittedFrames;
        auto cb=wl_surface_frame(surface);
        static const wl_callback_listener done={[](void* data,wl_callback* c,uint32_t){
            ++static_cast<Entrance*>(data)->shownFrames;
            wl_callback_destroy(c);
        }};
        wl_callback_add_listener(cb,&done,this);
    }
    Chimes sound;
    char requested=0;
    bool allowFade=false;
    bool lamplit=false;
    bool command(int timeout){
        // EGL has another event queue on this socket. A buffer release can
        // wake poll() with no event at all for the default queue. In that
        // case a blocking dispatch here would stop servicing the parent.
        while(wl_display_prepare_read(display)!=0)
            if(wl_display_dispatch_pending(display)<0||!open)return false;
        int f=wl_display_flush(display);
        if(f<0&&errno!=EAGAIN){wl_display_cancel_read(display);return false;}
        pollfd p[]={{STDIN_FILENO,POLLIN,0},{wl_display_get_fd(display),short(POLLIN|(f<0?POLLOUT:0)),0}};
        int ready=poll(p,2,timeout);
        if(ready<0){const int e=errno;wl_display_cancel_read(display);return e==EINTR;}
        if(p[1].revents&POLLIN){
            if(wl_display_read_events(display)<0)return false;
        }else wl_display_cancel_read(display);
        if(p[1].revents&(POLLERR|POLLHUP|POLLNVAL))return false;
        if(p[0].revents){
            char token=0;
            if(read(0,&token,1)!=1)return false;
            if(token=='.')allowFade=true;
            else if(token=='h'||token=='v'){
                lamplit=token=='h';
                if(getenv("WESTLANDS_ENTRY_PROFILE")){puts(lamplit?"beyond hearth":"beyond valley");fflush(stdout);}
            }
            else if(token=='m')sound.quiet();
            else if(token=='+'||token=='>'||token=='-')requested=token;
            else if(token!='\n')return false;
        }
        return wl_display_dispatch_pending(display)>=0&&open;
    }
    void run(const fs::path& dir,bool retreat,const std::string& selection){
        requested=retreat?'-':0;
        while(open&&(!width||!height))if(!command(100))return;
        if(!command(0))return;
        // Mesa can acquire the first back buffer at eglMakeCurrent().
        // Resizing a logical-sized native window after that point leaves
        // the first paint cropped to its lower left at fractional scale.
        auto pixels=[&](){
            check(width>0 && height>0 && scale>0 && scale<1000,"output changed");
            int w=int((int64_t(width)*scale+60)/120);
            int h=int((int64_t(height)*scale+60)/120);
            check(w>=64 && h>=64 && w<=16384 && h<=16384,"size");
            wp_viewport_set_destination(view,width,height);
            changed=false;
            return std::pair(w,h);
        };
        auto [w,h]=pixels();
        std::unique_ptr<wl_egl_window,decltype(&wl_egl_window_destroy)> native(
            wl_egl_window_create(surface,w,h),wl_egl_window_destroy);
        check(native!=nullptr,"window");
        Graphics graphics(display,native.get());
        Scene scene(dir,dir/"schist.png",false);
        bool mapped=false,announced=false;
        unsigned closed=0;
        // A fast return may already have a usable scene before EGL has
        // its first buffer. Remember the signal through initial configure.
        const bool trace=getenv("WESTLANDS_LAB") && getenv("WESTLANDS_ENTRY_PROFILE");
        std::vector<int> times;
        double start=now(),next=start;
        auto millis=[](){return std::chrono::duration_cast<std::chrono::milliseconds>(
            std::chrono::system_clock::now().time_since_epoch()).count();};
        Passage shot{0,-1,1,retreat};
        sound.begin(dir.parent_path().parent_path()/"study",selection,start,shot);
        float fading=-1;
        unsigned sampleStart=0;
        bool measuring=false;
        while(command(0)){
            const double at=now();
            float step=float(at-start)-shot.t;
            shot.t+=step;
            shot.warmth=std::clamp(shot.warmth+(lamplit?1:-1)*step*4.f,0.f,1.f);
            if(requested){
                bool wasMoving=shot.begun();
                float here=wasMoving?std::clamp(shot.u(),0.f,end):(requested=='-'?end:0.f);
                shot.leaving=requested=='-';
                shot.rate=shot.leaving?withdrawalRate:(requested=='>'?repeatRate:1.f);
                shot.trigger=shot.t;
                shot.offset=shot.leaving?end-here:here;
                sampleStart=submittedFrames;
                measuring=!shot.leaving && here<=.001f;
                if(!shot.leaving)allowFade=false;
                fading=-1;
                shot.opacity=1;
                announced=false;
                closed=0;
                sound.sync(shot);
                requested=0;
                next=at;
                if(trace)times.clear();
                printf("passage %c %lld %.4f %.3f\n",shot.leaving?'o':'i',
                       static_cast<long long>(millis()),here,shot.rate);
                fflush(stdout);
            }
            if(shot.begun()){
                if(!shot.leaving && shot.u()>=end)break;
                // During alignment only this process is painting. If the
                // compositor cannot keep up, reserve time for both scenes
                // before the view wakes. Never hold the mechanical clock.
                if(measuring && shot.u()>=.93f){
                    measuring=false;
                    if(shownFrames>=sampleStart && shownFrames-sampleStart<34*(shot.t-shot.trigger)){
                        puts("gate-busy");fflush(stdout);
                    }
                }
                // Wait for the compositor callback for the opaque frame,
                // never just the computed instant the leaves should meet.
                if(shot.leaving && closed && shownFrames>=closed && !announced){
                    puts("sealed");fflush(stdout);announced=true;
                }
                if(shot.leaving && shot.u()<=0 && allowFade && fading<0){fading=shot.t;sound.sync(shot,fading);}
                if(fading>=0){
                    float f=(shot.t-fading)/fadeSeconds;
                    if(f>=1)break;
                    shot.opacity=1-f*f*(3-2*f);
                }
                if(shot.leaving && shot.t-shot.trigger>8.f)break;
            }
            // One outstanding callback. Two submissions may look faster
            // here yet deliver half as many distinct poses on screen.
            const bool frame=submittedFrames==shownFrames;
            if(!frame || at<next){
                if(!command(frame?int(std::ceil((next-at)*1000)):46))break;
                continue;
            }
            if(changed){
                auto [nextW,nextH]=pixels();
                if(w!=nextW || h!=nextH){
                    w=nextW;
                    h=nextH;
                    wl_egl_window_resize(native.get(),w,h,0,0);
                }
            }
            scene.draw(w,h,shot);
            if(!mapped && !command(0))break;
            submitted();
            check(eglSwapBuffers(graphics.dpy,graphics.surface),"swap");
            if(!mapped){puts("shown");fflush(stdout);mapped=true;}
            if(shot.leaving && !closed && shot.u()<=opened-.035f)closed=submittedFrames;
            if(trace && shot.begun())times.push_back(int(std::round((shot.t-shot.trigger)*1000)));
            // While a cold graphics pipeline is being built the only
            // motion is a slow drift. Give the APU headroom until release.
            next=at+1./(shot.begun()?62:shot.t<1.8f?22:15);
        }
        if(trace && !times.empty()){
            printf("submits");
            for(auto ms:times)printf(" %d",ms);
            puts("");
            fflush(stdout);
        }
    }
};

// The review tool renders exactly the installed mesh and shaders to raw
// premultiplied RGBA, with deterministic timing and no Wayland connection.
void render(char** args){
    int w=atoi(args[4]), h=atoi(args[5]), count=atoi(args[9]);
    float start=std::stof(args[6]),trigger=std::stof(args[7]),fps=std::stof(args[8]);
    check(w>=64&&w<=8192&&h>=64&&h<=8192&&count>0&&count<30000&&fps>=1,"frame range");
    fs::path dir=args[2],material=args[3];
    Graphics graphics(nullptr,nullptr,w,h);
    fprintf(stderr,"%s %dx%d\n",glGetString(GL_RENDERER),w,h);
    Scene scene(dir,material,material.filename()=="oak.png");
    std::vector<unsigned char> rgba(w*h*4);
    for(int i=0;i<count;i++){
        bool exit=!strcmp(args[1],"--withdraw");
        float rate=exit?withdrawalRate:(!strcmp(args[1],"--repeat")?repeatRate:1.f);
        float t=start+i/fps;
        float f=std::clamp((t-trigger-end/rate)/fadeSeconds,0.f,1.f);
        scene.draw(w,h,{t,trigger,rate,exit,exit?1-f*f*(3-2*f):1.f});
        glReadPixels(0,0,w,h,GL_RGBA,GL_UNSIGNED_BYTE,rgba.data());
        check(fwrite(rgba.data(),1,rgba.size(),stdout)==rgba.size(),"write frame");
    }
}
}
int main(int argc,char** argv){
    try {
        if((argc==4||argc==5) && (!strcmp(argv[1],"--output") || !strcmp(argv[1],"--depart"))){
            // Bounds even a wedged connection in addition to the shell's watchdog.
            alarm(120);
            Entrance(argv[2]).run(argv[3],!strcmp(argv[1],"--depart"),argc==5?argv[4]:"");
        }else if(argc==10 && (!strcmp(argv[1],"--render") || !strcmp(argv[1],"--withdraw") || !strcmp(argv[1],"--repeat")))render(argv);
        else return 2;
        return 0;
    }catch(const std::exception& ex){
        fprintf(stderr,"Arda: %s\n",ex.what());
        return 1;
    }
}
