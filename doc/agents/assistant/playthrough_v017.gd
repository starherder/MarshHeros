extends "playthrough_v016.gd"
## 开局实战。走到乌龟左侧，长按打出两招，停手观察流血，再重开。

var turtle: Piece
var impacts: int = 0
var slashes: int = 0
var recording_frame: int = 0
var crop: Rect2i


func _record() -> void:
	var frame := root.get_texture().get_image().get_region(crop)
	var path := "user://v017/%03d.png" % recording_frame
	_check(frame.save_png(path) == OK, "保存画面失败")
	recording_frame += 1


func _on_hit(attacker: Piece, damage: int) -> void:
	_check(attacker == player, "乌龟遭到其他棋子攻击")
	if damage == 30:
		impacts += 1
	elif damage == 24:
		slashes += 1
	else:
		_check(false, "异常直接伤害 %d" % damage)
	print("hit ", recording_frame, " damage=", damage, " hp=", turtle.hp)


func _run() -> void:
	main = load("res://main.tscn").instantiate() as Main
	main.preferences.save_path = "user://dual_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	await process_frame
	await process_frame
	if not await _start():
		return
	turtle = main.board.get_node("%Turtle") as Piece
	turtle.hit_received.connect(_on_hit)
	var center := turtle.cell
	await _walk(KEY_S, Vector2i(player.cell.x, center.y))
	var desktop := DisplayServer.get_name() != "headless"
	if desktop:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://v017"))
		var pos := Vector2i(turtle.get_global_transform_with_canvas().origin)
		crop = Rect2i(pos - Vector2i(216, 125), Vector2i(352, 224))
		RenderingServer.frame_post_draw.connect(_record)
	await _walk(KEY_D, center + Vector2i.LEFT)
	# 固定随机序列以便复现录屏，保留两招的实际配置和游戏选招逻辑。
	seed(19)
	_key(KEY_D, true)
	while impacts + slashes < 2:
		await physics_frame
	_key(KEY_D, false)
	_check(impacts == 1 and slashes == 1 and turtle.hp == 9945, "应先撞击再挥砍")
	_check(turtle.is_bleeding() and not player.is_bleeding(), "流血归属不符")
	var hp := turtle.hp
	var ticks := 0
	var last_tick := 0
	var visual := turtle.get_node("%Visual") as Node2D
	var material := visual.material as ShaderMaterial
	var low := 1.0
	var high := 0.0
	for i in 215:
		await physics_frame
		if turtle.is_bleeding():
			var glow: float = material.get_shader_parameter(&"bleed")
			low = minf(low, glow)
			high = maxf(high, glow)
		if hp != turtle.hp:
			_check(hp - turtle.hp == 2, "停手后每跳应扣 2 点")
			_check(i == 59 if ticks == 0 else i - last_tick == 60, "流血间隔应为一秒")
			hp = turtle.hp
			last_tick = i
			ticks += 1
			print("bleed ", recording_frame, " hp=", hp)
	_check(ticks == 3 and not turtle.is_bleeding(), "流血应在三跳后结束")
	_check(high - low > 0.5 and is_zero_approx(material.get_shader_parameter(&"bleed")),
			"红光应脉动并在流血结束后消失")
	_check(turtle.cell == center and player.cell == center + Vector2i.LEFT, "战斗改变占格")
	_check(player.hp == player.stats.max_hp and not turtle.can_act(), "乌龟不应还手")
	if desktop:
		RenderingServer.frame_post_draw.disconnect(_record)
		print(ProjectSettings.globalize_path("user://v017/"), " frames=", recording_frame)
	print("impact=", impacts, " slash=", slashes, " glow=", low, "..", high)
	await _leave()
	if not await _start():
		return
	turtle = main.board.get_node("%Turtle") as Piece
	_check(turtle.hp == 9999 and not turtle.is_bleeding(), "重开应重置生命与流血")
	await _leave()
	await process_frame
	OS.delay_msec(250)
	await process_frame
	print("playthrough v0.17 ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
