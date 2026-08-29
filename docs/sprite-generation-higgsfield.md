# 2D Sprite Generation Record — Higgsfield

## Generation summary

- Date: 2026-08-28
- Codex plugin: `Higgsfield` (`app-6a3293e129088191abf0875820e839da@openai-curated-remote`)
- Provider/model: Recraft / `recraft_v4_1`
- Model mode: `standard`
- Resolution: 2K
- Aspect ratio: 1:1
- Background request: `#FFFFFF`
- Palette: `#4B342E`, `#F5EBCF`, `#24355E`, `#57B77B`, `#ECA85D`, `#F7CFC3`
- Generated outputs: 4
- Estimated and charged generation budget: 8 Higgsfield credits total
- Plugin selection note: Higgsfield model recommendation also returned `soul_cast` for identity consistency. Recraft V4.1 was selected because this run prioritizes a clean, regular 2D pose sheet. A later frame-expansion run may use a reference-capable identity model.

The Higgsfield plugin was already installed and connected, so no additional plugin installation was performed. These images are source pose sheets, not final Cocos2d-x atlases. They require cell extraction, white-background removal, transparent padding, pivot alignment and TexturePacker plist generation.

## Shared prompt prefix

```text
Production-ready 2D game sprite pose sheet, 3 by 3 grid, exactly nine separate full-body poses of ONE SAME character, consistent proportions, outfit, colors, face and line weight in every cell. Cute modern Japanese chibi editorial illustration, 3-head-tall proportions, clean warm dark-brown outline, soft flat colors, minimal cel shading, friendly family-safe design, front or subtle three-quarter view. Plain pure white background, no scenery, no text, no labels, no border, no watermark, generous empty spacing, character fully contained in each equal cell, feet aligned to the same baseline. Poses in reading order: calm idle; bored; curious; amused laughing; happy; sleepy; surprised; mildly upset pouting;
```

## Character prompts and outputs

### Momo — girl01

Prompt suffix:

```text
unique action swinging while seated on a simple wooden swing. Character: young adult woman Momo, chestnut-brown hair in a high bun with short bangs, cream short-sleeve top layered over navy long sleeves, loose green culotte pants, charcoal flats. Maintain identical adult character identity in all nine cells.
```

- Job: `794e6457-3d2b-4320-bd7f-136e96a2957c`
- Source: [girl01-reactions-source.png](../assets/characters/generated/girl01-reactions-source.png)

### Tori — boy01

Prompt suffix:

```text
unique action running energetically. Character: young adult man Tori, short tousled dark-brown hair, teal hoodie over cream T-shirt, navy relaxed pants, white sneakers. Maintain identical adult character identity in all nine cells.
```

- Job: `beda0267-7916-498c-8715-0142db684489`
- Source: [boy01-reactions-source.png](../assets/characters/generated/boy01-reactions-source.png)

### Mimi — cat01

Prompt suffix:

```text
unique action running playfully. Character: small orange tabby kitten Mimi, cream muzzle and belly, round amber eyes, striped tail, teal collar with tiny gold bell. Maintain identical animal markings and proportions in all nine cells.
```

- Job: `ff831ff9-f607-4a01-8ffd-bea2d9c1c125`
- Source: [cat01-reactions-source.png](../assets/characters/generated/cat01-reactions-source.png)

### Bori — dog01

Prompt suffix:

```text
unique action wagging tail and play-bowing. Character: small golden retriever puppy Bori, honey-gold coat, cream muzzle and chest, floppy ears, round brown eyes, navy collar with small round tag. Maintain identical coat markings and proportions in all nine cells.
```

- Job: `2e3270ee-757d-4af8-a5c5-7a770cba0abe`
- Source: [dog01-reactions-source.png](../assets/characters/generated/dog01-reactions-source.png)

## Pose mapping

The requested reading-order contract was `idle`, `bored`, `curious`, `amused`, `happy`, `sleepy`, `surprised`, `upset`, and one character-specific action. Generative output may interpret individual cells imperfectly; each extracted pose must be reviewed and renamed by visual meaning rather than assigned blindly by grid index.

## Runtime acceptance gate

1. Remove the white background and preserve anti-aliased alpha.
2. Extract nine cells and crop to visible pixels.
3. Place each result on an equal transparent 512×512 canvas.
4. Align the foot baseline; use the swing seat baseline for Momo's unique pose.
5. Verify identity, limb count, clothing, collar and markings.
6. Pack approved frames into PNG/plist atlases.
7. Generate true animation sequences separately: at least 6 idle frames and 8–12 unique-action frames per character.

Current sheets satisfy reaction-pose concept coverage but do not yet satisfy true frame-animation or production-alpha requirements.
