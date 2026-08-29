#include "DesktopToy/CharacterRuntime.hpp"

#include <algorithm>
#include <cmath>
#include <stdexcept>

namespace desktop_toy {

CharacterRuntime::CharacterRuntime(CharacterDefinition definition) : definition_(std::move(definition)) {
    if (definition_.id.empty()) throw std::invalid_argument("character id is required");
}

bool CharacterRuntime::play(const std::string& clipName, bool restart) {
    const auto found = definition_.clips.find(clipName);
    if (found == definition_.clips.end() || found->second.frameCount == 0 || found->second.framesPerSecond <= 0) return false;
    if (activeClip_ != clipName || restart) {
        activeClip_ = clipName;
        elapsed_ = 0;
    }
    return true;
}

FrameSample CharacterRuntime::update(double deltaSeconds) {
    const auto found = definition_.clips.find(activeClip_);
    if (found == definition_.clips.end()) return {};
    const auto& clip = found->second;
    elapsed_ += std::max(0.0, deltaSeconds);
    const auto rawFrame = static_cast<std::uint64_t>(std::floor(elapsed_ * clip.framesPerSecond));
    std::uint64_t frame = rawFrame;
    bool completed = false;
    if (clip.playback == PlaybackMode::loop) {
        frame %= clip.frameCount;
    } else if (frame >= clip.frameCount) {
        frame = clip.frameCount - 1;
        completed = true;
    }
    return {clip.framePrefix + std::to_string(frame), completed};
}

} // namespace desktop_toy
