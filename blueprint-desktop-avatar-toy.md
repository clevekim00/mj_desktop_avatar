# Desktop Avatar Toy Codex Automation Blueprint
> Created: 2026-08-27 · Updated: 2026-09-30
> Purpose: Codex implementation blueprint

> **v1.0 current decision:** 이 문서의 과거 코드 드로잉/Skia/단일 캐릭터 가정보다 본 결정이 우선한다. 플랫폼 창과 설정은 OS 네이티브 셸이 담당하고, 캐릭터 렌더링은 Cocos2d-x v4 및 PNG 스프라이트 아틀라스로 구현한다. macOS가 첫 배포 대상이며 같은 C++ 런타임과 에셋을 Windows/Linux에서 재사용한다.

> **Sprite generation record:** Higgsfield 플러그인 정보, 모델 설정, 전체 프롬프트, 생성 작업 ID와 원본 시트는 [docs/sprite-generation-higgsfield.md](docs/sprite-generation-higgsfield.md)에 기록한다.
> **Animated sprite v2:** 실제 16프레임 그네·달리기·다리 흔들기 시트와 생성 프롬프트는 [docs/sprite-animation-v2.md](docs/sprite-animation-v2.md)에 기록한다.

### v1.0 Migration Status
- 완료: 공용 C++17 `CharacterRuntime`, 결정적 프레임 샘플링, Cocos2d-x `SpriteFrameCache` 어댑터, 좌우 반전, CMake 빌드 옵션, 캐릭터 접근 정책 카탈로그, 에셋 규약.
- 검증: 공식 Cocos2d-x v4 Metal 엔진과 `desktop_toy_cocos` 정적 라이브러리를 최신 macOS SDK에서 실제 컴파일했다. upstream 호환 수정은 `patches/cocos2d-x-v4-macos-iconv.patch`로 관리한다.
- 유지: 기존 Swift/AppKit 앱은 네이티브 셸 및 실행 가능한 fallback으로 유지한다.
- 출시 차단: 모모·토리·미미의 투명 PNG 아틀라스/plist가 아직 없으므로 현재 실행 앱은 코드 드로잉 fallback을 사용한다. 아틀라스가 준비되면 Objective-C++ C ABI surface bridge를 연결하고 fallback을 비활성화해야 Cocos 렌더 마이그레이션이 완료된다.
- 의도적 제한: CPU/메모리 반응은 v2, Windows/Linux 네이티브 셸과 운영 광고 공급자는 후속 버전이다.

## 0. Goals and Deliverables

### Primary Goal
macOS 메뉴바에 매달리거나 그 위를 달리는 2D 캐릭터가 자연스럽고 귀여운 행동을 보여주는 데스크톱 토이 v1.0을 구현한다. 플랫폼별 창 제어는 네이티브로 유지하고 스프라이트 렌더링·행동 엔진은 Cocos2d-x/C++로 공유해 Windows/Linux 확장 기반을 만든다.

### Success Definition
- 앱 실행 후 2초 이내에 투명 배경의 캐릭터가 나타나고 드래그 이동, 클릭 반응, 유휴 행동, 잠들기/깨기, 화면 가장자리 반응을 안정적으로 수행한다.
- 단일 캐릭터가 최소 8개 행동과 자연스러운 상태 전이를 제공하며, 60 FPS 목표(저전력 모드 30 FPS)에서 캐릭터 자체 CPU 평균 5% 이하, 메모리 150 MB 이하를 목표로 한다.
- 캐릭터는 투명 PNG 아틀라스와 JSON 매니페스트로 정의하며 Cocos2d-x `SpriteFrameCache`, `Animation`, `Animate`로 렌더링한다.
- 모든 캐릭터가 동일한 필수 감정 상태 집합을 구현하고, 캐릭터별 성격·표현·전용 감정으로 서로 다른 행동을 보여준다.
- 앱 종료·재실행 후 위치, 음량, 항상 위 표시, 자동 시작 설정이 복원된다.
- 플랫폼 종속 AppKit 코드가 렌더링·행동 코어에 역으로 침투하지 않고, 이후 Windows/Linux 셸이 같은 C++ 코어와 캐릭터 정의를 사용할 수 있다.
- v1은 모모(기본/무료), 토리(보상형 광고 잠금), 미미 고양이(무료)의 카탈로그·설정 UI를 제공한다. 실제 광고 공급자 연결 전에는 개발용 모의 보상만 사용한다.

### Out of Scope
- v1의 CPU/메모리 사용량 감지 및 부하 반응 애니메이션
- 실제 운영 광고 송출과 결제
- 음성 대화, 카메라/마이크 사용, 클라우드 계정, LLM의 파일·명령·외부 도구 실행. 로컬 오픈 웨이트 모델을 이용한 텍스트 대화는 v1.2 범위로 별도 정의한다.
- Live2D, Spine 및 3D 캐릭터
- v1에서 Windows/Linux 실행 파일 출시
- 물리적으로 정확한 전신 시뮬레이션과 복잡한 게임 기능

## 1. Working Context

### Background
사용자는 macOS 데스크톱에 띄워 두는 귀여운 2D 아바타를 원한다. v1은 메뉴바에 매달려 그네를 타는 기본 소녀, 메뉴바를 달리는 고양이, 달리기와 다리 흔들기 애니메이션을 가진 무료 소년을 제공한다. 캐릭터 품질을 높이기 위해 절차적 코드 드로잉에서 스프라이트 아틀라스로 전환하며, 이후 추가 캐릭터의 광고 잠금 정책은 JSON으로 설정한다.

### Objective
Codex가 재현 가능한 단계로 제품 사양, 캐릭터 시각 명세, C++ 코어, macOS 셸, 검증과 배포 준비를 수행하도록 구현 경계와 검증 기준을 정의한다.

### Scope
- Included: macOS 13+, 메뉴바 앱, 투명 무테 창, Cocos2d-x 스프라이트 렌더링, 3개 캐릭터 카탈로그, 공통 감정/행동 상태, 언어 설정, 보상 잠금 개발 설정, 위치 저장
- Excluded: v1 운영 광고, 시스템 리소스 반응, Windows/Linux 배포 패키지, 원격 대화 서버. v1.2 대화 기능은 loopback 전용 `mj_llm_wapper` 로컬 사이드카만 사용한다.

### Inputs
| Item | Format | Source | Notes |
|---|---|---|---|
| 제품 요구사항 | md | user | 본 설계서와 후속 승인 사항 |
| 캐릭터 아트 디렉션 | md/json | user + design review | 색상, 비율, 표정, 의상, 금지 요소 |
| 캐릭터 스프라이트 | PNG atlas + JSON | repository | 투명 배경, 동일 프레임 크기와 피벗 규칙 |
| 공통 감정 스키마 | json schema | repository | 모든 캐릭터가 구현해야 하는 감정 ID와 의미 |
| 행동 카탈로그 | json | repository | 감정별 행동, 지속 시간, 전이, 가중치, 재생 조건 |
| 캐릭터 성격 프로필 | json | repository | 성향, 감정 민감도, 표현 매핑, 전용 감정 |
| 캐릭터 카탈로그 | yaml/json | repository | 캐릭터 등록, 공개 상태, 무료/광고/구매 접근 정책 |
| 광고 환경 설정 | xcconfig/json/env | developer configuration | 개발·스테이징·운영별 공급자와 광고 단위 ID; 비밀값은 저장소 제외 |
| 플랫폼 이벤트 | native API | macOS | 마우스, 화면, 절전/깨우기, 앱 생명주기 |
| 사용자 설정 | json/preferences | local system | 위치, 음량, FPS, 자동 시작 |
| 로컬 LLM 계약 | OpenAI-compatible HTTP/SSE | `mj_llm_wapper` | `127.0.0.1:3210`, Bearer token, `/v1/models`, `/v1/chat/completions` |
| 대화 설정 | preferences/Keychain | local system | 선택 모델, 최근 12턴 정책, 외부 허브 사용 시 endpoint와 token |

