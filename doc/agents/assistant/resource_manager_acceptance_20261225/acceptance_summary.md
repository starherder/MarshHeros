# ResourceManager · 助理正式工程验收

2026-12-25 · 按制作人放行，在本地 4.8 兼容补丁实装后执行。

## 对象与版本

- 引擎：项目自带 Godot `4.8.stable.official.6b1d9928d`（无界面编辑器）。
- 上游：IMP1/godot-resource-manager，附注 tag `v0.1.0`（tag 对象 `46a92880ae48356a0de8a5b3b70e12523254aa13`，commit `a1aff49f526566dfa7fd39c4511466be68b890bf`），MIT。
- 本地实装：上游 v0.1.0 的 4 个运行文件与 `LICENSE.md`，加 MarshHeros 本地 Godot 4.8 收尾兼容补丁（仅 `resource_manager.gd`、`resource_editor.gd` 及两个 `.gd.uid`）。脚本头明确标注不是上游发布版本；`plugin.cfg` 的版本 `0.1.0`、作者及 `resource_editor.tscn`、`LICENSE.md` 均未改。未安装未发布的 main/0.2.0。

## 正式工程命令与结果

从仓库根目录以完全权限运行 [run_formal_project_acceptance.ps1](run_formal_project_acceptance.ps1)：

```powershell
& .\.godot_v4.8\Godot_v4.8-stable_win64_console.exe --headless --editor --path D:\home\github\marsh-heros\game --import --log-file D:\home\github\marsh-heros\docs\agents\assistant\resource_manager_acceptance_20261225\import.godot.log
& .\.godot_v4.8\Godot_v4.8-stable_win64_console.exe --headless --editor --path D:\home\github\marsh-heros\game --quit-after 60 --log-file D:\home\github\marsh-heros\docs\agents\assistant\resource_manager_acceptance_20261225\editor_exit.godot.log
```

| 步骤 | 实际退出码 | 日志诊断 |
| --- | --- | --- |
| 首次正式工程无界面导入（应用补丁后的 game） | 0 | `ERROR` / `WARNING` / leak / orphan / invalid / failed：0 条；stderr 0 字节 |
| 再次启动编辑器并正常 `--quit-after 60` | 0 | 同上：0 条；stderr 0 字节 |

两次 `*.godot.log` 都只含正常引擎版本、扫描/注册全局类、加载布局、`GodotGAS: Framework Initialized.` 与正常 `GodotGAS: Framework Disabled.`。`GodotGAS` 仍加载；全局类注册含 `ResourceManagerPlugin`。原始 stdout/stderr、Godot 日志和 `run_results.txt` 均保存在本目录，stdout 中的 ANSI 颜色码是 Godot 输出原貌。

## 改动边界

- 导入前、正常退出后各生成一份排除 `game/.godot/` 的 318 文件 SHA-256 清单；两份清单逐字节一致（相同 SHA-256），`game/` 内除被忽略的 `.godot` 编辑器缓存外没有文件被导入重写。
- 导入前、退出后的 `git status --short --branch` 和 tracked diff 清单分别一致。
- `game/addons/resource_manager/` 保持最终 7 文件；导入没有额外生成本地 UID（使用补丁随附的两个 `.uid`）。`.godot/uid_cache.bin`、全局类缓存、编辑器布局等 Git 忽略缓存由引擎正常刷新。
- `game/project.godot` 的 `[editor_plugins] enabled` 同时保留 `res://addons/GodotGAS/plugin.cfg` 与 `res://addons/resource_manager/plugin.cfg`。该文件从 HEAD 看另有既有的 v0.17 配置差异，不是本次助理新增；本次插件安装仅增加 ResourceManager 的启用项。未提交、未推送。

## 实装 7 文件 SHA-256

| 文件 | SHA-256 |
| --- | --- |
| LICENSE.md | `3c0a7c79d138a0bc0da550285937eafe6ff5ca0ec2cdb9398dc75fc12f40f52b` |
| plugin.cfg | `9a061229773a65922a7f9403021356dfca11b8f2836db97c2fa716cd2d9f98cc` |
| resource_editor.gd | `dfb3d0f5e73b3953e905bd98fa8992a1e3e31bb97df8dd14c92236daaeac9d24` |
| resource_editor.gd.uid | `6254d0aebc6289d355f8f43f65ad53640ca1f58b88f6c862d725c24661286e56` |
| resource_editor.tscn | `7619c1815f1949947bcf5d93f32da7c042fb725c50075f6a8d550f7397603d4c` |
| resource_manager.gd | `14434d648d7ba6807dc7bc7bc89737b01cf2e639234b8e62c805cbaf4ceec464` |
| resource_manager.gd.uid | `d667c8f04cdc72c6b3953addaf9c84631e6ed7ec700546cfd9019a51a950016d` |

UID 内容分别为 `uid://cr5w6w6hf4esl`（与上游 tscn 的 ext_resource 一致）与 `uid://daw7a5haf24s1`。

本报告范围是正式工程的真实无界面导入/正常退出；独立测试会话负责 Windows GUI 中标签点击、表格、禁用重启用与游戏冒烟的最终复验。
