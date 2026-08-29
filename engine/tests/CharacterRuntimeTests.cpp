#include "DesktopToy/CharacterRuntime.hpp"

#include <cassert>

using namespace desktop_toy;

int main() {
    CharacterDefinition girl{"girl01", "girl01.png", "girl01.plist", {
        {"idle", {"idle", "idle_", 4, 10.0F, PlaybackMode::loop}},
        {"curious", {"curious", "curious_", 2, 5.0F, PlaybackMode::holdLastFrame}}
    }};
    CharacterRuntime runtime(std::move(girl));
    assert(!runtime.play("missing"));
    assert(runtime.play("idle"));
    assert(runtime.update(0.11).frameName == "idle_1");
    assert(runtime.update(0.31).frameName == "idle_0");
    assert(runtime.play("curious", true));
    const auto last = runtime.update(1.0);
    assert(last.frameName == "curious_1");
    assert(last.completed);
}
