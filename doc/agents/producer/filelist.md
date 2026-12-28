# 制作人文件清单

| 文件 | 用途 | 创建时间（本地） |
| --- | --- | --- |
| [RULES.md](RULES.md) | 制作人职责 | 2026-12-23 16:31:34 |
| [project.godot](../../../game/project.godot) | 工程入口、窗口、输入与翻译注册 | 2026-12-23 21:49:12 |
| [preferences.tres](../../../game/config/preferences.tres) | 设置初始值 | 2026-12-23 21:51:03 |
| [preferences.gd](../../../game/config/preferences.gd) | 加载、应用、保存设置 | 2026-12-23 21:51:03 |
| [main.gd](../../../game/main.gd) | 场景交接与音量全屏控制 | 2026-12-23 21:52:49 |
| [main.tscn](../../../game/main.tscn) | 菜单、设置和棋盘 HUD | 2026-12-23 21:53:15 |
| [export_presets.cfg](../../../game/export_presets.cfg) | Windows 导出预设 | 2026-12-23 21:54:24 |
| [history.md](history.md) | 协作指令和处理记录 | 2026-12-23 21:55:32 |
| [work.v0.1.md](work.v0.1.md) | 分工、交付、重建与验收 | 2026-12-23 21:55:32 |
| [filelist.md](filelist.md) | 制作人清单 | 2026-12-23 21:58:59 |
| [work.v0.11.md](work.v0.11.md) | v0.11 改动、运行和验收 | 2026-12-24 10:05 |
| [work.v0.12.md](work.v0.12.md) | v0.12 巡逻规则、配置与验收 | 2026-12-24 11:26 |
| [work.v0.13.md](work.v0.13.md) | v0.13 流氓巡逻、三枚棋子的占格规则与 Windows 验收 | 2026-12-24 11:37:54 |
| [work.v0.14.md](work.v0.14.md) | v0.14 LimboAI 集成、树结构、版本与 Windows 验收 | 2026-12-24 11:56:13 |
| [LimboAI](../../../game/addons/limboai/) | 官方 v1.9.0 的 README、version.txt、LICENSE.md、LOGO_LICENSE.md、64 个 SVG 图标及导入参数 | 2026-12-24 11:57:20 |
| [bin](../../../game/addons/limboai/bin/) | Windows x86_64 的编辑器和发行版 DLL | 2026-12-24 11:57:20 |
| [limboai.gdextension](../../../game/addons/limboai/bin/limboai.gdextension) | Windows 原生库与图标注册，附官方 UID | 2026-12-24 11:57:27 |
| [migrate_field_v015.gd](migrate_field_v015.gd) | 一次性迁移工具，生成外部 TileSet 及原始 4096 格场景 | 2026-12-24 13:26:15 |
| [field_tileset.tres](../../../game/terrain/field_tileset.tres) | 地形图集与四角拼接、通行属性 | 2026-12-24 13:27:55 |
| [work.v0.15.md](work.v0.15.md) | v0.15 改图方式、数据来源、回归和交付 | 2026-12-24 13:32:14 |
| [work.v0.16.md](work.v0.16.md) | 撞击、碰撞层、分工、验收与发行 | 2026-12-24 18:31:26 |
| [impact_skill.gd](../../../game/config/impact_skill.gd) | 技能数值、表现与伤害公式，附 UID | 2026-12-24 18:31:26 |
| [piece_stats.gd](../../../game/config/piece_stats.gd) | 角色血量上限、攻防与技能绑定，附 UID | 2026-12-24 18:31:26 |
| `.work/producer/v0.16/` | 本地导入、脚本解析、源码和内嵌资源回归、导出及发行程序日志 | 2026-12-24 18:32:43 |
| `dist/MarshHeros-v0.16/` | Windows 发行目录，包含 EXE、LimboAI 发行库及四份许可证 | 2026-12-24 18:35:08 |
| `.work/producer/v0.16/runner/` | 本地 Godot 与编辑器版 LimboAI 库，复测内嵌游戏资源 | 2026-12-24 18:35:18 |
| `.work/producer/v0.16/compare.gd` 和同目录的 12 张裁图 | 在运行实例中切换血条位置，取三种方向的命中帧和回弹帧 | 2026-12-24 18:36:34 |
| [health_bar_v016.png](health_bar_v016.png) | 血条位置与伤害数字、选框的同帧对比 | 2026-12-24 18:36:53 |
| [HAND_OVER.md](HAND_OVER.md) | 版本状态、数值调整和回归注意事项 | 2026-12-24 18:37:36 |
| [hit_flash.gdshader](../../../game/piece/hit_flash.gdshader) | 受击棋面的白闪材质，附 UID | 2026-12-24 18:48:18 |
| [verify_turtle_v0161.gd](verify_turtle_v0161.gd) | 乌龟全血量、逐帧命中及飘字复用测试 | 2026-12-24 18:49:19 |
| `.work/producer/v0.161/` | 本版资源导入、脚本、回归与导出日志 | 2026-12-24 18:49:38 |
| `dist/MarshHeros-v0.161/` | Windows 发行目录 | 2026-12-24 18:51:49 |
| [work.v0.161.md](work.v0.161.md) | 战斗表现、巡逻休息、乌龟与撞击力度热修的分工、验收与发行 | 2026-12-24 18:56 |
| [soldier.gd](../../../game/piece/soldier.gd)、[soldier.tscn](../../../game/piece/soldier.tscn) | v0.17 接入每棋子独立的 GodotGAS 组件、命中及流血红光 | 2026-12-23 21:51:18 |
| [combat_feedback.gd](../../../game/piece/combat_feedback.gd)、[combat_feedback.tscn](../../../game/piece/combat_feedback.tscn) | v0.17 按技能区分火花和弧光，流血复用飘字池 | 2026-12-24 18:31:57 |
| `.work/producer/v0.17/` | 源码、导入、脚本检查、导出和发行日志，桌面排查副本与实录抽帧 | 2026-12-25 10:31:11 |
| `dist/MarshHeros-v0.17/` | 发行程序、LimboAI 发行库及五份许可 | 2026-12-25 10:33:48 |
| `.work/producer/v0.17/runner/` | 验证内嵌资源的临时 Godot 4.8 与 LimboAI 库 | 2026-12-25 10:34:22 |
| [verify_gas_v017.gd](verify_gas_v017.gd) | 攻击、走格及被锁定中途流血致死时的占格、预订与行动检查 | 2026-12-25 10:34:39 |
| [work.v0.17.md](work.v0.17.md) | GodotGAS 双技能与流血的分工、验收和发行 | 2026-12-25 10:37:17 |
| [game/addons/resource_manager](../../../game/addons/resource_manager/) | ResourceManager 本地 4.8 适配版：上游 v0.1.0 四运行文件、LICENSE、两个 .uid 及两个脚本的最小收尾补丁，共 7 文件 | 2026-12-25 12:17:16 |
| [game/project.godot](../../../game/project.godot#L33) | 在 `[editor_plugins] enabled` 最小增加 ResourceManager，保留 GodotGAS 与既有配置 | 2026-12-25 12:17:16 |
| [work.resource_manager_v0.1.0.md](work.resource_manager_v0.1.0.md) | ResourceManager 版本调研、分工、本地 4.8 兼容补丁和最终验收记录 | 2026-12-25 12:17:16 |

Godot 的 .import 和 .uid 元文件随对应资源保留，用于记录导入参数和引用标识。
