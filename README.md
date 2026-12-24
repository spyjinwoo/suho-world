# 수호 월드

고도(Godot) 4.8로 만든 블록 캐릭터 게임 모음입니다. 시작 화면에서 게임을 고릅니다.

- **점프맵**: 용암과 움직이는 발판을 넘어 도착 지점까지 갑니다.
- **버려진 숲**: 그림자를 피해 시간이 끝날 때까지 살아남습니다. 발전기를 고치면 시간이 줄어듭니다.
- **알 훔치기**: 다른 기지의 알을 훔쳐 내 기지에 모읍니다. 도둑은 때려서 알을 떨어뜨리게 합니다.

상대는 모두 봇입니다.

## 실행하기

1. <https://godotengine.org/download> 에서 **Godot Engine 4.8** (.NET 아닌 일반 버전)을 받아 실행합니다.
2. 이 폴더의 압축을 풀고, 고도 프로젝트 목록에서 **가져오기(Import)** 를 눌러 `project.godot` 파일을 고릅니다.
3. 프로젝트가 열리면 **F5** 를 누릅니다.

## 조작

| 동작 | 키보드/마우스 | 게임패드 |
|---|---|---|
| 이동 | WASD 또는 방향키 | 왼쪽 스틱 |
| 달리기 | Shift | 왼쪽 스틱 누르기 |
| 점프 | Space (누르고 있으면 계속) | A |
| 시점 회전 | 마우스 오른쪽 버튼 끌기 | 오른쪽 스틱 |
| 확대/축소 | 마우스 휠 | |
| 행동 (수리, 때리기) | E | X |
| 체크포인트에서 다시 | R | Y |

휴대폰에서는 화면을 터치하면 버튼이 나타납니다. 왼쪽 조이스틱으로 이동하고(끝까지 밀면 달리기), 오른쪽 버튼으로 점프합니다. 빈 곳을 끌면 시점이 돌고, 두 손가락으로 확대/축소합니다.

## 웹 배포

`main` 브랜치에 올리면 `.github/workflows/deploy-web.yml`이 웹용으로 빌드해서 GitHub Pages에 올립니다.
처음 한 번은 저장소의 **Settings → Pages → Source**를 **GitHub Actions**로 바꿔야 합니다.

### Claude 아티팩트

Claude 안에서도 열 수 있게 같은 게임을 아티팩트로 올립니다. 아티팩트는 `.pck` 파일을 받지 않아서, `artifact/pack.js`가 페이지에서 장면, 스크립트, 그림을 묶습니다.
배포가 끝나면 `web-build` 브랜치를 받은 뒤 `python3 artifact/build.py <web-build 폴더> <출력 폴더>`로 올릴 파일을 만듭니다.

글꼴은 Pretendard(SIL OFL 1.1)이고, 라이선스는 `fonts/Pretendard-LICENSE.txt`에 있습니다.

## 바꾸고 싶을 때

| 바꿀 것 | 여는 곳 |
|---|---|
| 캐릭터 옷, 피부, 머리 색 | `scenes/player.tscn` → `Character` 선택 → 인스펙터 |
| 걷기/달리기 속도, 점프 높이 | `scenes/player.tscn` → `Player` 선택 → 인스펙터 |
| 시작 화면 | `scenes/home.tscn` |
| 점프맵 지형 | `scenes/world.tscn` |
| 버려진 숲 지형 | `scenes/games/forest_world.tscn` |
| 알 훔치기 지형 | `scenes/games/egg_world.tscn` |
| 게임 시간, 봇 속도 같은 난이도 | `scenes/games/forest.tscn`, `egg_heist.tscn` → 맨 위 노드 → 인스펙터 |

새 게임을 추가하려면 `scenes/games/`에 장면을 만들고, `home.tscn`의 `Cards` 아래에 `game_card.tscn`을 넣은 뒤 `Scene Path`를 고르세요.

월드에 새 물건을 놓으려면 `world.tscn`을 열고 아래 파일을 화면으로 끌어다 놓으세요.

- `block.tscn`: 기본 블록. 인스펙터에서 `Size`와 `Color`를 바꿉니다.
- `moving_block.tscn`: 왕복하는 발판. `Travel`이 이동 거리, `Period`가 왕복 시간입니다.
- `lava.tscn`: 닿으면 체크포인트로 돌아가는 용암
- `checkpoint.tscn`, `coin.tscn`, `jump_pad.tscn`, `portal.tscn`
- `block_character.tscn`: 서 있는 캐릭터(NPC). `Waving`을 켜면 손을 흔듭니다.
