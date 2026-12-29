#include "sound.hpp"
#include "foley.hpp"
#include <pulse/pulseaudio.h>
#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <sys/stat.h>
#include <unistd.h>

namespace arda {
namespace {
constexpr int hz=48000;
using namespace std::chrono_literals;
double now(){return std::chrono::duration<double>(std::chrono::steady_clock::now().time_since_epoch()).count();}
bool flag(const char* name){auto value=std::getenv(name);return value && !std::strcmp(value,"1");}
struct Output {
    pa_mainloop* loop=pa_mainloop_new();
    pa_context* server=nullptr;
    pa_stream* stream=nullptr;
    bool open(){
        if(!loop)return false;
        server=pa_context_new(pa_mainloop_get_api(loop),"Arda");
        return server && pa_context_connect(server,nullptr,PA_CONTEXT_NOAUTOSPAWN,nullptr)==0;
    }
    bool pump(){
        if(pa_mainloop_iterate(loop,0,nullptr)<0)return false;
        auto state=pa_context_get_state(server);
        if(!PA_CONTEXT_IS_GOOD(state))return false;
        if(state==PA_CONTEXT_READY && !stream){
            pa_sample_spec spec{PA_SAMPLE_FLOAT32NE,hz,2};
            pa_proplist* props=pa_proplist_new();
            if(!props)return false;
            pa_proplist_sets(props,PA_PROP_MEDIA_ROLE,"game");
            pa_proplist_sets(props,PA_PROP_MEDIA_NAME,"Gates of Arda");
            pa_proplist_sets(props,PA_PROP_APPLICATION_ID,"org.westlands.gates");
            stream=pa_stream_new_with_proplist(server,"Gates of Arda",&spec,nullptr,props);
            pa_proplist_free(props);
            if(!stream)return false;
            constexpr auto bytes=hz*sizeof(Stereo)/1000;
            pa_buffer_attr buffer{bytes*120,bytes*54,0,bytes*10,UINT32_MAX};
            auto flags=pa_stream_flags_t(PA_STREAM_ADJUST_LATENCY|PA_STREAM_INTERPOLATE_TIMING|
                                          PA_STREAM_AUTO_TIMING_UPDATE|PA_STREAM_DONT_INHIBIT_AUTO_SUSPEND);
            if(pa_stream_connect_playback(stream,nullptr,&buffer,flags,nullptr,nullptr)<0)return false;
        }
        return !stream || PA_STREAM_IS_GOOD(pa_stream_get_state(stream));
    }
    ~Output(){
        if(stream){pa_stream_disconnect(stream);pa_stream_unref(stream);}
        if(server){pa_context_disconnect(server);pa_context_unref(server);}
        if(loop)pa_mainloop_free(loop);
    }
};
}
void Chimes::sync(const Passage& shot,float at){
    std::lock_guard<std::mutex> guard(latch);
    state=shot;
    fade=at;
}
void Chimes::begin(const std::filesystem::path& root,const std::string& selection,double start,const Passage& shot){
    if(quieted || selection.empty() || selection=="quiet")return;
    sync(shot);
    try{
        worker=std::jthread([this,root,selection,start](std::stop_token stop){
            try{play(stop,root,selection,start);}catch(...){/* The door also works in silence. */}
        });
    }catch(...){}
}
void Chimes::play(std::stop_token stop,const std::filesystem::path& root,
                  const std::string& selection,double start){
    const bool lab=flag("WESTLANDS_LAB");
    if(lab && !flag("WESTLANDS_ENTRY_MIX"))return;
    auto levels=Levels::current(selection);
    if(!levels.audible())return;
    Foley mix(root,levels);
    if(stop.stop_requested())return;
    std::array<Stereo,960> block;
    auto fill=[&](double time,size_t count){
        Passage shot;
        float last;
        {
            std::lock_guard<std::mutex> guard(latch);
            shot=state;
            last=fade;
        }
        for(size_t i=0;i<count;i++){
            shot.t=float(time+i/double(hz));
            block[i]=mix.at(shot,last);
        }
    };
    if(lab){
        // Dummy path, only in a confined walkthrough. Resample the exact
        // same block clock directly. No connection to a real sound server.
        const char* home=std::getenv("HOME");
        const char* temp=std::getenv("XDG_RUNTIME_DIR");
        if(!home || !std::strstr(home,"/study-test.") || !temp ||
           !std::string_view(temp).starts_with("/tmp/w."))return;
        auto dir=std::filesystem::path(temp)/"music-stand";
        struct stat st{};
        if(lstat(dir.c_str(),&st)||!S_ISDIR(st.st_mode)||st.st_uid!=geteuid())return;
        using namespace std::chrono;
        auto epoch=duration_cast<microseconds>(system_clock::now().time_since_epoch()).count()-
                   int64_t((now()-start)*1e6);
        auto name=dir/("doors-"+std::to_string(epoch)+".f32");
        auto close=[](FILE* f){std::fclose(f);};
        std::unique_ptr<FILE,decltype(close)> file(std::fopen(name.c_str(),"wbx"),close);
        if(!file)return;
        int64_t next=0;
        for(;;){
            int64_t target=int64_t((now()-start)*hz);
            while(next<target){
                size_t n=std::min<size_t>(block.size(),target-next);
                fill(next/double(hz),n);
                if(std::fwrite(block.data(),sizeof(Stereo),n,file.get())!=n)return;
                next+=n;
            }
            if(stop.stop_requested())return;
            std::this_thread::sleep_for(4ms);
        }
    }
    Output out;
    if(!out.open())return;
    double cursor=-1;
    while(!stop.stop_requested()){
        if(!out.pump())return;
        if(out.stream && pa_stream_get_state(out.stream)==PA_STREAM_READY){
            size_t bytes=pa_stream_writable_size(out.stream);
            if(bytes==size_t(-1))return;
            size_t n=std::min(block.size(),bytes/sizeof(Stereo));
            if(n){
                pa_usec_t usec=0;
                int negative=0;
                double lead=.021;
                if(pa_stream_get_latency(out.stream,&usec,&negative)==0)
                    lead=negative?0:std::min(.17,usec*1e-6);
                double stamp=now()-start+lead;
                // A late device, first connection or underrun starts at
                // the current hinge position. Normal callbacks share
                // one continuous sample cursor instead of polling jitter.
                if(cursor<stamp-.05 || cursor>stamp+.09)cursor=stamp;
                fill(cursor,n);
                if(pa_stream_write(out.stream,block.data(),n*sizeof(Stereo),nullptr,0,PA_SEEK_RELATIVE)<0)return;
                cursor+=n/double(hz);
                continue;
            }
        }else if(now()-start>1.4)return;
        std::this_thread::sleep_for(3ms);
    }
}
}
