# ResourceManager v0.1.0 安装、Godot 4.8 实测与本地兼容补丁

2026-12-25 · 2-程序 · 制作人分配的插件安装任务

处置结果：先按要求原样安装上游 `v0.1.0` 并完成隔离实测。原版功能 PASS，但 Godot 4.8 退出时产生明确的清理错误及泄漏。制作人复核候选 diff 和证据、测试完成首轮真实 GUI 复核后放行采用本地最小兼容补丁。最终实装为该上游版本的 **7 个文件（2 脚本带本地补丁、2 个新增 UID 元数据、3 个原版文件未改）**。补丁仅本地维护，不是上游发布，不冒充官方 0.2.0。

## 1. 上游来源与原始基线

- 上游：<https://github.com/IMP1/godot-resource-manager>（MIT）。GitHub 附注标签 `v0.1.0` 的 tag 对象为 `46a92880ae48356a0de8a5b3b70e12523254aa13`，解引用后的 commit 为 `a1aff49f526566dfa7fd39c4511466be68b890bf`。`plugin.cfg` 声明 `version="0.1.0"`、`author="Huw Taylor"`。
- 未安装未发布的 main（自称 0.2.0），未改上游源码/场景/配置的作者或版本字段。
- 制作人提供的本地暂存 `.work/assistant-plugins/godot-resource-manager-0.1.0` 四文件 SHA-256 与最初实装一致；GitHub tag tree 的 git blob SHA-1 也逐文件匹配：`plugin.cfg` `e869240bfdab71ba6a0b39ab7c616f0426b54431`、`resource_manager.gd` `ccbf7a00713b2d91d91bda450f6958c923e77cc5`、`resource_editor.gd` `f2fefb3feee853644c28e121ac74348c9a09fe42`、`resource_editor.tscn` `f96f079ae1272d39af4c81062e021f37b68a193a`。
- `LICENSE.md` 从 tag `v0.1.0` 的 raw 地址下载（制作人暂存 zip 仅含四文件），1058 字节，git blob SHA-1 `c096a3da6a31436ae8ab90ae73c6d4d6c3d34518`，与 GitHub tree 一致；最终未改。

### 原版 v0.1.0 五文件基线（打补丁前实装）

| 原版文件 | 原版 SHA-256 |
| --- | --- |
| [LICENSE.md](../../../game/addons/resource_manager/LICENSE.md) | `3c0a7c79d138a0bc0da550285937eafe6ff5ca0ec2cdb9398dc75fc12f40f52b` |
| [plugin.cfg](../../../game/addons/resource_manager/plugin.cfg) | `9a061229773a65922a7f9403021356dfca11b8f2836db97c2fa716cd2d9f98cc` |
| [resource_editor.gd](../../../game/addons/resource_manager/resource_editor.gd) | `0ad4718f8a089fde0102d5892cf76d4329d80a92aa914f242d42f5f5c69c80f5` |
| [resource_editor.tscn](../../../game/addons/resource_manager/resource_editor.tscn) | `7619c1815f1949947bcf5d93f32da7c042fb725c50075f6a8d550f7397603d4c` |
| [resource_manager.gd](../../../game/addons/resource_manager/resource_manager.gd) | `7e667d1647163b3b3f70cb6ab5663c59bee0682150c1e486148411ee885d88d1` |

原版首轮隔离证据保留在 [首轮证据目录](verify_resource_manager_v0.1.0/evidence/run6_instrumented.godot.log)：功能可启用、实例化插件/dock、显示并 reload 夹具；同时复现以下 Godot 4.8 问题：

