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
