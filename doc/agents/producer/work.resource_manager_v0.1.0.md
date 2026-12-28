# ResourceManager v0.1.0 · Godot 4.8 集成与验收

2026-12-25 · 协作记录见 [history.md](history.md) · [独立验收报告](../test/resource_manager_acceptance_20261225/REPORT.md) · [最终 GUI 截图](../test/resource_manager_acceptance_20261225/gui/patched_exitcode/editor_patched_exitcode.png)

## 结论

已为 MarshHeros 安装并启用 ResourceManager，项目仍使用自带 `Godot 4.8.stable.official.6b1d9928d`。最终安装的是**上游 v0.1.0 基线 + 本地最小 Godot 4.8 兼容补丁**，不是未发布的 main/0.2.0，也不是伪装成上游发布的修复版。正式工程由助理完成无界面导入和正常退出，独立测试在完整隔离副本完成真实 Windows GUI 验收。

## 版本调研

- 上游为 [IMP1/godot-resource-manager](https://github.com/IMP1/godot-resource-manager)，MIT，作者 Huw Taylor。GitHub 唯一 Release/tag 为 `v0.1.0`，属预发布，附注 tag 对象 `46a92880ae48356a0de8a5b3b70e12523254aa13` 解引用到 commit `a1aff49f526566dfa7fd39c4511466be68b890bf`；`plugin.cfg` 的版本为 `0.1.0`。
- 本地 `.work/assistant-plugins/godot-resource-manager-0.1.0` 的四个运行文件与上游该 tag 的 git blob 一致；release zip 只含这四个文件。`LICENSE.md` 另从同 tag 仓库根取得，git blob `c096a3da6a31436ae8ab90ae73c6d4d6c3d34518` 与上游树一致。GitHub Release 本身没有二进制附件。
- 本地 `godot-resource-manager-HEAD` 和上游 main `158dd0501a49` 自称 `0.2.0`，未发布且与本任务选用的 tag 不同；本次未把它安装到项目。最终只以 v0.1.0 为基线。

## 分工与协作

- 助理转交安装需求；制作人立即回执，核查现有未提交改动、[game/addons](../../../game/addons/) 与 `.work` 线索，确定“先实测 tag、不直接用 main”的方案，并负责分派、放行、复核与归档。
- [2-程序](../programmer/work.resource_manager_v0.1.0.md)调研上游、核对哈希，在隔离副本实测原版及兼容修复，负责实装、启用、补丁归档和记录；[补丁原文](../programmer/verify_resource_manager_v0.1.0/patches/local-godot-4.8-compat-v0.1.0.patch)与原始日志随其文档保存。
- [5-测试](../test/resource_manager_acceptance_20261225/REPORT.md)从制作人处获得基线并独立核对来源/改动范围，在完整工程副本和独立 user-data 中做真实 GUI、禁用/重启用及四套既有游戏回归；测试没有改正式工程。
- [助理](../assistant/resource_manager_acceptance_20261225/acceptance_summary.md)在最终补丁实装后，用完全权限对真实 `game` 做正式无界面导入和编辑器加载退出验收。

## 为什么带本地 4.8 兼容补丁

原版 v0.1.0 在 Godot 4.8 的独立 GUI 实测可加载和出表，但日志确认：启动时 tscn 引用 `uid://cr5w6w6hf4esl` 无效而回退文本路径；退出时 `resource_manager.gd:90` 对已被 4.8 自动改挂到 `EditorDock` 的节点仍调用旧主屏的 `remove_child`；`resource_editor.gd:39` 断开已不存在的 inspector 连接，并伴随退出泄漏。这些是 4.8 收尾兼容缺陷，不能把原版称为零告警兼容。

制作人复核候选 diff、`UndoRedo` 所有权及隔离证据后放行最小本地修复：

- [resource_manager.gd](../../../game/addons/resource_manager/resource_manager.gd) 在 `_exit_tree` 释放 4.8 自动生成的 `EditorDock` 宿主，旧版路径保留；[resource_editor.gd](../../../game/addons/resource_manager/resource_editor.gd) 只断开有效连接、清理回调并释放手工管理的 `UndoRedo`。
- 新增 [resource_editor.gd.uid](../../../game/addons/resource_manager/resource_editor.gd.uid)（内容匹配原 tscn 的 `uid://cr5w6w6hf4esl`）及引擎自动生成的 [resource_manager.gd.uid](../../../game/addons/resource_manager/resource_manager.gd.uid)。
- 两脚本顶部明确标注 `Local MarshHeros Godot 4.8 compatibility patch (not an upstream release)` 及基线 commit；`plugin.cfg` 的版本/作者、`resource_editor.tscn`、`LICENSE.md` 保持上游原样。修复不增加功能，未来升级须对照补丁，不能直接覆盖。

## 最终实装与改动边界

- [game/addons/resource_manager/](../../../game/addons/resource_manager/) 共 7 文件：上游未改的 `LICENSE.md`（`3c0a7c79…`）、`plugin.cfg`（`9a061229…`）、`resource_editor.tscn`（`7619c181…`）；本地补丁 `resource_manager.gd`（`14434d648d7ba6807dc7bc7bc89737b01cf2e639234b8e62c805cbaf4ceec464`）、`resource_editor.gd`（`dfb3d0f5e73b3953e905bd98fa8992a1e3e31bb97df8dd14c92236daaeac9d24`）；两个 UID。完整清单见[实装哈希](../programmer/verify_resource_manager_v0.1.0/patches/installed-files.sha256)。
- [game/project.godot](../../../game/project.godot#L33) 的 `[editor_plugins] enabled` 只增加 `res://addons/resource_manager/plugin.cfg`，保留原有 GodotGAS。与安装前快照比较：既有 311 个 `game` 文件中仅该文件变化，新增 7 个插件文件，无其他游戏文件改变；未提交、未推送，既有用户文档和未提交工作保留。

## 验收结果

1. **来源与补丁范围**：原版五文件与 tag 一致；独立测试由原版应用补丁后得到 7 文件，与实装 SHA-256 全一致，改动仅为两个脚本及两个 UID。原版复测确认三类诊断，支持采用补丁。
2. **真实 GUI**：独立副本中使用 Windows 驱动 OpenGL，真实注入左键从 3D 的 tab 1 点击 ResourceManager 到 tab 7，未用 API 回退，dock 可见；选 `ImpactSkill` 点击 Reload，得到 `impact.tres`/`slash.tres` 的 2 行、22 列表头，数值与现有资源相符。禁用后插件关闭、dock 释放；重启用出现新 dock 和标签，再次真实点击并 Reload 仍 2 行/22 表头。主证据见[最终截图](../test/resource_manager_acceptance_20261225/gui/patched_exitcode/editor_patched_exitcode.png)、[重启用截图](../test/resource_manager_acceptance_20261225/gui/patched_exitcode/editor_patched_exitcode_reenabled.png)和[独立报告](../test/resource_manager_acceptance_20261225/REPORT.md)。独立运行实际退出码 0，规范 Godot 日志零 ERROR/WARNING/leak、stderr 0 字节；插件相关 invalid UID、disconnect、remove_child、property_edited、ObjectDB 泄漏命中均为 0。冷配置首次运行的 `single_window_mode` 提示也在无 RM 对照出现，不归因插件。
3. **正式工程**：助理对最终补丁状态执行 `--headless --editor --path game --import` 与再次加载后 `--quit-after 60`，两次实际退出码 0，两份日志相关诊断 0，stderr 均为空；排除 `game/.godot` 的 318 文件 SHA-256 清单前后一致，`git status` 前后一致，仅正常刷新被忽略缓存。见[助理报告](../assistant/resource_manager_acceptance_20261225/acceptance_summary.md)。
4. **既有游戏回归**：独立测试在补丁版隔离完整副本执行 `verify_terrain`、`verify_board`、`verify_patrol`、`verify_combat`，四套全部 PASS、退出码 0、stderr 空，覆盖 GodotGAS 与 LimboAI 既有行为，无回归。

## 范围与注意

- 验收覆盖安装、启用、可见入口、只读 Reload、禁用重启用、正常退出、正式导入和既有自动回归；未做 ResourceManager 单元格编辑/保存测试或人工试玩，不把只读加载证据扩展成写操作保证。
- 上游要求工程至少有一个非 abstract 的 `Resource` 派生全局类，MarshHeros 满足；另一个上游原有小问题是选择 `ImpactSkill` 后表格数据/下拉正确，但表上方仍显示首个类型 `Attribute Data`，不是本次 4.8 回归，未改其行为。
- 测试的最终验收目录清理后保留 49 个文件、约 2.20 MiB（报告、脚本、哈希/来源、原版与补丁日志、截图），临时副本/缓存/上游浅克隆已清理；程序临时候选也已清理。本次环境初始化/安装不改变游戏版本号，不提交、不推送。
