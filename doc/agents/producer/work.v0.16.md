# MarshHeros v0.16 · 撞击

2026-12-24 · [分工](history.md) · [选中小兵](../test/v0.16/selected.png) · [撞击土匪](../assistant/v016_Bandit.png) · [撞击流氓](../assistant/v016_Rogue.png)

## 玩法与配置

点击小兵，按 WASD 移动。上下左右相邻时继续向敌人移动即可撞击，长按可在恢复行动后继续攻击。挨打后可在对方后摇时反击或撤退。阵亡后按 Esc 返回菜单，再次开始会重置血量、选中状态和仇恨。

- 1-策划提供[三组属性及技能数值](../designer/work.v0.16.md)和[中文提示](../../../game/config/zh.po)。小兵、土匪、流氓的血量分别为 180、80、70。实际扣血为 `min(剩余血量, max(1, 攻击 + 技能基础伤害 - 防御))`。
- 制作人提供 [PieceStats](../../../game/piece/piece_stats.gd)、[ImpactSkill](../../../game/skills/impact_skill.gd)、[棋子场景](../../../game/piece/piece.tscn)、[技能结算与表现](../../../game/piece/piece.gd)、场景接入、阵亡提示、版本与发布。用 Godot 4.8 编辑 [skill_impact.tres](../../../game/config/skill_impact.tres) 可调整全员伤害、动作时间、位移、飘字与音效。若只改一名角色，另存技能副本并在对应的 [soldier_stats](../../../game/config/soldier_stats.tres)、[bandit_stats](../../../game/config/bandit_stats.tres) 或 [rogue_stats](../../../game/config/rogue_stats.tres) 中改绑 skill。当前血量只写在棋子实例。
- 2-程序负责[棋盘](../../../game/play/board.gd)和 [LimboAI 行为树](../../../game/bevtree/patrol.tres)。两名敌人分别持有黑板。未受击时只巡逻，遇阻折返。被小兵击中后分别追击、绕障、反击，彼此不互撞。小兵阵亡后存活的敌人回到原巡逻路线。
- 3-美术-UI 提供[血条、命中闪光和池化飘字](../artist/work.v0.16.md)。4-音频提供[撞击音效](../audio/work.v0.16.md)。5-测试编写[战斗回归](../test/work.v0.16.md)。助理负责[独立实战与配置验证](../assistant/HAND_OVER.md)。

## 判定和碰撞层

| 对象 | 所在层 | 检测层 | 用途 |
| --- | --- | --- | --- |
| 三枚 CharacterBody2D 棋子 | 1 | 无 | 保留原有格心和走格逻辑，移动中同时保留起点与终点 |
| 每枚棋子的 ImpactArea | 无 | 1 | 申请撞击后覆盖目标格中心，命中帧只检测锁定的棋子，随后关闭 |
| 地形 | 无 | 无 | TileMapLayer 的 walkable 继续决定通行 |

四向相邻、双方静止且存活才能开始撞击。前摇和冲刺锁住双方，命中后目标先于攻击者恢复行动，可以还手。表现位移不移动格心、碰撞体和相机。死亡立即释放占格。

先后退 8 像素，再按二次曲线加速前冲。物理帧累计时间达到 0.24 秒时同步结算血量、飘字、命中闪光和音效。受击回弹用时 0.20 秒，攻击者后摇 0.32 秒。致命伤隐藏血槽，末击显示实际扣血量，棋面 0.85 秒淡出后隐藏。失去行动能力的棋子随棋盘一起释放，小兵身上的相机在阵亡时仍然有效。

## 验收与交付

- Godot 4.8 已导入资源，14 份游戏脚本、7 份测试与导出脚本均通过解析。桌面测试通过主界面、音量与设置保存、全屏、窗口、选中与返回。音频已检查播放状态、资源、增益和背景音乐循环，未人工试听。
- 源码和 Windows 内嵌资源均通过 [Terrain](../test/verify_terrain.gd)、[棋盘](../test/verify_board.gd)、[巡逻](../test/verify_patrol.gd)和[战斗](../test/verify_combat.gd)回归。包括 4096 格与实际地形重绘、31 步 WASD、两棵树逐帧更新、争格、移动禁撞、命中同步、后摇反击、撤退后追击、双方死亡、释放占格和重开。
- 助理从正常出生点用 Godot 鼠标及按键事件交战。4 击击败土匪后小兵剩 156 血，3 击击败流氓后剩 144 血。另局只撞一次后停止操作，土匪持续攻击直至小兵阵亡。隔离副本另换小兵技能和属性后，击杀次数分别降为 3 击和 2 击。
- 运行 `dist/MarshHeros-v0.16/MarshHeros.exe`。分发时保留 6 个文件，包括同目录的 LimboAI 发行 DLL 和四份许可。EXE 产品及文件版本均为 0.16.0.0，实测无窗口启动 60 帧后正常退出。按本版要求只提供 Windows 目录。重建使用[导出脚本](../test/export_windows.ps1)，内嵌资源复测沿用 [v0.14 方法](work.v0.14.md)，替换 EXE 路径并运行上述四项回归。
- [血条布局对比](health_bar_v016.png)以隔离场景实例捕获相同命中帧。发布版沿用名字上方的血条。下方布局可分开飘字与血条，在向上撞击时敌人血条靠近小兵选框。
