@tool
extends BTAction

const Piece = preload("res://piece/soldier.gd")


func _enter() -> void:
	var piece: Piece = agent as Piece
	blackboard.set_var(&"pause", piece.rules.patrol_pause_seconds)


func _tick(delta: float) -> Status:
	# 命中时 BTPlayer 会立即清零本次休息的剩余时间。
	var pause: float = blackboard.get_var(&"pause")
	pause = move_toward(pause, 0.0, delta)
	blackboard.set_var(&"pause", pause)
	return SUCCESS if is_zero_approx(pause) else RUNNING
