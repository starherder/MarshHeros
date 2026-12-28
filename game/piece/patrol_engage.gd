@tool
extends BTAction

const Piece = preload("res://piece/soldier.gd")


func _tick(_delta: float) -> Status:
	var piece: Piece = agent as Piece
	# 等走格、锁定、受击或后摇结束，避免把预订的终点当成已抵达的路点。
	if not piece.can_act():
		return RUNNING
	if not blackboard.get_var(&"engaged"):
		return FAILURE
	var player: Piece = blackboard.get_var(&"player")
	var approach: Callable = blackboard.get_var(&"approach")
	if player.hp > 0:
		approach.call(player.cell)
		return SUCCESS

	# 追击可能已经离开原路线，先绕障回到原目标路点再恢复直线巡逻。
	var points: Array[Vector2i] = blackboard.get_var(&"points")
	var target: int = blackboard.get_var(&"target")
	if piece.cell != points[target]:
		approach.call(points[target])
		return SUCCESS
	blackboard.set_var(&"engaged", false)
	return FAILURE
