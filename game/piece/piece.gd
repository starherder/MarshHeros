class_name CombatPiece
extends CharacterBody2D

signal hit_received(attacker: CombatPiece, damage: int)
signal died()

const Feedback = preload("res://skills/combat_feedback.gd")

@export_group("Piece")
@export var rules: BoardRules
@export var stats: PieceStats
@export var label_key: String = "SOLDIER"
@export var face_color: Color = Color("#d03524")
@export var face: StyleBoxFlat
@export var inner_line: StyleBoxFlat
@export var inner_inset: float = 4.0

@export_group("Selection")
@export var corner_gap: float = 4.0
@export var corner_length: float = 18.0
@export var corner_width: float = 4.0
@export var corner_gold: Color = Color("#ffda40")
@export var corner_edge: Color = Color("#693515")
@export var pointer_gap: float = 5.0
@export var pointer_lift: float = 4.0
@export var half_cycle: float = 0.55

var _selected: bool = false
var _bob: Tween
var _bounds: Rect2

var cell: Vector2i
var progress: float = 1.0
var _from_cell: Vector2i
var _step_start: Vector2
var _step_target: Vector2

var hp: int
var _target: CombatPiece
var _strike: ImpactSkill
var _bleed_time: float = 0.0
var _reserved: bool = false
var _motion: Tween
var _recovering: bool = false
var _hit_frame: int = -1

@onready var _pointer: Node2D = %Pointer
@onready var _tip: Polygon2D = %Tip
@onready var _label: Label = %Label
@onready var _collision: CollisionShape2D = %CollisionShape2D
@onready var _visual: Node2D = %Visual
@onready var _material: ShaderMaterial = _visual.material.duplicate() as ShaderMaterial
@onready var _area: Area2D = %ImpactArea
@onready var _feedback: Feedback = %CombatFeedback
@onready var _hit_sound: AudioStreamPlayer2D = %HitSound
@onready var _abilities: CombatAbilities = %Abilities
@onready var _glow: Panel = %BleedGlow


func _ready() -> void:
	face.bg_color = face_color
	_label.text = label_key
	var extent: Vector2 = Vector2.ONE * rules.cell_size
	_bounds = Rect2(-extent * 0.5, extent)
	var shape: RectangleShape2D = _collision.shape as RectangleShape2D
	shape.size = extent
	var strike_shape: RectangleShape2D = %ImpactShape.shape as RectangleShape2D
	strike_shape.size = extent * 0.5
	hp = stats.max_hp
	_feedback.set_health(hp, stats.max_hp)
	_visual.material = _material
	_visual.draw.connect(_draw_visual)
	_label.size = extent
	_label.position = _bounds.position
	_glow.size = extent
	_glow.position = _bounds.position
	_update_pointer()


func place(at: Vector2i, center: Vector2) -> void:
	cell = at
	position = center


func occupies(at: Vector2i) -> bool:
	# 步进时保留起点和终点，避免交叉穿过或抢占同一格。
	return hp > 0 and (at == cell or (progress < 1.0 and at == _from_cell))


func begin_step(target: Vector2i, center: Vector2) -> void:
	if not can_act():
		return
	_from_cell = cell
	cell = target
	_step_start = position
	_step_target = center
	progress = 0.0


func advance_step(delta: float) -> void:
	if progress >= 1.0:
		return
	progress = minf(progress + delta / rules.step_seconds, 1.0)
	var next_position: Vector2 = _step_start.lerp(_step_target, progress * progress)
	velocity = (next_position - position) / delta
	move_and_slide()
	if progress >= 1.0:
		position = _step_target
		velocity = Vector2.ZERO


func _can_be_hit() -> bool:
	return hp > 0 and progress >= 1.0 and not _reserved and (_motion == null or _recovering)


func can_act() -> bool:
	# 没有主动技能的乌龟只参与占格和受击。
	return stats.skill != null and _can_be_hit() and not _recovering


func try_strike(target: CombatPiece) -> bool:
	if not can_act() or not target._can_be_hit() or (target.cell - cell).length_squared() != 1:
		return false
	# 先锁定静止目标，只有命中帧才结算。后摇期间可以被反击。
	_target = target
	if not _abilities.activate(stats.choose_skill()):
		_target = null
		return false
	return true


func start_attack(skill: ImpactSkill) -> void:
	_strike = skill
	_target._reserved = true
	var direction := Vector2(_target.cell - cell)
	_visual.z_index = 1
	_area.position = direction * rules.cell_size
	_area.set_deferred(&"monitoring", true)
	_set_offset(-direction * skill.retreat_px)
	_animate_to(direction * skill.lunge_px, skill.windup_time + skill.dash_time, Tween.EASE_IN)


func _set_offset(offset: Vector2) -> void:
	_visual.position = offset
	_feedback.set_bar_offset(offset)
	_pointer.position = offset


func _animate_to(end: Vector2, seconds: float, easing: Tween.EaseType, delay: float = 0.0) -> void:
	if _motion:
		_motion.kill()
	# 统一由棋盘物理时钟推进，避免渲染帧率改变伤害结算时刻。
	_motion = create_tween()
	_motion.pause()
	_motion.finished.connect(_finish_motion)
	_motion.tween_method(_set_offset, _visual.position, end, seconds).set_delay(delay).set_trans(
			Tween.TRANS_CUBIC).set_ease(easing)


func advance_combat(delta: float) -> void:
	_abilities.advance(delta)
	_update_bleed_glow(delta)
	# 命中帧保留完整后移与白闪，不受双方在棋盘中的更新先后影响。
	if not _motion or _hit_frame == Engine.get_physics_frames():
		return
	# 六次 1/60 的浮点和略小于 0.10，避免已到终点却延迟一帧才结算。
	_motion.custom_step(delta + 1e-9)


