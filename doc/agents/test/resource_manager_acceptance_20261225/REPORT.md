# ResourceManager Godot 4.8 独立验收报告

2026-12-25 · 5-测试

## 结论

**最终本地兼容补丁版通过独立验收。** 在完整隔离工程副本中，项目自带 Godot 4.8 实际以 Windows GUI 打开编辑器：ResourceManager 标签存在且可由真实鼠标事件切换，dock 显示，选择 `ImpactSkill` 并点击 Reload 后出现现有 `impact.tres` / `slash.tres` 的 2 行、22 列表格；禁用后 dock 被释放，再启用可重新点击进入并再次 Reload 出表。最终证据运行的实际退出码为 **0**，日志无 invalid UID、`disconnect`、`remove_child`、ObjectDB 泄漏、SCRIPT ERROR 或 WARNING。既有 4 套游戏回归全部 PASS（退出码 0）。

上游原版 v0.1.0 单独安装时功能可用，但在 Godot 4.8 会出现无效 UID 警告、退出时 `remove_child` / `property_edited` 两个 ERROR 和 1 个 ObjectDB 泄漏，故不把原版作为最终状态；最终状态是程序提供的**本地最小兼容补丁版，不是上游发布版**。

本会话没有修改正式 `game/addons`、`game/project.godot` 或 `game/.godot`，没有启动正式工程编辑器、没有提交。以下所有运行都在 `docs/agents/test/resource_manager_acceptance_20261225/` 内的隔离副本和独立 user-data 中完成。正式工程首次导入由制作人/助理统筹。

## 1. 来源与文件一致性

- 引擎：`D:\home\github\marsh-heros\.godot_v4.8\Godot_v4.8-stable_win64_console.exe`，`--version` 为 `4.8.stable.official.6b1d9928d`。
- 上游：<https://github.com/IMP1/godot-resource-manager>；附注标签 `v0.1.0` tag 对象 `46a92880ae48356a0de8a5b3b70e12523254aa13`，解引用 commit `a1aff49f526566dfa7fd39c4511466be68b890bf`。临时浅克隆后逐文件核对，核对完已按清理要求删除克隆。
- 原版实装：5 个文件与上述 tag（4 个 `addons/resource_manager` 文件 + 仓库根 `LICENSE.md`）逐字节一致。来源证据见 [delivered_manifest.json](delivered_manifest.json)，逐文件明细见 [patched_manifest.json](patched_manifest.json) 与 [provenance_patched.json](provenance_patched.json)。
- 补丁来源：程序在 `docs/agents/programmer/verify_resource_manager_v0.1.0/patches/local-godot-4.8-compat-v0.1.0.patch` 给出候选补丁。在测试目录的独立候选树中，对上游 v0.1.0 原版应用该补丁（Windows `git apply` 产物先做 LF 归一化以消除换行差异），所得 7 个文件 SHA-256 与正式实装全部一致；`plugin.cfg` 的版本 `0.1.0`、作者 `Huw Taylor` 和描述未改。
- 补丁只改两个 GD 的退出清理并新增两个 `.uid`：`resource_editor.gd` 为 `property_edited` 断连和资源回调/`UndoRedo` 释放加有效性保护；`resource_manager.gd` 识别 Godot 4.8 自动包装的 `EditorDock` 父节点并安全释放。`LICENSE.md`、`plugin.cfg`、`resource_editor.tscn` 仍与上游原版同哈希。

补丁文件 SHA-256：`bc83cad07a087b33e9876eb6a9714d170f17ec8bc809cee294e1a141d93f7e07`。

| 实装文件（`game/addons/resource_manager/`） | 字节 | SHA-256 | 状态 |
| --- | ---: | --- | --- |
| LICENSE.md | 1058 | `3c0a7c79d138a0bc0da550285937eafe6ff5ca0ec2cdb9398dc75fc12f40f52b` | 上游未改 |
| plugin.cfg | 174 | `9a061229773a65922a7f9403021356dfca11b8f2836db97c2fa716cd2d9f98cc` | 上游未改 |
| resource_editor.gd | 29302 | `dfb3d0f5e73b3953e905bd98fa8992a1e3e31bb97df8dd14c92236daaeac9d24` | 本地兼容补丁 |
| resource_editor.gd.uid | 20 | `6254d0aebc6289d355f8f43f65ad53640ca1f58b88f6c862d725c24661286e56` | 新增，内容 `uid://cr5w6w6hf4esl`，匹配 tscn 第 3 行引用 |
| resource_editor.tscn | 10377 | `7619c1815f1949947bcf5d93f32da7c042fb725c50075f6a8d550f7397603d4c` | 上游未改 |
| resource_manager.gd | 4483 | `14434d648d7ba6807dc7bc7bc89737b01cf2e639234b8e62c805cbaf4ceec464` | 本地兼容补丁 |
| resource_manager.gd.uid | 20 | `d667c8f04cdc72c6b3953addaf9c84631e6ed7ec700546cfd9019a51a950016d` | 新增，内容 `uid://daw7a5haf24s1` |

