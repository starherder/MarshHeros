# 程序文件清单

| 文件 | 用途 | 创建时间（本地时间） |
| --- | --- | --- |
| [RULES.md](RULES.md) | 既有程序职责与代码规范 | 2026-12-23 15:07:37 |
| [board_rules.gd](../../../game/play/board_rules.gd) | 棋盘配置资源类型，v0.13 增加流氓巡逻路点 | 2026-12-23 21:51:08 |
| [board.tres](../../../game/config/board.tres) | v0.1 地图、出生、步时和相机参数 | 2026-12-23 21:51:08 |
| [demo.tscn](../../../game/scenes/demo.tscn) | 地形、相机、四枚棋子及脚步，土匪和流氓各挂载一个手动更新的 BTPlayer | 2026-12-23 21:51:08 |
| [board.gd](../../../game/play/board.gd) | v0.161 接入乌龟，处理选择、占格、步进、撞击、追击寻路、相机和 HUD 信号 | 2026-12-23 21:51:23 |
| [terrain_v015.gd](../test/terrain_v015.gd) | 旧地图格长和布局，已移出游戏工程。后续直接编辑 [field.tscn](../../../game/terrain/field.tscn) | 2026-12-23 21:51:04 |
| [work.v0.1.md](work.v0.1.md) | v0.1 棋盘接入和操作说明 | 2026-12-23 21:52:05 |
| [filelist.md](filelist.md) | 程序文件索引 | 2026-12-23 21:52:05 |
| [patrol_tree.gd](../../../game/bevtree/patrol_tree.gd) | 初始化独立黑板，接收受击和死亡信号 | 2026-12-24 11:21:58 |
| [patrol_wait.gd](../../../game/bevtree/patrol_wait.gd) | v0.161 路点和受阻后的休息任务，可被受击中断 | 2026-12-24 11:52:45 |
| [patrol_at_waypoint.gd](../../../game/bevtree/patrol_at_waypoint.gd) | 判断是否抵达当前目标路点 | 2026-12-24 11:52:45 |
| [patrol_step.gd](../../../game/bevtree/patrol_step.gd) | 向棋盘申请前进一步，受阻时返回失败 | 2026-12-24 11:52:45 |
| [patrol_turn.gd](../../../game/bevtree/patrol_turn.gd) | 切换目标路点，支持反向折返 | 2026-12-24 11:52:45 |
| [patrol.tres](../../../game/bevtree/patrol.tres) | 土匪与流氓共用的 LimboAI 行为树，v0.161 分离路段移动与休息，优先战斗 | 2026-12-24 11:53:15 |
| `patrol_{at_waypoint,step,turn,wait}.gd.uid` | Godot 为四个巡逻任务生成的脚本标识 | 2026-12-24 11:57:31 |
| [patrol_engage.gd](../../../game/bevtree/patrol_engage.gd) | 战斗等待、追击反击和返回巡逻路点 | 2026-12-24 18:32:08 |
| `patrol_engage.gd.uid` | Godot 为追击任务生成的脚本标识 | 2026-12-24 18:32:46 |
| [work.v0.16.md](work.v0.16.md) | 棋盘与巡逻战斗工作记录 | 2026-12-24 18:33 |
| [HAND_OVER.md](HAND_OVER.md) | 程序交接及验收关注项 | 2026-12-24 18:33 |
| [work.v0.161.md](work.v0.161.md) | 乌龟占格与分段巡逻工作记录 | 2026-12-24 18:50:11 |
| [combat_abilities.gd](../../../game/skills/combat_abilities.gd) | v0.17 GodotGAS 能力授予、受击事件、流血周期和清理 | 2026-12-25 10:30:30 |
| [combat_abilities.gd.uid](../../../game/skills/combat_abilities.gd.uid) | Godot 导入时生成的技能适配脚本标识 | 2026-12-25 10:31:14 |
| [work.v0.17.md](work.v0.17.md) | 技能接入与流血验收记录 | 2026-12-25 10:33:09 |
| [work.resource_manager_v0.1.0.md](work.resource_manager_v0.1.0.md) | ResourceManager v0.1.0 上游来源、原版基线、本地 Godot 4.8 兼容补丁、最终哈希、证据与边界 | 2026-12-25 11:51:16 |
| [harness/project.godot](verify_resource_manager_v0.1.0/harness/project.godot) | 隔离探针工程，启用 ResourceManager 与只读观测器（不含上游插件副本） | 2026-12-25 11:51:16 |
| [harness/.godot/global_script_class_cache.cfg](verify_resource_manager_v0.1.0/harness/.godot/global_script_class_cache.cfg) | 探针先生成的全局类缓存，含 ProbeResource 夹具与 ResourceManagerPlugin | 2026-12-25 11:51:16 |
| [harness/fixture/probe_resource.gd](verify_resource_manager_v0.1.0/harness/fixture/probe_resource.gd) | 非 abstract 的 Resource 夹具类，避免插件无资源类型可选 | 2026-12-25 11:51:16 |
| [harness/fixture/sample_probe_resource.tres](verify_resource_manager_v0.1.0/harness/fixture/sample_probe_resource.tres) | reload 只读加载的一行 ProbeResource 夹具 | 2026-12-25 11:51:16 |
| [harness/addons/probe_observer/plugin.cfg](verify_resource_manager_v0.1.0/harness/addons/probe_observer/plugin.cfg) | 验证专用观测插件的配置，不是交付插件 | 2026-12-25 11:51:16 |
| [harness/addons/probe_observer/probe_observer.gd](verify_resource_manager_v0.1.0/harness/addons/probe_observer/probe_observer.gd) | 遍历编辑器树核对 dock，显示并 reload 夹具行后退出 | 2026-12-25 11:51:16 |
| [evidence/run6_instrumented.godot.log](verify_resource_manager_v0.1.0/evidence/run6_instrumented.godot.log) | 启用 ResourceManager 与观测器的功能 PASS 原始日志，退出码 0 | 2026-12-25 11:51:16 |
| [evidence/run7_plugin_only.godot.log](verify_resource_manager_v0.1.0/evidence/run7_plugin_only.godot.log) | 仅启用上游插件的干净启动/退出原始日志，退出码 0 | 2026-12-25 11:51:16 |
| [evidence/run8_archived_retest.godot.log](verify_resource_manager_v0.1.0/evidence/run8_archived_retest.godot.log) | 由归档 harness 与实装文件重建隔离工程后的 PASS 原始日志，退出码 0 | 2026-12-25 11:51:16 |
| [project.godot](../../../game/project.godot) | `[editor_plugins] enabled` 第 33 行追加 ResourceManager，保留 GodotGAS 与既有内容；补丁阶段未再改 | 2026-12-25 12:03:19 |
| [LICENSE.md](../../../game/addons/resource_manager/LICENSE.md) | ResourceManager 上游 v0.1.0 的 MIT 许可，原样随附 | 2026-12-25 12:03:19 |
| [plugin.cfg](../../../game/addons/resource_manager/plugin.cfg) | ResourceManager 上游 v0.1.0 配置，版本/作者未改 | 2026-12-25 12:03:19 |
| [resource_editor.gd](../../../game/addons/resource_manager/resource_editor.gd) | ResourceManager 本地 4.8 兼容补丁：安全断开 inspector/callback、清空回调表、释放 UndoRedo | 2026-12-25 12:03:19 |
| [resource_editor.gd.uid](../../../game/addons/resource_manager/resource_editor.gd.uid) | 本地新增脚本 UID 元数据，匹配 tscn 引用的 uid://cr5w6w6hf4esl | 2026-12-25 12:03:19 |
| [resource_editor.tscn](../../../game/addons/resource_manager/resource_editor.tscn) | ResourceManager 上游 v0.1.0 编辑器界面场景，原样未改 | 2026-12-25 12:03:19 |
| [resource_manager.gd](../../../game/addons/resource_manager/resource_manager.gd) | ResourceManager 本地 4.8 兼容补丁：按实际父节点（EditorDock）安全释放旧式主屏 dock | 2026-12-25 12:03:19 |
| [resource_manager.gd.uid](../../../game/addons/resource_manager/resource_manager.gd.uid) | Godot 4.8 隔离运行生成的脚本 UID 元数据，本地保留 | 2026-12-25 12:03:19 |
| [patches/local-godot-4.8-compat-v0.1.0.patch](verify_resource_manager_v0.1.0/patches/local-godot-4.8-compat-v0.1.0.patch) | 从上游 v0.1.0 基线到本地 4.8 补丁的完整 unified diff（2 脚本修改、2 UID 新增） | 2026-12-25 12:03:19 |
| [patches/installed-files.sha256](verify_resource_manager_v0.1.0/patches/installed-files.sha256) | 最终实装 7 文件 SHA-256 清单，标注本地 4.8 适配非上游发布 | 2026-12-25 12:03:19 |
| [evidence/patch_baseline_plugin_only.godot.log](verify_resource_manager_v0.1.0/evidence/patch_baseline_plugin_only.godot.log) | 补丁前原版仅插件运行 raw 日志：invalid UID 与退出清理 ERROR | 2026-12-25 12:03:19 |
| [evidence/patch_baseline_plugin_only_verbose.godot.log](verify_resource_manager_v0.1.0/evidence/patch_baseline_plugin_only_verbose.godot.log) | 补丁前原版 verbose raw 日志，保留正常 unload 与清理报错 | 2026-12-25 12:03:19 |
| [evidence/patch_baseline_plugin_only_verbose.stdout_utf8.log](verify_resource_manager_v0.1.0/evidence/patch_baseline_plugin_only_verbose.stdout_utf8.log) | 原版 verbose stdout 经 UTF-16LE→UTF-8 转码归档，含 RID/ObjectDB 泄漏明细 | 2026-12-25 12:03:19 |
| [evidence/patch_final_enabled_probe.godot.log](verify_resource_manager_v0.1.0/evidence/patch_final_enabled_probe.godot.log) | 最终补丁隔离探针 raw 日志：插件/dock 实例化、显示、reload PASS | 2026-12-25 12:03:19 |
| [evidence/patch_final_plugin_only.godot.log](verify_resource_manager_v0.1.0/evidence/patch_final_plugin_only.godot.log) | 最终补丁仅插件正常退出 raw 日志，无 RM 相关告警/错误/泄漏 | 2026-12-25 12:03:19 |
| [evidence/patch_final_plugin_only_verbose.godot.log](verify_resource_manager_v0.1.0/evidence/patch_final_plugin_only_verbose.godot.log) | 最终补丁仅插件 verbose raw 日志，正常 Unloading 无泄漏 | 2026-12-25 12:03:19 |
| [evidence/patch_final_plugin_only_verbose.stdout_utf8.log](verify_resource_manager_v0.1.0/evidence/patch_final_plugin_only_verbose.stdout_utf8.log) | 最终补丁 verbose stdout UTF-8 规范化件，用于确认无 RM 告警/错误/泄漏 | 2026-12-25 12:03:19 |
| [evidence/patch_unload_reenable_disable.godot.log](verify_resource_manager_v0.1.0/evidence/patch_unload_reenable_disable.godot.log) | 运行期禁用→重启用→禁用 raw 探针日志：插件/dock/EditorDock 回收与重载 PASS | 2026-12-25 12:03:19 |

v0.15 已移除运行时生成地形的 `game/terrain/field.gd` 及其 `.uid`。