func _finish_motion() -> void:
	# finished 与终点同帧发出；custom_step 的返回值会在下一次推进才变为 false。
	_motion = null
	if _target:
		_resolve_strike()
	else:
		_recovering = false
		_visual.z_index = 0
		if hp == 0:
			hide()


func _resolve_strike() -> void:
	var skill: ImpactSkill = _strike
	_strike = null
	var victim: CombatPiece = _target
	_target = null
	_recovering = true
	var landed := victim.hp > 0 and _area.overlaps_body(victim)
	_animate_to(Vector2.ZERO, skill.recovery_time, Tween.EASE_OUT, skill.hit_stop_time if landed else 0.0)
	victim._reserved = false
	_area.set_deferred(&"monitoring", false)
	if landed:
		victim._abilities.receive(self, skill)
		victim._update_bleed_glow(0.0)


func take_hit(attacker: CombatPiece, skill: ImpactSkill) -> void:
	_recovering = false
	_visual.z_index = 0
	_hit_frame = Engine.get_physics_frames()
	var direction := Vector2(cell - attacker.cell)
	_set_offset(direction * skill.recoil_px)
	_animate_to(Vector2.ZERO, skill.recoil_time, Tween.EASE_OUT, skill.hit_stop_time)
	_material.set_shader_parameter(&"flash", 1.0)
	_motion.parallel().tween_property(_material, "shader_parameter/flash", 0.0,
			minf(skill.flash_time, skill.hit_stop_time + skill.recoil_time))
	var damage: int = mini(hp, skill.damage(attacker.stats.attack, stats.defense))
	hp -= damage
	_feedback.set_health(hp, stats.max_hp)
	_feedback.show_hit(damage, skill, direction)
	_hit_sound.stream = skill.hit_sound
	_hit_sound.volume_db = skill.sound_db
	_hit_sound.play()
	hit_received.emit(attacker, damage)
	if hp == 0:
		_die(skill)


func is_bleeding() -> bool:
	return _abilities.is_bleeding()


func _update_bleed_glow(delta: float) -> void:
	if not is_bleeding():
		if _glow.visible:
			_glow.hide()
			_material.set_shader_parameter(&"bleed", 0.0)
			_bleed_time = 0.0
		return
	_bleed_time += delta
	var intensity: float = 0.62 + 0.38 * cos(_bleed_time * TAU * 1.5)
	_glow.show()
	_glow.modulate.a = intensity
	_material.set_shader_parameter(&"bleed", intensity)


func take_bleed(skill: ImpactSkill) -> void:
	var damage: int = mini(hp, skill.bleed_damage)
	hp -= damage
	_feedback.set_health(hp, stats.max_hp)
	_feedback.show_damage(damage, skill, true)
	if hp == 0:
		# 流血可在走格或蓄力时致死。立即停止位移，归还本次攻击预订的目标。
		progress = 1.0
		velocity = Vector2.ZERO
		if _target:
			_target._reserved = false
			_target = null
			_strike = null
			_area.set_deferred(&"monitoring", false)
		_material.set_shader_parameter(&"flash", 0.0)
		_animate_to(Vector2.ZERO, skill.recoil_time, Tween.EASE_OUT)
		_die(skill)


func _die(skill: ImpactSkill) -> void:
	_abilities.clear_effects()
	_update_bleed_glow(0.0)
	_collision.set_deferred(&"disabled", true)
	_motion.parallel().tween_property(_visual, "modulate:a", 0.0, skill.fade_time)
	died.emit()


func set_selected(value: bool) -> void:
	if _selected == value:
		return
	_selected = value
	if is_node_ready():
		_update_pointer()
		_visual.queue_redraw()


func orient_pointer(side: Vector2i) -> void:
	_pointer.rotation = Vector2.UP.angle_to(Vector2(side))


func _update_pointer() -> void:
	if _bob:
		_bob.kill()
		_bob = null
	_pointer.visible = _selected
	if not _selected:
		return

	# 箭尖是局部原点，浮动只改变箭头的位置。
	var bottom: float = _bounds.position.y - pointer_gap
	_tip.position.y = bottom
	_bob = create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_bob.tween_property(_tip, "position:y", bottom - pointer_lift, half_cycle)
	_bob.tween_property(_tip, "position:y", bottom, half_cycle)


func _draw_visual() -> void:
	_visual.draw_style_box(face, _bounds)
	_visual.draw_style_box(inner_line, _bounds.grow(-inner_inset))
	if _selected:
		_draw_corners()


func _draw_corners() -> void:
	# 以右上角为基准，沿棋面圆角的同心弧向两边延伸。
	var edge: float = _bounds.end.x + corner_gap
	var radius: float = face.corner_radius_top_right + corner_gap
	var center: Vector2 = Vector2(edge - radius, radius - edge)
	var points: PackedVector2Array = PackedVector2Array([Vector2(edge - corner_length, -edge)])
	const STEPS: int = 12
	for i: int in range(STEPS + 1):
		var angle: float = (float(i) / STEPS - 1.0) * PI * 0.5
		points.append(center + Vector2.from_angle(angle) * radius)
	points.append(Vector2(edge, corner_length - edge))
	for i: int in range(4):
		var arc: PackedVector2Array = Transform2D(i * PI * 0.5, Vector2.ZERO) * points
		_visual.draw_polyline(arc, corner_edge, corner_width + 2.0, true)
		_visual.draw_polyline(arc, corner_gold, corner_width, true)
		_visual.draw_polyline(arc, Color("#fff6ac"), 1.0, true)
