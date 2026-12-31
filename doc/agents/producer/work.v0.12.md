# MarshHeros v0.12

2026-12-24 · [会话与分工](history.md) · [开场](../test/v0.12/field.png) · [选中小兵](../test/v0.12/selected.png)

运行 `dist/MarshHeros-v0.12/MarshHeros.exe`，点击「开始」。蓝色土匪在红色小兵右上方沿湖巡逻，无需选中。点击小兵后仍用 WASD 操作。返回菜单再开始，两枚棋子回到出生格。

## 配置与实现

- [棋盘配置](../../../game/config/board.tres) 的 `patrol_points` 依次为 (34,29)、(37,29)、(37,27)、(34,27)。从首点出发，首尾相接，每圈 10 步。相邻路点须同行或同列，路径为草地。每个拐角停留 `patrol_pause_seconds` 0.45 秒，单步共用 `step_seconds` 0.20 秒。
- [棋盘场景](../../../game/scenes/demo.tscn) 的 Bandit 实例复用小兵场景，独立棋面配色，译文键为 BANDIT。子节点 BehaviorTree 挂载[巡逻树](../../../game/bevtree/patrol_tree.gd)。选择器依次检查移动或等待、抵达路点后切换目标、前进一步、受阻折返。独立的 2D 脚步播放器复用原脚步声，随距离衰减。
- [棋盘](../../../game/play/board.gd) 按小兵、土匪的顺序处理移动申请。两者使用相同的[步进代码](../../../game/piece/piece.gd)，每次沿四向走一格，二次加速。移动期间保留起点和目标格，禁止穿过对方。碰撞层沿用第 1 层，掩码为空，森林和湖泊按 TileSet 的 walkable 属性禁行。

## 验收

Godot 4.8 通过 8 份游戏脚本解析、桌面菜单与设置检查、4096 格棋盘及 31 步小兵回归。巡逻测试覆盖完整一圈和下一圈起步、脚步、逐帧位移、拐角停留、占格折返与重进重置。Windows x86_64 发行程序无窗口启动退出码为 0，产品版本为 0.12.0.0，嵌入资源通过巡逻和棋盘回归。声音只检查播放实例，未人工试听。

测试命令见[测试清单](../test/filelist.md)。运行 [export_windows.ps1](../test/export_windows.ps1) 重建 Windows 版，分发时保留同目录许可证。
