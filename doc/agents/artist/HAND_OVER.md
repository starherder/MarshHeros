# 美术交接

## v0.17 挥砍刀光

2026-12-25 · 3-美术-原画 · [工作记录](work.v0.17.md)

制作人接入时，将 [SlashArc](../../../game/skills/slash_arc.tscn) 放在受击棋子原格心，与 Visual 同级。命中时调用 `play(direction)`，传入攻击者指向受击者的方向。内部已计算 8 px 偏移，支持中途重播，约 0.18 秒自动隐藏。已完成静态检查，Godot 实机表现待联调。

## v0.161 血条下移

2026-12-24 · 3-美术-UI · [工作记录](work.v0.161.md)

血条已移至名字下方，底座宽 32 px，适配选框中央的 36 px 空隙。沿用 v0.16 节点和接口，棋面位移后仍需同步调用 `set_bar_offset(_visual.position)`。制作人负责棋面闪白、箭头与 Godot 联调。验收乌龟首击时请核对血量 9969 和飘字 `-30`，单击血条缩短不足 1 px。

## v0.16 战斗 UI

2026-12-24 · 3-美术-UI

- [战斗反馈](../../../game/skills/combat_feedback.tscn)已按格心布局。由制作人在棋子中接入 `%CombatFeedback`，控制伤害结算、音效、棋面位移和死亡淡出。
- [工作记录](work.v0.16.md)列明接口与检查步骤。首击飘字为 `%CombatFeedback/DamagePool/Damage0`，后续轮用 `Damage1` 至 `Damage3`。血条为 `%CombatFeedback/HealthBar/Health`，底座为同级的 `Bezel`。棋面位移时调用 `set_bar_offset(_visual.position)`，回位时传入 `Vector2.ZERO`。
- [制作人已完成 v0.16 验收](../producer/work.v0.16.md)。若调整棋子尺寸，同步复核血条位置、箭头间距和 [脚本](../../../game/skills/combat_feedback.gd) 的邻格范围。

## 既有资源

[文件清单](filelist.md)包含 v0.15 地形图集和编辑说明。早期[棋面记录](piece_v0.1.md)可作构图参考，当前节点路径以[棋子场景](../../../game/piece/piece.tscn)为准。
