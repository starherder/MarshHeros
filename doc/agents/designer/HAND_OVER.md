# 1-策划交接 · v0.17

2026-12-25 · [本版工作记录及单击伤害](work.v0.17.md) · [文件清单](filelist.md)

- 小兵从 `skill` 撞击和 `alternate_skill` 挥砍中随机选用。流氓与小兵共用 [skill_slash.tres](../../../game/config/skill_slash.tres)，土匪仅撞击，乌龟无技能。挥砍使用 `kind = 1`，撞击默认 0。接入需 `PieceStats.alternate_skill`、`ImpactSkill` 的 `kind`、`bleed_ticks`、`bleed_interval`、`bleed_damage` 及 `res://audio/slash.wav`。
- 开局选中小兵，向右走两格后轻按 S，命中后停手。满血乌龟被撞击立即剩 9969 血，被挥砍立即剩 9975 血，随后每秒流血 2 点，共 3 次。观察流血时的红光及每次扣血。流氓对满血小兵单次挥砍先扣 1 点，完整流血后剩 173 血。
- 撞击保留 [v0.161 热修](../assistant/HAND_OVER.md) 的 0.10 秒命中和 0.08 秒白闪，只补中文资源名。历史记录中的纯撞击击杀次数与反击结果仅适用于对应旧版。策划未启动 Godot，由制作人统一联调和验收。

## v0.161 初版

2026-12-24 · [本版工作记录](work.v0.161.md) · [文件清单](filelist.md)

- `%Turtle` 使用 [turtle_stats.tres](../../../game/config/turtle_stats.tres) 和译文键 `TURTLE`。棋盘通过 `board._turtle` 管理占格与受击，出生点由 `rules.turtle_spawn` 指定。乌龟的 `skill` 为空，受击表现取自攻击方技能。
- 从小兵出生点向右走两格，按 S 撞击乌龟。预期首击后血量从 9999 降到 9969，乌龟闪白 0.10 秒并回位，不反击。检查名字下方的血条是否跟随棋面。
- 两敌出生时与到达各自路点时休息 1.60 秒，受击应立即打断休息。原有反击伤害和命中时机不变。制作人统一运行 Godot、测试及导出，策划未运行。

## v0.16 战斗基准

2026-12-24 · [工作记录与伤害推算](work.v0.16.md) · [文件清单](filelist.md)

三份 `PieceStats` 资源分别供小兵、土匪、流氓使用，均引用同一份 [skill_impact.tres](../../../game/config/skill_impact.tres)。调整单个棋子的血量、攻击或防御时改对应的 `*_stats.tres`。调整撞击的基础伤害、时长、位移、飘字或命中音效时改共享技能。

接入时使用 `res://config/piece_stats.gd`、`res://skills/impact_skill.gd` 和 `res://audio/impact.wav`。小兵阵亡后，界面应优先显示 `HINT_DEAD`，避免取消选中时被 `HINT_SELECT` 覆盖。

制作人统一导入和验收。请重点核对小兵对满血土匪第 4 击扣 5 点、对满血流氓第 3 击扣 16 点，双方均有反击机会，飘字能在棋子消失前显示完毕。策划未运行 Godot 或测试。
