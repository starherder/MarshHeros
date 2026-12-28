extends SceneTree
## godot --headless --path game --script ../docs/agents/test/verify_patrol.gd

const Main = preload("res://main.gd")
const Board = preload("res://play/board.gd")
const Piece = preload("res://piece/soldier.gd")
const POINTS: Array[Vector2i] = [
	Vector2i(34, 29), Vector2i(37, 29), Vector2i(37, 27), Vector2i(34, 27),
]
const ROGUE_POINTS: Array[Vector2i] = [
	Vector2i(30, 32), Vector2i(30, 34), Vector2i(26, 34), Vector2i(26, 32),
]
const STEP := 0.20
const PAUSE := 1.60

var board: Board
var bandit: Piece
var rogue: Piece
var updates := Vector2i.ZERO


class Track:
	var piece: Piece
	var sound: AudioStreamPlayer2D
	var last_step: AudioStreamPlayback
	var turns: Array[Vector2i]
	var start: Vector2i
	var pause := true
	var idle := 0
	var moving := 0

	func _init(actor: Piece, player: AudioStreamPlayer2D, route: Array[Vector2i]) -> void:
		piece = actor
		sound = player
		start = actor.cell
		turns = route


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(40.0, true, false, true).timeout.connect(_timeout)
	var passed: bool = await _test()
	await create_timer(0.25).timeout
	print("[verify_patrol] ", "PASS" if passed else "FAIL")
	quit(0 if passed else 1)


func _timeout() -> void:
	printerr("[verify_patrol] 超时或脚本中断")
	quit(2)


func _fail(message: String) -> bool:
	printerr("[verify_patrol] ", message)
	return false


func _on_updated(_status: int, index: int) -> void:
	updates[index] += 1


func _piece_ready(piece: Piece, title: String, first: Vector2i, behavior: BTPlayer, audio: String) -> bool:
	var sound := board.get_node_or_null(audio) as AudioStreamPlayer2D
	if not piece or not behavior or behavior.get_parent() != piece or not sound or sound.get_parent() != piece:
		return _fail(title + "、行为树或独立脚步节点缺失")
	var instance := behavior.get_bt_instance()
	if (not behavior.active or behavior.update_mode != BTPlayer.MANUAL or not behavior.behavior_tree
			or not instance or not instance.is_instance_valid() or instance.get_agent() != piece
			or not behavior.blackboard or instance.get_blackboard() != behavior.blackboard):
		return _fail(title + "的 LimboAI 实例、代理、黑板或手动更新模式错误")
	var label := piece.get_node_or_null("%Label") as Label
	if not label or label.atr(label.text) != title or not sound.stream or sound.playing:
		return _fail(title + "名称或初始脚步状态错误")
	if piece.cell != first or piece.progress != 1.0 or piece.position != _center(first):
		return _fail(title + "未在首个格心静止出生")
	return true


func _spawn() -> bool:
	if not is_instance_valid(board):
		return _fail("开始后没有棋盘")
	bandit = board.get_node_or_null("%Bandit") as Piece
	rogue = board.get_node_or_null("%Rogue") as Piece
	var bandit_bt := board.get_node_or_null("%BehaviorTree") as BTPlayer
	var rogue_bt := board.get_node_or_null("%RogueBehaviorTree") as BTPlayer
	if not _piece_ready(bandit, "土匪", POINTS[0], bandit_bt, "%BanditStep") or not _piece_ready(
			rogue, "流氓", ROGUE_POINTS[0], rogue_bt, "%RogueStep"):
		return false
	if (bandit_bt.behavior_tree != rogue_bt.behavior_tree or bandit_bt.blackboard == rogue_bt.blackboard
			or bandit_bt.get_bt_instance() == rogue_bt.get_bt_instance()):
		return _fail("土匪和流氓应共用树资源，各自持有独立实例和黑板")
	bandit_bt.updated.connect(_on_updated.bind(0))
	rogue_bt.updated.connect(_on_updated.bind(1))
	var color := rogue.face.bg_color
	if not (color.b > color.r and color.r > color.g and color.b < 0.6 and color != bandit.face.bg_color):
		return _fail("流氓棋面应为深紫色")
	var rules := board.rules
	if (rules.patrol_points != POINTS or rules.rogue_patrol_points != ROGUE_POINTS
			or not is_equal_approx(rules.step_seconds, STEP)
			or not is_equal_approx(rules.patrol_pause_seconds, PAUSE)):
		return _fail("巡逻点、步时或停留时间错误")
	await physics_frame
	return true


