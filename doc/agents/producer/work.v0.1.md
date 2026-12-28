# 《水浒群英》v0.1 · 测试开发环境

本版完成从菜单进入梁山泊、选中小兵并在草地上逐格走动的流程。项目仍处于环境验证阶段。分工记录见 [history.md](history.md)。

## 运行

- Windows 版位于 `dist/MarshHeros-v0.1/MarshHeros.exe`，发布时一起保留目录下的许可文件。
- 开发时使用仓库自带 Godot 4.8 打开 [project.godot](../../../game/project.godot)，等待导入结束后按 F5。
- 点击「设置」可切换全屏和音量。点击「完成」或按 Esc 回到主菜单，偏好保存在 `user://preferences.cfg`。
- 点击「开始」进入梁山泊。鼠标左键选中小兵，W、A、S、D 分别向上、左、下、右移动。短按走一格，长按连续走，单步 0.20 秒。点击空地取消选择。按 Esc 或点「返回主界面」离开地图，再次开始时重置位置。

## 配置与美术

| 内容 | 文件 |
| --- | --- |
| 地图、相机、移动时间与出生点 | [board.tres](../../../game/config/board.tres) |
| 草地、森林与湖泊的格子分布 | 当时通过 `terrain.gd` 与 [terrain_build.py](../artist/terrain_build.py) 生成。现版见 [v0.15 改图说明](work.v0.15.md) |
| 默认窗口与音量 | [preferences.tres](../../../game/config/preferences.tres) |
| 中文译文 | [zh.po](../../../game/config/zh.po) |

地图按宽 × 高解读为 46 列、64 行，共 2944 格，实际尺寸 2944 × 4096 像素。地图使用静态 TileMapLayer。棋子在碰撞层 1，掩码为空，移动由格子可通行属性判定。

标题和按钮使用 [Ma Shan Zheng](https://github.com/googlefonts/mashanzheng) 的 Google Fonts 字形子集，许可见 [OFL.txt](../../../game/art/OFL.txt)。其余文字采用系统楷体并设中文回退。山水背景、地图、棋子、按钮和音频均在本项目中制作。

## 验收与构建

Godot 4.8 stable 在 Windows 上完成脚本检查、桌面渲染和交互回归。窗口及全屏下均能点击小兵，打开设置后音量为零时静音，调回 37% 恢复，关闭设置后能从独立测试文件读回全屏和音量。已复核 [主菜单](../test/menu.png)、[设置](../test/settings.png)、[棋盘](../test/field.png) 和 [选中状态](../test/selected.png)。

棋盘测试逐格核验 1268 格草地、1266 格森林、410 格湖泊，通过 29 步输入验证四向移动、渐快曲线、禁行与返回。背景音乐通过曲尾混音和循环检查，脚步验证每步播放实例。Windows 发行版在本机正常启动，设备以 WASAPI 立体声 48 kHz 初始化，嵌入资源包再次通过棋盘测试。没有人工试听。

在仓库根目录用 PowerShell 执行以下命令。桌面测试短暂切换全屏并更新截图。导出需要已安装 4.8.stable Windows x86_64 模板。

```powershell
$engine = '.\.godot_v4.8\Godot_v4.8-stable_win64_console.exe'
& $engine --headless --path game --import
& $engine --headless --path game --script ../docs/agents/test/verify_board.gd
& $engine --path game --audio-driver Dummy --script ../docs/agents/test/verify_menu.gd
& .\docs\agents\test\export_windows.ps1
& $engine --headless --main-pack (Resolve-Path dist/MarshHeros-v0.1/MarshHeros.exe).Path --script (Resolve-Path docs/agents/test/verify_board.gd).Path
```
