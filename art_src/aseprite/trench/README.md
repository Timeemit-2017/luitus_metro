# 风衣主角 · 夜班

[走跑、刹步和挥锤动图](../../../build/sprite_frames/trench-motion.gif) · [50 fps 原速视频](../../../build/sprite_frames/trench-motion.mp4) · [第 21 版八方向预览](../../../build/previews-21/trench.mp4) · [星湖里备战](../../../build/previews-21/prep.png)

动图的两次挥锤以半速播放。视频使用游戏内月台和角色的侧面跟拍机位，演示动作衔接。实际游戏保留自由旋转的俯视镜头。

第 21 版重画了七组动作，保留了脚底锚点、方向标签和命中时刻。暗色风衣用大片相连的阴影区分衣褶，橙色工牌、斜肩带和卷袖用来辨认身体朝向。轮廓亮边由 Godot 根据灯光绘制。修改像素时让亮边保持断续，避免给整个人勾一圈亮线。

在 Godot 打开 `metro/project.godot`，打开 [scenes/trench_preview.tscn](../../../metro/scenes/trench_preview.tscn) 后按 **F6**，即可用风衣主角正常游玩。在这台电脑上也可双击 [TrenchPreview.cmd](../../../build/TrenchPreview.cmd)。从第 16 版起，主场景按 **F5** 进入主界面，星湖里备战的三名角色共用这套风衣贴图。第 15 版程序仍使用原司机。

## 改贴图

在 Aseprite 打开下列文件，通过时间轴上方的标签选择方向。保存后双击本目录的 [ExportToGodot.cmd](ExportToGodot.cmd)，等 Godot 导入完成再按 F6 试跑。上一级目录的同名脚本供原司机使用。

| 动作 | 每方向帧数 | 编辑提示 |
| --- | ---: | --- |
| [待机](trench_idle.aseprite) | 12 | 从正面、右前和背面三组核对肩线与风衣长度 |
| [行走](trench_walk.aseprite) | 16 | 脚跟着地、重心经过支撑腿、脚尖离地，左右脚错开 8 帧 |
| [疾跑](trench_run.aseprite) | 16 | 落地屈膝，蹬地后腾空，手臂与肩部反向摆动 |
| [刹步](trench_brake.aseprite) | 10 | 每个方向前 5 帧右脚在前，后 5 帧左脚在前。疾跑用完整一组，行走只用末 3 帧 |
| [冲刺](trench_dash.aseprite) | 8 | 角色重心压低 |
| [挥锤](trench_attack.aseprite) | 21 | 每方向第 10 帧在 180 毫秒命中，武器格标橙色 |
| [力场枪](trench_field.aseprite) | 4 | 持枪、开火、后坐、复位 |
| [坐下](trench_sit.aseprite) | 8 | 月台长椅和车厢座椅共用 |

每帧 176 × 144，脚底锚点在 (88, 126)。方向依次为正面、右前、右侧、右后、背面、左后、左侧、左前。保留标签、帧数和透明边距。用 1 像素硬边铅笔，避免半透明边。游戏走跑按位移推进，Aseprite 的速度仅供预览。

- **上身**包含风衣底色、风衣下摆、风衣与内搭、衣领、头发与面部、近侧和远侧的手臂与武器。动作转向时，武器会切换所在图层。修改力场枪长度或手腕位置后，同步校对 [trench.tscn](../../../metro/actors/trench.tscn) 的 `muzzle_pixels`。
- **下身**包含两条腿和裤装底色。移动挥锤或射击时，游戏实时叠加该动作的上身和走跑的下身。站定攻击使用完整帧。
- 导出脚本会校验八份源稿并更新 [Godot 图集](../../../metro/actors/sheets/trench/)。其中 `upper` 和 `field_upper` 来自攻击与力场枪的上身，`steps` 来自行走和疾跑的下身。请把手工修改保存在 .aseprite 中，以免下次导出时丢失。
- **风衣下摆**要保留在「上身」组内，放在远侧手臂和风衣与内搭之间。导出脚本把左上角 (44, 72) 起的 88 × 44 像素区域分成身后、布料、身前三层，写入 `trench_hem.png`。Aseprite 里画布料的褶皱和步态起伏，Godot 会根据移动方向给布料中段和末端叠加惯性。避免在源图里再画一次大幅后飘。
- 在 metro 目录运行 `godot --headless --script res://tests/coat_motion.gd --quit-after 15`，检查分层合成、转向、回摆和刹步打断。若调整走跑帧中骨盆的高度，也要更新 [sprite_actor.gd](../../../metro/actors/sprite_actor.gd) 的 `WALK_DROP` 与 `RUN_DROP`，保持移动攻击上下身对齐。
- `art_src/trench/draw.py` 和 `art_src/aseprite/trench_source.lua` 用于生成初稿。后者跳过已存在的源稿。平时改图只需 Aseprite 和本目录的导出脚本。
