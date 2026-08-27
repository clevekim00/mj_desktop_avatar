# Design QA — Boy Character and Action Set

- source visual truth path: `/var/folders/1r/pkyjhhxd7rxc3t37fw9f0bb40000gn/T/codex-clipboard-4ef0de10-0d4a-49d6-bd6d-9d5a53fd5697.png`
- implementation screenshot path: `/Users/youngwhankim/Project/mj_desktop_avatar/boy-lying-leg-kick.png`
- side-by-side evidence: `/Users/youngwhankim/Project/mj_desktop_avatar/design-qa-boy-comparison.png`
- viewport: macOS transparent `NSPanel`, 140 × 190 pt
- source and implementation pixels: source 2500 × 2500 px; implementation 280 × 380 px at macOS 2× density
- state: code-drawn boy lying prone with both lower legs raised and animated kicking

## Full-view comparison evidence

The implementation translates the reference pose rather than copying its watermarked character artwork. It preserves the cap, prone body, head supported near the hand, raised crossed feet, warm blush, large friendly eyes, shorts, and floor shadow. The character is changed to a boy with short brown hair, a blue-gray cap, teal shirt, and navy shorts.

## Focused region comparison evidence

`design-qa-boy-comparison.png` compares the full pose at readable scale. The legs are separate articulated elements and their angles oscillate in opposite directions. The pose fits inside the 140 × 190 pt window without clipping.

## Required fidelity surfaces

- Fonts and typography: no typography is part of the character asset; menu and bubbles continue using macOS system typography.
- Spacing and layout rhythm: prone pose uses most of the horizontal canvas while preserving padding for the moving feet and arms.
- Colors and visual tokens: warm skin and brown hair are retained; clothing changes to a boy-oriented teal/navy palette.
- Image quality and asset fidelity: the watermarked reference is never bundled. All visible character parts are procedural vector drawing, consistent with the project's code-only character requirement.
- Copy and content: the character name is changed from 모모 to 토리; action labels are exposed in the menu.

## Findings

- No actionable P0/P1/P2 mismatch remains for the requested pose, boy conversion, or action set.
- P3: finger and fabric-fold detail is intentionally reduced to keep movement clean at 140 × 190 pt.

## Comparison history

1. Previous build showed a standing girl and had no action-pose state.
2. Fixes: replaced the renderer with a boy design, added articulated limbs and seven action states, added horizontal autonomous movement and screen-edge direction reversal, and implemented the prone leg-kick pose.
3. Post-fix evidence: `boy-lying-leg-kick.png` and `design-qa-boy-comparison.png`.

## Implementation Checklist

- [x] Boy character replaces girl character
- [x] Standing and standing-up states
- [x] Walking and running with desktop movement
- [x] Jumping with vertical lift
- [x] Sitting with bent legs
- [x] Prone pose with independently swinging feet
- [x] Menu-based action preview
- [x] Watermarked source excluded from application assets

final result: passed