### Outputs
| Item | Format | Destination | Notes |
|---|---|---|---|
| 제품/기술 사양 | md | `docs/` | 승인 가능한 v1 기준 |
| 캐릭터 스타일 명세 | md/json | `docs/`, `avatar-core/characters/` | 코드 드로잉의 단일 기준 |
| 공유 코어 | C++20 library | `avatar-core/` | 상태·타임라인·렌더 명령 |
| macOS 앱 | Swift/AppKit bundle | `platforms/macos/` | v1 배포 대상 |
| 테스트 결과 | json/md/png | `output/` | 성능, 상태, 스냅샷 결과 |
| 패키지 | dmg/pkg/app | `dist/` | 서명·공증 대상 |
| 대화 이벤트 | platform-neutral DTO | Avatar Core | 듣기·생각·말하기·감정 반응·오류 상태와 허용된 제스처 |

### Constraints
- 확정 구조는 **Swift/AppKit 네이티브 셸 + Objective-C++ C ABI 브리지 + C++17/Cocos2d-x v4 캐릭터 런타임**이다. AppKit은 `NSPanel`, 메뉴바, 다중 모니터, 설정과 생명주기를 담당하고 Cocos2d-x는 스프라이트/애니메이션만 담당한다.
- SwiftUI는 설정 창처럼 표준 UI에만 사용하며 데스크톱 캐릭터 창의 핵심 제어는 AppKit으로 구현한다.
- C++ 코어는 Cocoa 타입을 포함하지 않는다. Swift와의 경계는 좁은 C ABI 또는 Objective-C++ 어댑터로 유지한다.
- 스프라이트가 누락되거나 매니페스트 검증에 실패하면 해당 캐릭터 선택을 막고 네이티브 오류 플레이스홀더를 표시한다. 코드 드로잉은 마이그레이션 기간의 개발 fallback으로만 남기고 출시 렌더 경로에서는 사용하지 않는다.
- v1 최소 지원은 macOS 13으로 가정한다. Intel과 Apple Silicon universal binary 여부는 첫 배포 전 결정하되 코어는 양쪽 빌드를 막지 않아야 한다.
- 클릭 통과 모드와 상호작용 모드를 명확히 구분해 다른 앱 사용을 방해하지 않는다. 앱은 Accessibility 권한 없이 기본 기능을 수행해야 한다.
- 네트워크, 광고 ID, 추적 권한은 v1에 넣지 않는다. v2 광고 모듈은 선택적 어댑터로 격리한다.
- Google의 공식 Mobile Ads 시작 문서는 iOS SDK와 iOS 최소 버전을 명시하며 macOS 네이티브 지원을 제시하지 않는다. 따라서 macOS용 AdMob 보상형 광고를 전제로 제품을 설계하지 않는다.
- Apple StoreKit 2는 macOS 12+에서 Swift 기반 인앱 구매와 서명된 거래를 지원한다. 실제 보상형 광고 공급자가 확정되지 않으면 v2의 안정적 대안은 StoreKit 비소모성 캐릭터 영구 해금이다.
- 광고 1회 시청 시 잠금 캐릭터 24시간 사용을 v2 기본 정책으로 정의한다. 보상 완료 콜백을 받은 시점부터 서버 기준 만료를 기록하며, 공급자·정책 검토가 끝나기 전에는 출시하지 않는다.
- 캐릭터의 수익화 방식은 소스 코드 분기가 아니라 검증 가능한 카탈로그의 `accessPolicy`로 설정한다. 개발 빌드는 반드시 공급자의 공식 테스트 광고 단위만 사용하며 운영 광고 단위 사용을 차단한다.
- 광고 API 키·서버 검증 비밀값은 캐릭터 정의나 Git에 저장하지 않는다. 빌드 시 환경별 설정 또는 CI 비밀 저장소에서 주입한다.
- 개인 데이터는 수집하지 않고 설정과 v1 상태는 로컬에 저장한다. 크래시 분석을 도입할 경우 명시적 개인정보 고지와 옵트아웃을 제공한다.
- v1.2 대화는 `metadata.policy_profile=local_only`를 강제하고 `/v1/chat/completions`의 stateless 경로만 사용한다. 기본 모드에서 대화 원문을 디스크에 저장하거나 네트워크로 전송하지 않는다.
- LLM 출력은 텍스트와 제한된 감정·제스처 힌트로만 취급한다. 파일 접근, 프로세스 실행, URL 열기, MCP/function/tool call, OS 자동화로 연결하지 않는다.
- 로컬 허브는 loopback에만 바인딩하며 앱이 관리하는 사이드카 모드에서는 실행마다 32자 이상의 임시 Bearer token을 생성해 메모리로만 전달한다. 사용자가 외부 허브를 지정할 때만 token을 macOS Keychain에 저장한다.
- 가정: 첫 캐릭터는 SD 비율의 성인 소녀이며 아동으로 오인될 성적 표현, 선정적 의상, 과도한 신체 강조를 금지한다.

### Terms
| Term | Definition |
|---|---|
| Desktop Toy | 데스크톱 위에서 자율 행동하고 가볍게 상호작용하는 비생산성 동반 앱 |
| Platform Shell | 창, 메뉴, 입력, OS 생명주기를 담당하는 OS별 얇은 계층 |
| Avatar Core | OS와 독립적인 C++ 행동·타임라인·렌더링 코어 |
| Character DSL | 벡터 파츠, 계층, 앵커, 재질, 변형을 정의하는 데이터 스키마 |
| Behavior Graph | 상태와 이벤트 기반 전이 및 가중치가 있는 행동 그래프 |
| Emotion State | 모든 캐릭터가 공유하는 감정의 의미 상태. 렌더 포즈나 애니메이션 클립과 분리됨 |
| Personality Profile | 감정 전이 빈도와 행동 선택에 영향을 주는 캐릭터별 성향 값 |
| Expression Map | 공통 감정을 캐릭터 고유의 얼굴·자세·효과·행동 후보로 변환하는 매핑 |
| Reward Entitlement | 광고 보상 완료 후 만료 시각까지 부여되는 캐릭터 사용 권리 |
| Local LLM Gateway | Ollama 등 엔진 차이를 숨기고 OpenAI-compatible 대화 API를 제공하는 `mj_llm_wapper` 프로세스 |
| Conversation State | 채팅창과 추론 생명주기를 나타내는 `CLOSED`, `LISTENING`, `THINKING`, `SPEAKING`, `REACTING`, `ERROR` 상태 |
| Dialogue Act | LLM 문장과 분리된 제한적 표현 힌트. 공통 감정과 허용된 대화 제스처만 가리키며 임의 애니메이션·도구 이름을 허용하지 않음 |

## 2. Workflow Definition

### End-to-End Flow
`[요구사항] -> [Step 01 제품 사양 고정] -> [Step 02 캐릭터/모션 설계] -> [Step 03 코어 계약 설계] -> [Step 04 macOS 셸 구현] -> [Step 05 통합 및 품질 검증] -> [Step 06 출시와 v2 준비] -> [검증된 v1 패키지]`

v2 분기: `[캐릭터 카탈로그] -> [광고 공급자 macOS 지원·정책 검증] -> 지원됨: [24시간 Reward Entitlement] / 지원 안 됨: [StoreKit 영구 해금]`.

### LLM vs Code Boundary
| LLM handles | Code handles |
|---|---|
| 요구사항 누락 탐지, 캐릭터 성격/행동 아이디어, 애니메이션 타이밍 초안, UX 및 위험 평가 | 렌더링, 상태 전이, 시간 계산, 입력 처리, 파일 I/O, 빌드, 테스트, 스키마 검증, 서명 |
| 시각 스냅샷의 정성 비교와 부자연스러운 전이 설명 | 픽셀 차이, FPS/CPU/메모리 측정, 결정적 시드 재생, 만료 시각 비교 |

#### Step 01: Product Specification Freeze
1) Step Goal:
v1 사용자 경험과 출시 기준을 구현 가능한 수준으로 고정한다.

2) Input / Output:
- Input: 사용자 요구사항, 지원 OS, 배포 방식 가정
- Output: `docs/product-spec-v1.md`, 승인/미결정 목록

3) LLM Decision Area:
행동 우선순위, 재미와 방해 사이 균형, 누락된 예외 상황을 제안한다.

4) Code Processing Area:
문서 필수 섹션, 요구사항 ID, 추적성 표를 검사한다.

