# 《水浒群英》v0.1 棋盘交接

2026-12-23 · 2-程序

## 接入

- main 直接实例化 `res://scenes/demo.tscn`，根节点为 `Node2D`。棋盘在进入场景后调用一次 `Field.generate(rules.map_size, rules.cell_size)`，用 `map_to_local()` 将小兵放在出生格中心。
- 初始未选中，HUD 默认显示 `HINT_SELECT`。通过 `board.selection_changed.connect(_on_selection_changed)` 连接回调 `func _on_selection_changed(selected: bool) -> void`。仅在状态改变时发信号，选中显示 `HINT_MOVE`，取消后恢复 `HINT_SELECT`。
- 点击由 `_unhandled_input` 接收。HUD 按钮应拦截点击，覆盖地图的装饰控件应使用 `MOUSE_FILTER_IGNORE`。
- `res://config/board.tres` 已绑定到棋盘的 `rules`，类型为 `BoardRules`。地图 46 列 × 64 行，每格 64 px，出生格 (24, 31)，地图尺寸和格长须与地形配置保持一致。

## 行为

- 左键点小兵选中，点空地取消。使用项目的四个 `move_*` 动作。短按走一格，长按按最近按下且仍按住的方向连续走。每步以二次曲线渐快移动 0.20 秒，到达格心后速度归零，下一物理帧才能开始下一步。
- 移动途中短按并松开的方向不排队。取消选择或窗口失焦会清除输入，已开始的一步仍走完。失焦保留选中状态。
- 先检查地图边界，再读取目标格 `TileData` 的 `walkable`。空格和不可通行格均拒绝进入。每次成功起步播放一次 `res://audio/step.wav`。背景音乐由外层负责。
- 镜头初始对准小兵，限制在地图内。四边拖曳边距 `camera_drag_margin` 默认 0.4，平滑速度 `camera_smoothing_speed` 默认 6.0，均可在棋盘资源调整。

已核对地形、棋子和输入的源码接口。Godot 导入、运行和验收由制作人统一执行。
