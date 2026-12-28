extends SceneTree
## 从出生点用鼠标和物理键事件实战。只观察游戏状态，不摆放棋子、不调用战斗接口。

const Main = preload("res://main.gd")
const Piece = preload("res://piece/soldier.gd")

var main: Main
var player: Piece
var bandit: Piece
var rogue: Piece
var failed: bool = false


func _initialize() -> void:
	_run.call_deferred()
	create_timer(50.0).timeout.connect(_timeout)


func _timeout() -> void:
	push_error("实战超时，检查路线、选中状态和战斗时序")
	quit(2)


func _check(ok: bool, reason: String) -> void:
	if not ok:
		failed = true
		push_error(reason)


func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	if code == KEY_ESCAPE:
		event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _click(point: Vector2) -> void:
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = root.get_final_transform() * point
		event.global_position = event.position
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()


func _start() -> bool:
	var start := main.get_node("%Start") as Button
	_click(start.get_global_rect().get_center())
	await physics_frame
	if main.board == null:
		push_error("未能通过开始按钮进入棋盘")
		quit(1)
		return false
	player = main.board.get_node("%Soldier") as Piece
	bandit = main.board.get_node("%Bandit") as Piece
	rogue = main.board.get_node("%Rogue") as Piece
	_click(player.get_global_transform_with_canvas().origin)
	_check(main.board._selected, "无法选中小兵")
	for piece: Piece in [player, bandit, rogue]:
		_check(piece.hp == piece.stats.max_hp, "开局血量异常")
	return true


func _walk(code: Key, goal: Vector2i) -> void:
	_key(code, true)
	while player.cell != goal:
		await physics_frame
	_key(code, false)
	while player.progress < 1.0:
		await physics_frame


func _leave() -> void:
	_key(KEY_ESCAPE, true)
	_key(KEY_ESCAPE, false)
	await process_frame
	_check(main.board == null and main.menu.visible, "Esc 应返回菜单")


func _fight(enemy: Piece, offset: Vector2i, code: Key, stop_after_hit: bool) -> void:
	while enemy.cell != player.cell + offset or enemy.progress < 1.0:
		await physics_frame
	var before: int = player.hp
	var previous: int = enemy.hp
	var hits: int = 0
	_key(code, true)
	while enemy.hp > 0:
		await physics_frame
		if previous == enemy.hp:
			continue
		hits += 1
		previous = enemy.hp
		if stop_after_hit:
			break
		if hits == 1 and DisplayServer.get_name() != "headless":
			# 取首击回弹时的画面，便于核对血条、伤害字与其他棋子的相对位置。
			for tick in 4:
				await physics_frame
			await RenderingServer.frame_post_draw
			var path := "user://v016_%s.png" % enemy.name
			_check(root.get_texture().get_image().save_png(path) == OK, "保存命中画面失败")
			print(ProjectSettings.globalize_path(path))
	_key(code, false)
	if not stop_after_hit:
		_check(player.hp > 0 and player.hp < before, "长按交战时双方应能互相攻击")
		while enemy.visible:
			await physics_frame
	print(enemy.name, " hits=", hits, " enemy_hp=", enemy.hp, " player_hp=", player.hp)


func _run() -> void:
	main = load("res://main.tscn").instantiate() as Main
	main.preferences.save_path = "user://playthrough_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	await process_frame
	await process_frame
	if not await _start():
		return
	await _walk(KEY_W, Vector2i(33, 30))
	await _walk(KEY_D, Vector2i(34, 30))
	await _fight(bandit, Vector2i.UP, KEY_W, false)
	_check(rogue.hp == rogue.stats.max_hp, "未交战的流氓不应扣血")
	await _walk(KEY_S, Vector2i(34, 32))
	await _walk(KEY_A, Vector2i(31, 32))
	await _fight(rogue, Vector2i.LEFT, KEY_A, false)
	await _leave()
	if not await _start():
		return
	await _walk(KEY_W, Vector2i(33, 29))
	await _fight(bandit, Vector2i.RIGHT, KEY_D, true)
	while player.visible:
		await physics_frame
	_check(player.hp == 0 and not main.board._selected and main.hint.text == "HINT_DEAD",
			"停手后应被持续反击，阵亡时应取消选中并显示返回提示")
	await _leave()
	# 固定帧率加速时，音频混音线程仍按实际时间释放播放实例。
	await process_frame
	OS.delay_msec(250)
	await process_frame
	print("playthrough v0.16 ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
