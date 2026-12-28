extends "playthrough_v016.gd"
## 用真实开局和四向按键绕乌龟走一圈。桌面模式同时录制右向三连击。

var turtle: Piece
var frames: int = 0
var crop: Rect2i


func _initialize() -> void:
	_run.call_deferred()
	create_timer(250.0 if "--endurance" in OS.get_cmdline_user_args() else 30.0).timeout.connect(_timeout)


func _record() -> void:
	var image := root.get_texture().get_image()
	var path := "user://v0161/%03d.png" % frames
	_check(image.get_region(crop).save_png(path) == OK, "保存画面失败")
	frames += 1


func _strike(code: Key, count: int) -> void:
	var start_cell := player.cell
	var before := turtle.hp
	var remaining := before - count * player.stats.skill.damage(player.stats.attack, turtle.stats.defense)
	_key(code, true)
	while turtle.hp > remaining:
		await physics_frame
	_key(code, false)
	while not player.can_act():
		await physics_frame
	_check(turtle.hp == remaining and player.hp == player.stats.max_hp, "乌龟受伤或小兵血量异常")
	_check(turtle.cell == main.board.rules.turtle_spawn and player.cell == start_cell, "撞击改变了占格")
	_check((turtle.get_node("%Visual") as Node2D).position.is_zero_approx(), "受击未回到原位")
	print(OS.get_keycode_string(code), " x", count, "  ", before, " -> ", turtle.hp)


func _endurance() -> void:
	await _walk(KEY_D, turtle.cell + Vector2i.UP)
	_key(KEY_S, true)
	var hits := 0
	var previous := turtle.hp
	while turtle.hp > 0:
		await physics_frame
		if previous != turtle.hp:
			hits += 1
			_check(previous - turtle.hp == mini(previous, 30), "连续撞击的实际扣血不符")
			previous = turtle.hp
	_key(KEY_S, false)
	_check(hits == 334 and player.hp == player.stats.max_hp, "应连续击中 334 次且没有受到反击")
	while turtle.visible:
		await physics_frame
	await _walk(KEY_S, turtle.cell)
	print("Turtle KO hits=", hits, " occupied=", player.cell)


func _run() -> void:
	main = load("res://main.tscn").instantiate() as Main
	main.preferences.save_path = "user://practice_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	await process_frame
	await process_frame
	if not await _start():
		return
	turtle = main.board.get_node("%Turtle") as Piece
	var center := turtle.cell
	_check(turtle.hp == 9999 and not turtle.can_act(), "乌龟初始状态异常")
	var desktop := DisplayServer.get_name() != "headless"
	await _walk(KEY_S, Vector2i(player.cell.x, center.y))
	if desktop:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://v0161"))
		var pos := Vector2i(turtle.get_global_transform_with_canvas().origin)
		crop = Rect2i(pos - Vector2i(224, 120), Vector2i(352, 224))
		RenderingServer.frame_post_draw.connect(_record)
	await _walk(KEY_D, center + Vector2i.LEFT)
	await _strike(KEY_D, 3)
	for tick in 30:
		await physics_frame
	if desktop:
		RenderingServer.frame_post_draw.disconnect(_record)
		print(ProjectSettings.globalize_path("user://v0161/"), " frames=", frames)

	await _walk(KEY_W, center + Vector2i(-1, -1))
	await _walk(KEY_D, center + Vector2i.UP)
	await _strike(KEY_S, 1)
	await _walk(KEY_D, center + Vector2i(1, -1))
	await _walk(KEY_S, center + Vector2i.RIGHT)
	await _strike(KEY_A, 1)
	await _walk(KEY_S, center + Vector2i(1, 1))
	await _walk(KEY_A, center + Vector2i.DOWN)
	await _strike(KEY_W, 1)
	await _leave()
	if not await _start():
		return
	turtle = main.board.get_node("%Turtle") as Piece
	_check(turtle.hp == turtle.stats.max_hp and turtle.cell == center, "乌龟重开未复位")
	if "--endurance" in OS.get_cmdline_user_args():
		await _endurance()
	await _leave()
	await process_frame
	OS.delay_msec(250)
	await process_frame
	print("playthrough v0.161 ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
