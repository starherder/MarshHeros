# v0.17 GodotGAS 技能与流血

2026-12-25 · 2-程序 · [版本需求](../../game-version.md) · [策划配置](../designer/work.v0.17.md)

## 发动与命中

[CombatAbilities](../../../game/piece/combat_abilities.gd) 是每枚棋子独立的 GodotGAS `AbilitySystemComponent`。初始化时按主、副技能类型各授予一次 `Strike`。小兵持有撞击和挥砍，土匪持有撞击，流氓持有挥砍，乌龟没有主动技能。局内不重新授予。

[棋子](../../../game/piece/soldier.gd) 选定技能后调用 `activate`。插件按 `Ability.Impact` 或 `Ability.Slash` 激活能力，立即发出 `started` 调用 `start_attack`。命中判定成功后，由攻击方组件向目标施加瞬时效果，`Effect.Hit` 事件同步调用目标的 `take_hit`。血量、伤害结算和表现由棋子管理。

## 流血时钟

直伤结算后，目标存活且技能带有流血次数时，施加单层 `TURN_BASED` 效果。由棋盘物理时钟驱动，每满 `bleed_interval` 调用一次插件的 `advance_turn()`。首次命中帧不扣时。使用同一效果定义和 `REFRESH_DURATION` 刷新剩余回合，下一跳保留原进度。

插件在施加、刷新和周期结算时都会广播事件。施加后才给生效实例注入 `Effect.Bleed` 事件，确保仅周期结算调用 `take_bleed`。红光读取同名状态标签。耗尽或死亡时效果和标签同时清理。

## 验收

核对插件 v1.1.2 的接口、标签、场景和棋子回调。60 Hz 下，首击记作第 0 帧，第 90 帧再命中，预期第 60、120、180、240 帧各扣 2 点。乌龟承受两次直伤和四跳后剩 9943 血。另需覆盖流血致死和重进复位。

程序侧未启动 Godot。制作人首次测试遇到插件单例加载问题，后续 `game_combat.log` 通过但退出时有资源告警。`normal_combat.log` 曾在第 282 帧记录第三次 24 点直伤，超出两次预期，原因未确认。只有 `take_hit` 发出直接命中信号。最新版 `source_combat.log` 记录撞击、挥砍各 8 次，战斗用例 PASS，未出现上述告警或异常。最终复测与导出以制作人记录为准。
