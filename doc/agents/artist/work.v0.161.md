# v0.161 棋子血条下移

2026-12-24 · 3-美术-UI

## 布局

参考 [v0.16 同帧对比](../producer/health_bar_v016.png)，将[战斗反馈场景](../../../game/skills/combat_feedback.tscn)里的血条移到名字正下方。以棋面中心为原点，底座占 x = −16 至 16、y = 16 至 24 px，填充占 x = −14 至 14、y = 18 至 22 px。金色选框的横线从中心线两侧 18 px 处开始，上下撞击时血条两端各留 2 px。金色火花画在血条下层。

[脚本](../../../game/skills/combat_feedback.gd)将飘字起点内沿从 18 px 外移到 20 px，给上方棋子的血条和飘字描边留出间距。继续由棋子在每次位移后调用 `set_bar_offset(_visual.position)`。飘字和火花仍以格心为基准，棋面闪白由制作人控制。

乌龟棋面建议深松绿 `#17634F`，沿用米白字和浅金边。默认血量 9999，小兵首击扣 30 后为 9969。28 px 的填充每击理论上缩短约 0.084 px，单击变化主要看飘字和血量值。

## 联调

- 核对 `%CombatFeedback/HealthBar` 与 `%Visual` 在起手、命中、回弹和归位时的位置。上下相邻撞击时检查选框两端与血条之间的空隙。
- 核对 `%CombatFeedback/HealthBar/Health` 的数值、`%CombatFeedback/HealthBar/Bezel` 的位置和首击 `%CombatFeedback/DamagePool/Damage0` 的文本。血量归零时隐藏整个血条，保留末击飘字。
- 本次仅复核场景参数、脚本接口和上一版对比图。由制作人统一运行 Godot、验收并导出。