- 启动 `resource_editor.tscn:3` 的 `invalid UID: uid://cr5w6w6hf4esl`，回退文本路径成功；原版不带匹配的 `.gd.uid`。
- 退出时 `resource_editor.gd:39` 对已不存在的 inspector `property_edited` 连接 disconnect 报错；`resource_manager.gd:90` 对旧主屏 `remove_child(dock)` 报 `child->data.parent != this`。
- 4.8 把旧式主屏插件自动包入其生成的 `EditorDock`；上游清理仍按旧父节点处理。`--verbose` 原版还见 1 个 CanvasItem RID、1 个 DummyTexture RID、5 个 ObjectDB 泄漏（DPITexture、UndoRedo、EditorDock、Object、Image）；退出码虽为 0，但不能作为干净的 4.8 适配交付。

制作人复核后，授权在隔离副本做最小修复；候选通过后于 2026-12-25 正式应用到实装，仅该目录四个文件有变化（2 改、2 增）。

## 2. 本地 Godot 4.8 兼容补丁（最终采用）

完整精确 unified diff 已归档：[local-godot-4.8-compat-v0.1.0.patch](verify_resource_manager_v0.1.0/patches/local-godot-4.8-compat-v0.1.0.patch)。已对最终实装执行 `git apply --reverse --check`，退出码 0（补丁与实装完全互逆）。两个修改脚本顶部均加两行英文说明：`Local MarshHeros Godot 4.8 compatibility patch (not an upstream release).` 及 `Upstream baseline: v0.1.0, commit a1aff49f526566dfa7fd39c4511466be68b890bf.`；`plugin.cfg` 的版本/作者和 `resource_editor.tscn`、`LICENSE.md` 完全未动。

1. **`resource_manager.gd`：安全释放 4.8 自动生成的 dock 宿主。** `_exit_tree()` 先检查 `dock` 有效并取实际 `get_parent()`；若父节点 `get_class() == "EditorDock"`，释放该宿主（4.8 创建并持有 dock），否则只对实际父节点执行旧的 `remove_child(dock)` 再 `dock.free()`；最后 `dock = null`。不再访问旧主屏做无效 `remove_child`。
2. **`resource_editor.gd`：只清理真实存在的连接及自己持有的对象。** `_exit_tree()` 仅在 inspector 非空且 `property_edited.is_connected(...)` 时 disconnect；遍历 `_resource_update_callbacks` 时跳过无效 Resource，只对有效且已连接的 callback 断开，随后 `clear()` 字典。`UndoRedo` 是手工管理的 `Object`（非 RefCounted），故仅在有效时 `free()` 后置空；隔离中间版本 A+B 后仍残留的唯一泄漏正是 `UndoRedo`，本次释放为必要的退出清理，不是新功能。
3. **`resource_editor.gd.uid`：本地新增的元数据。** 内容为 `uid://cr5w6w6hf4esl` 加 LF（20 字节），与原版 `resource_editor.tscn` 第 3 行引用的脚本 UID 一致，替代原来的自动错配 UID，从而消除 invalid UID 警告。没有修改 `.tscn` 来迁就缺失元数据。
4. **`resource_manager.gd.uid`：本地新增的引擎生成元数据。** 内容为 `uid://daw7a5haf24s1` 加 LF（20 字节），是 Godot 4.8 在隔离副本首次解析补丁脚本时自动生成并保留的值；它不是上游内容，不含行为变更，保留用于稳定脚本标识。

关键函数补丁形态（完整上下文以归档 diff 为准）：

```gdscript
# resource_manager.gd — 替换原 _exit_tree 的两行清理
if not is_instance_valid(dock):
	return
var dock_parent := dock.get_parent()
if dock_parent != null and dock_parent.get_class() == "EditorDock":
	# Godot 4.8 wraps legacy main-screen docks in an EditorDock it creates.
	dock_parent.free()
else:
	if dock_parent != null:
		dock_parent.remove_child(dock)
	dock.free()
dock = null
```

