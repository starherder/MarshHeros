# 美术文件清单

| 文件 | 用途 | 创建时间（本地） |
| --- | --- | --- |
| [RULES.md](RULES.md) | 美术职责及图集规范 | 2026-12-23 15:07:32 |
| [brush.ttf](../../../game/art/brush.ttf) | 马善政毛笔字形子集 | 2026-12-23 21:50:51 |
| [OFL.txt](../../../game/art/OFL.txt) | 字体授权 | 2026-12-23 21:50:52 |
| [kai.tres](../../../game/art/kai.tres) | 系统楷体与字体回退 | 2026-12-23 21:51:03 |
| [terrain_v015.gd](../test/terrain_v015.gd) | 旧地图布局，供迁移、旧版绘图和测试对照 | 2026-12-23 21:51:04 |
| [field.tscn](../../../game/terrain/field.tscn) | v0.15 起直接编辑的 TileMapLayer 场景，含完整 4096 格 | 2026-12-23 21:51:04 |
| `field.gd` | 旧版运行时铺图脚本，v0.15 已移除 | 2026-12-23 21:51:05 |
| [field_tileset.tres](../../../game/terrain/field_tileset.tres) | 三种 Terrain 的四角匹配规则和 walkable 通行数据 | 2026-12-24 13:27:55 |
| [soldier.gd](../../../game/piece/soldier.gd) | 小兵绘制与选择反馈 | 2026-12-23 21:51:18 |
| [soldier.tscn](../../../game/piece/soldier.tscn) | 小兵节点及样式 | 2026-12-23 21:51:18 |
| [buttons.py](buttons.py) | 生成主菜单按钮图集 | 2026-12-23 21:51:43 |
| [buttons.png](../../../game/art/menu/buttons.png) | 按钮笔触图集 | 2026-12-23 21:51:47 |
| [terrain_build.py](terrain_build.py) | 提供现版图集所用画笔。单独运行时将旧版分区图输出到仓库根目录的 `.work/legacy-terrain/` | 2026-12-23 21:52:15 |
| [piece_preview.png](piece_preview.png) | 棋子构图参考 | 2026-12-23 21:52:40 |
| [controls.svg](../../../game/art/menu/controls.svg) | 设置开关与滑块图集 | 2026-12-23 21:52:49 |
| [piece_v0.1.md](piece_v0.1.md) | 棋子接口与工作记录 | 2026-12-23 21:52:56 |
| [icon.svg](../../../game/art/icon.svg) | 应用图标 | 2026-12-23 21:54:50 |
| [terrain_spawn.png](terrain_spawn.png) | 出生区预览 | 2026-12-23 21:55:23 |
| [terrain_overview.png](terrain_overview.png) | 全图缩览 | 2026-12-23 21:55:23 |
| [terrain_v0.1.md](terrain_v0.1.md) | 地图制作与接口 | 2026-12-23 21:57:26 |
| [filelist.md](filelist.md) | 美术清单 | 2026-12-23 21:58:58 |
| [terrain_atlas.py](terrain_atlas.py) | v0.15 可复用图块绘制、格心校验和接缝检查 | 2026-12-24 13:27:00 |
| [terrain.png](../../../game/art/terrain/terrain.png) | v0.15 草地、森林、湖泊四角匹配图集，1728 × 768 px | 2026-12-24 13:27:26 |
| [terrain_atlas_preview.png](terrain_atlas_preview.png) | v0.15 根据 field.tscn 已保存的图块坐标拼出的出生区预览，1280 × 720 px，不含棋子及 UI | 2026-12-24 13:27:56 |
| [combat_feedback.gd](../../../game/piece/combat_feedback.gd) | 血量刷新、血条偏移、伤害飘字复用、邻格避让及命中火花。v0.161 调整飘字间距 | 2026-12-24 18:31:57 |
| [combat_feedback.tscn](../../../game/piece/combat_feedback.tscn) | 棋子血条与底座共用 HealthBar，另含四个飘字槽位和矢量火花。v0.161 血条移至名字下方 | 2026-12-24 18:31:57 |
| [work.v0.16.md](work.v0.16.md) | v0.16 战斗 UI 设计、接口和核验步骤 | 2026-12-24 18:32:58 |
| [HAND_OVER.md](HAND_OVER.md) | 美术交接、制作人联调入口和历史资源索引 | 2026-12-24 18:32:58 |
| [work.v0.161.md](work.v0.161.md) | v0.161 血条布局、选框间距、乌龟配色建议与联调说明 | 2026-12-24 18:48:27 |
| [slash_arc.gd](../../../game/piece/slash_arc.gd) | v0.17 挥砍刀光方向、弧线收放、碎芒淡出与重播控制 | 2026-12-25 10:29:49 |
| [slash_arc.tscn](../../../game/piece/slash_arc.tscn) | v0.17 独立刀光场景，含共用宽度曲线、四层弧光和三枚血色碎芒 | 2026-12-25 10:29:49 |
| [work.v0.17.md](work.v0.17.md) | v0.17 刀光接入、时间参数、静态检查和联调要点 | 2026-12-25 10:30:27 |

Godot 的 .import 和 .uid 元文件随对应资源保留，用于记录导入参数和引用标识。

v0.15 清理时移除了 [v0.11](../producer/work.v0.11.md) 停用的菜单背景及生成脚本、旧地图四张分区图和对应导入文件。

## v0.15 地形图集

在仓库根目录执行 `python docs/agents/artist/terrain_atlas.py` 重绘 `terrain.png`。本次使用 Python 3.12、NumPy 2.3.5、Pillow 13.0.0 和 skia-python 144.1。脚本仅提取旧版 `terrain_build.py` 的矢量绘制函数和树冠配色，按图块编号固定随机种子，不读取地图布局。日常改图直接编辑 Godot 中的 `field.tscn`，无需重绘图集。

每格 64 × 64 px，无间隔。地形编号 0、1、2 依次为草地、森林、湖泊。前 9 行按 `中心 × 81 + 左上 × 27 + 右上 × 9 + 右下 × 3 + 左下` 编号，每行 27 格，从左到右排列。第 9、10、11 行（从 0 计）分别是草地、森林、湖泊各 27 个变体。绘制时按方向及有序角点分组，逐像素比对所有 1296 条边。
