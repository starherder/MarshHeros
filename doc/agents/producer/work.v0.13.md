# MarshHeros v0.13

2026-12-24 · [分工记录](history.md) · [开场](../test/v0.13/field.png) · [选中小兵](../test/v0.13/selected.png)

点击「开始」进入梁山泊。深紫色「流氓」在小兵左下方巡逻，蓝色「土匪」仍在右上方沿湖巡逻。点击红色小兵后用 WASD 移动。返回主菜单再开始，三枚棋子回到各自的出生格。

## 分工与规则

- 策划在 [zh.po](../../../game/config/zh.po) 添加 ROGUE 译文，在 [board.tres](../../../game/config/board.tres) 配置 `rogue_patrol_points`。从 (30,32) 出发，经 (30,34)、(26,34)、(26,32) 回到起点，每圈 12 步。土匪保留原有的 10 步路线。两条路线都在开场视野内，避开小兵出生行与出生列。
- 程序负责 [棋盘场景](../../../game/play/board.tscn)、[棋盘逻辑](../../../game/play/board.gd)、[路点字段](../../../game/config/board_rules.gd) 和[巡逻行为树](../../../game/piece/patrol_tree.gd)。两枚巡逻棋子复用同一脚本，各自记录目标路点、行进方向和剩余停留时间。每到拐角停留 0.45 秒，受阻时折返。
- 三枚棋子复用[小兵场景](../../../game/piece/soldier.tscn)及其[步进逻辑](../../../game/piece/soldier.gd)，沿四向单步移动 64 像素，0.20 秒内二次加速。棋子在碰撞层 1，掩码为空。棋盘按小兵、土匪、流氓的顺序检查目标格，禁入不可通行地形及其他棋子占用的起点和终点。
- 测试负责巡逻与菜单回归脚本。制作人负责集成、[工程版本](../../../game/project.godot)、[Windows 预设](../../../game/export_presets.cfg)、[导出脚本](../test/export_windows.ps1)及验收。地图、字体、棋面样式、脚步和音乐沿用原资源。

## 验收与交付

Godot 4.8 通过 8 份游戏脚本、4 份测试与导出脚本的解析检查。[桌面回归](../test/verify_menu.gd)通过，已复核主菜单、设置、开场和选中截图。窗口和全屏下均能选中小兵，音量与全屏偏好能保存和读回。

源码和 Windows 嵌入资源均通过以下回归。

- [棋盘](../test/verify_board.gd)核对 4096 格，其中草地 1655 格、森林 1830 格、湖泊 611 格。小兵完成 31 步，禁行地形、背景音乐循环和返回主菜单正常。
- [巡逻](../test/verify_patrol.gd)逐帧核对两枚棋子的完整巡逻、下一圈起步、停留、渐快位移、脚步和重进复位。小兵分别挡住两条路线时，受阻方折返，另一方继续转弯。三枚棋子轮流先申请同一目标格时，首个申请者保留起点和终点，另两枚棋子均无法抢占。音频检查覆盖播放实例与循环，未人工试听。

Windows x86_64 运行 `dist/MarshHeros-v0.13/MarshHeros.exe`。文件和产品版本均为 0.13.0.0，无窗口启动并运行 40 帧后退出码为 0。分发时保留同目录的 `Godot-LICENSE.txt` 和 `OFL.txt`。

源码命令见[测试清单](../test/filelist.md)。在仓库根目录重建并复测发行包可运行以下 PowerShell 命令。

```powershell
& .\docs\agents\test\export_windows.ps1
$engine = '.\.godot_v4.8\Godot_v4.8-stable_win64_console.exe'
$game = (Resolve-Path 'dist/MarshHeros-v0.13/MarshHeros.exe').Path
foreach ($test in 'verify_board', 'verify_patrol') {
    & $engine --headless --main-pack $game --script (Resolve-Path "docs/agents/test/$test.gd").Path
    if ($LASTEXITCODE) { throw "$test failed" }
}
```
