extends Node2D

const DURATION := 0.18
const CONTACT := Vector2(8.0, 0.0)
const SEGMENTS := 18

var _sweep: Tween

@onready var _wake: Line2D = $Wake
@onready var _edge: Line2D = $Edge
@onready var _core: Line2D = $Core
@onready var _trace: Line2D = $Trace
@onready var _shards: Node2D = $Shards


func play(direction: Vector2) -> void:
	if _sweep:
		_sweep.kill()
	rotation = direction.angle()
	_frame(0.0)
	show()
	_sweep = create_tween()
	_sweep.tween_method(_frame, 0.0, 1.0, DURATION)
	_sweep.tween_callback(hide)


func _frame(t: float) -> void:
	# 首帧已切过受击点。刀尖先探出，刀尾随后沿同一条弧线追上。
	var tip := lerpf(0.48, 1.0, smoothstep(0.0, 0.26, t))
	var tail := lerpf(-1.0, 0.96, smoothstep(0.10, 0.86, t))
	var blade := PackedVector2Array()
	for i in range(SEGMENTS + 1):
		var u := lerpf(tail, tip, float(i) / SEGMENTS)
		blade.append(CONTACT + Vector2(24, 30) * u - Vector2(10, -8) * u * u)
	_wake.points = blade
	_edge.points = blade
	_core.points = blade
	_trace.points = blade

	var light := 1.0 - smoothstep(0.20, 0.82, t)
	_wake.width = 14.0 * light
	_edge.width = 8.0 * light
	_core.width = 4.5 * light
	_trace.width = 1.8 * light
	_trace.position = Vector2(-7, 5) * (1.0 + t)
	# 碎芒从后移后的棋面向外散开，晚于刀锋消失。
	_shards.scale = Vector2.ONE * lerpf(0.34, 1.0, t * (2.0 - t))
	_shards.modulate.a = 1.0 - smoothstep(0.38, 1.0, t)