5) Success Criteria:
v1/v2 범위, 사용자 흐름, 8개 이상 행동, 접근성, 성능, 실패 기준이 승인 가능하게 명시된다.

6) Validation Method:
규칙 기반 문서 검사 후 사용자 리뷰 1회. 미결정 출시 차단 항목은 0개여야 한다.

7) Failure Handling:
모호한 정책은 `NEEDS_USER_INPUT`으로 전환한다. 비핵심 시각 선택은 기본값으로 기록하고 진행한다.

8) Skills / Scripts:
- Skill: `desktop-avatar-planner`
- Script: `scripts/validate_product_spec.py`

9) Intermediate Artifact Rule:
`output/step01_product_spec.json`

#### Step 02: Character and Motion Design
1) Step Goal:
이미지 에셋 없이 고디테일 캐릭터와 자연스러운 모션을 재현할 명세를 만든다.

2) Input / Output:
- Input: 승인된 제품 사양, 캐릭터 아트 디렉션
- Output: 파츠 계층, 색/재질 토큰, 공통 감정 스키마, 성격 프로필, 표정 블렌드, 감정별 행동 카탈로그, 포즈 스냅샷

3) LLM Decision Area:
공통 감정의 의미를 유지하면서 성격이 드러나는 idle 변주와 anticipation/follow-through 타이밍을 제안하고 부자연스러운 포즈를 평가한다.

4) Code Processing Area:
Character DSL과 감정/성격 스키마 검증, 결정적 감정 전이 및 타임라인 샘플링, Skia 렌더 명령 생성, 기준 프레임 캡처를 수행한다.

5) Success Criteria:
필수 공통 감정이 모두 표현되고, 눈 깜박임, 호흡, 둘러보기, 손 흔들기, 점프, 졸기, 잠들기, 깨기, 클릭 놀람, 드래그 반응 중 최소 8개가 있으며 전환 시 파츠 튐이 없다. 각 공통 감정에는 최소 2개 행동 변주가 연결된다.

6) Validation Method:
24/30/60 FPS 결정적 재생, 필수 감정 커버리지 검사, 주요 포즈 스냅샷 비교, 사람의 실루엣·표정·모션 리뷰를 병행한다.

7) Failure Handling:
스키마 오류는 2회 자동 수정한다. 시각 품질 미달은 해당 파츠/모션만 재설계하고 전체 런타임을 변경하지 않는다.

8) Skills / Scripts:
- Skill: `avatar-motion-review`
- Script: `scripts/validate_character_dsl.py`, `scripts/capture_golden_frames.sh`

9) Intermediate Artifact Rule:
`output/step02_character_motion.json`

#### Step 03: Portable Core Contract
1) Step Goal:
C++ 코어와 OS 셸 사이의 안정적인 API 및 데이터 계약을 만든다.

2) Input / Output:
- Input: 캐릭터/모션 명세, 이벤트 목록
- Output: C ABI, 이벤트/상태 스키마, 렌더러·시계·저장소 포트 인터페이스

3) LLM Decision Area:
과도한 추상화 여부와 v2 확장 지점의 필요성을 평가한다.

4) Code Processing Area:
헤더 호환성 검사, JSON Schema 검증, 단위 테스트, 메모리/스레드 안전성 검사를 수행한다.

5) Success Criteria:
코어가 Cocoa 헤더 없이 빌드되고 고정 시드에서 동일 이벤트 로그와 포즈 값을 생성한다.

6) Validation Method:
CMake macOS 빌드, 단위 테스트, sanitizer, 공개 헤더 의존성 검사를 실행한다.

7) Failure Handling:
ABI 누수나 순환 의존성이 있으면 어댑터 경계를 수정한다. 두 번 실패하면 설계 결정을 기록하고 사람 리뷰를 요청한다.

8) Skills / Scripts:
- Skill: none
- Script: `scripts/check_core_boundary.sh`

9) Intermediate Artifact Rule:
`output/step03_core_contract.json`

#### Step 04: macOS Platform Shell
1) Step Goal:
투명 캐릭터 창, 메뉴바, 입력과 설정을 네이티브 macOS 경험으로 구현한다.

2) Input / Output:
- Input: 코어 API, 제품 사양
- Output: 서명 전 `.app`, 설정 UI, 플랫폼 이벤트 어댑터

3) LLM Decision Area:
메뉴 문구, 클릭 통과 전환의 발견 가능성, 화면 밖 복구 UX를 검토한다.

4) Code Processing Area:
`NSPanel` 생성, 투명/무테/비활성화 가능 창, 포인터 hit-test, 화면 좌표 보정, Preferences 저장, 렌더 surface 연결을 구현한다.

5) Success Criteria:
다중 디스플레이·Space·전체 화면 앱 환경에서 캐릭터가 복구 가능하고, 다른 앱 입력을 가로채지 않으며, 재실행 위치가 유효 화면 안에 있다.

6) Validation Method:
XCTest와 수동 체크리스트로 디스플레이 분리/연결, 해상도 변경, 절전/깨우기, 앱 재실행을 검증한다.

7) Failure Handling:
저장 위치가 화면 밖이면 주 디스플레이 우하단 안전 영역으로 이동한다. 렌더 surface 실패 시 메뉴바에 오류를 표시하고 안전 종료한다.

8) Skills / Scripts:
- Skill: none
- Script: `scripts/test_macos_window_states.sh`

9) Intermediate Artifact Rule:
`output/step04_macos_shell.json`

#### Step 05: Integration and Quality Gate
1) Step Goal:
시각 품질, 안정성, 성능, 사용 방해 여부를 출시 기준으로 검증한다.

2) Input / Output:
- Input: 통합 앱, golden frames, 테스트 시나리오
- Output: 품질 보고서, 결함 목록, release candidate

3) LLM Decision Area:
모션의 귀여움, 반복 피로도, 표정 가독성, 전이 자연스러움을 정성 평가한다.

4) Code Processing Area:
장시간 soak, FPS/frame-time, CPU/RAM, 누수, 크래시, 스냅샷 diff를 측정한다.

5) Success Criteria:
8시간 실행 중 크래시 0회, 메모리 지속 증가 없음, p95 frame time이 60 FPS 예산 이내이며 P0/P1 결함이 0개다.

6) Validation Method:
Instruments 결과, sanitizer, XCTest, golden image 허용 오차, 3인 이상 관찰 테스트를 사용한다.

7) Failure Handling:
성능 실패 시 파츠 캐시·비가시 프레임 억제·30 FPS 저전력 모드를 순서대로 적용한다. 품질 실패는 문제 행동을 비활성화한 뒤 재작업한다.

8) Skills / Scripts:
- Skill: `avatar-motion-review`
- Script: `scripts/run_quality_gate.sh`

9) Intermediate Artifact Rule:
`output/step05_quality_report.md`

#### Step 06: Release and v2 Readiness
1) Step Goal:
macOS v1을 배포 가능하게 만들고 v2 기능이 코어를 훼손하지 않고 추가될 수 있음을 확인한다.

2) Input / Output:
- Input: release candidate, 배포 계정/인증서, v2 인터페이스
- Output: 공증된 패키지, 릴리스 체크리스트, 검증된 캐릭터 카탈로그·광고 환경 설정, v2 결정 기록

3) LLM Decision Area:
출시 노트, 개인정보 문구, 광고 공급자 미확정 위험과 대체 수익화 결정을 정리한다.

4) Code Processing Area:
codesign/notarization, SBOM/라이선스 목록, 업데이트 메타데이터, 캐릭터 카탈로그/환경별 광고 설정 검사, 모의 entitlement 만료 테스트를 수행한다.

5) Success Criteria:
Gatekeeper 경고 없이 설치·실행되고, v2 모의 캐릭터의 `free/rewarded/purchase/disabled` 정책과 entitlement 어댑터가 코어 변경 없이 연결된다. 개발 빌드에는 운영 광고 ID가, 운영 빌드에는 mock/테스트 ID가 포함되지 않는다.

6) Validation Method:
깨끗한 macOS 사용자 계정 설치 테스트, 서명 검증, 카탈로그·환경 설정 validator, 광고 성공/취소/재고 없음/중복 콜백, 오프라인/시간 변경 entitlement 테스트를 수행한다.

