# Animated sprite v2 record

Generated on 2026-08-29 with Codex built-in `image_gen` using the imagegen skill. The runtime copies the final PNGs into `Sources/DesktopAvatar/Resources/` and reads animation metadata from `characters.json`.

## Girl (`girl01-animated-v2.png`)

- Layout: 4 × 4, transparent PNG
- Frame 1: centered swing pose. Runtime applies a sine-based ±6.9° rotation around the rope’s upper pivot, replacing pose-to-pose lateral swapping with a continuous pendulum arc.
- Frames 8–15: looping run to the right, 10 FPS
- Prompt: “Create one coherent 4 columns by 4 rows production sprite sheet of the same cute chibi girl. Frames 1–8 are a seamless wooden-swing loop with hair and leg secondary motion. Frames 9–16 are a seamless side-view running loop toward screen-right with contact, recoil, passing, and airborne poses. Brown hair bun, cream short-sleeve top over navy sleeves, green wide pants, dark shoes; clean flat hand-drawn Japanese stationery illustration; transparent background; uniform cells, scale and baseline; no text, watermark, grid lines, clipping, duplicated frames, 3D or identity changes.”

## Boy (`boy01-animated-v2.png`)

- Layout: 4 × 4, transparent PNG
- Frames 0–7: looping run to the right, 11 FPS
- Frames 8–15: lying down and alternating leg-kick loop, 7 FPS
- Prompt: “Create one coherent 4 columns by 4 rows production sprite sheet of the same cute chibi boy. Frames 1–8 are a seamless side-view running loop toward screen-right. Frames 9–16 are a seamless playful loop lying on his stomach, chin on hands, alternately kicking both lower legs. Tousled dark-brown hair, navy cap, cream shirt over blue sleeves, green shorts and navy sneakers; match the companion girl; transparent background; uniform cells, scale and baseline; no text, watermark, grid lines, clipping, duplicated frames, 3D or identity changes.”

## Runtime configuration

[`characters.json`](../Sources/DesktopAvatar/Resources/characters.json) defines each character’s name, `locked`, `accessPolicy`, sprite sheet, grid, supported reactions, animation frame list/FPS/loop, dialogues, and personality. The boy is free and unlocked in v1.0. A future rewarded character can be enabled without a renderer code branch by setting `locked: true` and `accessPolicy: rewarded`.

## Cat (`cat01-animated-v2.png`)

- Layout: 4 × 4; frames 0–7 idle/grooming at 5 FPS; frames 8–15 running at 10 FPS.
- Prompt summary: “Same orange tabby cat in all 16 cells; first eight frames sit, blink, lick a front paw and rub cheek/ear before returning to idle; last eight form a side-view run; teal collar, fixed baseline, strict identity and transparent gutters.”
- Generated with the built-in image generation tool, followed by background-extraction editing. The returned checker pattern was baked RGB rather than alpha, so runtime `whiteKey` removes it before connected-component cleanup.

## Dog (`dog01-animated-v2.png`)

- Layout: 4 × 4; frames 0–7 breathing/blinking/tail-wag idle at 5 FPS; frames 8–15 running at 10 FPS.
- Prompt summary: “Same honey-gold chibi retriever puppy in all 16 cells; first eight form a calm sitting idle with blink, head tilt and tail wag; last eight form a side-view run with floppy-ear secondary motion; teal collar, fixed baseline, strict identity and transparent gutters.”
- Generated with the built-in image generation tool and the same background-extraction/runtime cleanup path as the cat.
