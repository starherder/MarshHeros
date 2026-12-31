# 制作人交接 · v0.17

2026-12-25 · [工作与验收](work.v0.17.md) · [实战动图](../assistant/skills_v017.gif) · [文件清单](filelist.md)

## 附加集成 · ResourceManager（本地 4.8 适配）

2026-12-25 · [安装与验收记录](work.resource_manager_v0.1.0.md) · [补丁归档](../programmer/work.resource_manager_v0.1.0.md) · [独立报告](../test/resource_manager_acceptance_20261225/REPORT.md)

已启用 [ResourceManager](../../../game/addons/resource_manager/plugin.cfg)，基线是上游 tag v0.1.0（commit `a1aff49`），未采用未发布的 main/0.2.0。最终是上游原版加本地最小 4.8 收尾补丁：两个脚本只在 `_exit_tree` 安全释放 4.8 的 `EditorDock`/有效连接/`UndoRedo`，另附两个 `.uid`，版本与作者标识仍为上游 `0.1.0`。不要直接覆盖升级；先对照[补丁](../programmer/verify_resource_manager_v0.1.0/patches/local-godot-4.8-compat-v0.1.0.patch)并复测。正式无界面导入/退出零诊断，隔离 GUI 已实测真实点击标签、Reload ImpactSkill 2 行/22 表头、禁用重启用，四套既有回归 PASS。仅验证只读 Reload，未验证编辑保存。仍保留既有未提交改动，未提交、未推送。

## v0.17 现状

当前 Windows 发行目录为 `dist/MarshHeros-v0.17/`。升级 GodotGAS 时先复核[兼容改动](../assistant/HAND_OVER.md)，重新导入后执行[回归脚本](../test/filelist.md)、[流血中断专项](verify_gas_v017.gd)和 [Windows 导出脚本](../test/export_windows.ps1)。复测内嵌资源参考 [v0.14 的临时引擎方法](work.v0.14.md)。

[棋子配置](../../../game/piece/piece_stats.gd)的 skill 和 alternate_skill 在进树时决定 GodotGAS 授予的技能种类。调整撞击、挥砍数值分别改 skill_impact.tres 和 skill_slash.tres。新技能类型需同步注册标签和能力。只在有效申请时抽取一次，命中使用本次保存的技能。流血周期随棋盘物理帧推进，不额外启用插件的渲染帧计时。修改死亡逻辑时要检查走格、预订、追击与红光清理。

## v0.161

2026-12-24 · [工作记录](work.v0.161.md) · [分工与反馈](history.md) · [文件清单](filelist.md)

Godot 4.8 工程及 Windows 发行目录已完成初版验收。后续撞击力度热修仍沿用 v0.161，由助理统一复测、重录并覆盖原发行目录。保持用户原有 README、AGENTS、版本表改动和编辑器窗口。未提交，未推送。

热修默认 60 Hz 下第 6 帧命中，双方棋面定住 3 帧。白闪、接触火花、镜头回震和飘字正常推进。方向从攻击者指向受击者。调整冲刺或回弹距离时，应同步核对 [火花接触点](../../../game/skills/combat_feedback.gd)和[测试断言](../test/verify_combat.gd)。

后续调整时，先确认 [角色属性与技能配置](../designer/work.v0.16.md)，同步复核 [战斗测试](../test/verify_combat.gd) 里的伤害基准和反击窗口。默认受击硬直短于攻击后摇。不要把巡逻受阻或步进中的预订格当成攻击目标。

当前[血条](../../../game/skills/combat_feedback.tscn)在名字下方。乌龟由空技能配置禁用主动行为，出生点和巡逻休息在[棋盘配置](../../../game/config/board.tres)中调整。棋面到达前冲终点时由 Tween.finished 触发命中。Godot 4.8 的 custom_step 在下一帧才返回 false，若改用该返回值结算会晚一帧。
