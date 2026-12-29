// Short, non-musical recordings already used by the house. The gate runs
// while Godot is still importing and while it sleeps. Its three faders
// correspond to weather, interaction and navigation in the study.
#pragma once
#include "motion.hpp"
#include <sndfile.h>
#include <array>
#include <charconv>
#include <filesystem>
#include <fstream>
#include <cstdlib>
#include <memory>
#include <string>
#include <string_view>
#include <vector>

namespace arda {
struct Levels {
    float master=.78f,air=.33f,pins=.42f,walk=.23f;
    bool quiet=false;
    bool audible() const {return !quiet && master>0 && (air>0||pins>0||walk>0);}
    bool set(std::string_view key,std::string_view s){
        float* value=nullptr;
        if(key=="gain")value=&master;
        else if(key=="0")value=&air;
        else if(key=="1")value=&pins;
        else if(key=="3")value=&walk;
        else if(key=="mute"){
            if(s!="true" && s!="false")return false;
            quiet=s=="true";
        }
        if(value){
            auto [p,ec]=std::from_chars(s.begin(),s.end(),*value);
            if(ec!=std::errc{}||p!=s.end()||!(*value>=0 && *value<=1))return false;
        }
        return true;
    }
    static Levels read(const std::filesystem::path& path){
        Levels levels;
        std::error_code ec;
        if(!std::filesystem::exists(path,ec) && !ec)return levels;
        Levels silent;
        silent.quiet=true;
        if(ec || !std::filesystem::is_regular_file(path,ec) ||
            std::filesystem::file_size(path,ec)>1024*1024 || ec)return silent;
        std::ifstream config(path);
        bool section=false,found=false;
        for(std::string line;std::getline(config,line);){
            if(line.empty())continue;
            if(line.back()=='\r')line.pop_back();
            if(line.empty())continue;
            if(line[0]=='['){
                section=line=="[study]";
                found|=section;
            }else if(section){
                auto at=line.find('=');
                if(at!=std::string::npos && !levels.set(line.substr(0,at),line.substr(at+1)))return silent;
            }
        }
        return found && config.eof()?levels:silent;
    }
    static Levels current(std::string_view selection){
        if(selection=="profile"){
            const char* data=std::getenv("XDG_DATA_HOME");
            const char* home=std::getenv("HOME");
            std::filesystem::path root;
            if(data && data[0]=='/')root=data;
            else if(home && home[0]=='/')root=std::filesystem::path(home)/".local/share";
            else {Levels muted;muted.quiet=true;return muted;}
            return read(root/"godot/app_userdata/The Wizard's Study/study.cfg");
        }
        Levels v;
        for(auto* value:{&v.master,&v.air,&v.pins,&v.walk}){
            int gain=0;
            auto [p,e]=std::from_chars(selection.begin(),selection.end(),gain);
            bool last=value==&v.walk;
            if(e!=std::errc{} || gain<0 || gain>100 ||
               (last ? p!=selection.end() : p==selection.end()||*p!=',')){
                v.quiet=true;
                break;
            }
            *value=gain/100.f;
            if(!last)selection.remove_prefix(p-selection.begin()+1);
        }
        return v;
    }
};
struct Stereo {
    float l=0,r=0;
    Stereo operator*(float k)const{return {l*k,r*k};}
    Stereo operator+(Stereo x)const{return {l+x.l,r+x.r};}
    Stereo pan(float x)const{return {l*(1-x),r*(1+x)};}
};
static_assert(sizeof(Stereo)==sizeof(float)*2);
struct Sample {
    std::vector<Stereo> data;
    float hz=48000;
    void open(const std::filesystem::path& path,float limit){
        SF_INFO info{};
        std::unique_ptr<SNDFILE,decltype(&sf_close)> f(sf_open(path.c_str(),SFM_READ,&info),&sf_close);
        if(!f || info.channels!=2 || info.samplerate<22050 || info.samplerate>48000 || info.frames<4)return;
        hz=info.samplerate;
        const size_t n=std::min<size_t>(info.frames,size_t(limit*hz));
        std::vector<float> raw(n*2);
        if(sf_readf_float(f.get(),raw.data(),n)!=sf_count_t(n))return;
        data.reserve(n);
        for(size_t i=0;i<n;i++)data.push_back({raw[2*i],raw[2*i+1]});
    }
    Stereo at(float t)const{
        const float x=t*hz;
        if(t<0 || x+1>=data.size())return {};
        size_t i=size_t(x);
        return data[i]*(1-(x-i))+data[i+1]*(x-i);
    }
    Stereo loop(float t)const{
        if(data.size()<size_t(hz*2))return {};
        const float overlap=.65f, period=float(data.size()-2)/hz-overlap;
        const float x=t-period*std::floor(t/period);
        if(x>=overlap)return at(x);
        return at(x)*(x/overlap)+at(x+period)*(1-x/overlap);
    }
};
// Locate the transient inside each recording, then put that transient on
// the event. This is important when the mechanism runs faster on return.
struct Foley {
    Levels level;
    Sample click,iron,weight,sole,heel,wind,water,eaves;
    explicit Foley(const std::filesystem::path& study,Levels volume):level(volume){
        if(!level.audible())return;
        if(level.pins>0 || level.walk>0){
            click.open(study/"detent.ogg",1);
            iron.open(study/"push.ogg",1);
            weight.open(study/"pull.ogg",1);
            sole.open(study/"step0.ogg",1);
            heel.open(study/"step1.ogg",1);
        }
        if(level.air>0){
            wind.open(study/"firs.ogg",22);
            water.open(study/"river.ogg",12);
            eaves.open(study/"eaves.ogg",13);
        }
    }
    static float ramp(float x,float a,float b){
        const float k=std::clamp((x-a)/(b-a),0.f,1.f);
        return k*k*(3-2*k);
    }
    Stereo at(const Passage& shot,float fade=-1)const{
        if(!level.audible())return {};
        const float t=shot.t, u=shot.u();
        const bool out=shot.leaving;
        const float tail=out?(fade<0?1:1-ramp(t,fade,fade+fadeSeconds-.025f)):
                              1-ramp(u,end-.54f,end-.03f);
        const float envelope=ramp(t,0,out?.31f:.64f)*tail*level.master;
        if(envelope<=0)return {};
        Stereo sound;
        if(level.air>0){
            // The draft along the stone sill gives way to the water
            // outside. The music channel stays entirely with the room.
            const float gap=ramp(u,1.43f,3.85f);
            const float eddy=.5f+.5f*std::sin(.84f*t);
            const float distance=1-ramp(u,2.55f,4.83f);
            auto bed=wind.loop(t*.74f+3.2f)*(.94f+.22f*eddy);
            bed=bed+eaves.loop(t*.63f+1.3f).pan(.21f)*(.53f+.72f*(1-eddy));
            bed=bed+water.loop(t*.83f+4.9f).pan(-.17f)*(1.29f*gap);
            sound=bed*(level.air*distance);
        }
        if(shot.begun()){
            const float from=out?end-shot.offset:shot.offset;
            const float pitch=1+.27f*(shot.rate-1);
            Stereo pins,steps;
            auto place=[&](Stereo& channel,const Sample& sample,float event,float peak,
                           float speed,float strength,float side){
                if(out?event>from+.001f:event<from-.001f)return;
                // Time is sampled from the mechanical clock. Audio never
                // plays queued catch-up events after a long rendering frame.
                float age=(out?event-u:u-event)/shot.rate;
                float x=peak+speed*pitch*age;
                if(x<0 || x>1.2f)return;
                auto dry=sample.at(x).pan(side);
                auto stone=sample.at(x-.073f*speed).pan(-side*.7f)*.27f+
                           sample.at(x-.164f*speed).pan(-side*.4f)*.12f;
                channel=channel+(dry+stone)*strength;
            };
            if(level.pins>0){
                // Three crowns, an upper and a lower bar, and the two
                // separate shoulders of the great latch.
                place(pins,click,.624f,.047f,1.32f,.85f,-.27f);
                place(pins,click,.86f,.047f,1.01f,.97f,.24f);
                place(pins,click,aligned,.047f,.77f,1.45f,0);
                place(pins,iron,out?1.14f:1.54f,.465f,.74f,1.01f,-.26f);
                place(pins,weight,out?1.04f:1.68f,.491f,.62f,1.39f,.25f);
                place(pins,heel,out?1.04f:1.69f,.065f,.55f,.8f,.08f);
                if(out)place(pins,heel,.34f,.065f,.55f,.64f,0);
            }
            if(level.walk>0){
                place(steps,iron,2.42f,.465f,.31f,1.36f,-.39f);
                place(steps,weight,2.89f,.491f,.29f,1.64f,.38f);
                place(steps,iron,3.31f,.465f,.47f,.59f,.45f);
                place(steps,heel,3.68f,.065f,.69f,.76f,-.15f);
                place(steps,sole,4.32f,.084f,.76f,.74f,.15f);
                if(out){
                    place(steps,sole,opened+.03f,.084f,.42f,1.19f,-.12f);
                    place(steps,heel,opened,.065f,.28f,1.65f,.12f);
                    place(steps,iron,opened,.465f,.38f,1.16f,.04f);
                }else place(steps,sole,opened,.084f,.45f,.8f,-.06f);
            }
            // A reversal cuts the old tail and eases in the moving mass.
            sound=sound+(pins*level.pins+steps*level.walk)*ramp(t-shot.trigger,0,.029f);
        }
        auto limit=[](float x){return x/std::sqrt(1+x*x);};
        return {limit(sound.l*envelope),limit(sound.r*envelope)};
    }
};
}
