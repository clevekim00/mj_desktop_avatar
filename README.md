# Desktop Avatar Toy v1.0

macOS 네이티브 셸과 Cocos2d-x 스프라이트 런타임을 분리한 크로스 플랫폼 데스크톱 토이 v1.0입니다. 현재 Swift/AppKit 프로토타입은 실행 가능하며, `engine/`의 공용 C++ 계약을 기준으로 Cocos2d-x 렌더 경로를 이식합니다.

## 실행

```bash
swift run DesktopAvatar
```

- 클릭: 놀람
- 더블 클릭: 즐거움
- 드래그: 캐릭터 이동
- 포인터 접근: 궁금함
- 자동 행동: 서기, 걷기, 달리기, 점프, 앉기, 엎드려 발 흔들기, 일어나기
- 메뉴바 얼굴 아이콘: 감정/행동 미리보기, 숨김, 위치 초기화, 종료
- 기본 캐릭터: 소녀 모모
- 설정에서 캐릭터 선택 및 광고 보상 캐릭터 24시간 해금
- 설정에서 언어 선택: 에스페란토어, 영어, 일본어, 중국어, 한국어
- 첫 실행은 시스템 언어를 따르며 미지원 언어는 에스페란토어 사용

## 캐릭터와 로컬 대화

로컬 Ollama에 대화 모델이 설치되어 있어야 합니다. 허브와 아바타를 실행하는 두 터미널에 같은 `MJ_HUB_TOKEN`(32자 이상)을 환경 변수로 설정합니다.

```bash
# mj_llm_wapper 저장소에서
MJ_HUB_RUNTIME=ollama OLLAMA_HOST=http://127.0.0.1:11434 cargo run

# mj_desktop_avatar 저장소에서
AVATAR_CHAT_MODEL=granite4:latest swift run DesktopAvatar
```

`AVATAR_CHAT_MODEL`에는 설치된 모델 ID를 지정합니다. 생략하면 허브가 반환한 로컬 대화 모델 후보 중 첫 번째를 사용합니다. 포트를 바꿀 때는 양쪽에 같은 `MJ_HUB_PORT`를 지정합니다.

모모, 토리, 미미, 보리 중 현재 캐릭터를 더블클릭하고 메시지를 입력한 뒤 Enter를 누릅니다. 생성 중 정지 버튼을 누르거나 패널을 닫으면 진행 중인 스트림을 취소합니다. 대화 내용은 앱 메모리에 유지되며 캐릭터를 바꾸면 초기화됩니다.

설정의 **Local Model…**에서 허브 연결을 확인하고 설치된 모델을 선택할 수 있습니다. 선택은 저장되며 다음 대화에 적용됩니다. 테스트 문장을 입력하고 **Send test**를 누르면 같은 모델의 응답이 설정 창에 표시됩니다.

## 캐릭터 카드

캐릭터 카드 설정은 `Sources/DesktopAvatar/Resources/characters.json`의 `conversationCard`에서 조정합니다.

- `persona`와 `speakingStyle`은 로컬 모델의 대화 프롬프트에 반영됩니다.
- `greeting`은 언어 코드별 첫인사입니다. 해당 언어의 문장이 없으면 `en`을 사용합니다.
- `reactions`는 `happy`, `curious`, `neutral` 같은 대화 상태를 기본 동작 ID 또는 전신 스프라이트 클립 ID에 연결합니다. 등록된 전신 클립은 `boy01-happy`, `cat01-curious`, `dog01-happy`입니다.

## 테스트

```bash
swift test
```

공용 C++ 계약 테스트:

```bash
cmake -S . -B build -DDESKTOP_TOY_WITH_COCOS2DX=OFF
cmake --build build
ctest --test-dir build
```

실제 Cocos2d-x 빌드는 `COCOS2DX_ROOT`에 공식 v4 SDK 경로를 지정하고 `DESKTOP_TOY_WITH_COCOS2DX=ON`으로 구성합니다. 전체 기술 결정과 에셋 규약은 `blueprint-desktop-avatar-toy.md`를 참고하세요.

## 캐릭터별 조정

캐릭터 이름, 잠금, 스프라이트, idle·달리기 프레임과 FPS, 클릭 이모티콘, 성격은 `Sources/DesktopAvatar/Resources/characters.json`에서 캐릭터별로 독립 설정합니다. 실행·미리보기 명령과 전체 필드 설명은 [캐릭터별 설정 가이드](docs/character-configuration.md)를 참고하세요.
