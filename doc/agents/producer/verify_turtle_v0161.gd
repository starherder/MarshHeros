extends SceneTree
## 用原始属性完整打完一只乌龟。使用 --headless --fixed-fps 60 加速。

const Main = preload("res://main.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(240.0).timeout.connect(quit.bind(2))
	var board := Main.BOARD_SCENE.instantiate()
	root.add_child(board)
	var hero: CombatPiece = board.get_node("%Soldier")
	var turtle: CombatPiece = board.get_node("%Turtle")
	var cell: Vector2i = turtle.cell
	var hp: int = turtle.hp
	var hits: int = 0
	var pool: Node = turtle.get_node("%CombatFeedback/DamagePool")
	var slots: Array[Node] = pool.get_children()
	while hero.cell.x < cell.x or not hero.can_act():
		if hero.can_act():
			board._try_action(hero, Vector2i.RIGHT)
		await physics_frame
	while hp > 0:
		if hero.can_act():
			board._try_action(hero, Vector2i.DOWN)
		await physics_frame
		if turtle.cell != cell or turtle.can_act() or hero.hp != hero.stats.max_hp:
			push_error("乌龟移动、行动或小兵受伤")
			quit(1)
			return
		if turtle.hp == hp:
			continue
		hits += 1
		if turtle.hp != maxi(0, hp - 30) or pool.get_children() != slots:
			push_error("第 %d 次伤害或飘字池异常" % hits)
			quit(1)
			return
		hp = turtle.hp
	await create_timer(1.0).timeout
	var ok: bool = hits == 334 and not turtle.visible and not turtle.occupies(cell)
	print("[verify_turtle_v0161] ", "PASS" if ok else "FAIL", " hits=", hits,
			" hp=", hp, " slots=", slots.size(), " tweens=", get_processed_tweens().size())
	board.queue_free()
	await process_frame
	OS.delay_msec(250)
	quit(0 if ok else 1)
