# 캐릭터별 설정 가이드

실행 앱이 읽는 설정 파일은 [`Sources/DesktopAvatar/Resources/characters.json`](../Sources/DesktopAvatar/Resources/characters.json)입니다. 파일을 수정한 뒤 앱을 종료하고 다시 `swift run DesktopAvatar`로 실행하면 반영됩니다.

## 실행과 미리보기

```bash
# 일반 실행
swift run DesktopAvatar

# 테스트
swift test

# 특정 캐릭터 idle 확인
AVATAR_PREVIEW_CHARACTER=boy01 AVATAR_PREVIEW_ACTION=standing swift run DesktopAvatar

# 특정 캐릭터 달리기 확인
AVATAR_PREVIEW_CHARACTER=cat01 AVATAR_PREVIEW_ACTION=running swift run DesktopAvatar
```

캐릭터 ID는 `girl01`, `boy01`, `cat01`, `dog01`이며 행동은 `standing`, `walking`, `running`, `jumping`, `sitting`, `lyingLegKick`, `standingUp`을 사용할 수 있습니다.

## 애니메이션 속도

각 캐릭터의 `animations` 안에서 독립적으로 조절합니다.

```json
"idle": {
  "frames": [9, 10, 14, 13],
  "fps": 7,
  "loop": true
}
```

- `frames`: 0부터 시작하는 스프라이트 셀 번호이며 배열 순서대로 재생됩니다.
- `fps`: 초당 프레임 수입니다. 높이면 빨라지고 낮추면 느려집니다.
- `loop`: `true`이면 반복합니다.
- 한 바퀴 시간은 `frames 개수 ÷ fps`입니다.
- 같은 번호를 반복하면 그 포즈를 오래 유지할 수 있습니다. 예를 들어 `[0, 0, 0, 1]`은 0번 포즈를 세 배 오래 보여줍니다.

현재 설정:

| 캐릭터 | idle | 달리기 |
|---|---:|---:|
| Momo `girl01` | 그네 진자 런타임 | 10 FPS |
| Tori `boy01` | 7 FPS, 빠른 엎드린 동작 | 10 FPS |
| Mimi `cat01` | 40샘플/4 FPS, 약 10초 | 10 FPS |
| Bori `dog01` | 40샘플/4 FPS, 약 10초 | 10 FPS |

## 캐릭터 항목

- `displayName`: 설정 화면 이름
- `locked`: 잠금 아이콘과 선택 제한 여부
- `accessPolicy`: `free`, `rewarded`, `purchase`, `disabled`
- `spriteSheet`: `Resources` 폴더 안 PNG 파일명
- `gridColumns`, `gridRows`: 시트의 열·행 개수
- `backgroundMode`: 실제 투명 PNG는 `transparent`, 흰색/체크 배경 제거는 `whiteKey`
- `renderScale`: 캐릭터 시트 렌더 배율입니다. `1.0`이 기본이며 토리는 발이 창에 닿지 않도록 `0.90`을 사용합니다.
- `bottomPadding`: 창 높이에 대한 아래쪽 여백 비율입니다. 토리의 `0.09`는 창 높이의 9%를 바닥 여백으로 둡니다.
- `runningBottomPadding`: 걷기·달리기에만 적용되는 창 높이 기준 위치 여백입니다. 캐릭터 크기에는 영향을 주지 않고 위로 이동만 합니다. 토리는 `0.22`를 사용합니다.
- 애니메이션의 `bottomInsetPixels`: 정규화된 스프라이트 캔버스 안에서 실제 캐릭터 픽셀 아래에 두는 고정 여백입니다. 접지 자세의 발끝이 작업바나 화면 경계에 가려질 때 사용합니다. 토리의 `running`은 모든 달리기 프레임에 동일하게 `28`픽셀을 적용하므로 위아래 흔들림 없이 발 전체가 보입니다. 생략하면 `8`픽셀입니다.
- `screenMovement`: 걷기·달리기 중 데스크톱 창이 이동하는 속도입니다. `0.0`이면 제자리 애니메이션만 재생합니다.
- `reactions`: 지원 감정 목록
- `animations`: 행동별 프레임·FPS·반복 설정
- `dialogues`: 클릭 시 표시할 이모티콘 후보
- `personality`: 호기심·활동성·인내심 등 행동 성향

## 새 캐릭터 추가

1. 스프라이트 PNG를 `Sources/DesktopAvatar/Resources/`에 넣습니다.
2. `characters.json`의 `characters` 배열에 새 항목을 추가합니다.
3. 고유한 `id`, 시트 격자, 접근 정책과 애니메이션을 지정합니다.
4. `swift test`로 JSON 디코딩을 확인합니다.
5. `AVATAR_PREVIEW_CHARACTER=<id> swift run DesktopAvatar`로 화면을 확인합니다.

프레임마다 위치나 크기가 달라도 렌더러가 애니메이션 전체의 공통 뷰포트와 하단 기준선을 계산하지만, 원본 셀 경계를 넘어 잘린 이미지는 복구할 수 없으므로 생성 단계에서 충분한 투명 여백을 둬야 합니다.

## 달릴 때 화면 이동 설정

각 캐릭터가 걷거나 달릴 때 실제 데스크톱 위를 이동할지 JSON으로 독립 설정합니다.

```json
"screenMovement": {
  "walkingSpeed": 0.7,
  "runningSpeed": 1.8
}
```

- 값은 30 FPS 타이머 한 번당 이동할 포인트 수입니다.
- `walkingSpeed: 0.0`이면 걷기 모션은 재생하지만 창은 움직이지 않습니다.
- `runningSpeed: 0.0`이면 달리기 모션은 제자리에서 재생됩니다.
- 현재 토리만 `0.7`/`1.8`로 이동합니다.
- 미미도 달릴 때 이동시키려면 `cat01`의 `runningSpeed`를 예를 들어 `1.4`로 바꿉니다.
- 보리를 이동시키려면 `dog01`의 `runningSpeed`를 원하는 값으로 바꿉니다.

설정 변경 후 실행 중인 앱을 종료하고 다시 시작합니다.

```bash
swift run DesktopAvatar
```

## 캐릭터 바닥 여백 설정

```json
"renderScale": 0.90,
"bottomPadding": 0.09,
"runningBottomPadding": 0.22
```

idle에서 발이나 몸이 가려지면 `bottomPadding`을 높입니다. 달릴 때만 바닥에 묻혀 보이면 `runningBottomPadding`을 높입니다. 두 여백은 위치만 바꾸며 캐릭터 크기는 `renderScale`로만 조절합니다. `renderScale`은 0.05, 여백은 0.01 단위로 조절하는 것이 안전합니다. 여백을 지나치게 높여 머리가 창 위에 닿으면 값을 조금 낮춥니다.