func _center(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * 64


func _frame(track: Track) -> bool:
	var piece := track.piece
	var start := track.start
	var target := start + (track.turns[0] - start).sign()
	var ticks := STEP * Engine.physics_ticks_per_second
	var wait_ticks := roundi(PAUSE * Engine.physics_ticks_per_second) if track.pause else 0
	if track.moving == 0 and piece.cell == start:
		track.idle += 1
		if track.idle > wait_ticks + 1 or piece.position != _center(start) or piece.progress != 1.0:
			return _fail("停留异常 %s，第 %d 帧" % [start, track.idle])
	else:
		track.moving += 1
		var t := minf(track.moving / ticks, 1.0)
		var expected := _center(start).lerp(_center(target), t * t)
		if (track.idle < wait_ticks - 1 or track.moving > ceili(ticks) + 1 or piece.cell != target
				or not is_equal_approx(piece.progress, t) or piece.position.distance_to(expected) > 0.1):
			return _fail("%s → %s 等待 %d 帧，第 %d 帧预订格或渐快位移错误" % [start, target, track.idle, track.moving])
	# 2D 播放器在物理帧更新播放实例，允许起步后延迟一帧。
	var sound := track.sound
	if track.moving == 2:
		if not sound.playing or sound.get_stream_playback() == track.last_step:
			return _fail("起步缺少独立脚步 %s" % target)
		track.last_step = sound.get_stream_playback()
	elif track.moving != 1 and sound.playing and sound.get_stream_playback() != track.last_step:
		return _fail("重复或静止播放脚步 %s" % start)
	if track.moving > 0 and piece.progress == 1.0:
		if piece.position != _center(target) or piece.velocity != Vector2.ZERO:
			return _fail("落点偏离格心或速度未归零 %s" % target)
		track.start = target
		track.idle = 0
		track.moving = 0
		track.pause = target == track.turns[0]
		if track.pause:
			track.turns.pop_front()
	return true


func _watch(bandit_turns: Array[Vector2i], rogue_turns: Array[Vector2i]) -> bool:
	var tracks: Array[Track] = [
		Track.new(bandit, board._bandit_step, bandit_turns),
		Track.new(rogue, board._rogue_step, rogue_turns),
	]
	var soldier := board._soldier
	var turtle := board._turtle
	while not tracks.is_empty():
		# 只监听运行时信号，棋盘负责每个物理帧各驱动一次。
		updates = Vector2i.ZERO
		await physics_frame
		if updates != Vector2i.ONE:
			return _fail("本帧 LimboAI 更新次数异常（土匪、流氓）%s" % updates)
		if soldier.cell != board.rules.spawn or soldier.position != _center(soldier.cell) or board._step_sound.playing:
			return _fail("小兵被误触发或未复位")
		if (turtle.cell != board.rules.turtle_spawn or turtle.position != _center(turtle.cell)
				or turtle.progress != 1.0 or turtle.can_act() or turtle.hp != 9999):
			return _fail("巡逻时乌龟移动、行动或受伤")
		for pair: Array in [[soldier, bandit], [soldier, rogue], [bandit, rogue]]:
			var gap: Vector2 = (pair[0].position - pair[1].position).abs()
			if pair[0].cell == pair[1].cell or maxf(gap.x, gap.y) < 64:
				return _fail("棋子占格冲突 %s" % pair[0].cell)
		for i: int in range(tracks.size() - 1, -1, -1):
			if not _frame(tracks[i]):
				return false
			if tracks[i].turns.is_empty():
				tracks.remove_at(i)
	return true


func _route(points: Array[Vector2i], full_lap: bool) -> Array[Vector2i]:
	var turns: Array[Vector2i] = []
	if full_lap:
		turns.append_array(points.slice(1))
		turns.append(points[0])
	turns.append(points[0] + (points[1] - points[0]).sign())
	return turns


func _detour(points: Array[Vector2i]) -> Array[Vector2i]:
	var first := points[0]
	var direction := (points[1] - first).sign()
	if board.rules.spawn == first + direction * 2:
		# 第二步被小兵挡住，退回起点后反向走一格。
		return [first + direction, first, first + (points[-1] - first).sign()]
	# 另一方仍须独立完成第一次转弯。
	return [points[1], points[1] + (points[2] - points[1]).sign()]


func _blocked(points: Array[Vector2i]) -> bool:
	board = Main.BOARD_SCENE.instantiate() as Board
	board.rules = board.rules.duplicate() as BoardRules
	board.rules.spawn = points[0] + (points[1] - points[0]).sign() * 2
	root.add_child(board)
	if not await _spawn():
		return false
	var passed := await _watch(_detour(POINTS), _detour(ROGUE_POINTS))
	board.queue_free()
	await process_frame
	return passed


func _conflicts() -> bool:
	# 三者分别先申请同一个空格。尚未推进物理帧时，起点与目标格均须保留。
	var target := Vector2i(31, 32)
	for i: int in 3:
		board = Main.BOARD_SCENE.instantiate() as Board
		board.rules = board.rules.duplicate() as BoardRules
		board.rules.spawn = target + Vector2i.DOWN
		board.rules.patrol_points = [target + Vector2i.RIGHT, target + Vector2i.LEFT]
		root.add_child(board)
		var pieces: Array[Piece] = [board._soldier, board._bandit, board._rogue]
		var winner := pieces[i]
		var origin := winner.cell
		if not board._try_step(winner, target - origin) or not winner.occupies(origin) or not winner.occupies(target):
			return _fail("%s 未保留起点和目标格" % winner.name)
		for other: Piece in pieces:
			if other != winner and board._try_step(other, target - other.cell):
				return _fail("%s 抢占了 %s 的目标格" % [other.name, winner.name])
		board.queue_free()
	return true


func _test() -> bool:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	if change_scene_to_file(path) != OK:
		return _fail("主场景加载失败")
	await scene_changed
	var main := current_scene as Main
	var start := main.get_node("%Start") as Button
	var back := main.get_node("%Back") as Button
	for first_run: bool in [true, false]:
		start.pressed.emit()
		board = main.board
		if not await _spawn():
			return false
		# 同一物理帧分别核对两条路线，跨圈后重进再观察各自的第一步。
		if not await _watch(_route(POINTS, first_run), _route(ROGUE_POINTS, first_run)):
			return false
		back.pressed.emit()
		await process_frame
		await process_frame
		if is_instance_valid(bandit) or is_instance_valid(rogue):
			return _fail("返回菜单后巡逻棋子未释放")
	if not await _blocked(POINTS) or not await _blocked(ROGUE_POINTS):
		return false
	return _conflicts()
