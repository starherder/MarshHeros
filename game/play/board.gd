extends Node2D

signal selection_changed(selected: bool)
signal player_died()

const Rules = preload("res://config/board_rules.gd")
const SoldierPiece = preload("res://piece/soldier.gd")
const PatrolTree = preload("res://piece/patrol_tree.gd")
const HIT_KICK := [4.0, 2.0, -3.0, -1.0, 1.0, 0.0]
const DIRECTIONS: Dictionary[StringName, Vector2i] = {
	&"move_up": Vector2i.UP,
	&"move_left": Vector2i.LEFT,
	&"move_down": Vector2i.DOWN,
	&"move_right": Vector2i.RIGHT,
}

@export var rules: Rules

var _selected: bool = false
var _held_actions: Array[StringName] = []
var _pending_step: Vector2i = Vector2i.ZERO
var _kick_axis := Vector2.ZERO
var _kick_frame: int = HIT_KICK.size()

@onready var _field: TileMapLayer = %Field
@onready var _soldier: SoldierPiece = %Soldier
@onready var _bandit: SoldierPiece = %Bandit
@onready var _patrol: PatrolTree = %BehaviorTree
@onready var _bandit_step: AudioStreamPlayer2D = %BanditStep
@onready var _rogue: SoldierPiece = %Rogue
@onready var _rogue_patrol: PatrolTree = %RogueBehaviorTree
@onready var _rogue_step: AudioStreamPlayer2D = %RogueStep
@onready var _turtle: SoldierPiece = %Turtle
@onready var _pieces: Array[SoldierPiece] = [_soldier, _bandit, _rogue, _turtle]
@onready var _camera: Camera2D = %Camera2D
@onready var _step_sound: AudioStreamPlayer = %Step


func _ready() -> void:
	for piece: SoldierPiece in _pieces:
		piece.rules = rules
		piece.hit_received.connect(_on_impact.bind(piece))
	_soldier.place(rules.spawn, _field.map_to_local(rules.spawn))
	_turtle.place(rules.turtle_spawn, _field.map_to_local(rules.turtle_spawn))
	_soldier.died.connect(_on_player_died)
	_setup_patrol(_bandit, _patrol, rules.patrol_points)
	_setup_patrol(_rogue, _rogue_patrol, rules.rogue_patrol_points)
	_soldier.set_selected(false)
	get_window().focus_exited.connect(_clear_input)

	_camera.limit_right = rules.map_size.x * rules.cell_size
	_camera.limit_bottom = rules.map_size.y * rules.cell_size
	_camera.drag_left_margin = rules.camera_drag_margin
	_camera.drag_right_margin = rules.camera_drag_margin
	_camera.drag_top_margin = rules.camera_drag_margin
	_camera.drag_bottom_margin = rules.camera_drag_margin
	_camera.position_smoothing_speed = rules.camera_smoothing_speed
	_camera.align()
	_camera.reset_smoothing()


func _setup_patrol(piece: SoldierPiece, tree: PatrolTree, points: Array[Vector2i]) -> void:
	piece.place(points[0], _field.map_to_local(points[0]))
	tree.setup(piece, _soldier, points, _walk.bind(piece), _approach.bind(piece))


func _on_player_died() -> void:
	_set_selected(false)
	player_died.emit()


func _on_impact(attacker: SoldierPiece, _damage: int, target: SoldierPiece) -> void:
	_kick_axis = Vector2(target.cell - attacker.cell)
	_kick_frame = 0


func _input(event: InputEvent) -> void:
	# 即使 UI 接收了松键事件，也要结束长按。
	if event is InputEventKey and not event.pressed:
		for action: StringName in DIRECTIONS:
			if event.is_action_released(action):
				_held_actions.erase(action)


func _unhandled_input(event: InputEvent) -> void:
	if _soldier.hp <= 0:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var point: Vector2 = _soldier.make_canvas_position_local(event.position)
		var size: Vector2 = Vector2.ONE * rules.cell_size
		_set_selected(Rect2(-size * 0.5, size).has_point(point))
		get_viewport().set_input_as_handled()
	elif _selected and event is InputEventKey:
		for action: StringName in DIRECTIONS:
			if event.is_action_pressed(action):
				_held_actions.append(action)
				# 保留两个物理帧之间的短按，走格和战斗中不预存下一步。
				if _soldier.can_act():
					_pending_step = DIRECTIONS[action]
				get_viewport().set_input_as_handled()
				return


