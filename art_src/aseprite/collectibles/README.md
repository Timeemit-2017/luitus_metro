# 夜班藏品 · 像素贴图

[放大图鉴](../../../docs/images/collectibles.png) · [原尺寸图集](atlas.png) · [Godot 贴图目录](../../../metro/ui/collectibles/) · [藏品设计稿](../../../docs/夜班藏品设计稿-v0.1.md)

每个藏品有一份独立的 Aseprite 源文件和一张同名透明 PNG。单格为 32 × 32 像素。图集为 160 × 160 像素，无间距，行序为 A、B、C、I、X，各行按编号 1 至 5 排列。

## 编辑与导出

1. 在 Aseprite 打开下表的源文件。`Object` 图层画物件和内部细节，`Ink` 图层画外轮廓。改动剪影时请一并调整轮廓。保留单帧、透明背景和像素硬边。
2. 保存后双击 [ExportToGodot.cmd](ExportToGodot.cmd)。它会检查尺寸、帧数、透明度和空白贴图，全部通过后更新有变化的 PNG 和图集。若找不到 Aseprite，可用环境变量 `ASEPRITE_EXE` 指定程序路径。
3. 回到 Godot 等待导入。单件资源位于 `res://ui/collectibles/`。在 UI 里使用最近邻过滤和整数倍缩放，保留贴图原色。带中文名的放大图鉴是本版静态预览。

## 文件索引

| 编号 | 名称 | Aseprite 源文件 | 贴图 |
|---|---|---|---|
| A1 | 司机的尖嘴钳 | [a1_pliers.aseprite](a1_pliers.aseprite) | [PNG](../../../metro/ui/collectibles/a1_pliers.png) |
| A2 | 双路转接头（已退役，保留源稿和图集位置，不随游戏导出） | [a2_splitter.aseprite](a2_splitter.aseprite) | [PNG](../../../metro/ui/collectibles/a2_splitter.png) |
| A3 | 磨短的撬棍 | [a3_crowbar.aseprite](a3_crowbar.aseprite) | [PNG](../../../metro/ui/collectibles/a3_crowbar.png) |
| A4 | 失谐线圈 | [a4_coil.aseprite](a4_coil.aseprite) | [PNG](../../../metro/ui/collectibles/a4_coil.png) |
| A5 | 发车铜哨 | [a5_whistle.aseprite](a5_whistle.aseprite) | [PNG](../../../metro/ui/collectibles/a5_whistle.png) |
| B1 | 互助站红袖章 | [b1_armband.aseprite](b1_armband.aseprite) | [PNG](../../../metro/ui/collectibles/b1_armband.png) |
| B2 | 半壶淡盐水 | [b2_canteen.aseprite](b2_canteen.aseprite) | [PNG](../../../metro/ui/collectibles/b2_canteen.png) |
| B3 | 巡线安全钩 | [b3_carabiner.aseprite](b3_carabiner.aseprite) | [PNG](../../../metro/ui/collectibles/b3_carabiner.png) |
| B4 | 磨白的吊环 | [b4_strap.aseprite](b4_strap.aseprite) | [PNG](../../../metro/ui/collectibles/b4_strap.png) |
| B5 | 急救包快拆扣 | [b5_buckle.aseprite](b5_buckle.aseprite) | [PNG](../../../metro/ui/collectibles/b5_buckle.png) |
| C1 | 清障计件单 | [c1_work_order.aseprite](c1_work_order.aseprite) | [PNG](../../../metro/ui/collectibles/c1_work_order.png) |
| C2 | 电芯回收匣 | [c2_cell_case.aseprite](c2_cell_case.aseprite) | [PNG](../../../metro/ui/collectibles/c2_cell_case.png) |
| C3 | 换乘小票 | [c3_transfer_ticket.aseprite](c3_transfer_ticket.aseprite) | [PNG](../../../metro/ui/collectibles/c3_transfer_ticket.png) |
| C4 | 巡线里程簿 | [c4_logbook.aseprite](c4_logbook.aseprite) | [PNG](../../../metro/ui/collectibles/c4_logbook.png) |
| C5 | 旧芯片收购单 | [c5_chip_order.aseprite](c5_chip_order.aseprite) | [PNG](../../../metro/ui/collectibles/c5_chip_order.png) |
| I1 | 站长的旧怀表 | [i1_pocket_watch.aseprite](i1_pocket_watch.aseprite) | [PNG](../../../metro/ui/collectibles/i1_pocket_watch.png) |
| I2 | 值班室监视器 | [i2_monitor.aseprite](i2_monitor.aseprite) | [PNG](../../../metro/ui/collectibles/i2_monitor.png) |
| I3 | 断线的单边耳麦 | [i3_headset.aseprite](i3_headset.aseprite) | [PNG](../../../metro/ui/collectibles/i3_headset.png) |
| I4 | 复写货单 | [i4_waybill.aseprite](i4_waybill.aseprite) | [PNG](../../../metro/ui/collectibles/i4_waybill.png) |
| I5 | 检修手电 | [i5_flashlight.aseprite](i5_flashlight.aseprite) | [PNG](../../../metro/ui/collectibles/i5_flashlight.png) |
| X1 | 空白调拨签 | [x1_transfer_tag.aseprite](x1_transfer_tag.aseprite) | [PNG](../../../metro/ui/collectibles/x1_transfer_tag.png) |
| X2 | 司机室药箱封条 | [x2_medical_seal.aseprite](x2_medical_seal.aseprite) | [PNG](../../../metro/ui/collectibles/x2_medical_seal.png) |
| X3 | 泛黄的《流特斯日报》 | [x3_newspaper.aseprite](x3_newspaper.aseprite) | [PNG](../../../metro/ui/collectibles/x3_newspaper.png) |
| X4 | 一小管悬冰 | [x4_ice_vial.aseprite](x4_ice_vial.aseprite) | [PNG](../../../metro/ui/collectibles/x4_ice_vial.png) |
| X5 | 检修室双联钥匙 | [x5_keys.aseprite](x5_keys.aseprite) | [PNG](../../../metro/ui/collectibles/x5_keys.png) |
