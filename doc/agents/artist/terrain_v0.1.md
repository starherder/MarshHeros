# 水浒群英 v0.1 湖畔地形

2026-12-23 · 3-美术-场景

## 交付与接入

- `game/terrain/field.tscn` 根节点为 `Field`，类型为 `TileMapLayer`。挂载 `game/terrain/field.gd`。
- 由棋盘在初始化时调用一次 `generate(size: Vector2i, cell_size: int) -> void`，参数为 `Vector2i(46, 64)` 和 `64`。生成后使用 `get_cell_tile_data(cell)`，非空时读取布尔值 `get_custom_data(&"walkable")`。地图左上格是 (0, 0)，出生格 (24, 31) 的本地中心是 (1568, 2016)。
- `game/config/terrain.gd` 包含图集顺序、格宽和布局。点号标记草地，T 标记林地，波浪号标记水域。只有草地可走。树影、树冠、碎石和浅滩会跨格，移动以格子属性为准。
- `game/art/terrain/{nw,ne,sw,se}.png` 按西北、东北、西南、东南排列，每张 1472 × 2048，包含 23 × 32 格。连续画面按实际位置切分，图集没有留白。地形不控制相机、棋子或声音。

## 重绘与检查

[首屏预览](terrain_spawn.png) 和 [全图缩览](terrain_overview.png) 由 [绘制脚本](terrain_build.py) 离线生成，不含棋子及 UI。在配有 NumPy、Pillow 和 skia-python 的 Python 环境中运行脚本即可根据布局重绘。美术细节按世界坐标分布，矢量细节两倍采样后缩小，再切分图集。

- 共 2944 格，1268 格草地均可从出生格四向到达，1266 格林地和 410 格湖面禁行。最外圈全部是林地，出生点周围 5 × 5 格全是草地。
- 已检查地形底图的全部格心分类。按脚本的分区和格坐标拼回图集，出生点居中的 1280 × 720 裁图以及全图缩览均与预览逐像素一致。
- 本会话未启动 Godot。由制作人统一导入最终图集、检查场景实例化与移动。
