extends Node2D

const SlashArc = preload("res://skills/slash_arc.gd")

var _next_slot: int = 0
var _flights: Array[Tween] = []
var _flash: Tween

@onready var _bar: Node2D = $HealthBar
@onready var _health: ProgressBar = $HealthBar/Health
@onready var _spark: Node2D = $Spark
@onready var _slash: SlashArc = %SlashArc
@onready var _core: Polygon2D = $Spark/Core
@onready var _pool: Control = $DamagePool


func _ready() -> void:
	_flights.resize(_pool.get_child_count())


func set_bar_offset(offset: Vector2) -> void:
	_bar.position = offset


func set_health(hp: int, max_hp: int) -> void:
	_health.max_value = maxi(1, max_hp)
	_health.value = clampi(hp, 0, maxi(0, max_hp))
	# 死亡时收起空槽，致命一击的飘字继续播放。
	_bar.visible = _health.value > 0.0
	if _health.ratio <= 0.25:
		_health.self_modulate = Color("#ff7059")
	elif _health.ratio <= 0.5:
		_health.self_modulate = Color("#ffca55")
	else:
		_health.self_modulate = Color("#7df5a3")


func show_hit(damage: int, skill: ImpactSkill, direction: Vector2) -> void:
	if skill.kind == ImpactSkill.Kind.SLASH:
		_slash.play(direction)
	else:
		_play_spark(direction, skill.recoil_time)
	show_damage(damage, skill)


func show_damage(damage: int, skill: ImpactSkill, bleeding: bool = false) -> void:
	var slot: int = _next_slot
	_next_slot = (slot + 1) % _flights.size()
	if _flights[slot]:
		_flights[slot].kill()

	var label: Label = _pool.get_child(slot) as Label
	label.add_theme_font_size_override(&"font_size", roundi(skill.text_size * 0.8) if bleeding else skill.text_size)
	label.add_theme_color_override(&"font_color", Color("#ff6660") if bleeding else skill.text_color)
	label.text = "-%d" % damage
	label.reset_size()
	label.modulate = Color.WHITE
	# 向下撞击时，给上方棋子的半宽 16 px 血条和飘字描边留出间距。
	var side: float = _text_side(slot)
	var start_x: float = 20.0 if side > 0.0 else -20.0 - label.size.x
	var start_y: float = 0.0 if bleeding else -29.0
	label.position = Vector2(start_x, start_y - label.size.y * 0.5).round()
	label.show()

	var seconds: float = skill.text_seconds
	var end: Vector2 = label.position + Vector2(side * 14.0, -skill.text_rise_px)
	var flight: Tween = create_tween().set_parallel()
	_flights[slot] = flight
	flight.tween_property(label, "position", end, seconds).set_trans(Tween.TRANS_QUAD).set_ease(
			Tween.EASE_OUT)
	flight.tween_property(label, "modulate:a", 0.0, seconds * 0.4).set_delay(seconds * 0.6)
	flight.chain().tween_callback(label.hide)


func _text_side(slot: int) -> float:
	# 只在命中时查看两侧及斜上方的邻格，避开邻棋的名字和箭头。
	var preferred: float = 1.0 if slot % 2 == 0 else -1.0
	for node: Node in get_tree().get_nodes_in_group(&"combat_feedback"):
		var other: Node2D = node as Node2D
		if other == self or not other.is_visible_in_tree():
			continue
		var offset: Vector2 = to_local(other.global_position)
		if Rect2(32, -96, 64, 128).has_point(Vector2(offset.x * preferred, offset.y)):
			return -preferred
	return preferred


func _play_spark(direction: Vector2, seconds: float) -> void:
	if _flash:
		_flash.kill()
	# 接触点留在原格，短暂亮芯先收缩，碎火沿撞击方向炸开。
	_spark.position = -direction * 7.0
	_spark.rotation = direction.angle()
	_spark.scale = Vector2.ONE * 0.78
	_core.scale = Vector2.ONE
	_spark.modulate = Color.WHITE
	_spark.show()
	_flash = create_tween().set_parallel()
	_flash.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_flash.tween_property(_spark, "scale", Vector2.ONE * 1.35, seconds)
	_flash.tween_property(_core, "scale", Vector2.ZERO, seconds * 0.55).set_ease(Tween.EASE_IN)
	_flash.tween_property(_spark, "modulate:a", 0.0, seconds * 0.75).set_delay(seconds * 0.25)
	_flash.chain().tween_callback(_spark.hide)