func _set_selected(value: bool) -> void:
	if not value:
		_clear_input()
	if _selected == value:
		return
	_selected = value
	_soldier.set_selected(value)
	selection_changed.emit(value)


func _clear_input() -> void:
	_pending_step = Vector2i.ZERO
	_held_actions.clear()


func _physics_process(delta: float) -> void:
	var direction: Vector2i = _pending_step
	_pending_step = Vector2i.ZERO
	if _soldier.can_act():
		if direction == Vector2i.ZERO and not _held_actions.is_empty():
			direction = DIRECTIONS[_held_actions[-1]]
		if direction != Vector2i.ZERO:
			_try_action(_soldier, direction)
	if _patrol.active:
		_patrol.update(delta)
	if _rogue_patrol.active:
		_rogue_patrol.update(delta)
	# 所有申请处理完再推进，避免同一帧内提前释放起点。
	for piece: SoldierPiece in _pieces:
		piece.advance_step(delta)
		piece.advance_combat(delta)
	# 命中当帧开始震动，只改镜头偏移，六帧内回零。
	if _kick_frame < HIT_KICK.size():
		_camera.offset = _kick_axis * HIT_KICK[_kick_frame]
		_kick_frame += 1
	if _selected:
		# 上方有棋子时让箭头避开它的血条。
		for side: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.RIGHT, Vector2i.LEFT]:
			var neighbor: SoldierPiece = _occupant(_soldier.cell + side)
			if neighbor == null or neighbor == _soldier:
				_soldier.orient_pointer(side)
				break


func _try_action(piece: SoldierPiece, direction: Vector2i) -> bool:
	if direction.length_squared() != 1 or not piece.can_act():
		return false
	var other: SoldierPiece = _occupant(piece.cell + direction)
	if other == null:
		return _walk(direction, piece)
	# 移动中的起止格只阻挡。土匪和流氓只能撞击小兵。
	if other.progress < 1.0 or (piece != _soldier and other != _soldier):
		return false
	return piece.try_strike(other)


func _walk(direction: Vector2i, piece: SoldierPiece) -> bool:
	if not _try_step(piece, direction):
		return false
	if piece == _soldier:
		_step_sound.play()
	elif piece == _bandit:
		_bandit_step.play()
	elif piece == _rogue:
		_rogue_step.play()
	return true


func _try_step(piece: SoldierPiece, direction: Vector2i) -> bool:
	var target: Vector2i = piece.cell + direction
	if direction.length_squared() != 1 or not piece.can_act() or not _can_enter(target):
		return false
	if _occupant(target) != null:
		return false
	piece.begin_step(target, _field.map_to_local(target))
	return true


func _occupant(cell: Vector2i) -> SoldierPiece:
	for piece: SoldierPiece in _pieces:
		if piece.occupies(cell):
			return piece
	return null


func _approach(goal: Vector2i, piece: SoldierPiece) -> void:
	# 四向等步长，广度优先搜索只记录首步。目标格交给行动判定，途中绕开占格。
	var directions: Array = DIRECTIONS.values()
	var queue: Array[Vector2i] = [piece.cell]
	var first: Dictionary[Vector2i, Vector2i] = {piece.cell: Vector2i.ZERO}
	var index: int = 0
	while index < queue.size():
		var cell: Vector2i = queue[index]
		index += 1
		for direction: Vector2i in directions:
			var next: Vector2i = cell + direction
			if first.has(next) or not _can_enter(next):
				continue
			var step: Vector2i = direction if cell == piece.cell else first[cell]
			# 追到小兵正在离开的格子时等其让路，避免把短暂占格当成固定障碍绕行。
			if next == goal or _soldier.occupies(next):
				_try_action(piece, step)
				return
			if _occupant(next) == null:
				first[next] = step
				queue.append(next)


func _can_enter(cell: Vector2i) -> bool:
	if not Rect2i(Vector2i.ZERO, rules.map_size).has_point(cell):
		return false
	var tile: TileData = _field.get_cell_tile_data(cell)
	return tile != null and tile.get_custom_data(&"walkable") == true
