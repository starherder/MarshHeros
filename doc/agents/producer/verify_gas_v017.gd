extends SceneTree
## 在攻击、移动和被锁定途中流血致死，确认不会卡住下一次行动。

const Main = preload("res://main.gd")
const Board = preload("res://play/board.gd")
const SLASH: ImpactSkill = preload("res://config/skill_slash.tres")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(10.0).timeout.connect(quit.bind(2))
	for mode: String in ["attack", "move", "target"]:
		var board: Board = Main.BOARD_SCENE.instantiate() as Board
		root.add_child(board)
		var hero: CombatPiece = board._soldier
		var turtle: CombatPiece = board._turtle
		var origin: Vector2i = turtle.cell + Vector2i.UP
		hero.place(origin, board._field.map_to_local(origin))
		await physics_frame
		var victim: CombatPiece = turtle if mode == "target" else hero
		var source: CombatPiece = hero if victim == turtle else board._rogue
		victim.hp = SLASH.damage(source.stats.attack, victim.stats.defense) + 1
		victim._abilities.receive(source, SLASH)
		if victim.hp != 1 or not victim.is_bleeding():
			push_error("未通过 GameplayEffect 施加流血")
			quit(1)
			return
		for tick in 57:
			await physics_frame
		var direction: Vector2i = Vector2i.LEFT if mode == "move" else Vector2i.DOWN
		if not board._try_action(hero, direction):
			push_error("无法启动场景 " + mode)
			quit(1)
			return
		for tick in 5:
			await physics_frame
		if victim.hp != 0 or victim.is_bleeding() or victim.occupies(origin) or victim.occupies(victim.cell):
			push_error("流血致死后占格或效果残留 " + mode)
			quit(1)
			return
		for tick in 60:
			await physics_frame
		if (victim.visible or turtle._reserved or hero._target or hero._area.monitoring
				or (victim == turtle and not hero.can_act())
				or (victim == hero and turtle.hp != turtle.stats.max_hp)):
			push_error("死亡没有解除预订或取消未命中攻击 " + mode)
			quit(1)
			return
		board.queue_free()
		await process_frame
	OS.delay_msec(250)
	print("[verify_gas_v017] PASS")
	quit()