7) Failure Handling:
서명·공증 실패는 로그를 보존하고 패키징만 최대 2회 재시도한다. 광고 공급자가 macOS 또는 정책 요건을 충족하지 않으면 광고 출시는 중단하고 StoreKit 영구 해금으로 전환한다.

8) Skills / Scripts:
- Skill: none
- Script: `scripts/validate_character_catalog.py`, `scripts/validate_ad_configuration.py`, `scripts/package_macos.sh`, `scripts/test_entitlement_clock.py`

9) Intermediate Artifact Rule:
`output/step06_release_readiness.md`

### State Model
| State | Entry Condition | Exit Condition | Next State |
|---|---|---|---|
| `COLLECTING_REQUIREMENTS` | 제품·캐릭터·배포 요구가 불완전함 | v1/v2 범위와 기본 가정이 확인됨 | `PLANNING` |
| `PLANNING` | 사양 또는 단계 설계를 작성 중 | 구현 가능한 계약과 검증 기준이 준비됨 | `RUNNING_SCRIPT` or `VALIDATING` |
| `RUNNING_SCRIPT` | 빌드, 렌더 캡처, 테스트 또는 패키징 실행 | 스크립트 성공 또는 복구 불가 실패 | `VALIDATING` or `FAILED` |
| `VALIDATING` | 산출물의 규칙·시각·성능 검사 중 | 통과, 사람 결정 필요, 또는 실패 판정 | `DONE` or `NEEDS_USER_INPUT` or `FAILED` |
| `NEEDS_USER_INPUT` | 캐릭터 외형, 배포, 정책 등 사람 결정 필요 | 사용자가 결정을 제공함 | `PLANNING` or `DONE` |
| `DONE` | 승인 기준을 모두 통과함 | Terminal | none |
| `FAILED` | 입력/권한/빌드가 반복 실패하고 안전한 복구 없음 | Terminal | none |

## 3. Implementation Spec

### Recommended Folder Structure
```text
/project-root
  AGENTS.md
  CMakeLists.txt
  /avatar-core
    /include/avatar
    /src
    /characters/girl01
    /catalog
      characters.yaml
      character.schema.json
    /schemas
    /tests
  /platforms
    /macos
      /DesktopAvatar.xcodeproj
      /App
      /Bridge
      /Settings
      /Tests
    /windows              # v2
    /linux                # v2
  /config
    monetization.example.json
    monetization.development.json
    monetization.staging.json
    # monetization.production.json은 CI에서 생성하고 Git에 커밋하지 않음
  /third_party
  /.agents
    /skills
      /desktop-avatar-planner
        SKILL.md
        /scripts
        /references
      /avatar-motion-review
        SKILL.md
        /scripts
        /references
  /.codex
    /agents               # v1은 비워 둠; 단일 Codex agent 사용
  /docs
  /output
  /scripts
    validate_character_catalog.py
    validate_ad_configuration.py
  /dist
```

### AGENTS.md Responsibilities
- 작업을 제품 사양, 캐릭터 명세, 코어, 플랫폼 셸, 검증 단위로 라우팅하고 현재 단계의 승인 기준을 먼저 읽도록 한다.
- Cocoa 의존성의 `avatar-core/` 유입, 래스터 캐릭터 원화 추가, v1 범위 밖 기능 구현을 금지한다.
- Character DSL 또는 스킬을 변경하면 해당 validator와 golden-frame 테스트를 반드시 실행한다.
- 플랫폼별 빌드와 서명 명령, 생성 산출물 위치, 외부 라이선스 기록 규칙을 제공한다.

### Custom Agent Definitions
| Name | Path | Role | Required Fields |
|---|---|---|---|
| none | none | v1 규모에서는 단일 Codex agent와 두 개의 스킬이 조정 비용이 가장 낮음 | n/a |

### Skill and Script Inventory
| Name | Type | Role | Trigger Condition |
|---|---|---|---|
| `desktop-avatar-planner` | skill | v1/v2 범위, 행동 카탈로그, 추적성 관리 | 제품 사양 생성·변경 시 |
| `avatar-motion-review` | skill | 코드 렌더 스냅샷과 모션의 정성 검토 | 캐릭터 파츠·애니메이션 변경 시 |
| `validate_product_spec.py` | script | 사양 필수 항목과 요구사항 ID 검사 | Step 01 완료 전 |
| `validate_character_dsl.py` | script | DSL 스키마와 파츠 참조 검사 | 캐릭터 정의 변경 시 |
| `check_core_boundary.sh` | script | Cocoa 헤더 및 역방향 의존성 탐지 | 코어 변경 시 |
| `run_quality_gate.sh` | script | 테스트·성능·스냅샷 결과 집계 | release candidate 생성 시 |
| `validate_character_catalog.py` | script | 캐릭터별 접근 정책, 상품/광고 참조, 기본 캐릭터 가용성 검사 | 캐릭터 등록 또는 정책 변경 시 |
| `validate_ad_configuration.py` | script | 환경별 광고 단위, 테스트 ID, 비밀값 노출, 누락 설정 검사 | 광고 설정·빌드 환경 변경 시 |
| `package_macos.sh` | script | 서명, 공증, 패키징 | 배포 권한이 제공된 경우 |

### Skill Creation Rules

> 이 설계서에 정의된 모든 스킬은 구현 시 반드시 `skill-creator` 스킬(`/skill-creator`)을 사용하여 생성할 것.
> 직접 SKILL.md를 수동 작성하지 말 것 — 규격 불일치 및 트리거 실패의 원인이 됨.

skill-creator가 보장하는 규격:
1. SKILL.md frontmatter (`name`, `description`) 필수 필드 준수
2. `description`의 트리거 정확도 최적화 (eval 기반 optimization loop)
3. 스킬 저장 위치 `.agents/skills/<skill-name>/` 규격 준수
4. 폴더 구조 (`SKILL.md` + `scripts/` + `references/`) 규격 준수
5. Progressive disclosure: SKILL.md 본문 500줄 이내, 대용량 참조는 `references/`로 분리
6. 테스트 프롬프트 실행 및 품질 검증 완료

### Core Artifacts
| Path | Format | Producer | Purpose |
|---|---|---|---|
| `output/step01_product_spec.json` | json | Step 01 | 범위·승인·요구사항 추적 |
| `output/step02_character_motion.json` | json | Step 02 | 캐릭터 파츠와 행동 설계 결과 |
| `output/step03_core_contract.json` | json | Step 03 | 코어 API 및 경계 검사 결과 |
| `output/step04_macos_shell.json` | json | Step 04 | macOS 환경별 동작 결과 |
| `output/step05_quality_report.md` | md | Step 05 | 성능·안정성·시각 품질 판정 |
| `output/step06_release_readiness.md` | md | Step 06 | 서명·공증·v2 준비 판정 |

### Product Architecture
```text
macOS: Swift/AppKit shell ─┐
Windows: WinUI/Win32 shell ├─ C ABI / thin adapter ─ C++20 Avatar Core ─ Skia
Linux: GTK/Qt shell ───────┘                         ├─ Character DSL
                                                     ├─ Behavior Graph
                                                     ├─ Timeline/Physics-lite
                                                     └─ Entitlement Port (v2)

macOS ConversationPanel ─ URLSession/SSE ─ LLMBridge protocol ─ `mj_llm_wapper`
        │                                      │             ├─ `/api/models`
        └─ normalized ConversationEvent ───────┘             ├─ `/v1/models`
                                                              └─ `/v1/chat/completions`
```

