class_name BoardRules
extends Resource

@export var map_size: Vector2i = Vector2i(64, 64)
@export var cell_size: int = 64
@export var spawn: Vector2i = Vector2i(33, 31)
@export var turtle_spawn: Vector2i = Vector2i(35, 32)
@export_range(0.01, 1.0, 0.01, "or_greater") var step_seconds: float = 0.20

@export_group("Patrol")
## 顺序相邻的路点（含首尾）须同行或同列，首点为土匪出生格。
@export var patrol_points: Array[Vector2i]
## 与土匪使用相同的路点规则，首点为流氓出生格。
@export var rogue_patrol_points: Array[Vector2i]
@export_range(0.0, 5.0, 0.05) var patrol_pause_seconds: float = 1.6

@export_group("Camera")
@export_range(0.0, 1.0, 0.01) var camera_drag_margin: float = 0.4
@export_range(0.1, 20.0, 0.1, "or_greater") var camera_smoothing_speed: float = 6.0
