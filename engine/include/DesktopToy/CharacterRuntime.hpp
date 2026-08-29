#pragma once

#include <cstdint>
#include <string>
#include <unordered_map>

namespace desktop_toy {

enum class PlaybackMode { loop, once, holdLastFrame };

struct ClipDefinition {
    std::string name;
    std::string framePrefix;
    std::uint32_t frameCount = 0;
    float framesPerSecond = 12.0F;
    PlaybackMode playback = PlaybackMode::loop;
};

struct CharacterDefinition {
    std::string id;
    std::string atlasImage;
    std::string atlasMetadata;
    std::unordered_map<std::string, ClipDefinition> clips;
};

struct FrameSample {
    std::string frameName;
    bool completed = false;
};

class CharacterRuntime final {
public:
    explicit CharacterRuntime(CharacterDefinition definition);
    bool play(const std::string& clipName, bool restart = false);
    FrameSample update(double deltaSeconds);
    const CharacterDefinition& definition() const noexcept { return definition_; }
    const std::string& activeClip() const noexcept { return activeClip_; }

private:
    CharacterDefinition definition_;
    std::string activeClip_;
    double elapsed_ = 0.0;
};

} // namespace desktop_toy
