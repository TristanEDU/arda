// Shared by the mesh, the progress receipts and the two-channel foley
// renderer. Positions are measured in seconds of normal mechanical travel.
#pragma once
#include <algorithm>
#include <cmath>
namespace arda {
constexpr float aligned=1.04f, opened=1.72f, end=5.04f;
constexpr float repeatRate=1.56f, withdrawalRate=1.21f;
constexpr float fadeSeconds=.77f;

struct Passage {
    float t,trigger,rate;
    bool leaving;
    float opacity=1,offset=0,warmth=0;
    bool begun()const{return trigger>=0 && t>=trigger;}
    float u()const {
        if(!begun())return leaving?end:-1.f;
        float x=offset+(t-trigger)*rate;
        return leaving?end-x:x;
    }
};
}
