# MarshHeros v0.11

2026-12-24 · [任务分配](history.md) · [主菜单](../test/v0.11/menu.png) · [棋盘](../test/v0.11/field.png) · [全图](../artist/terrain_overview.png)

Windows 运行 `dist/MarshHeros-v0.11/MarshHeros.exe`。保留同目录的两份许可证。v0.1 的发布目录和实机截图保留。游戏更名后 Godot 使用 MarshHeros 的用户目录，旧版全屏和音量设置未迁移。

## 版本改动

- `game/main.tscn`、`main.gd`、`config/zh.po` 使用深青纯色背景、居中标题和原有按钮，去除印章。旧山水画源文件保留，发行包排除该资源。
- `game/project.godot`、`game/export_presets.cfg`、`docs/agents/test/export_windows.ps1` 同步游戏名、版本和输出路径。
- `game/config/board.tres`、`board_rules.gd`、`terrain.gd` 将地图扩为 64×64 格，每格 64×64 像素。左右各增加 9 列，出生格从 (24, 31) 移到 (33, 31)。1655 格草地全部连通，1830 格森林和 611 格湖泊禁行。
- [地形脚本](../artist/terrain_build.py) 按新布局重绘 `game/art/terrain/` 下的 nw、ne、sw、se 四张 2048×2048 图集，并更新全图和出生区预览。棋子、操作、音乐、脚步及相机规则沿用 v0.1。

## 验收

Godot 4.8 通过游戏脚本解析和[桌面测试](../test/verify_menu.gd)，覆盖标题、逐像素纯色背景检查、音量和全屏保存、选中与返回。运行 [Windows 导出脚本](../test/export_windows.ps1) 后，程序无窗口启动成功，产品名为 MarshHeros，文件版本为 0.11.0.0。源码和发行包的[棋盘测试](../test/verify_board.gd) 均通过 4096 格检查和 31 步移动。音频沿用脚本检查，未人工试听。
