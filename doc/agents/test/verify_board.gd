extends SceneTree
## 从仓库根目录运行（需已导入资源）：
## godot --headless --path game --script ../docs/agents/test/verify_board.gd

const Board = preload("res://play/board.gd")
const Terrain = preload("terrain_v015.gd")
const SIZE := Vector2i(64, 64)
const CELL := 64
const SPAWN := Vector2i(33, 31)
const TURTLE_SPAWN := Vector2i(35, 32)
const STEP_SECONDS := 0.20
const DIRECTIONS := {
	KEY_W: Vector2i.UP, KEY_A: Vector2i.LEFT,
	KEY_S: Vector2i.DOWN, KEY_D: Vector2i.RIGHT,
}

var board: Board
var field: TileMapLayer
var soldier: CharacterBody2D
var step: AudioStreamPlayer
var music: AudioStreamPlayer
var hint: Label
var last_step: AudioStreamPlayback
var expected_cell := SPAWN
var steps := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# 场景加载或协程意外中断也必须结束进程。
	create_timer(30.0, true, false, true).timeout.connect(_timeout)
	var completed: bool = await _test_game()
	if not completed or failures > 0:
		printerr("[verify_board] FAIL，已完成 %d 步" % steps)
		quit(1)
		return
	print("[verify_board] PASS，%d 格，%d 步，已返回主菜单" % [SIZE.x * SIZE.y, steps])
	quit(0)


func _timeout() -> void:
	printerr("[verify_board] FAIL，超时或脚本中断，已完成 %d 步" % steps)
	quit(2)


func _check(ok: bool, message: String) -> bool:
	if not ok:
		failures += 1
		if failures <= 10:
			printerr("[verify_board] FAIL ", message)
	return ok


func _test_game() -> bool:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	if not _check(change_scene_to_file(path) == OK, "加载主场景 " + path):
		return false
	await scene_changed
	var main := current_scene
	var menu := main.get_node_or_null("%Menu") as Control
	var hud := main.get_node_or_null("%HUD") as Control
	var start := main.get_node_or_null("%Start") as Button
	var back := main.get_node_or_null("%Back") as Button
	music = main.get_node_or_null("%Music") as AudioStreamPlayer
	hint = main.get_node_or_null("%Hint") as Label
	if not _check(menu and hud and start and back and music and hint, "主菜单或 HUD 节点缺失"):
		return false
	_check(menu.is_visible_in_tree() and not hud.visible and main.get("board") == null, "初始菜单")
	_check(not music.playing, "主菜单不应播放场景音乐")
	if not _check(start.is_visible_in_tree() and not start.disabled, "开始按钮不可用"):
		return false
	start.pressed.emit()
	await process_frame
	board = main.get("board") as Board
	if not _check(is_instance_valid(board) and board.is_inside_tree(), "开始后没有棋盘"):
		return false
	_check(not menu.visible and hud.is_visible_in_tree(), "进入棋盘应隐藏菜单并显示 HUD")
	field = board.get_node_or_null("%Field") as TileMapLayer
	soldier = board.get_node_or_null("%Soldier") as CharacterBody2D
	step = board.get_node_or_null("%Step") as AudioStreamPlayer
	if not _check(field and field.tile_set and soldier and step and board.rules, "棋盘节点或资源缺失"):
		return false
	_check_audio()
	if not _check_map():
		return false
	await physics_frame
	var controls_ok: bool = await _test_controls()
	last_step = null
	_check(music.playing, "棋盘内 BGM 意外停止")
	if not _check(back.is_visible_in_tree() and not back.disabled, "返回按钮不可用"):
		return false
	back.pressed.emit()
	# queue_free 在帧末执行。
	await process_frame
	await process_frame
	_check(main.get("board") == null and not is_instance_valid(board), "返回后棋盘未释放")
	_check(menu.is_visible_in_tree() and start.is_visible_in_tree() and not hud.visible, "未恢复主菜单")
	_check(not music.playing, "返回主菜单后 BGM 未停止")
	# 让音频线程有时间释放刚停止的 WAV 播放实例，再结束测试进程。
	await create_timer(0.25).timeout
	return controls_ok


