#pragma once

#include "DesktopToy/CharacterRuntime.hpp"

#if DESKTOP_TOY_WITH_COCOS2DX
#include "cocos2d.h"

namespace desktop_toy {

class CocosCharacterLayer final : public cocos2d::Layer {
public:
    static CocosCharacterLayer* create(CharacterDefinition definition);
    bool play(const std::string& clipName, bool restart = false);
    void update(float deltaSeconds) override;
    void setFacingRight(bool facingRight);

private:
    bool initWithDefinition(CharacterDefinition definition);
    CharacterRuntime runtime_{{"invalid", "", "", {}}};
    cocos2d::Sprite* sprite_ = nullptr;
};

} // namespace desktop_toy
#endif
