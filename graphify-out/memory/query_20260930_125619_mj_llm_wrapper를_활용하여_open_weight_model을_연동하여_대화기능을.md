---
type: "query"
date: "2026-09-30T12:56:19.927712+00:00"
question: "mj_llm_wrapper를 활용하여 open weight model을 연동하여 대화기능을 넣고 싶은데 기획을 해주고 대화에 필요한 동작들도 기획해서 문서화 해줘"
contributor: "graphify"
source_nodes: ["Avatar Core", "Behavior Graph", "Emotion State", "Character DSL", "Integration and Quality Gate"]
---

# Q: mj_llm_wrapper를 활용하여 open weight model을 연동하여 대화기능을 넣고 싶은데 기획을 해주고 대화에 필요한 동작들도 기획해서 문서화 해줘

## Answer

Expanded from original query via graph vocab: architecture, integration, model, behavior, character, emotion, state, workflow, platform, desktop, avatar. Updated blueprint-desktop-avatar-toy.md with a v1.2 local conversation architecture: AppKit ConversationPanel and LLMBridge connect to loopback-only mj_llm_wapper while Avatar Core receives normalized ConversationEvent and whitelisted DialogueAct only. The design uses streaming SSE, memory-only latest 12 turns, managed sidecar authentication, model auto-selection, deterministic cancellation/error handling, common conversation motions and character-specific mappings for Momo, Tori, Mimi and Bori.

## Source Nodes

- Avatar Core
- Behavior Graph
- Emotion State
- Character DSL
- Integration and Quality Gate