### 改动范围核对

测试交付前先固定了未安装插件的 [基线清单](baseline/manifest.json)（311 文件、24,539,615 字节，不含 `.godot`）。对照结果：

- [原版安装相对基线](logs/delivered_vs_baseline_changes.txt)：仅新增 5 个 `addons/resource_manager/` 文件并修改 `project.godot`；`project.godot` 仅 `[editor_plugins] enabled` 增加 `res://addons/resource_manager/plugin.cfg`（见 [最小 diff](logs/project_godot_baseline_to_patched.diff.txt)）。
- [补丁相对已交付原版](logs/patch_vs_original_changes.txt)：仅 `resource_editor.gd`、`resource_manager.gd` 两文件 SHA 变化，另新增两个 `.uid`；`project.godot`、其他插件及全部游戏文件未变。最终 [patched_manifest.json](patched_manifest.json) 为 318 文件、24,585,093 字节（不含 `.godot`）。
- 测试结束后再次逐文件核对正式 `game`（不含 `.godot`）：318/318 与补丁版清单一致，见 [formal_integrity_after_tests.txt](logs/formal_integrity_after_tests.txt)。正式工程未被本会话改动。

## 2. 原版 v0.1.0 在 Godot 4.8 的观察

为核对原版行为，在补丁前复制正式工程，加入仅存在于隔离副本的观测插件 `rm_acceptance_probe`，使用独立 `APPDATA/LOCALAPPDATA`，先强制切到 3D，再向真实的顶部 `ResourceManager` 标签注入左键事件。实际结果：`current_tab` 1→6、dock 显示、`ImpactSkill` Reload 后 2 行/22 表头，截图与 JSON 见 [原版截图](gui/original_click_from_other_tab/editor_click_from_other_tab.png) 和 [原版报告](gui/original_click_from_other_tab/editor_probe_report_click_from_other_tab.json)。

原版日志（[stderr](logs/original_click_from_other_tab.stderr.txt)、[Godot log](logs/original_click_from_other_tab.godot.log)）确认了程序报告的问题：

- 启动：`resource_editor.tscn:3 - ext_resource, invalid UID: uid://cr5w6w6hf4esl - using text path instead`。
- 退出：`resource_manager.gd:90` 的 `Condition "child->data.parent != this" is true`（`remove_child`）。
- 退出：`resource_editor.gd:39` 的 `property_edited` 断开不存在连接；`Attempt to disconnect a nonexistent connection`。
- 退出：`WARNING: 1 ObjectDB instance was leaked at exit`。

首次开启原版副本时，Godot 自动生成了 `resource_editor.gd.uid = uid://lyo316luk38x`、`resource_manager.gd.uid = uid://c4o6glscyt4uh`（见 [生成 UID 记录](logs/gui_v0_1_0_generated_uid.txt)），与 tscn 已引用的 `uid://cr5w6w6hf4esl` 不一致，因此 invalid UID 警告仍出现。补丁版直接交付匹配的 `.uid`，不再依赖首次自动生成。另：最初隔离准备脚本曾把 `project.godot` 换行转为 CRLF，编辑器再归一为 LF；已修正准备脚本保留原 LF，因此那一段换行差异是测试夹具行为，不是 ResourceManager 写项目文件。

环境噪声：空的新隔离 `APPDATA/LOCALAPPDATA` 下，启动会报 `ERROR: Couldn't get editor setting: interface/editor/single_window_mode`；无 ResourceManager 的基线对照同样出现（且 stderr 中同样出现 `rich_text_label.cpp:4565` 的 `p_image.is_null()` 噪声）。见 [无 RM 对照日志](logs/control_no_rm_final.godot.log) 与 [无 RM 对照 stderr](logs/control_no_rm_final.stderr.txt)。该对照 `exit=0`、`target_tab_found=false`、无 ResourceManager 标签，截图见 [基线对照](gui/control_no_rm/editor_control_no_rm.png)。故以上属于隔离空配置/观察工具的环境噪声，不是插件缺陷；最终补丁版在配置已初始化的干净复跑中零 ERROR/WARNING。

