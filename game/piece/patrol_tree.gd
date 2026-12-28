extends BTPlayer

const Piece = preload("res://piece/soldier.gd")


func setup(piece: Piece, player: Piece, points: Array[Vector2i], try_step: Callable,
		approach: Callable) -> void:
	blackboard.set_var(&"points", points)
	blackboard.set_var(&"try_step", try_step)
	blackboard.set_var(&"player", player)
	blackboard.set_var(&"approach", approach)
	piece.hit_received.connect(_on_hit_received)
	piece.died.connect(_on_died)


func _on_hit_received(attacker: Piece, _damage: int) -> void:
	if attacker == blackboard.get_var(&"player"):
		blackboard.set_var(&"engaged", true)
		blackboard.set_var(&"pause", 0.0)


func _on_died() -> void:
	active = false
