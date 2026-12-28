@tool
extends BTAction

const Piece = preload("res://piece/soldier.gd")

@export var reverse: bool = false


func _tick(_delta: float) -> Status:
	var piece: Piece = agent as Piece
	var points: Array[Vector2i] = blackboard.get_var(&"points")
	var target: int = blackboard.get_var(&"target")
	var direction: int = blackboard.get_var(&"direction")
	if reverse:
		direction = -direction
		blackboard.set_var(&"direction", direction)
	target = posmod(target + direction, points.size())
	# 从路点出发第一步就受阻时，跳过脚下的路点。
	if reverse and piece.cell == points[target]:
		target = posmod(target + direction, points.size())
	blackboard.set_var(&"target", target)
	return SUCCESS