```gdscript
# resource_editor.gd — 清理段（完整函数见归档 diff）
var inspector := EditorInterface.get_inspector()
if inspector != null and inspector.property_edited.is_connected(_inspector_resource_edited):
	inspector.property_edited.disconnect(_inspector_resource_edited)
for resource in _resource_update_callbacks:
	if not is_instance_valid(resource):
		continue
	for callback: Callable in _resource_update_callbacks[resource]:
		if callback.is_valid() and resource.changed.is_connected(callback):
			resource.changed.disconnect(callback)
_resource_update_callbacks.clear()
if is_instance_valid(_undo_redo):
	_undo_redo.free()
_undo_redo = null
```

## 3. 最终实装清单（7 文件）

目录：[game/addons/resource_manager](../../../game/addons/resource_manager/plugin.cfg)。仅此目录的 7 文件；没有探针、README/图片、自动缓存或临时物。应用后逐文件与制作人放行的隔离候选比对，7/7 SHA-256 相同。

| 最终文件 | SHA-256 | 来源/状态 |
| --- | --- | --- |
| [LICENSE.md](../../../game/addons/resource_manager/LICENSE.md) | `3c0a7c79d138a0bc0da550285937eafe6ff5ca0ec2cdb9398dc75fc12f40f52b` | 上游 v0.1.0，未改 |
| [plugin.cfg](../../../game/addons/resource_manager/plugin.cfg) | `9a061229773a65922a7f9403021356dfca11b8f2836db97c2fa716cd2d9f98cc` | 上游 v0.1.0，版本 0.1.0/作者未改 |
| [resource_editor.gd](../../../game/addons/resource_manager/resource_editor.gd) | `dfb3d0f5e73b3953e905bd98fa8992a1e3e31bb97df8dd14c92236daaeac9d24` | 本地补丁，修改原版 29302B |
| [resource_editor.gd.uid](../../../game/addons/resource_manager/resource_editor.gd.uid) | `6254d0aebc6289d355f8f43f65ad53640ca1f58b88f6c862d725c24661286e56` | 本地新增元数据，匹配 tscn UID |
| [resource_editor.tscn](../../../game/addons/resource_manager/resource_editor.tscn) | `7619c1815f1949947bcf5d93f32da7c042fb725c50075f6a8d550f7397603d4c` | 上游 v0.1.0，未改 |
| [resource_manager.gd](../../../game/addons/resource_manager/resource_manager.gd) | `14434d648d7ba6807dc7bc7bc89737b01cf2e639234b8e62c805cbaf4ceec464` | 本地补丁，修改原版 4483B |
| [resource_manager.gd.uid](../../../game/addons/resource_manager/resource_manager.gd.uid) | `d667c8f04cdc72c6b3953addaf9c84631e6ed7ec700546cfd9019a51a950016d` | 本地新增，Godot 4.8 生成值 |

