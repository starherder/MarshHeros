# MarshHeros v0.15 · 可编辑地图

2026-12-24 · [分工记录](history.md) · [全图](../test/v0.15/map_overview.png) · [游戏开场](../test/v0.15/field.png) · [选中小兵](../test/v0.15/selected.png)

## 在 Godot 中改图

1. 用仓库自带的 Godot 4.8 打开 [工程](../../../game/project.godot)，等待资源导入。双击 [field.tscn](../../../game/terrain/field.tscn)，在 2D 视图中选中根节点 Field。若编辑器还开着旧版场景，先重新加载磁盘上的版本。
2. 在底部 TileMap 面板打开「地形」（Terrains），选择草地、森林或湖泊，使用连接模式绘制。相邻的图块会按共享角点自动匹配。保存场景，按 F5 开始游戏即可查看改动。
3. 仅草地可走。保留 64×64 格范围，避开[出生点和巡逻路线](../../../game/config/board.tres)。若要改变路线，同步调整棋盘配置。

## 数据与美术

- [field.tscn](../../../game/terrain/field.tscn) 的 TileMapLayer 保存全部 4096 格，不挂脚本。[棋盘](../../../game/scenes/demo.tscn)直接实例化该场景，[棋盘逻辑](../../../game/play/board.gd)读取格心和 TileData 的布尔属性 `walkable`。启动、返回和重新开始都不会覆盖已保存的地形。
- [field_tileset.tres](../../../game/terrain/field_tileset.tres) 可直接供其他 TileMapLayer 使用。[图集](../../../game/art/terrain/terrain.png)为 1728×768 像素，每格 64×64 像素。一个 Terrain 集按四角匹配，共 243 种中心与四角组合，另有 81 个纯地形变体。[绘图工具](../artist/terrain_atlas.py)复用旧版矢量画笔，按方向和端点逐像素校验 1296 条边。
- 保留原地图每格的地形类型和通行属性。树冠、花草、水波及岸线细节根据新图块重新铺设。旧四张分区图已移除。
- [旧布局](../test/terrain_v015.gd)保存在测试目录，用于迁移、旧版绘图和自动化回归。游戏运行、日常改图和导出均不调用[一次性迁移工具](migrate_field_v015.gd)。该工具只有显式传入 `-- --restore-v015` 时才会覆盖当前场景与 TileSet，恢复本次迁移的初始地图。

## 验收与发布

Windows 完整包为 `dist/MarshHeros-v0.15-win64.zip`，请解压整个目录后启动游戏。压缩包内 6 个文件已逐一对照发行目录校验 SHA-256，发行版 DLL 与工程中的 LimboAI 原生库一致。

Godot 4.8 无缓存首次导入、启动及场景重绘通过。主工程 11 份游戏脚本、5 份测试与导出脚本、1 份迁移脚本通过解析。桌面测试通过菜单、设置、音量、全屏、窗口、选择及返回检查。

源码和 Windows 内嵌资源均通过以下回归，具体命令见[测试清单](../test/filelist.md)。

- [场景与 Terrain](../test/verify_terrain.gd)在加入场景树前已加载全部 4096 格，森林、湖泊和草地补画后共享角点及通行正确。修改在棋盘初始化和副本保存重载后保留。助理独立核对全部 4225 个顶点。
- [棋盘](../test/verify_board.gd)逐格核对 1655 格草地、1830 格森林及 611 格湖泊，完成 31 步 WASD 输入检查。原按键设备设置保持不变。
- [巡逻](../test/verify_patrol.gd)覆盖 LimboAI 的两棵树、独立黑板、逐帧步进、折返、占格及重进复位。音频检查覆盖播放实例和音乐循环，未人工试听。

运行 `dist/MarshHeros-v0.15/MarshHeros.exe`，分发时保留整个目录，含 LimboAI 发行版 DLL 和四份许可证。[导出脚本](../test/export_windows.ps1)会核对 DLL。文件及产品版本均为 0.15.0.0。实测 Windows 发行程序无窗口启动，日志确认加载 field.tscn、field_tileset.tres 和 terrain.png，运行 60 帧后退出码为 0。内嵌资源复测沿用 [v0.14 的临时编辑器方法](work.v0.14.md)，改用本版 EXE 并增加 verify_terrain。
