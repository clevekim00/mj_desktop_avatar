# Character sprite contract

각 캐릭터 폴더에는 `character.json`, 투명 PNG 아틀라스, TexturePacker 호환 plist가 있어야 합니다. 프레임 이름은 `<clip>_<zero-based-index>` 형식이며 모든 캐릭터는 `idle`, `bored`, `curious`, `amused`, `happy`, `sleepy`, `surprised`, `upset` 클립을 제공합니다. 소녀는 `swinging`, 고양이는 `running`을 필수 고유 클립으로 가집니다.

권장 원본 프레임은 256×256 또는 512×512, premultiplied alpha PNG, 중심 하단 피벗입니다. 아틀라스 패킹 전 캐릭터의 발 또는 그네 좌석 기준선을 모든 프레임에서 동일하게 맞춥니다.
