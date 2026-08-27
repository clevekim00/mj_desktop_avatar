# Graph Report - .  (2026-08-27)

## Corpus Check
- Corpus is ~3,903 words - fits in a single context window. You may not need a graph.

## Summary
- 27 nodes · 26 edges · 6 communities (4 shown, 2 thin omitted)
- Extraction: 88% EXTRACTED · 12% INFERRED · 0% AMBIGUOUS · INFERRED: 3 edges (avg confidence: 0.85)
- Token cost: 6,012 input · 4,077 output

## Community Hubs (Navigation)
- [[_COMMUNITY_수익화와 사용 권한|수익화와 사용 권한]]
- [[_COMMUNITY_플랫폼 및 코어 구조|플랫폼 및 코어 구조]]
- [[_COMMUNITY_감정과 행동 시스템|감정과 행동 시스템]]
- [[_COMMUNITY_개발 및 품질 워크플로|개발 및 품질 워크플로]]
- [[_COMMUNITY_코드 기반 캐릭터 렌더링|코드 기반 캐릭터 렌더링]]
- [[_COMMUNITY_데스크톱 토이 경험|데스크톱 토이 경험]]

## God Nodes (most connected - your core abstractions)
1. `Avatar Core` - 6 edges
2. `Platform Shell` - 5 edges
3. `Emotion State` - 4 edges
4. `Behavior Graph` - 3 edges
5. `Reward Entitlement` - 3 edges
6. `StoreKit 2 Permanent-Unlock Fallback` - 3 edges
7. `Six-Step Delivery Workflow` - 3 edges
8. `Character DSL` - 2 edges
9. `Swift/AppKit + C++20/Skia Architecture` - 2 edges
10. `Portable Core Boundary` - 2 edges

## Surprising Connections (you probably didn't know these)
- `Avatar Core` --references--> `Behavior Graph`  [EXTRACTED]
  blueprint-desktop-avatar-toy.md → blueprint-desktop-avatar-toy.md  _Bridges community 1 → community 2_
- `Avatar Core` --references--> `Character DSL`  [EXTRACTED]
  blueprint-desktop-avatar-toy.md → blueprint-desktop-avatar-toy.md  _Bridges community 1 → community 4_
- `Avatar Core` --references--> `Reward Entitlement`  [EXTRACTED]
  blueprint-desktop-avatar-toy.md → blueprint-desktop-avatar-toy.md  _Bridges community 1 → community 0_

## Import Cycles
- None detected.

## Hyperedges (group relationships)
- **Portable Avatar Architecture** — blueprint_desktop_avatar_toy_platform_shell, blueprint_desktop_avatar_toy_avatar_core, blueprint_desktop_avatar_toy_swift_appkit_cpp20_skia, blueprint_desktop_avatar_toy_portability_boundary [EXTRACTED 1.00]
- **Character Behavior and Expression System** — blueprint_desktop_avatar_toy_character_dsl, blueprint_desktop_avatar_toy_behavior_graph, blueprint_desktop_avatar_toy_emotion_state, blueprint_desktop_avatar_toy_personality_profile, blueprint_desktop_avatar_toy_expression_map, blueprint_desktop_avatar_toy_shared_emotion_contract [EXTRACTED 1.00]
- **v2 Monetization and Entitlement System** — blueprint_desktop_avatar_toy_character_catalog, blueprint_desktop_avatar_toy_access_policy, blueprint_desktop_avatar_toy_reward_entitlement, blueprint_desktop_avatar_toy_monetization_decision_gate, blueprint_desktop_avatar_toy_storekit_fallback [EXTRACTED 1.00]

## Communities (6 total, 2 thin omitted)

### Community 0 - "수익화와 사용 권한"
Cohesion: 0.29
Nodes (7): Character Access Policy, Apple In-App Purchase Documentation, Character Catalog, Google Mobile Ads iOS Quick Start, Monetization Decision Gate, Reward Entitlement, StoreKit 2 Permanent-Unlock Fallback

### Community 1 - "플랫폼 및 코어 구조"
Cohesion: 0.38
Nodes (7): Avatar Core, Click-Through Window Model, Platform-Neutral Persistence Model, Platform Shell, Portable Core Boundary, Adaptive Power Model, Swift/AppKit + C++20/Skia Architecture

### Community 2 - "감정과 행동 시스템"
Cohesion: 0.33
Nodes (6): Behavior Graph, Deterministic Fixed-Step Simulation, Emotion State, Expression Map, Personality Profile, Shared Emotion Contract

### Community 3 - "개발 및 품질 워크플로"
Cohesion: 0.50
Nodes (4): Desktop Avatar Toy Codex Automation Blueprint, Six-Step Delivery Workflow, Skill Creation via skill-creator, Integration and Quality Gate

## Knowledge Gaps
- **11 isolated node(s):** `Desktop Avatar Toy Codex Automation Blueprint`, `Desktop Toy`, `Personality Profile`, `Expression Map`, `Shared Emotion Contract` (+6 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **2 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Avatar Core` connect `플랫폼 및 코어 구조` to `수익화와 사용 권한`, `감정과 행동 시스템`, `코드 기반 캐릭터 렌더링`?**
  _High betweenness centrality (0.491) - this node is a cross-community bridge._
- **Why does `Reward Entitlement` connect `수익화와 사용 권한` to `플랫폼 및 코어 구조`?**
  _High betweenness centrality (0.302) - this node is a cross-community bridge._
- **Why does `Behavior Graph` connect `감정과 행동 시스템` to `플랫폼 및 코어 구조`?**
  _High betweenness centrality (0.258) - this node is a cross-community bridge._
- **What connects `Desktop Avatar Toy Codex Automation Blueprint`, `Desktop Toy`, `Personality Profile` to the rest of the system?**
  _14 weakly-connected nodes found - possible documentation gaps or missing edges._