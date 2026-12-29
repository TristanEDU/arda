#pragma once
#include "motion.hpp"
#include <filesystem>
#include <mutex>
#include <thread>

namespace arda {
// One optional stream for the first screen. The Wayland thread never
// waits for a sound server, a decoder, an audio device or a test capture.
class Chimes {
    std::mutex latch;
    Passage state{};
    float fade=-1;
    bool quieted=false;
    std::jthread worker;
    void play(std::stop_token stop,const std::filesystem::path& root,
              const std::string& selection,double start);
public:
    void begin(const std::filesystem::path& root,const std::string& selection,double start,const Passage& shot);
    void sync(const Passage& shot,float at=-1);
    void quiet(){quieted=true;worker.request_stop();}
};
}