唯一修改的既有共享配置：[game/project.godot](../../../game/project.godot#L33) 第 33 行 `[editor_plugins] enabled` 原为 `PackedStringArray("res://addons/GodotGAS/plugin.cfg")`，首次安装时最小增量为 `PackedStringArray("res://addons/GodotGAS/plugin.cfg", "res://addons/resource_manager/plugin.cfg")`。兼容补丁阶段未再改此文件；未改其他插件、用户文档或无关配置，未提交/推送。补丁脚本的 git blob 为 `resource_editor.gd` `7f5145e7fbc71399df909849bb326acc375a04f3`、`resource_manager.gd` `9f6a38f20f1e52be5c374f19d1be86721694e25f`；原版对应 blob 见第 1 节。

## 4. 最终补丁隔离实测与原始证据

引擎：项目自带 `.godot_v4.8/Godot_v4.8-stable_win64_console.exe`，实际 `--version` 为 `4.8.stable.official.6b1d9928d`。所有补丁验证均在独立隔离工程，`--headless --editor`，每次独立 `APPDATA`/`LOCALAPPDATA`；不打开原编辑器窗口，不启动/导入真实 `game` 工程，不进行真实资源编辑/保存。归档 [harness](verify_resource_manager_v0.1.0/harness/project.godot) 含只读观测插件、非 abstract 的 `ProbeResource` 夹具（`@tool class_name ProbeResource extends Resource`）和一行 `sample_probe_resource.tres`。观测器遍历 SceneTree 找到实际插件与 dock，调用上游 `_make_visible(true)`、发出上游 `%Reload.pressed`，核对表行后自行退出；不是交付文件。

| 归档原始日志 | 实际结果 |
| --- | --- |
| [patch_baseline_plugin_only.godot.log](verify_resource_manager_v0.1.0/evidence/patch_baseline_plugin_only.godot.log) | 打补丁前原版，仅启用 RM，`--quit-after 60`，退出码 0；复现 invalid UID WARNING 与两个退出 ERROR（另有隔离证书环境 ERROR）。 |
| [patch_baseline_plugin_only_verbose.godot.log](verify_resource_manager_v0.1.0/evidence/patch_baseline_plugin_only_verbose.godot.log) / [stdout（UTF-8 规范化）](verify_resource_manager_v0.1.0/evidence/patch_baseline_plugin_only_verbose.stdout_utf8.log) | 原版 verbose 退出码 0；确认退出泄漏：CanvasItem RID、DummyTexture RID、5 ObjectDB（DPITexture/UndoRedo/EditorDock/Object/Image）。stdout 原始为 UTF-16LE+BOM，仅转码/换行规范化为 UTF-8 后归档，未改文字。 |
| [patch_final_enabled_probe.godot.log](verify_resource_manager_v0.1.0/evidence/patch_final_enabled_probe.godot.log) | 最终候选 + 归档 harness，加载→显示→Reload，退出码 0。关键行 `PROBE_PLUGIN_INSTANCE_FOUND=true`、`PROBE_DOCK_INSTANCE_FOUND=true`、`PROBE_DOCK_VISIBLE_AFTER_SHOW=true`、`PROBE_LOADED_RESOURCE_COUNT=1`、`PROBE_TABLE_ROW_COUNT=1`、`PROBE_TABLE_HEADER_COUNT=3`、`PROBE_RESULT=PASS`。无 invalid UID、无退出 disconnect/remove_child、无泄漏。 |
| [patch_final_plugin_only.godot.log](verify_resource_manager_v0.1.0/evidence/patch_final_plugin_only.godot.log) | 最终候选，仅启用 RM，全新副本 `--headless --editor --quit-after 60`，退出码 0；只有隔离证书环境 ERROR，无 RM 相关 warning/error/leak。 |
| [patch_final_plugin_only_verbose.godot.log](verify_resource_manager_v0.1.0/evidence/patch_final_plugin_only_verbose.godot.log) / [stdout（UTF-8 规范化）](verify_resource_manager_v0.1.0/evidence/patch_final_plugin_only_verbose.stdout_utf8.log) | 最终候选 verbose 再跑，退出码 0。`.godot.log` 只有环境证书 ERROR 与正常 `Unloading addon: res://addons/resource_manager/plugin.cfg`；完整 stdout 规范化件无 `WARNING:`、`ERROR:`、`Leaked instance:`、`Leaked RID`、ObjectDB 泄漏告警，诊断模式命中仅正常 Unloading 行。 |
| [patch_unload_reenable_disable.godot.log](verify_resource_manager_v0.1.0/evidence/patch_unload_reenable_disable.godot.log) | 运行期 `EditorInterface.set_plugin_enabled(false)` 专项：初始加载可见、loaded=1/row=1/header=3；禁用后 `PROBE_DISABLE_PLUGIN_GONE=true`、`DOCK_GONE=true`、`EDITORDOCK_GONE=true`、live plugin/dock 数均 0；重新启用得到新插件实例、可见且再次 loaded=1/row=1/header=3；最终再禁用三个 GONE 全 true。`PROBE_UNLOAD_RESULT=PASS`，退出码 0，无告警/泄漏。此轮也覆盖回调字典与退出清理路径。 |

说明：所有运行日志都有的 `ERROR: Failed to read the root certificate store.` 来自把 `APPDATA` 指向空隔离设置目录；未启用任何插件的对照隔离工程也出现，与 ResourceManager 无关。除此之外，最终启用探针日志无任何 WARNING/ERROR；最终仅插件 `.godot.log` 也无 RM 相关告警/错误/泄漏。证据中的“原版基线”是本次补丁前重新跑出的日志，不拿旧 `.work` 日志替代。

## 5. 已测范围、未测边界与升级注意

- **已测**：Godot 4.8 Windows 自带 console 的 headless editor；插件启用及真实实例化、dock 可见性切换、只读 reload 一行夹具表、正常退出清理；仅插件模式干净退出及 verbose 泄漏检查；运行期禁用→重启用→禁用时插件/dock/EditorDock 回收与新实例加载。补丁候选与最终应用后的 7 文件 SHA-256 逐项一致。
- **未测/不在本会话范围**：补丁后的真实 MarshHeros 工程导入、正式 GUI 布局/交互、资源编辑/新建/复制/删除/保存/撤销重做、导出打包、非 Windows 平台、其他 Godot 版本。补丁只针对 4.8；程序侧只做隔离 headless 验证。真实工程正式导入及 GUI 复验由助理/测试在各自权限内执行，本记录不宣称已完成。
- **上游前提保留**：工程至少要有一个非 abstract 的 `Resource` 派生全局类，否则上游初始化仍会在 `resource_editor.gd:87` 触发 selected=-1；未改此行为，真实 MarshHeros 已有此类，夹具用 `ProbeResource` 满足。
- **升级注意**：上游基线为 v0.1.0；未来升级先对照上游 diff，逐项重新评估 header 注释、`_exit_tree` 清理、`_resource_update_callbacks` 防护、`UndoRedo.free()` 与 UID 元数据是否仍需，不要直接覆盖为未复核原版，也不要将本地补丁称为官方发布。
- **权限环境**：受限子会话普通 shell 写工作区新子目录会被拒（具体路径已报制作人/助理）；本任务正式文件最终用内置 `write`/`apply_patch` 完成，归档日志用受控迁移，哈希校验落地；没有请求 `danger-full-access` 或绕过权限。

## 6. 复测命令

以归档 [harness](verify_resource_manager_v0.1.0/harness/project.godot) 为基础，复制到仓库外可写隔离目录，并把最终 [addons/resource_manager](../../../game/addons/resource_manager/plugin.cfg) 复制为该隔离工程的 `addons/resource_manager`；设置独立可写的 `APPDATA`/`LOCALAPPDATA`。如需从冷缓存开始，先仅在无 ResourceManager 的夹具配置下用自带引擎 `--headless --editor --path <隔离工程> --import` 生成 `ProbeResource` 全局类缓存。启用 `probe_observer` 时观测器会在 PASS 后自行退出：

```powershell
$exe = 'D:\home\github\marsh-heros\.godot_v4.8\Godot_v4.8-stable_win64_console.exe'
& $exe --headless --editor --path '<隔离工程>' --log-file '<隔离工程>\retest.godot.log'
"exit=$LASTEXITCODE"
Select-String -LiteralPath '<隔离工程>\retest.godot.log' -Pattern '^PROBE_RESULT=|^ERROR:|^WARNING:|^Leaked instance:'
```

仅启用 ResourceManager 检查正常退出与泄漏：隔离工程的 `project.godot` 只保留 `res://addons/resource_manager/plugin.cfg`（禁用观测器），使用 `--headless --editor --path <隔离工程> --quit-after 60 --verbose --log-file <隔离工程>\retest.log`，核对实际退出码和日志。复测不触碰真实工程 `.godot` 缓存，不做真实资源写入/保存测试。