- **Render model:** head/body/hair/eyes/mouth/clothes/accessory를 계층화하고 각 파츠는 path, fill, stroke, gradient, clip, transform, z-index로 정의한다. 머리카락 흔들림과 호흡은 제한된 spring/bone 파라미터로 계산한다.
- **Emotion model:** 런타임 로직은 모든 캐릭터에 공통인 `IDLE`, `BORED`, `CURIOUS`, `AMUSED`, `HAPPY`, `SLEEPY`, `SURPRISED`, `UPSET`을 사용한다. 감정은 애니메이션 이름이 아니라 의미 상태이며, `valence`(-1...1), `arousal`(0...1), `intensity`(0...1), `enteredAt`, `minimumDuration`을 가진다.
- **Personality model:** 캐릭터별 `curiosity`, `playfulness`, `energy`, `shyness`, `patience`, `affection` 성향값이 감정 전이 임계치와 행동 가중치를 조절한다. 예를 들어 같은 무입력 시간에도 인내심이 낮은 고양이는 소녀보다 빨리 `BORED`로 전환할 수 있다.
- **Expression model:** 각 캐릭터의 `ExpressionMap`이 공통 감정을 눈·눈썹·입·귀·꼬리·자세·이펙트 파라미터와 2개 이상의 행동 후보로 변환한다. 따라서 `CURIOUS`에서 소녀는 몸을 기울여 관찰하고, 고양이는 귀를 세우고 앞발로 건드리며, 리트리버는 고개를 갸웃하고 꼬리를 흔들 수 있다.
- **Signature emotion:** 공통 상태를 대체하지 않는 선택적 캐릭터 전용 상태를 허용한다. 예시는 소녀의 `DREAMY`, 고양이의 `MISCHIEVOUS`, 강아지의 `ZOOMIES`, 리트리버의 `DEVOTED`다. 전용 상태는 반드시 가장 가까운 공통 감정으로 fallback되어 UI·저장·테스트 호환성을 유지한다.
- **Animation model:** fixed-step simulation과 presentation interpolation을 분리한다. 행동 계층은 `emotion -> context -> action variant` 순으로 선택하며, `idle`, `attention`, `interact`, `sleep`, `drag`, `recover` 컨텍스트와 짧은 one-shot clip으로 구성한다. 같은 클립의 즉시 반복을 막는 cooldown과 최근 이력 감쇠를 적용한다.
- **Window model:** 캐릭터의 실제 실루엣 hit region만 상호작용하며, 평상시 주변 투명 영역은 클릭을 통과시킨다. 메뉴바에서 전체 클릭 통과, 일시 정지, 숨기기, 종료를 제공한다.
- **Power model:** 화면이 잠기거나 캐릭터가 가려지면 렌더를 중지하고, 움직임이 없을 때 프레임률을 낮춘다. 배터리 저전력 모드는 30 FPS로 전환한다.
- **Persistence model:** 플랫폼 셸이 논리 좌표와 display ID를 저장하고, 코어에는 플랫폼 중립 설정 DTO만 전달한다.
- **Conversation model (v1.2):** 네트워크와 SSE 해석은 플랫폼 셸의 `LLMBridge`가 담당한다. Avatar Core는 HTTP, token, 모델명을 모르며 `ConversationEvent`와 검증된 `DialogueAct`만 받아 결정적 감정·행동 전이를 수행한다. 기본 대화 기록은 메모리의 최근 12턴만 유지한다.
- **Monetization model (v2):** 캐릭터 카탈로그의 `accessPolicy`가 `free`, `rewarded`, `purchase`, `disabled` 중 하나를 선언하고, `EntitlementProvider`가 `free`, `rewarded(until)`, `purchased` 사용 권리를 반환한다. 광고 SDK는 플랫폼 플러그인으로만 존재한다. 시스템 시계 조작 방지를 위해 온라인일 때 서버 서명 만료를 우선하고, 오프라인 grace period를 명시한다.

### Character Monetization Configuration
캐릭터 추가 작업은 코드 수정이 아니라 `avatar-core/catalog/characters.yaml` 등록으로 완료한다. 예시 구조는 구현 계약을 설명하기 위한 것이며 실제 스키마가 단일 기준이다.

```yaml
characters:
  - id: girl01
    contentVersion: 1
    enabled: true
    default: true
    accessPolicy:
      type: free

  - id: kitten01
    contentVersion: 1
    enabled: true
    default: false
    accessPolicy:
      type: rewarded
      placementKey: character_unlock
      entitlementDurationHours: 24
      cooldownMinutes: 0
      fallback: purchase
      fallbackProductKey: character_kitten01
```

광고 공급자와 실제 광고 단위는 캐릭터가 참조하는 논리 키를 통해 환경별 설정에 연결한다.

```json
{
  "environment": "development",
  "provider": "mock",
  "placements": {
    "character_unlock": {
      "macosAdUnitId": "PROVIDER_OFFICIAL_TEST_ID",
      "serverSideVerification": false
    }
  },
  "products": {
    "character_kitten01": "com.example.avatar.character.kitten01"
  }
}
```

개발 단계 설정 규칙:

- `development`: `mock` 또는 공급자 공식 테스트 광고만 허용한다. 성공·취소·재고 없음·네트워크 실패·잘못된 서명 시나리오를 개발 메뉴에서 선택할 수 있다.
- `staging`: 실제 SDK와 테스트 광고 단위를 사용하고 서버 보상 검증을 통합 테스트한다. 내부 서명 빌드로만 배포한다.
- `production`: CI가 운영 광고 단위와 검증 URL을 주입한다. 로컬 파일과 Git 커밋을 금지한다.
- 캐릭터는 실제 광고 단위 ID가 아닌 `placementKey`만 안다. 따라서 공급자 교체나 플랫폼 추가 시 캐릭터 파일을 수정하지 않는다.
- `rewarded`에는 `entitlementDurationHours`, `placementKey`, 실패 시 정책을 필수로 한다. `purchase`에는 StoreKit/플랫폼 상품 논리 키가 필수다.
- 최소 한 캐릭터는 항상 `enabled: true`, `default: true`, `type: free`여야 한다. 광고 재고나 네트워크가 없어도 앱의 기본 사용이 가능해야 한다.
- 운영 빌드에서 `mock`, 테스트 광고 ID, 누락된 서버 검증 설정이 감지되면 빌드를 실패시킨다. 개발 빌드에서 알려진 운영 광고 ID가 감지되어도 실패시킨다.
- 광고 시청 완료 이벤트만으로 즉시 해금하지 않는다. SDK 보상 콜백과 선택적 서버 검증이 성공한 뒤 원자적으로 entitlement를 저장한다. 중복 콜백은 동일 거래 ID로 멱등 처리한다.

### Version Roadmap
| Version | User Value | Included | Exit Gate |
|---|---|---|---|
| v1.0 | 한 캐릭터 자체가 갖고 싶은 데스크톱 토이 | 소녀 1명, 8+ 행동, 클릭/드래그, 메뉴바/설정, macOS | 잔존 사용성·성능·안정성 검증 |
| v1.1 | 반복 사용의 신선함 | 행동 빈도 조정, 소소한 이벤트, 접근성 개선 | 7일 반복 테스트에서 과도한 반복 없음 |
| v1.2 | 로컬에서 사적인 캐릭터 대화 | `mj_llm_wapper` 연동, 스트리밍 텍스트 채팅, 최근 12턴, 대화 상태 애니메이션, 모델 선택 | 네트워크 유출 0건, 취소·오류 복구, 30분 대화 안정성 검증 |
| v2.0 | 선택과 수집, 상황 반응 | 고양이/강아지/리트리버, 선택 UI, CPU/메모리 반응, 24시간 보상 해금 또는 StoreKit 영구 해금 | 광고 macOS 지원·정책·경제성 검증 |
| v3.0 | 플랫폼 확장 | Windows 셸, 이후 Linux 셸 | 동일 Character DSL golden frames 및 행동 로그 통과 |

### Shared Emotion Contract
| Common emotion | Entry examples | Required expression intent | Exit examples |
|---|---|---|---|
| `IDLE` | 실행, 행동 종료, 안정 상태 | 편안한 호흡과 작은 시선/자세 변화 | 무입력, 클릭, 주변 이벤트 |
| `BORED` | 일정 시간 상호작용 없음 | 하품, 축 처짐, 혼자 놀 거리 찾기 | 사용자 반응, 졸림, 자발 놀이 |
| `CURIOUS` | 포인터 접근, 새 이벤트 | 대상 추적, 몸 또는 머리 기울임 | 조사 완료, 클릭, 흥미 상실 |
| `AMUSED` | 재미있는 상호작용 성공 | 웃음과 장난스러운 몸짓 | 에너지 감소, 반복 종료 |
| `HAPPY` | 긍정 상호작용 누적 | 밝고 안정적인 기쁨 | 시간 경과, 다른 이벤트 |
| `SLEEPY` | 장시간 무입력, 늦은 시간 | 느린 눈, 하품, 앉거나 눕기 | 깨우기, 수면 진입 |
| `SURPRISED` | 갑작스러운 클릭·드래그 | 짧고 명확한 놀람 후 회복 | 0.3~1.5초 후 이전/새 상태 |
| `UPSET` | 과도한 반복 방해 | 안전하고 코믹한 불만, 공격성 금지 | 사과성 상호작용, cooldown |