## 3. 最终补丁版真实 GUI 验收

### 命令与环境

在**全新完整副本**（不含 `.godot`，保留正式 7 文件 + 原有插件/资源 + 仅副本启用的观测器）中，实际命令参数见 [patched_exitcode.command.txt](logs/patched_exitcode.command.txt)。核心形式：

```powershell
$env:APPDATA  = '<acceptance>/isolated_patched_final/userdata/Roaming'
$env:LOCALAPPDATA = '<acceptance>/isolated_patched_final/userdata/Local'
& 'D:\home\github\marsh-heros\.godot_v4.8\Godot_v4.8-stable_win64_console.exe' `
  --editor --path '<acceptance>/isolated_patched_final/game' `
  --rendering-driver opengl3 --resolution 1440x900 `
  --log-file '<acceptance>/logs/patched_exitcode.godot.log' -- `
  --acceptance-out=<acceptance>/gui/patched_exitcode `
  --acceptance-tag=patched_exitcode --acceptance-wait-ms=15000 `
  --acceptance-expect-resource-manager=1 `
  --acceptance-reload-type=ImpactSkill --acceptance-expect-rows=2 `
  --acceptance-toggle-test=1
```

使用 PowerShell `Start-Process -Wait -PassThru ... -RedirectStandardOutput ... -RedirectStandardError ...` 启动；`$p.ExitCode` 实测 **0**。完整证据：[JSON 报告](gui/patched_exitcode/editor_probe_report_patched_exitcode.json)、[Godot log](logs/patched_exitcode.godot.log)、[stdout](logs/patched_exitcode.stdout.txt)、[stderr（0 字节）](logs/patched_exitcode.stderr.txt)、[摘要](logs/patched_gui_summary.json)。

### 结果

- **启用/实例化**：`ProjectSettings.editor_plugins/enabled` 含 GodotGAS、ResourceManager、观测器（仅副本）；`EditorInterface.is_plugin_enabled("res://addons/resource_manager/plugin.cfg")=true`；实际 dock 为 `PanelContainer`，父节点为 Godot 4.8 的 `EditorDock`。
- **真实点击标签**：启动后先被探针/已保存布局带到 ResourceManager（settle 时可见），探针主动调用 `EditorInterface.set_main_screen_editor("3D")` 切到 3D 并确认 dock `is_visible_in_tree=false`；随后对顶部 `TabBar` 的 `ResourceManager` 标签矩形中心注入真实左键 press/release。`current_tab` **1→7**（3D→ResourceManager），dock 再次可见；`activation_method=injected_left_click_on_main_tab`，未使用 API 回退。
- **Reload 出表**：在 ResourceManager 下拉中选 `ImpactSkill` 并按下 `Reload`，得到 **2 行、22 列表头**；行内容对应现有 `config/impact.tres`（Kind=Impact、Base Damage=6 等）和 `config/slash.tres`（Kind=Slash、Base Damage=0、Bleed Ticks=3、Bleed Damage=2 等）。截图：[点击并 Reload 后](gui/patched_exitcode/editor_patched_exitcode.png)。
- **禁用 → 再启用 → 再点击 → 再 Reload**：`EditorInterface.set_plugin_enabled(..., false)` 后 `is_plugin_enabled=false`、原 dock `is_instance_valid=false`、无法再找到 RM dock；再次启用后 `is_plugin_enabled=true`，找到**新的** dock 实例（instance id 与旧实例不同）、顶部标签重新出现。再次强制到 3D 后真实左键点击标签，`current_tab` **1→7**、dock 可见，`reenable_click_ok=true`、`reenable_used_api_fallback=false`；再次 Reload 仍为 2 行/22 表头。截图：[重新启用后 Reload](gui/patched_exitcode/editor_patched_exitcode_reenabled.png)。
- **正常退出/诊断**：`probe_ok=true`、`target_ui_observed=true`、`toggle_ok=true`，进程**退出码 0**。最终 `patched_exitcode.godot.log` 中没有 ERROR/WARNING/leak；关键词审计 `invalid UID`、`remove_child`、`disconnect`、`property_edited`、`leaked`、`ObjectDB`、`SCRIPT ERROR`、`WARNING` 均为 0；stderr 为 0 字节。第一次完整同版本成功复跑 [patched_final 报告](gui/patched_final/editor_probe_report_patched_v0_1_0.json) / [patched_final 截图](gui/patched_final/editor_patched_v0_1_0.png) 也通过（该次使用刚创建的用户配置目录，仅出现与无 RM 对照相同的 `single_window_mode` 环境噪声；随后 canonical 复跑零日志）。
- **探针性质**：观测器是测试专用 `EditorPlugin`，只存在于隔离副本，用来监听真实编辑器树、注入鼠标事件、读取标签/表格并保存报告；不在正式工程。输出的截图是 Godot 编辑器自身视口 PNG（2560×1377，受高 DPI 影响）。