func _check_audio() -> void:
	var foot := step.stream as AudioStreamWAV
	_check(foot and foot.resource_path == "res://audio/step.wav" and foot.get_length() > 0.0
			and foot.loop_mode == AudioStreamWAV.LOOP_DISABLED and not step.playing, "脚步音源或初始状态")
	var bgm := music.stream as AudioStreamWAV
	if not _check(bgm and bgm.resource_path == "res://audio/field.wav" and music.playing, "进入棋盘未播放 field.wav"):
		return
	if not _check(bgm.loop_mode == AudioStreamWAV.LOOP_FORWARD and bgm.loop_begin == 0
			and bgm.get_length() > 1.0, "BGM 应从头正向循环"):
		return
	# 用同一导入资源独立混音，跨过曲尾，不依赖声卡或等待整首曲子。
	var probe := bgm.instantiate_playback()
	probe.start(bgm.get_length() - 0.10)
	var frames := roundi(AudioServer.get_mix_rate() * 0.20)
	var mixed := probe.mix_audio(1.0, frames)
	var position := probe.get_playback_position()
	_check(mixed.size() == frames and probe.is_playing() and absf(position - 0.10) < 0.03,
			"BGM 跨越曲尾后预期约 0.10 秒，实际 %.3f 秒" % position)
	probe.stop()


