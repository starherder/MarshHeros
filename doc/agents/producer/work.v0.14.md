# MarshHeros v0.14 · LimboAI

2026-12-24 · [分工记录](history.md) · [行为树资源](../../../game/bevtree/patrol.tres) · [开场截图](../test/v0.14/field.png)

## 玩法与编辑

点击「开始」进入梁山泊。土匪沿右上方的 10 步路线巡逻，流氓沿左下方的 12 步路线巡逻。点击小兵后用 WASD 移动。路线、出生点、0.20 秒步时和 0.45 秒停留时间沿用 [board.tres](../../../game/config/board.tres)。

使用仓库自带的 Godot 4.8 打开 [工程](../../../game/project.godot)，等待导入完成。在文件系统中双击 [patrol.tres](../../../game/bevtree/patrol.tres) 查看或编辑 LimboAI 行为树。修改这份资源会影响两枚巡逻棋子，单独调整路线可分别修改 `patrol_points` 和 `rogue_patrol_points`。

## 分工与实现

- PM 负责 [LimboAI v1.9.0](https://github.com/limbonaut/limboai/releases/tag/v1.9.0) 的 Godot 4.8 GDExtension 与许可文件。制作人负责工程版本、Windows 导出、集成与验收。
- 2-程序在[棋盘场景](../../../game/scenes/demo.tscn)中为土匪和流氓分别挂载 BTPlayer。两者共享树资源，各自拥有运行实例和[黑板](../../../game/bevtree/patrol_tree.gd)，记录路线、目标、方向、停留时间和移动回调。
- 根节点 BTSequence 先[等待当前步进或停留结束](../../../game/bevtree/patrol_wait.gd)，再由 BTSelector 选择动作。若[已到路点](../../../game/bevtree/patrol_at_waypoint.gd)，则[切换目标并停留](../../../game/bevtree/patrol_turn.gd)。否则向棋盘[申请一步](../../../game/bevtree/patrol_step.gd)，申请失败时反向切换目标。成功起步后本次决策结束，下个物理帧从等待任务开始。
- [棋盘](../../../game/play/board.gd)先处理小兵输入，再手动更新土匪和流氓的树，最后统一推进三枚棋子。保留原有地形、起止格占用判定、渐快曲线和脚步音效。
- 5-测试扩展[巡逻测试](../test/verify_patrol.gd)，核对 BTPlayer 的父节点、代理、实例、黑板以及每物理帧的更新次数。[菜单测试](../test/verify_menu.gd)按版本保存截图。各项回归说明见[测试清单](../test/filelist.md)。

## Windows 交付

运行 `dist/MarshHeros-v0.14/MarshHeros.exe`，分发时保留整个目录。游戏资源已嵌入 EXE。原生库 `liblimboai.windows.template_release.x86_64.dll` 必须和 EXE 同目录。其余四个文件是 Godot、字体、LimboAI 及标志的许可证。使用 [export_windows.ps1](../test/export_windows.ps1) 重建时会比对发行版 DLL 与工程中的原件。

[官方压缩包](https://github.com/limbonaut/limboai/releases/download/v1.9.0/limboai%2Bv1.9.0.gdextension-4.8.zip)的 SHA-256 为 `c518d61e2d9e4e8a1224eb2f92181af6ad3f4f407948db5b584e9c1cc435da53`，已核对。按本项目的 Windows 目标保留 x86_64 编辑器及发行版原生库，[扩展清单](../../../game/addons/limboai/bin/limboai.gdextension)仅登记这两个库。Godot 通过 GDExtension 自动加载。

## 验收结果

PM 另在不含 `.godot` 的副本中完成首次导入和巡逻回归。对发行包内嵌资源仅传入物理键码、不设置逻辑键码时，31 步移动回归仍通过。这项检查在引擎内注入输入，未验证实体键盘。Windows 分发包为 `dist/MarshHeros-v0.14-win64.zip`，已逐文件核对 6 个文件的 SHA-256。解压后请保留 EXE 同目录的 DLL 和许可文件。

- 无 `.godot` 缓存的工程副本首次导入、启动和巡逻测试通过。主工程 12 份游戏脚本和 4 份测试及导出脚本均通过解析。桌面回归覆盖菜单、窗口与全屏、设置保存、选中、返回。开场截图与 v0.13 完全一致。
- 源码和发行包内嵌资源各通过棋盘与巡逻回归。覆盖 4096 格、31 步 WASD 移动、禁行、两棵树逐帧更新、完整巡逻、受阻折返、三方争格、脚步、音乐循环和重进复位。音频未人工试听。
- Windows EXE 的文件及产品版本均为 0.14.0.0。无窗口运行 40 帧退出码为 0，确认加载同目录的发行版 DLL。实际打开发行窗口，验证版本号、进入棋盘、土匪与流氓各自移动、小兵选中和返回主菜单。桌面工具模拟 D 键时未观察到位移，该项以两次引擎输入回归为依据。

## 复测内嵌资源

直接向发行程序传入外部测试脚本未得到测试结果。使用 Godot 4.8 编辑器的 `--main-pack` 加载发行包时，编辑器需要自己的 LimboAI 调试库。可从仓库根目录执行以下命令，使用临时目录，保持发行目录不变。

```powershell
$runner = New-Item -ItemType Directory -Path (Join-Path $env:TEMP ([guid]::NewGuid().ToString()))
Copy-Item -Path '.godot_v4.8/Godot*.exe','game/addons/limboai/bin/liblimboai.windows.editor.x86_64.dll' -Destination $runner.FullName
$engine = Join-Path $runner.FullName 'Godot_v4.8-stable_win64_console.exe'
$game = (Resolve-Path 'dist/MarshHeros-v0.14/MarshHeros.exe').Path
foreach ($test in 'verify_patrol','verify_board') {
    & $engine --headless --main-pack $game --script (Resolve-Path "docs/agents/test/$test.gd").Path
    if ($LASTEXITCODE) { throw "$test failed" }
}
```