上游 UI 的已知小问题（非 4.8 回归、不影响读写）：`ResourceManager` 下拉与表格行正确显示 `ImpactSkill` 时，表格上方的标题仍显示首个类型 `Attribute Data`，因为上游 `_ready` 后未更新标题；本次验收不修改该行为。

## 4. 现有游戏回归与插件兼容

在最终补丁版的隔离完整副本（已由上述 GUI 首次导入生成 `.godot` 缓存，正式工程不动）上，用原有测试脚本执行无窗口回归；独立 user-data，stdout/stderr 全部归档，退出码用 `Start-Process -Wait -PassThru` 取得。原始脚本路径为 `docs/agents/test/verify_*.gd`，未修改测试脚本或游戏逻辑：

```powershell
& $engine --headless --path '<acceptance>/isolated_patched_final/game' --script '<repo>/docs/agents/test/<script>'
```

| 现有回归 | 退出码 | 关键结果 | 日志 |
| --- | ---: | --- | --- |
| verify_terrain.gd | 0 | `[verify_terrain] PASS` | [stdout](logs/smoke_terrain.stdout.txt) |
| verify_board.gd | 0 | `[verify_board] PASS，4096 格，31 步，已返回主菜单`（草地 1655、森林 1830、湖泊 611） | [stdout](logs/smoke_board.stdout.txt) |
| verify_patrol.gd | 0 | `[verify_patrol] PASS`（LimboAI 巡逻回归） | [stdout](logs/smoke_patrol.stdout.txt) |
| verify_combat.gd | 0 | `[verify_combat] PASS`（撞击 8 次、挥砍 8 次；含 GodotGAS 事件回归） | [stdout](logs/smoke_combat.stdout.txt) |

四套 stderr 均为 0 字节；退出码汇总见 [smoke_summary.json](logs/smoke_summary.json)。编辑器日志同时出现 `GodotGAS: Framework Initialized.` 与正常 `GodotGAS: Framework Disabled.`；原 `verify_patrol` 的 LimboAI 断言与 `verify_combat` 的 GodotGAS 事件断言均通过。结论：ResourceManager 补丁不影响其他插件及现有游戏自动回归。

限制：这是自动化无头回归，不是人工试玩/听感验收；`verify_menu.gd` 的图形渲染截图未在本次重跑中重复（其既有 v0.17 证据保持不动），但 `verify_board` 已覆盖主场景、菜单切换到棋盘、音频启动与返回主菜单，GUI 编辑器验收覆盖真实窗口渲染。

## 5. 清洁与复跑

- 仅本任务 `resource_manager_acceptance_20261225/` 下的临时隔离副本、`.godot`/user-data 缓存、上游浅克隆、候选补丁树及失败/探索日志已清理；未删除任何正式工程、其他会话或既有 `v0.17` 证据。
- 保留：本报告、三个哈希清单、来源 JSON、探针/准备脚本、原版与补丁版 GUI 原始报告/截图/命令/日志、无 RM 对照、4 套回归日志。保留文件见 [filelist.md](../filelist.md)。
- 复跑可读 [prepare_probe_project.ps1](scripts/prepare_probe_project.ps1) 与 [rm_editor_probe](scripts/rm_editor_probe/probe.gd)。它只向**新建的副本**加入观测器并保留 LF；报告 JSON 中的 `project_path`/`user_data_dir` 指向已删除的可重建临时目录，不影响证据值。
- 本目录最终为 49 个文件、约 2.20 MiB（含本报告，不含测试根目录的 `filelist.md`）。