func _center(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * CELL


func _check_map() -> bool:
	var rules := board.rules
	if not _check(rules.map_size == SIZE and rules.cell_size == CELL and Terrain.LAYOUT.size() == SIZE.y
			and field.tile_set.tile_size == Vector2i.ONE * CELL, "地图应为 64×64，每格 64×64"):
		return false
	if not _check(rules.spawn == SPAWN and is_equal_approx(rules.step_seconds, STEP_SECONDS)
			and board._soldier.cell == SPAWN and soldier.position == _center(SPAWN), "出生格、格心或步时错误"):
		return false
	var turtle := board._turtle
	if not _check(turtle and turtle == board.get_node_or_null("%Turtle") and rules.turtle_spawn == TURTLE_SPAWN
			and turtle.cell == TURTLE_SPAWN and turtle.position == _center(TURTLE_SPAWN)
			and turtle.occupies(TURTLE_SPAWN) and board._occupant(TURTLE_SPAWN) == turtle, "乌龟出生与占格"):
		return false
	_check(field.get_used_cells().size() == SIZE.x * SIZE.y, "实际铺设格数错误")
	var counts := {".": 0, "T": 0, "~": 0}
	var errors_before := failures
	for y in range(SIZE.y):
		var row: String = Terrain.LAYOUT[y]
		if not _check(row.length() == SIZE.x, "地形行宽错误 y=%d" % y):
			return false
		for x in range(SIZE.x):
			var cell := Vector2i(x, y)
			var kind := row[x]
			if not _check(counts.has(kind), "未知地形 %s %s" % [cell, kind]):
				return false
			counts[kind] += 1
			var tile := field.get_cell_tile_data(cell)
			var walkable := kind == "."
			_check(tile and tile.get_custom_data(&"walkable") == walkable
					and board._can_enter(cell) == walkable and field.map_to_local(cell) == _center(cell),
					"地形、通行或格心错误 %s %s" % [cell, kind])
			if x == 0 or y == 0 or x == SIZE.x - 1 or y == SIZE.y - 1:
				_check(kind == "T", "边缘缺少森林 %s" % cell)
			if kind == "~":
				_check(x * 2 >= SIZE.x, "湖泊应在右侧 %s" % cell)
	for outside in [Vector2i(-1, 0), Vector2i(0, -1), Vector2i(SIZE.x, 0), Vector2i(0, SIZE.y)]:
		_check(not board._can_enter(outside), "越界可走 %s" % outside)
	_check(counts["T"] > 0 and counts["~"] > 0 and board._can_enter(SPAWN), "缺少森林、湖泊或出生格不可走")
	print("[verify_board] 草地 %d，森林 %d，湖泊 %d" % [counts["."], counts["T"], counts["~"]])
	return failures == errors_before


func _click(offset: Vector2, selected: bool) -> void:
	# 将棋子局部坐标换算到窗口，包含 Camera2D 和窗口拉伸。
	var point := root.get_final_transform() * (soldier.get_global_transform_with_canvas() * offset)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.global_position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
	_check_selection(selected)


func _check_selection(selected: bool) -> void:
	var pointer := soldier.get_node_or_null("Pointer") as CanvasItem
	var text := "HINT_MOVE" if selected else "HINT_SELECT"
	_check(board._selected == selected and pointer and pointer.visible == selected and hint.text == text,
			"棋盘、选中标记与 HUD 应同步，预期 selected=%s" % selected)


func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _stationary(reason: String) -> bool:
	for tick in range(ceili(STEP_SECONDS * Engine.physics_ticks_per_second) + 1):
		await physics_frame
		if not _check(board._soldier.cell == expected_cell and soldier.position == _center(expected_cell)
				and soldier.velocity == Vector2.ZERO and (not step.playing or step.get_stream_playback() == last_step),
				"%s：%s 应静止且无新脚步，第 %d 帧" % [reason, expected_cell, tick + 1]):
			return false
	return true


func _one_step(code: Key) -> bool:
	var direction: Vector2i = DIRECTIONS[code]
	var origin := _center(expected_cell)
	var target := expected_cell + direction
	var label := "%s %s → %s" % [OS.get_keycode_string(code), expected_cell, target]
	var ticks := STEP_SECONDS * Engine.physics_ticks_per_second
	var previous := 0.0
	# physics_frame 在节点处理之前发出。每次 await 后观察上一个完整物理帧。
	for tick in range(1, ceili(ticks) + 2):
		await physics_frame
		if tick == 1:
			if direction == Vector2i.DOWN and not _check(is_zero_approx(
					(soldier.get_node("%Pointer") as Node2D).rotation), "向下走时选中箭头应保持在上方"):
				return false
			if not _check(step.playing and step.get_stream_playback() != last_step, label + " 起步未播放新脚步"):
				return false
			last_step = step.get_stream_playback()
		elif step.playing and step.get_stream_playback() != last_step:
			return _check(false, label + " 同一步内重复播放脚步")
		var offset := soldier.position - origin
		var distance := offset.dot(Vector2(direction))
		var t := minf(tick / ticks, 1.0)
		if not _check(distance >= previous and absf(distance - CELL * t * t) < 0.1
				and offset == Vector2(direction) * distance, "%s 第 %d 帧渐快位移异常 %s" % [label, tick, offset]):
			return false
		previous = distance
		if board._soldier.progress >= 1.0:
			if not _check(tick >= ceili(ticks) and board._soldier.cell == target
					and soldier.position == _center(target) and soldier.velocity == Vector2.ZERO, label + " 落点或速度错误"):
				return false
			expected_cell = target
			steps += 1
			return true
	return _check(false, label + " 移动超时")


func _move(code: Key, count: int) -> bool:
	_key(code, true)
	# 短按在两次物理更新之间完成；长按只发一次按下，直到走完指定格数。
	if count == 1:
		_key(code, false)
	for index in range(count):
		if not await _one_step(code):
			_key(code, false)
			return false
	if count > 1:
		_key(code, false)
	return await _stationary(OS.get_keycode_string(code) + " 松键后")


func _blocked(kind: String) -> bool:
	# 从当前格沿四向查找最近的直达岸边或林边，最后一步专测禁行。
	var code: Key = KEY_NONE
	var count := maxi(SIZE.x, SIZE.y)
	for key in DIRECTIONS:
		var direction: Vector2i = DIRECTIONS[key]
		for distance in range(count):
			var cell := expected_cell + direction * (distance + 1)
			if not Rect2i(Vector2i.ZERO, SIZE).has_point(cell):
				break
			var terrain: String = Terrain.LAYOUT[cell.y][cell.x]
			if terrain == kind:
				code = key
				count = distance
			if terrain != ".":
				break
	if not _check(code != KEY_NONE, "从 %s 未找到直达的禁行地形 %s" % [expected_cell, kind]):
		return false
	if count > 0 and not await _move(code, count):
		return false
	_check_selection(true)
	_key(code, true)
	var stopped := await _stationary("尝试进入 " + kind)
	_key(code, false)
	return stopped


func _test_controls() -> bool:
	_check_selection(false)
	_key(KEY_W, true)
	var idle := await _stationary("未选中按 W")
	_key(KEY_W, false)
	if not idle:
		return false
	_click(Vector2.ZERO, true)
	_click(Vector2.RIGHT * CELL, false)
	_key(KEY_D, true)
	_key(KEY_D, false)
	if not await _stationary("取消选择后按 D"):
		return false
	_click(Vector2.ZERO, true)
	for count in [1, 2]:
		for code in DIRECTIONS:
			if not await _move(code, count):
				return false
		if not _check(expected_cell == SPAWN, "四向移动后应回到出生格"):
			return false
	if not await _blocked("~"):
		return false
	return await _blocked("T")
