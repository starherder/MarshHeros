# v0.16 棋子战斗反馈

2026-12-24 · 3-美术-UI

## 接入

[战斗反馈场景](../../../game/skills/combat_feedback.tscn)的根节点为 `Node2D`，作为棋子的直接子节点与 `Visual` 同级，位置保持 `(0, 0)`。棋面前冲和受击回弹期间，血条和底座跟随棋面，飘字和闪光以格心为基准。全部 Control 忽略鼠标事件。

| [脚本](../../../game/skills/combat_feedback.gd)接口 | 用法 |
| --- | --- |
| `set_bar_offset(offset: Vector2)` | 传入棋面相对格心的当前位置，直接设置 `HealthBar.position`，同时移动 `Bezel` 和 `Health`。回位时传入 `Vector2.ZERO`。 |
| `set_health(hp: int, max_hp: int)` | 初始化、扣血后调用。剩余比例大于一半显示绿色，降至一半显示金色，降至四分之一显示朱红，零血隐藏槽框。 |
| `show_hit(damage: int, skill: ImpactSkill)` | 命中时传入实际扣血量和攻击方技能。显示负数，按技能的字号、颜色、上升距离、时长播放，最后 40% 时间淡出。金色闪光随受击回弹消退。 |

## 布局与复用

- 64 × 64 格中，46 × 8 px 的血条位于棋面上沿内侧，纵向范围为 −24 至 −16 px，给下方相邻棋子的选中箭头留出空间。
- 飘字从左右上角交替升起，内沿距中心线 18 px。命中时检查 `combat_feedback` 组中的同侧相邻格和斜上格，遇到棋子就换侧。两侧都被占用时仍可能短时遮挡邻格。
- 每枚棋子预置四个 Label，按顺序循环使用。第五次命中回到第一个槽位，并先停止该槽位原有动画。闪光复用四个矢量多边形，无新增图片或字体。

## 交给制作人核验

从受击棋子取得 `%CombatFeedback/HealthBar/Health` 核对 `value` 和 `max_value`，检查前冲、回弹时 `HealthBar.position` 与 `Visual.position` 一致，零血时 `HealthBar` 隐藏。遍历 `%CombatFeedback/DamagePool` 的直接子节点，首击查看 `Damage0` 的可见性、文本和纵向位置。检查连续命中、死亡末击、箭头与邻格避让、重进棋盘复位。Godot 导入、运行验证与导出由制作人统一执行。
