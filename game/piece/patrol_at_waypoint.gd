@tool
extends BTCondition

const Piece = preload("res://piece/soldier.gd")


func _tick(_delta: float) -> Status:
	var piece: Piece = agent as Piece
	var points: Array[Vector2i] = blackboard.get_var(&"points")
	var target: int = blackboard.get_var(&"target")
	return SUCCESS if piece.cell == points[target] else FAILURE
