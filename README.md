# 교토의 밤 v3 (Godot 4.5)

![제목 화면](docs/title.jpg)

막부 말기 교토를 무대로 한 3D 잠입 액션. 등불을 끄며 다니는 밀사 렌, 신센구미 조장이 된 도장 형 소마, 등불을 끄지 않는 등롱 가게의 하루. 다섯 밤의 이야기와 두 개의 결말, 그 뒤로 이어지는 무작위 밤이 있다.

![이야기](docs/story1.jpg)
![마지막 밤](docs/story2.jpg)

## 실행
- 맥: 릴리스의 `KyotoNight-v3-mac.zip`을 풀고 앱을 오른쪽 클릭 → 열기. 서명하지 않은 앱이라 막히면 `시스템 설정 → 개인정보 보호 및 보안 → 그래도 열기`
- 다른 환경: Godot 4.5.1에서 `project.godot`을 열고 F5

## 조작
| 키 | 동작 |
|---|---|
| WASD, 마우스 | 이동, 시점 |
| Shift | 질주. 난간을 넘고, 벽을 오르고, 지붕 틈을 스스로 건너뛴다 |
| Space | 점프, 벽 달리기, 매달리기, 줄타기, 짚더미로 다이브 |
| C | 웅크리기. 달리다 누르면 미끄러지기 |
| G / 휠 클릭 | 갈고리 |
| 왼쪽 클릭 | 베기. 길게 누르면 강공, 뒤에서 암살, 자세가 무너진 적은 처형과 연참 |
| 오른쪽 클릭 | 받아치기, 누르고 있으면 막기 |
| Ctrl | 구르기. 붉은 빛이 도는 공격은 막지 못하니 피한다 |
| V | 월광참 (기가 가득할 때) |
| X | 일섬 승부 |
| E | 상호작용 |
| F Q R | 수리검, 돌, 연막 |
| M, Esc | 지도, 멈춤 |

## 구조
- `scripts/` 게임 규칙. `story.gd`에 대사와 다섯 밤의 구성이 있다
- `scripts/city.gd`, `tools/build_world.gd` 거리 배치. 고친 뒤 `godot --headless --path . -s tools/build_world.gd`로 `world.scn`을 다시 굽는다
- `source/` 모델, 옷, 동작, 소리를 만드는 파이썬 코드 (Blender의 bpy)
- `tools/test.tscn` 자동 점검. 예: `godot --headless --path . --fixed-fps 60 res://tools/test.tscn -- climb park fight`

## 출처
- 인체 기본 메시와 뼈대: MakeHuman / MPFB (CC0)
- 동작: Quaternius, Universal Animation Library 1·2 (CC0). 매달리기, 벽 달리기, 다이브, 창, 활, 처형 동작은 새로 만들었다
- 글꼴: Song Myung, Gowun Batang, Nanum Brush Script (SIL OFL)
- 건물, 옷, 칼, 나무, 재질, 소리, 코드는 이 프로젝트에서 새로 만들었다