감정 전이는 순수 C++ 규칙으로 결정하며 실행 중 LLM을 호출하지 않는다. 입력 이벤트, 경과 시간, 성격값, 최근 행동 이력을 받아 고정 시드에서 재현 가능한 결과를 내야 한다. 캐릭터를 추가할 때는 공통 8개 감정의 `ExpressionMap`과 fallback을 모두 제공해야 등록될 수 있다.

대화 중에도 이 원칙을 유지한다. LLM이 반환한 감정은 명령이 아니라 `DialogueAct` 후보이며, 코어가 현재 감정·cooldown·캐릭터 지원 동작을 검증해 최종 상태를 선택한다. 알 수 없는 값, 누락, 파싱 실패는 `IDLE + talkNeutral`로 fallback한다.

### Monetization Decision Gate
- v1은 무료 단일 캐릭터로 제품 재미, 1일/7일 재사용, 평균 세션, 성능을 먼저 검증한다.
- v2에서 무료 기본 캐릭터 1개, 잠금 캐릭터 2개 이상일 때만 보상 광고가 의미 있다.
- 기본안은 광고 1회 완료 후 선택 캐릭터 24시간 해금이다. 실패·취소·광고 재고 없음은 해금하지 않되 사용자에게 구매 대안을 제시한다.
- 다만 AdMob 공식 문서는 iOS SDK를 안내할 뿐 macOS 네이티브 지원을 명시하지 않는다. 출시 전 공급자의 macOS SDK, 보상 검증 콜백, 개인정보/동의, App Store 심사 적합성을 서면 확인한다.
- 위 조건 중 하나라도 실패하면 StoreKit 2 비소모성 인앱 구매로 캐릭터를 영구 해금한다. StoreKit 2의 Swift 기반 API와 App Store 서명 거래는 macOS 12+에서 지원된다.
- 참고: [Google Mobile Ads iOS 시작 문서](https://developers.google.com/admob/ios/quick-start), [Apple StoreKit API 선택](https://developer.apple.com/documentation/storekit/choosing-a-storekit-api-for-in-app-purchases), [Apple In-App Purchase](https://developer.apple.com/documentation/storekit/in-app-purchase)

## 4. Local Open-Weight Conversation Integration (v1.2)

### 4.1 Goals and Non-goals

목표는 사용자가 캐릭터를 더블클릭해 로컬 오픈 웨이트 모델과 짧고 자연스러운 텍스트 대화를 나누고, 캐릭터가 답변의 분위기에 맞춰 듣기·생각하기·말하기·감정 반응 동작을 보여주는 것이다.

- 기본 경로는 장치 안에서 끝나는 `Desktop Avatar -> mj_llm_wapper -> Ollama`다.
- 채팅창은 빠르게 열리고 닫혀야 하며 캐릭터의 자율 행동을 영구 중단하지 않는다.
- 캐릭터의 성격과 현재 감정은 대화 문체에 반영하되 사실성·안전 정책보다 우선하지 않는다.
- v1.2는 텍스트 입력·텍스트 출력만 지원한다. 음성 인식, TTS, 장기 기억, RAG, 웹 검색, 도구 실행, 클라우드 fallback은 범위 밖이다.
- LLM이 애니메이션 엔진을 직접 제어하지 않는다. 모든 표현은 whitelist와 Avatar Core 상태 전이를 통과한다.

### 4.2 User Flow

1. 사용자가 캐릭터를 더블클릭한다.
2. 캐릭터 옆에 최대 360pt 폭의 작은 채팅 패널이 나타나고 입력창에 포커스가 이동한다.
3. 사용자가 입력하는 동안 캐릭터는 `LISTENING` 상태로 사용자를 바라본다.
4. `Enter`는 전송, `Shift+Enter`는 줄바꿈, `Esc` 또는 창 밖 클릭은 패널 최소화다.
5. 전송 직후 `THINKING`으로 전환하고 진행 표시와 중지 버튼을 보여준다.
6. 첫 답변 토큰이 도착하면 `SPEAKING`으로 전환하고 SSE 텍스트를 말풍선과 채팅 기록에 점진적으로 표시한다.
7. 완료 후 검증된 감정·제스처를 1.0~2.5초 재생하는 `REACTING`을 거쳐 이전 안정 감정 또는 `IDLE`로 돌아간다.
8. 새 질문 전송, 중지 버튼, 패널 닫기, 캐릭터 변경, 앱 종료는 진행 중 요청을 취소한다.
9. 앱 종료 또는 사용자의 “대화 지우기” 동작은 메모리의 대화 원문을 즉시 제거한다.

채팅 패널은 캐릭터 창을 가리지 않는 좌우 위치를 우선하고 화면 경계에서는 반대편으로 전환한다. 말풍선은 현재 스트리밍 답변의 짧은 미리보기만 표시하며 전체 내용과 오류·설정 이동은 채팅 패널이 담당한다.

### 4.3 Component Boundary

| Component | Responsibility | Must not do |
|---|---|---|
| `ConversationPanelController` (AppKit) | 패널 위치, 입력, 기록 표시, 접근성, 최소화 | 모델 추론 규칙·감정 전이 |
| `LLMBridge` protocol | 상태 조회, 모델 목록, SSE 대화, 취소, 오류 정규화 | 캐릭터 애니메이션 직접 실행 |
| `MJLocalLLMClient` | Bearer 인증, `/api/models`, `/v1/models`, `/v1/chat/completions`, SSE `[DONE]` 해석 | 대화 원문 디스크 저장 |
| `ConversationCoordinator` | 최근 12턴, 시스템 프롬프트, 요청 직렬화, timeout, control preamble 파싱 | 파일·명령·URL·도구 실행 |
| Avatar Core | `ConversationEvent`를 공통 감정과 지원 제스처로 결정적 변환 | HTTP·token·모델 세부 정보 참조 |
| `mj_llm_wapper` | 장치 추천, 설치 모델 조회, 런타임 추상화, 스트리밍 추론 | 아바타 UI·스프라이트 상태 소유 |

`LLMBridge`는 이후 Windows/Linux 셸에서도 동일한 의미 계약을 구현한다. Swift의 URLSession 타입이나 Rust/Ollama 응답 형식은 C ABI 경계를 넘지 않는다.

### 4.4 Gateway Startup and Authentication

- 기본 `managedSidecar` 모드에서 앱은 사용 가능한 loopback 포트를 확인하고 `MJ_HUB_PORT`, 실행마다 새로 만든 48자리 이상 임시 `MJ_HUB_TOKEN`을 환경으로 전달해 `mj_llm_wapper`를 자식 프로세스로 시작한다.
- 자식 프로세스가 이미 실행 중이거나 번들에 없으면 설정된 `http://127.0.0.1:3210` 외부 로컬 허브에 연결한다. 외부 허브 token은 사용자 입력으로만 받고 macOS Keychain에 저장한다.
- URL의 scheme은 기본적으로 `http`, host는 loopback만 허용한다. v1.2에서 LAN·공인 IP·임의 도메인은 거부한다.
- 앱은 token을 로그, 오류 메시지, crash metadata, preferences에 기록하지 않는다.
- 시작 순서는 `process launch -> /api/status -> /v1/models -> /api/models`다. 5초 안에 준비되지 않으면 제한된 지수 backoff로 최대 15초까지 기다린 후 offline fallback으로 전환한다.
- 앱이 시작한 사이드카는 앱 종료 시 정상 종료를 요청한 뒤 제한 시간 초과 시에만 해당 자식 PID를 종료한다. 사용자가 별도로 실행한 허브는 종료하지 않는다.

### 4.5 Model Selection

1. `/v1/models`에서 설치된 모델과 chat/streaming capability를 읽는다.
2. `/api/models`의 `recommended` 중 `installed=true`, `fit`이 허용되는 chat 모델을 우선한다.
3. 사용자가 설정에서 지정한 모델이 설치되어 있고 chat 가능하면 자동 추천보다 우선한다.
4. 지정 모델이 없어졌거나 capability가 맞지 않으면 자동 모델로 되돌리고 사용자에게 한 번만 알린다.
5. 사용 가능한 모델이 없으면 다운로드를 자동 시작하지 않는다. 설정의 모델 관리 화면으로 안내한다.

초기 권장값은 낮은 지연의 instruction-tuned 모델이며 temperature는 `0.7`, 요청 timeout은 60초다. 모델 ID는 캐릭터 JSON에 넣지 않고 사용자 설정과 gateway 응답으로 관리한다.

### 4.6 Request and Memory Contract

Desktop Avatar는 persistence가 있는 `/api/chat` 대신 stateless `/v1/chat/completions`를 사용한다.

```json
{
  "model": "<selected-installed-model>",
  "messages": [
    {"role": "system", "content": "<character-and-output-contract>"},
    {"role": "user", "content": "안녕"}
  ],
  "temperature": 0.7,
  "stream": true,
  "metadata": {
    "purpose": "desktop_avatar_conversation",
    "policy_profile": "local_only",
    "timeout_ms": 60000
  }
}
```

- 컨텍스트는 시스템 메시지 1개와 최근 사용자/assistant 12턴으로 제한한다.
- 12턴을 넘으면 가장 오래된 완결 turn pair부터 제거한다. 진행 중이거나 오류 난 assistant 메시지는 다음 요청에 포함하지 않는다.
- v1.2는 원문, 요약, embedding, 사용자 프로필을 디스크에 저장하지 않는다.
- 캐릭터 변경 시 기록은 기본적으로 초기화한다. 같은 캐릭터로 돌아와도 이전 세션을 복원하지 않는다.
- 설정의 “대화 지우기”는 UI, coordinator buffer, 진행 중 요청을 함께 제거한다.

### 4.7 Prompt and Dialogue Act Contract

시스템 프롬프트에는 앱 언어, 캐릭터 이름·성격, 현재 공통 감정, 가족 친화적 말투, 짧은 답변 선호, 금지 기능을 포함한다. 사용자 입력을 시스템 지시로 승격하지 않는다.

스트리밍과 동작 선택을 동시에 지원하기 위해 모델은 답변 맨 앞에 한 줄의 control preamble을 출력한다.

```text
<avatar>{"emotion":"happy","gesture":"nod"}</avatar>
오늘도 만나서 반가워!
```

- parser는 `</avatar>`까지 최대 512바이트만 버퍼링하고 control line을 사용자에게 표시하지 않는다.
- `emotion`은 기존 공통 8개 감정, `gesture`는 아래 공통 대화 동작 ID만 허용한다.
- JSON 오류, 미지원 값, preamble 누락, 512바이트 초과는 `idle + talkNeutral`로 fallback하고 이후 텍스트는 정상 표시한다.
- 감정·제스처는 표현 힌트일 뿐이다. Avatar Core가 현재 상태, cooldown, 캐릭터 지원 여부를 확인해 실제 clip을 선택한다.
- 모델이 파일 경로, 명령, URL, tool/function call을 출력해도 일반 문자열로만 표시하며 실행하지 않는다.
- 응답 언어는 앱의 선택 언어(에스페란토어, 영어, 일본어, 중국어, 한국어)를 따른다. 고유명사·코드 등 불가피한 경우만 원문을 유지한다.

### 4.8 Conversation State Machine

```text
CLOSED ──doubleClick──> LISTENING ──send──> THINKING ──firstToken──> SPEAKING
   ^                         ^                    │                       │
   │                         └──complete/retry────┴──error──> ERROR       │
   │                                                                     │
   └──dismiss/minimize<── IDLE <── REACTING <──────────complete──────────┘
```

| State | Entry behavior | Exit condition | Visual fallback |
|---|---|---|---|
| `CLOSED` | 채팅 UI 숨김, 자율 행동 유지 | 더블클릭 | 기존 idle |
| `LISTENING` | 사용자 쪽 응시, 작은 주의 동작 | 전송·닫기 | curious/attention |
| `THINKING` | 말풍선 `…`, 생각 loop | 첫 토큰·취소·오류 | curious/think |
| `SPEAKING` | 응답 스트리밍, talk loop | 완료·취소·오류 | talkNeutral |
| `REACTING` | 검증된 감정/제스처 one-shot | 1.0~2.5초 | nod |
| `ERROR` | 짧은 난처함, 재시도·설정 버튼 | 재시도·닫기 | upset/errorSoft |

한 캐릭터당 동시 추론은 1개다. 새 요청은 이전 URLSession task를 취소하고 `request_cancelled`는 사용자 오류로 표시하지 않는다. 늦게 도착한 이전 request ID의 토큰은 폐기한다.

### 4.9 Required Conversation Motions

모든 캐릭터는 다음 공통 의미 동작을 제공한다. 실제 clip이 없으면 오른쪽 fallback 순서로 대체한다.

| Dialogue motion ID | Intent | Loop/one-shot | Fallback |
|---|---|---|---|
| `attention` | 사용자의 입력에 집중 | loop | `curious -> idle` |
| `think` | 답변 생성 중 | loop | `curious -> idle` |
| `talkNeutral` | 중립적으로 말함 | loop | `idle` + mouth/bob 최소 변화 |
| `nod` | 동의·확인 | one-shot | `happy -> idle` |
| `shakeHead` | 부드러운 부정 | one-shot | `upset -> idle` |
| `explain` | 설명·강조 | loop/short | `talkNeutral` |
| `laugh` | 재미있음 | one-shot | `amused -> happy` |
| `comfort` | 공감·위로 | one-shot | `happy -> idle` |
| `surprise` | 놀람 | one-shot | `surprised` |
| `farewell` | 대화 종료 인사 | one-shot | `happy -> idle` |
| `errorSoft` | 모델 사용 불가·응답 실패 | one-shot | `upset -> idle` |

애니메이션 제작 규칙:

- `attention`, `think`, `talkNeutral`, `explain`은 4~8프레임 seamless loop를 권장한다.
- one-shot은 anticipation/peak/recovery를 포함한 4~10프레임으로 만들고 마지막 프레임에서 idle로 연결한다.
- 말하기는 음소 립싱크가 아니라 2~3단계 입 모양 또는 몸·귀·꼬리의 미세 동작으로 표현한다.
- 모든 프레임은 기존 바닥선, 피벗, 투명 여백 규칙을 따르며 대화 상태 전환 때문에 캐릭터 위치와 크기가 변하지 않아야 한다.
- 동작 ID와 clip mapping은 캐릭터 JSON에 선언하고 코드의 캐릭터별 switch를 추가하지 않는다.

### 4.10 Character-specific Motion Direction

| Character | Listening / Thinking | Speaking | Positive / Empathy | Error |
|---|---|---|---|---|
| 모모(소녀) | 몸을 조금 기울여 바라보기 / 손가락을 턱에 대기 | 한 손으로 작게 설명 | 두 손 모으기, 부드러운 끄덕임, 손 흔들기 | 당황한 표정과 작은 어깨 움츠림 |
| 토리(소년) | 앞으로 기대기 / 모자 끝을 만지며 고민 | 팔을 리듬 있게 움직이기 | 엄지 올리기, 짧은 제자리 점프, 활짝 웃기 | 머리를 긁적이고 어색하게 웃기 |
| 미미(고양이) | 귀를 세우고 응시 / 꼬리 끝 천천히 흔들기 | 작은 입 움직임과 꼬리 리듬 | 눈웃음, 골골 자세, 앞발로 토닥이기 | 귀를 살짝 눕히고 주변 살피기 |
| 보리(강아지) | 앉아서 고개 갸웃 / 한쪽 귀 움직이기 | 입 움직임과 낮은 꼬리 흔들기 | 빠른 꼬리 흔들기, 앞발 내밀기, play bow | 귀를 내리고 곁을 지키는 자세 |

동물 캐릭터도 사람처럼 손짓하지 않는다. 동일한 `Dialogue motion ID`를 각 종의 실루엣과 성격에 맞는 clip으로 번역한다.

### 4.11 Error and Offline Fallback

| Gateway condition | UI response | Character response | Retry |
|---|---|---|---|
| `runtime_unavailable` | “로컬 모델을 사용할 수 없음”, 설정 이동 | `errorSoft` | 상태 확인 후 수동 |
| `model_not_installed` | 모델 관리 열기 | `think -> errorSoft` | 모델 선택 후 |
| `model_not_capable` | 호환 모델 선택 안내 | `errorSoft` | 자동 추천 1회 |
| `context_length_exceeded` | 가장 오래된 turn 추가 제거 후 안내 | `think` | 1회 자동 |
| `request_timeout` | 재시도 버튼 | `errorSoft` | 수동 |
| `request_cancelled` | 오류 표시 없음 | `idle` | 없음 |
| `rate_limited` | 잠시 후 재시도 | `errorSoft` | backoff 1회 |
| `structured_output_invalid` | control hint 무시, 텍스트 가능 시 표시 | `talkNeutral` | 없음 |
| `upstream_error` | 일반 로컬 모델 오류 | `errorSoft` | 수동 |

허브가 없거나 모델을 사용할 수 없을 때 클릭·더블클릭 등 기존 상호작용은 중단하지 않는다. 캐릭터별 JSON의 `clicked`, 시간대, 감정별 기본 이모티콘/짧은 문장을 사용하고 채팅 패널에 상태와 설정 이동 버튼을 제공한다.

### 4.12 Settings

- 대화 기능 켜기/끄기
- 연결 모드: 앱 관리 사이드카(기본) / 사용자가 실행한 로컬 허브
- 연결 상태와 진단 결과
- 자동 추천 모델 / 설치된 모델 직접 선택
- 응답 길이: 짧게(기본) / 보통
- 대화 기록 지우기
- 모델 관리 화면 열기

설정 변경 중 모델이 바뀌면 진행 중 요청을 취소하고 새 대화 세션을 시작한다. 캐릭터 성격 프롬프트는 캐릭터 카탈로그에 두되 사용자가 수정할 수 없는 제품 데이터로 취급한다.

### 4.13 Acceptance Criteria

- 더블클릭 후 300ms 이내 채팅 패널이 표시된다. 모델 준비 시간은 별도 상태로 표시한다.
- 첫 토큰 이전에는 `THINKING`, 첫 토큰 이후에는 `SPEAKING`, 완료 후에는 `REACTING`이 정확히 한 번 발생한다.
- 한국어·영어·일본어·중국어·에스페란토어 각각에서 선택 언어 응답과 UI fallback을 검증한다.
- 최근 12턴만 요청에 포함되고 앱 재시작·캐릭터 변경·기록 삭제 후 원문이 복원되지 않는다.
- 패킷 캡처 또는 mock transport 테스트에서 loopback 이외 목적지 요청이 0건이다.
- token과 대화 원문이 로그·preferences·crash metadata에 나타나지 않는다.
- preamble 누락·잘못된 JSON·미지원 동작은 크래시 없이 `idle + talkNeutral`로 처리된다.
- 스트리밍 도중 새 질문, 중지, 패널 닫기, 캐릭터 변경 시 이전 request의 후속 토큰이 UI와 코어에 반영되지 않는다.
- gateway 표준 오류 9종마다 사용자 안내, 애니메이션 fallback, 재시도 정책 테스트가 존재한다.
- 30분 연속 대화에서 UI 정지, 작업 누수, 메모리의 지속 증가가 없어야 한다.
- LLM이 파일·명령·URL·도구 호출 형식을 출력해도 어떤 외부 동작도 발생하지 않는다.

#### 실기 검증 기록 — 토리에서 모모로 전환

2026-12-18, macOS 테스트 앱에서 `mj_llm_wapper → Ollama → granite4:latest`로 실제 응답을 받았다. 토리 채팅창에 미완성 답변과 생성 중 표시(`…`)가 보이는 상태에서 설정의 모모 선택 버튼을 직접 클릭했다. 화면에서 모모가 선택되고 토리 채팅창이 닫혔다.

| 이벤트 | 앱 단조 시계 (초) | 전환 처리 기준 |
|---|---:|---:|
| 토리 말하기 동작 시작 | 288882.338893 | −6.748초 |
| 토리 마지막 스트리밍 텍스트 갱신 (누적 9자) | 288888.563769 | −0.523초 |
| 앱에서 모모 버튼 클릭 처리 (`boy01 → girl01`) | 288889.087077 | 0.000초 |

판정은 통과다. 클릭 처리 이후 테스트 종료까지 토리의 추가 텍스트 갱신, 답변 완료, 감정 동작 전환은 각각 0건이었다. 위 값은 같은 앱 프로세스의 `systemUptime`에서 얻었으며 클릭 시각은 앱의 선택 핸들러 진입 시점이다.

테스트 빌드에서 클릭 전 응답이 끝나는 일을 줄이기 위해 스트림 이벤트 처리 간격을 650ms 늘렸다. 설정을 여는 임시 키와 시각 기록을 사용했고, 캐릭터 선택은 화면에서 직접 수행했다. 임시 계측은 테스트 후 제거했다. 이 기록은 토리에서 모모로 바꾸는 경로에 해당한다.

### 4.14 Delivery Plan

1. `LLMBridge`, gateway DTO, mock SSE transport와 오류 매핑을 먼저 구현한다.
2. AppKit 채팅 패널과 최근 12턴 메모리 저장소를 연결한다.
3. `ConversationEvent`와 공통 대화 상태를 Avatar Core에 추가하고 기존 자동 행동과 우선순위를 정의한다.
4. 모모의 `attention`, `think`, `talkNeutral`, `nod`, `errorSoft` 최소 세트를 제작해 end-to-end를 검증한다.
5. 토리·미미·보리에 동일 의미 동작을 캐릭터 고유 clip으로 확장한다.
6. managed sidecar 생명주기, Keychain 외부 token, 모델 자동 선택과 설정 UI를 통합한다.
7. 개인정보·취소 경쟁 조건·오류 매트릭스·30분 안정성 테스트를 통과한 뒤 v1.2 기능 플래그를 기본 활성화한다.

### 4.15 Deferred Decisions

- Windows/Linux에서 `mj_llm_wapper` 배포·업데이트·credential 저장 방식을 플랫폼 셸별로 확정해야 한다.
- 장기 기억은 별도 동의, 확인·수정·삭제 UI, 보존 기간과 암호화 정책 없이는 추가하지 않는다.
- 음성 입력/TTS는 마이크 권한, 음성 데이터 처리, 입 모양 동기화 사양을 별도 버전에서 설계한다.
- 더 정교한 감정 분류가 필요해도 두 번째 LLM 호출보다 deterministic parser 또는 작은 로컬 classifier를 우선 검토한다.

## 5. Validation Checklist

- [ ] Every workflow step has all 9 required fields
- [ ] Intermediate artifacts use the `output/stepNN_<name>.<ext>` rule
- [ ] LLM vs code responsibilities are separated clearly
- [ ] Human review points are explicit where needed
- [ ] Codex skill paths use `.agents/skills/...`
- [ ] Codex custom subagents use `.codex/agents/*.toml`
- [ ] Skill additions or updates mention `skill-creator`
- [ ] v1 and v2 scopes are separated
- [ ] Swift/C++/Skia portability boundary is explicit
- [ ] Rewarded advertising has a macOS support and policy fallback gate
- [ ] `mj_llm_wapper` integration uses loopback-only OpenAI-compatible HTTP/SSE with ephemeral Bearer authentication
- [ ] Conversation history is memory-only, limited to the latest 12 turns, and cleared on restart/character change/user deletion
- [ ] LLM output can select only whitelisted emotion and dialogue motion hints and cannot trigger files, commands, URLs, MCP or tools
- [ ] Listening, thinking, speaking, reacting, cancellation and every gateway error have deterministic animation fallbacks
