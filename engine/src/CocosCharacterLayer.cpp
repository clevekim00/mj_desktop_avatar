#include "DesktopToy/CocosCharacterLayer.hpp"

#if DESKTOP_TOY_WITH_COCOS2DX
namespace desktop_toy {

CocosCharacterLayer* CocosCharacterLayer::create(CharacterDefinition definition) {
    auto* layer = new (std::nothrow) CocosCharacterLayer();
    if (layer && layer->initWithDefinition(std::move(definition))) {
        layer->autorelease();
        return layer;
    }
    delete layer;
    return nullptr;
}

bool CocosCharacterLayer::initWithDefinition(CharacterDefinition definition) {
    if (!Layer::init()) return false;
    runtime_ = CharacterRuntime(std::move(definition));
    auto* cache = cocos2d::SpriteFrameCache::getInstance();
    cache->addSpriteFramesWithFile(runtime_.definition().atlasMetadata, runtime_.definition().atlasImage);
    sprite_ = cocos2d::Sprite::create();
    if (!sprite_) return false;
    sprite_->setAnchorPoint({0.5F, 0.0F});
    addChild(sprite_);
    scheduleUpdate();
    return true;
}

bool CocosCharacterLayer::play(const std::string& clipName, bool restart) {
    return runtime_.play(clipName, restart);
}

void CocosCharacterLayer::update(float deltaSeconds) {
    const auto sample = runtime_.update(deltaSeconds);
    if (sample.frameName.empty()) return;
    if (auto* frame = cocos2d::SpriteFrameCache::getInstance()->getSpriteFrameByName(sample.frameName)) {
        sprite_->setSpriteFrame(frame);
    }
}

void CocosCharacterLayer::setFacingRight(bool facingRight) {
    if (sprite_) sprite_->setFlippedX(!facingRight);
}

} // namespace desktop_toy
#endif
