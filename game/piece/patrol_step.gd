@tool
extends BTAction

const Piece = preload("res://piece/soldier.gd")


func _tick(_delta: float) -> Status:
	var piece: Piece = agent as Piece
	var points: Array[Vector2i] = blackboard.get_var(&"points")
	var target: int = blackboard.get_var(&"target")
	var try_step: Callable = blackboard.get_var(&"try_step")
	# 只申请一步，下一帧从树首等待步进完成。
	return SUCCESS if try_step.call((points[target] - piece.cell).sign()) else FAILURE
