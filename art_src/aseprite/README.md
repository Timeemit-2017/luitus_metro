# 司机动画

风衣版主角的分层文件和独立导出脚本在 [trench](trench/README.md)。请在对应目录导出，以便两套主角贴图分别维护。

在 Aseprite 里打开 [driver](driver/) 下的动作文件，选中时间轴上方的方向标签预览。改完按 **Ctrl + S**，双击本目录的 [ExportToGodot.cmd](ExportToGodot.cmd)。看到 `OK` 后切回 Godot，等贴图重新导入，按 F5 查看。已经打包的游戏需要重新导出才能看到变化。

| 动作 | 源文件 | 每个方向的帧数 | 预览时长 |
| --- | --- | ---: | ---: |
| 待机 | [driver_idle.aseprite](driver/driver_idle.aseprite) | 12 | 1613 ms |
| 行走 | [driver_walk.aseprite](driver/driver_walk.aseprite) | 16 | 492 ms |
| 疾跑 | [driver_run.aseprite](driver/driver_run.aseprite) | 16 | 389 ms |
| 冲刺 | [driver_dash.aseprite](driver/driver_dash.aseprite) | 8 | 160 ms |
| 挥锤 | [driver_attack.aseprite](driver/driver_attack.aseprite) | 21 | 420 ms |
| 力场枪 | [driver_field.aseprite](driver/driver_field.aseprite) | 4 | 240 ms |
| 坐下 | [driver_sit.aseprite](driver/driver_sit.aseprite) | 8 | 1724 ms |

## 改图时

- 每帧 176 × 144 像素，脚底中心为 (88, 126)。使用 1 像素铅笔，保留硬边和透明边距。内置调色板含原角色的 24 色。
- 保留方向标签、顺序和帧数。八段依次是正面、右前、右侧、右后、背面、左后、左侧、左前。Aseprite 的帧时长用于预览，游戏里的走跑按位移推进，其他动作由游戏代码计时。
- 在「上身」里分别编辑锤子、头与帽、手臂、背包、外套和围巾。「下身」包含前腿和后腿。改轮廓时也要修整底部的「上身描边」或「下身」内的「腿部描边」。新增零件放进对应组。导出前显示两个组以及想保留的图层。
- 挥锤每个方向第 10 帧命中，锤子的对应格标为橙色。以右侧为例，时间轴第 43 至 63 帧，命中在第 52 帧。锤子、背包和远侧手臂的部分格子用 Z 索引控制前后遮挡，替换整个格子时注意保留其索引。
- 力场枪每方向四格，依次为持枪、开火、后坐和复位。可直接在「上身」中的「力场枪」层改枪。静立射击使用完整帧。移动射击使用上身帧叠加行走或疾跑的腿部，腿朝移动方向，上身朝瞄准方向。
- 站立挥锤用完整的挥锤动画。移动挥锤的上身取自挥锤文件隐藏「下身」后的内容，腿取自行走和疾跑文件的「下身」组。只改挥锤文件里的腿会影响站立挥锤。

## 导出说明

脚本调用 Aseprite 的批处理模式，仅更新 [Godot 图集](../../metro/actors/sheets/) 中内容变化的司机 PNG。七个主图集与动作文件同名，另外三个是 `driver_upper.png`、`driver_field_upper.png` 和 `driver_steps.png`。直接修改 PNG 会在下次导出时被覆盖。原绘制脚本 `sprites.py --driver` 和 `--bake` 也会覆盖 PNG，重新双击导出即可从保存的源文件恢复。

本机已用 Aseprite 1.3.18.7 验证。换电脑后若找不到程序，可把环境变量 `ASEPRITE_EXE` 设为 Aseprite.exe 的完整路径。
