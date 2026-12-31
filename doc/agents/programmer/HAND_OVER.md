# 2-程序交接

## ResourceManager v0.1.0 · 本地 Godot 4.8 兼容补丁

2026-12-25 · [工作记录与精确 diff](work.resource_manager_v0.1.0.md)

- 实装为上游 MIT `v0.1.0`（tag commit `a1aff49f526566dfa7fd39c4511466be68b890bf`）的**本地 4.8 适配版本**，在 [game/addons/resource_manager](../../../game/addons/resource_manager/plugin.cfg) 共 7 文件。原版基线已先原样安装并实测；制作人复核放行后，实装改为候选补丁。未装未发布的 main，未提交/推送；`plugin.cfg` 版本仍 `0.1.0`、作者与 `tscn`/`LICENSE.md` 原版未改，补丁不是官方新版。
- 本地改动仅 2 个脚本各有顶部两行来源说明与 `_exit_tree` 清理修复（不访问旧主屏释放 dock：4.8 的实际父节点是自动生成的 `EditorDock`；只断开有效 inspector/callback 连接、清空回调字典并释放手工管理的 `UndoRedo`）；另新增 Godot 需要的两个 `.gd.uid`，其中 `resource_editor.gd.uid=uid://cr5w6w6hf4esl` 匹配原 `tscn`，`resource_manager.gd.uid` 为引擎生成。完整 unified diff 与最终 SHA-256 见 [补丁归档](verify_resource_manager_v0.1.0/patches/local-godot-4.8-compat-v0.1.0.patch) 和工作记录。
- [game/project.godot](../../../game/project.godot#L33) 仅把该插件加入 `[editor_plugins] enabled`，保留 GodotGAS 和既有未提交改动；补丁阶段未再改此文件。
- 自带 Godot 4.8 隔离无界面证据：原版复现 invalid UID、退出 disconnect/旧父节点 remove_child 及 RID/ObjectDB 泄漏；最终候选加载/显示/reload 夹具 `PROBE_RESULT=PASS`、仅插件正常退出及 verbose 无 RM 相关告警/错误/泄漏、运行期禁用→重启用→禁用 `PROBE_UNLOAD_RESULT=PASS`，实际退出码均 0。原始日志均在 [verify_resource_manager_v0.1.0/evidence](verify_resource_manager_v0.1.0/evidence/patch_final_enabled_probe.godot.log)。唯一共同环境噪声是空隔离 APPDATA 的证书读取 ERROR，无插件对照同样有。
- **前提与边界**：工程仍须至少有一个非 abstract 的 `Resource` 派生全局类（上游原行为，真实 MarshHeros 满足）；补丁仅在隔离工程做 headless 启用/只读 reload/清理验证，未做编辑、保存、导出或真实工程 `.godot` 导入。正式导入及 GUI 复审由助理/测试在有写权限的会话执行。未来升级不要直接覆盖，先对照上游 v0.1.0 与本任务 diff；临时测试目录已清理。

## v0.17 · GodotGAS 技能与流血

2026-12-25 · [工作记录](work.v0.17.md)

- [CombatAbilities](../../../game/skills/combat_abilities.gd) 挂在每枚棋子的 `%Abilities`。开局按技能类型去重授予，战斗中保持标签不变。通过插件激活撞击和挥砍，瞬时受击事件回调棋子，持续流血由插件管理剩余次数。
- 棋盘物理帧调用 `advance(delta)`。重复施加刷新次数并保留下一跳进度。死亡调用 `clear_effects()`，红光跟随 `is_bleeding()`。插件版本为 v1.1.2，升级时需复核刷新行为和应用时事件。
- 制作人最近的 `source_combat.log` 战斗回归通过。此前一次第 282 帧出现额外直伤，原因未确认，详见工作记录。程序侧未启动 Godot、修改场景或提交。

## v0.161 · 乌龟与分段巡逻

2026-12-24 · [本版工作记录](work.v0.161.md)

- [棋盘](../../../game/play/board.gd) 通过 `rules.turtle_spawn` 放置 `%Turtle`，四枚棋子共用占格与战斗推进。乌龟不挂行为树，靠空技能禁止主动行动。从小兵出生格向右两格，按 S 应能命中乌龟，首击剩 9969 血。
- [巡逻树](../../../game/bevtree/patrol.tres) 在出生点、路段终点和受阻折返时进入独立休息任务。时长取自 `rules.patrol_pause_seconds`，当前 1.6 秒。小兵命中时，对应黑板清零剩余休息，硬直后反击。追击者在小兵死亡后回到原目标路点。
- 静态检查通过。由制作人统一执行 Godot 导入、巡逻和战斗回归及导出。程序侧未运行 Godot，未改场景、棋盘配置或编辑器状态，未提交。

## v0.16 · 撞击

2026-12-24，棋盘与行为树已接入撞击。工作区由制作人统一导入、回归和导出。程序侧未运行 Godot，未提交。

- [棋盘](../../../game/play/board.gd) 依次处理小兵、土匪、流氓的意图，再推进移动和战斗。普通巡逻只走格。玩家和追击者使用 `_try_action`，撞击的命中判定、表现、伤害和占格释放由 [棋子](../../../game/piece/piece.gd) 负责。
- [巡逻树](../../../game/bevtree/patrol.tres) 的两个实例各有独立黑板。被小兵命中时清除停留时间，优先执行 [追击任务](../../../game/bevtree/patrol_engage.gd)。小兵死亡后，追击者回到原目标路点继续巡逻。
- 小兵死亡先取消选择、清空输入，再发出 `player_died`。敌人死亡停用对应 BTPlayer。棋盘继续推进死亡淡出。

验收关注移动两格禁撞、前摇锁定、后摇反击、追击绕障、小兵阵亡提示和重进复位。详见 [工作记录](work.v0.16.md)。
