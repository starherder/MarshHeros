extends SceneTree
## godot --headless --path game --script ../doc/agents/test/verify_combat.gd

const Main = preload("res://main.gd")
const Board = preload("res://play/board.gd")
const Piece = preload("res://piece/piece.gd")
const IMPACT: ImpactSkill = preload("res://config/skill_impact.tres")
const SLASH: ImpactSkill = preload("res://config/skill_slash.tres")

var main: Main
var board: Board
var hero: Piece
var hits: Array[int] = []
var effects: Array[StringName] = []
var deaths: Array[Piece] = []
var last_attacker: Piece


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(60.0, true, false, true).timeout.connect(_timeout)
	var passed := await _test()
	await create_timer(0.25).timeout
	print("[verify_combat] ", "PASS" if passed else "FAIL")
	quit(0 if passed else 1)


func _timeout() -> void:
	printerr("[verify_combat] 超时或脚本中断")
	quit(2)


func _fail(message: String) -> bool:
	printerr("[verify_combat] ", message)
	return false


func _ticks(seconds: float) -> int:
	return ceili(seconds * Engine.physics_ticks_per_second)


func _floating(piece: Piece) -> Label:
	for child in piece.get_node("%CombatFeedback/DamagePool").get_children():
		if child is Label and child.is_visible_in_tree():
			return child
	return null


func _flash(visual: Node2D) -> float:
	var material := visual.material as ShaderMaterial
	return float(material.get_shader_parameter(&"flash")) if material and material.shader else -1.0


func _bleed_glow(piece: Piece) -> float:
	var material := (piece.get_node("%Visual") as Node2D).material as ShaderMaterial
	return float(material.get_shader_parameter(&"bleed"))


func _single_skill(skill: ImpactSkill) -> void:
	# 每局只换属性副本上的引用，保留共享资源与下一局默认配装。
	hero.stats = hero.stats.duplicate() as PieceStats
	hero.stats.skill = skill
	hero.stats.alternate_skill = null


func _on_effect(tag: StringName, payload: Variant) -> void:
	if payload is GameplayEffectSpec:
		effects.append(tag)


func _on_hit(attacker: Piece, damage: int) -> void:
	hits.append(damage if attacker == hero else -1)


func _on_counter(attacker: Piece, _damage: int) -> void:
	last_attacker = attacker


func _on_death(piece: Piece) -> void:
	deaths.append(piece)


func _start() -> bool:
	if main.board:
		main.get_node("%Back").pressed.emit()
		await process_frame
		await process_frame
		if is_instance_valid(board):
			return _fail("返回菜单后棋盘未释放")
	main.get_node("%Start").pressed.emit()
	board = main.board
	hero = board._soldier
	last_attacker = null
	hero.hit_received.connect(_on_counter)
	hits.clear()
	effects.clear()
	var abilities := board._turtle.get_node("%Abilities") as AbilitySystemComponent
	abilities.gameplay_event_received.connect(_on_effect)
	deaths.clear()
	for piece: Piece in board._pieces:
		var visual := piece.get_node("%Visual") as Node2D
		var sound := piece.get_node("%HitSound") as AudioStreamPlayer2D
		var health := piece.get_node("%CombatFeedback/HealthBar/Health") as ProgressBar
		var nameplate := piece.get_node("%Label") as Label
		if (not piece.stats or piece.hp != piece.stats.max_hp or not piece.occupies(piece.cell)
				or not visual.is_visible_in_tree() or visual.position != Vector2.ZERO or _flash(visual) != 0.0
				or piece.is_bleeding() or _bleed_glow(piece) != 0.0 or piece.get_node("%CombatFeedback/SlashArc").visible
				or sound.playing or _floating(piece) or board._selected or main.hint.text != "HINT_SELECT"):
			return _fail("%s 属性、占格、提示或表现未复位" % piece.name)
		if (not health.is_visible_in_tree() or health.value != piece.hp or health.max_value != piece.stats.max_hp
				or health.get_global_rect().position.y <= nameplate.get_global_rect().get_center().y
				or health.get_global_rect().end.y > piece.global_position.y + board.rules.cell_size * 0.5):
			return _fail("%s 血条应满血且在名字下方的棋面内" % piece.name)
		if piece.stats.alternate_skill != (SLASH if piece == hero else null):
			return _fail("%s 备选技能配置错误" % piece.name)
		if piece == board._turtle:
			if (piece.hp != 9999 or piece.stats.attack != 0 or piece.stats.defense != 0 or piece.stats.skill
					or piece.can_act() or not piece.find_children("*", "BTPlayer", true, false).is_empty()
					or nameplate.atr(nameplate.text) != "乌龟"):
				return _fail("乌龟名称、属性、技能或行为树配置错误")
		elif (piece.stats.skill != (SLASH if piece == board._rogue else IMPACT)
				or not piece.stats.skill.hit_sound or not piece.can_act()):
			return _fail("%s 主技能、音源或行动状态错误" % piece.name)
		piece.died.connect(_on_death.bind(piece))
	await physics_frame
	return true


func _place(piece: Piece, cell: Vector2i) -> void:
	piece.place(cell, board._field.map_to_local(cell))


func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	root.push_input(event, true)


func _conflicts() -> bool:
	# 两敌同时申请小兵正在离开的格子和已预订的格子。
	var origin := hero.cell
	var target := origin + Vector2i.RIGHT
	_place(board._bandit, origin + Vector2i.UP)
	_place(board._rogue, target + Vector2i.UP)
	if board._try_action(board._bandit, Vector2i.RIGHT) or board._try_action(hero, Vector2i(1, -1)):
		return _fail("允许敌人互撞或斜向撞击")
	if not board._try_action(hero, Vector2i.RIGHT):
		return _fail("未能向空格起步")
	for i in 2:
		if (not hero.occupies(origin) or not hero.occupies(target)
				or board._try_action(board._bandit, Vector2i.DOWN)
				or board._try_action(board._rogue, Vector2i.DOWN)):
			return _fail("移动中的起止格被抢占或触发撞击")
		await physics_frame
	for tick in _ticks(0.30):
		await physics_frame
	for piece: Piece in board._pieces:
		if piece.hp != piece.stats.max_hp or _floating(piece):
			return _fail("争格时误伤 %s" % piece.name)
	if hero.cell != target or hero.occupies(origin):
		return _fail("移动结束未释放起点")
	return true


func _opening(foe: Piece, direction: Vector2i, key: Key, damage: int) -> bool:
	var skill := hero.stats.skill
	var duration := skill.windup_time + skill.dash_time
	var contact := _ticks(duration)
	var axis := Vector2(direction)
	var sound := foe.get_node("%HitSound") as AudioStreamPlayer2D
	var spark := foe.get_node("%CombatFeedback/Spark") as Node2D
	var health := foe.get_node("%CombatFeedback/HealthBar/Health") as ProgressBar
	var visual := hero.get_node("%Visual") as Node2D
	var target_visual := foe.get_node("%Visual") as Node2D
	var hero_bar := hero.get_node("%CombatFeedback/HealthBar") as Node2D
	var foe_bar := foe.get_node("%CombatFeedback/HealthBar") as Node2D
	var tree: BTPlayer
	var start := hero.position
	var end := foe.position
	board._set_selected(true)
	if foe == board._turtle:
		# 在首个物理步之前直接观察瞬退，两场对战仍从按键触发。
		if not board._try_action(hero, direction) or visual.position != -axis * skill.retreat_px:
			return _fail("起手未立即后撤")
	else:
		tree = board._patrol if foe == board._bandit else board._rogue_patrol
		if not tree or tree.blackboard.get_var(&"pause") <= duration:
			return _fail("%s 起手时未在休息" % foe.name)
		_key(key, true)
		_key(key, false)
	for tick in range(1, contact + 1):
		await physics_frame
		var t := minf(tick / (duration * Engine.physics_ticks_per_second), 1.0)
		var expected := axis * lerpf(-skill.retreat_px, skill.lunge_px, t * t * t)
		if ((tick == 1 and (not hero._motion or not hero._motion.is_valid()))
				or visual.position.distance_to(expected) > 0.05):
			return _fail("起手瞬退或 Tween 加速前冲异常，第 %d 帧" % tick)
		if hero_bar.position != visual.position or foe_bar.position != target_visual.position:
			return _fail("血条未跟随棋面")
		if hero.position != start or foe.position != end or board._step_sound.playing:
			return _fail("撞击改变了格心或触发脚步")
		if not hits.is_empty():
			if tree and (tree.blackboard.get_var(&"pause") != 0.0 or not tree.blackboard.get_var(&"engaged")):
				return _fail("%s 命中帧未中断休息并进入战斗" % foe.name)
			if tick < contact or target_visual.position != axis * skill.recoil_px or _flash(target_visual) != 1.0:
				return _fail("命中时间、目标瞬退或白闪峰值异常，第 %d 帧" % tick)
			if foe.is_bleeding() or foe.get_node("%CombatFeedback/SlashArc").visible:
				return _fail("撞击误触发挥砍或流血")
			if not spark.is_visible_in_tree() or spark.position != -axis * 7.0 or board._camera.offset != axis * 4.0:
				return _fail("命中帧火花或镜头偏移错误")
			for other: Piece in board._pieces:
				if other != foe and _flash(other.get_node("%Visual") as Node2D) != 0.0:
					return _fail("未受击的 %s 同步闪白" % other.name)
			break
		if tick == contact:
			return _fail("第 %d 帧前冲已结束，尚未命中 %s" % [tick, foe.name])
		if (hero.can_act() or foe.can_act() or sound.playing or _floating(foe) or spark.visible
				or board._camera.offset != Vector2.ZERO
				or _flash(target_visual) != 0.0 or target_visual.position != Vector2.ZERO
				or foe.hp != foe.stats.max_hp or board._try_action(foe, direction)):
			return _fail("前摇期间未锁定双方或提前结算，第 %d 帧" % tick)
	var label := _floating(foe)
	if (hits != [damage] or foe.hp != foe.stats.max_hp - damage or health.value != foe.hp
			or not label or label.text != "-%d" % damage
			or label.get_theme_font_size(&"font_size") != skill.text_size
			or not label.get_theme_color(&"font_color").is_equal_approx(skill.text_color)
			or not sound.playing or sound.stream != skill.hit_sound
			or not is_equal_approx(sound.volume_db, skill.sound_db)):
		return _fail("%s 命中帧信号、扣血、飘字或音效不一致" % foe.name)
	var height := label.position.y
	var recoil_ticks := _ticks(skill.hit_stop_time + skill.recoil_time)
	# 回位后再观察两帧反击起手，避免等到反击已命中。
	for tick in range(1, recoil_ticks + 3):
		if hero.can_act() or board._try_action(hero, direction) or hero.try_strike(foe):
			return _fail("后摇期间能够连打")
		await physics_frame
		var elapsed := float(tick) / Engine.physics_ticks_per_second
		var moving := maxf(0.0, elapsed - skill.hit_stop_time)
		var back := maxf(0.0, 1.0 - moving / skill.recovery_time)
		if visual.position.distance_to(axis * skill.lunge_px * back * back * back) > 0.05:
			return _fail("攻击者定帧或三次减速回位异常，第 %d 帧" % tick)
		if tick >= 5 and board._camera.offset != Vector2.ZERO:
			return _fail("镜头未在含命中帧的六帧内回零")
		if tick <= recoil_ticks:
			var remaining := maxf(0.0, 1.0 - moving / skill.recoil_time)
			var expected := axis * skill.recoil_px * remaining * remaining * remaining
			var flash := maxf(0.0, 1.0 - elapsed / skill.flash_time)
			if (target_visual.position.distance_to(expected) > 0.05 or absf(_flash(target_visual) - flash) > 0.01
					or foe_bar.position != target_visual.position or hero_bar.position != visual.position):
				return _fail("目标减速回位、血条跟随或白闪消退异常，第 %d 帧" % tick)
	# 小兵后摇尚未结束，敌人应已从硬直恢复并向后蓄力。
	if foe != board._turtle and (target_visual.position.dot(axis) <= 0.0 or foe.can_act()):
		return _fail("%s 未在小兵后摇期间起手反击" % foe.name)
	if label.position.y >= height or hits.size() != 1:
		return _fail("飘字未上升或重复结算")
	return true


func _counter(foe: Piece, damage: int) -> bool:
	var before := hero.hp
	last_attacker = null
	for tick in _ticks(1.5):
		await physics_frame
		if hero.hp != before:
			if last_attacker != foe or hero.hp != before - damage or not _floating(hero):
				return _fail("%s 反击伤害或飘字错误" % foe.name)
			if foe == board._rogue and (not hero.is_bleeding()
					or not hero.get_node("%CombatFeedback/SlashArc").is_visible_in_tree()):
				return _fail("流氓反击未用挥砍施加流血")
			return true
	return _fail("%s 未主动还击" % foe.name)


func _fade(piece: Piece, killer: Piece) -> bool:
	var visual := piece.get_node("%Visual") as Node2D
	var cell := piece.cell
	if (piece.hp != 0 or deaths != [piece] or piece.can_act() or piece.occupies(cell)
			or board._try_action(piece, Vector2i.UP) or piece.try_strike(killer)):
		return _fail("%s 死亡未立即释放占格、仍能行动或死亡信号异常" % piece.name)
	var duration := _ticks(killer.stats.skill.fade_time)
	for tick in range(1, duration + 3):
		await physics_frame
		if tick == (duration >> 1):
			if not piece.visible or visual.modulate.a <= 0.0 or visual.modulate.a >= 1.0:
				return _fail("%s 死亡后未逐渐淡出" % piece.name)
			if killer == hero and not board._try_action(hero, cell - hero.cell):
				return _fail("小兵无法进入正在淡出的敌人格")
	if piece.visible or piece.cell != cell or deaths != [piece] or (killer == hero and hero.cell != cell):
		return _fail("%s 死亡后未隐藏、继续活动或重复死亡" % piece.name)
	return true


func _duel(foe: Piece, direction: Vector2i, key: Key, expected: Array[int], counter: int) -> bool:
	_single_skill(IMPACT)
	# 树先在真实出生点开始休息，再把小兵放到相邻格。
	await physics_frame
	var origin := foe.cell - direction
	_place(hero, origin)
	foe.hit_received.connect(_on_hit)
	if not await _opening(foe, direction, key, expected[0]) or not await _counter(foe, counter):
		return false
	# 首次还击后趁敌人后摇退一步，必须由行为树追上并再次命中。
	for tick in _ticks(0.5):
		if hero.can_act():
			break
		await physics_frame
	if not board._try_action(hero, -direction):
		return _fail("小兵在受击硬直结束后不能撤退")
	if not await _counter(foe, counter):
		return false
	if hero.cell != origin - direction or foe.cell != origin or hits.size() != 1:
		return _fail("%s 未正确追击或小兵短按后自动连打" % foe.name)
	_key(key, true)
	for tick in _ticks(5.0):
		await physics_frame
		if foe.hp == 0:
			break
	_key(key, false)
	var label := _floating(foe)
	if hits != expected or not label or label.text != "-%d" % expected[-1]:
		return _fail("%s 逐击伤害或尾击飘字错误，实测 %s" % [foe.name, hits])
	return await _fade(foe, hero)


func _turtle_target() -> bool:
	_single_skill(IMPACT)
	var turtle := board._turtle
	var cell := board.rules.turtle_spawn
	var center := board._field.map_to_local(cell)
	var health := turtle.get_node("%CombatFeedback/HealthBar/Health") as ProgressBar
	var visual := turtle.get_node("%Visual") as Node2D
	var skill := hero.stats.skill
	if (not is_equal_approx(skill.windup_time, 0.04) or not is_equal_approx(skill.dash_time, 0.06)
			or not is_equal_approx(skill.hit_stop_time, 0.05) or not is_equal_approx(skill.flash_time, 0.08)
			or not is_equal_approx(skill.recovery_time, 0.23) or not is_equal_approx(skill.recoil_time, 0.12)
			or not is_equal_approx(skill.fade_time, 0.85) or skill.retreat_px != 13.0
			or skill.lunge_px != 28.0 or skill.recoil_px != 22.0):
		return _fail("撞击位移或时长与 v0.161 热修配置不符")
	for step in 2:
		if not board._try_step(hero, Vector2i.RIGHT):
			return _fail("小兵无法走到乌龟上方")
		while hero.progress < 1.0:
			await physics_frame
	if (hero.cell != cell + Vector2i.UP or board._try_step(hero, Vector2i.DOWN)
			or board._try_step(turtle, Vector2i.LEFT) or board._try_action(turtle, Vector2i.UP)
			or turtle.try_strike(hero)):
		return _fail("乌龟未阻挡走格或能主动移动、攻击")
	turtle.hit_received.connect(_on_hit)
	if not await _opening(turtle, Vector2i.DOWN, KEY_S, 30):
		return false
	# 持续按住 S，跨越多轮飘字池复用，再松键等待表现结束。
	_key(KEY_S, true)
	for tick in _ticks(15.0):
		await physics_frame
		if (turtle.cell != cell or turtle.position != center or not turtle.occupies(cell) or turtle.can_act()
				or hero.cell != cell + Vector2i.UP or hero.hp != hero.stats.max_hp
				or hits[-1] != 30 or turtle.hp != 9999 - hits.size() * 30 or health.value != turtle.hp):
			_key(KEY_S, false)
			return _fail("持续撞击第 %d 次，乌龟占格、被动状态或扣血异常" % hits.size())
		if hits.size() >= 20:
			break
	_key(KEY_S, false)
	for tick in _ticks(1.0):
		await physics_frame
	if (hits.size() != 20 or effects.count(&"Effect.Hit") != 20 or turtle.hp != 9399 or last_attacker or not deaths.is_empty()
			or not hero.can_act() or _floating(turtle) or visual.position != Vector2.ZERO or _flash(visual) != 0.0):
		return _fail("乌龟应承受 20 击、剩 9399 血且不反击，实际 %d 击、%d 血" % [hits.size(), turtle.hp])
	return true


func _dual_skills() -> bool:
	if (IMPACT.kind != ImpactSkill.Kind.IMPACT or SLASH.kind != ImpactSkill.Kind.SLASH
			or SLASH.base_damage != 0 or SLASH.bleed_ticks != 3 or SLASH.bleed_damage != 2
			or not is_equal_approx(SLASH.bleed_interval, 1.0) or SLASH.hit_sound == IMPACT.hit_sound
			or not is_equal_approx(SLASH.windup_time + SLASH.dash_time, 0.15)
			or not is_equal_approx(SLASH.hit_stop_time, 0.033) or not is_equal_approx(SLASH.recovery_time, 0.25)
			or not is_equal_approx(SLASH.recoil_time, 0.12) or SLASH.retreat_px != 5.0
			or SLASH.lunge_px != 12.0 or SLASH.recoil_px != 8.0):
		return _fail("撞击、挥砍类型或挥砍配置错误")
	var turtle := board._turtle
	var visual := hero.get_node("%Visual") as Node2D
	var sound := turtle.get_node("%HitSound") as AudioStreamPlayer2D
	_place(hero, turtle.cell + Vector2i.UP)
	turtle.hit_received.connect(_on_hit)
	# 固定种子检查二选一的分布，实战只要求两招都出现。
	seed(0x17)
	var slashes := 0
	for sample in 4096:
		if hero.stats.choose_skill() == SLASH:
			slashes += 1
	if abs(slashes - 2048) > 205:
		return _fail("小兵 4096 次抽取中挥砍 %d 次，超出 45%% 至 55%%" % slashes)
	# 按起手位移识别抽到的技能，核对同一次出手从前摇到命中没有换招。
	for i in 16:
		while not hero.can_act():
			await physics_frame
		if not board._try_action(hero, Vector2i.DOWN):
			return _fail("双技第 %d 次出手失败" % (i + 1))
		var slash := visual.position == Vector2.UP * SLASH.retreat_px
		var skill: ImpactSkill = SLASH if slash else IMPACT
		if visual.position != Vector2.UP * skill.retreat_px:
			return _fail("双技起手位移不属于任一技能")
		var contact := _ticks(0.15 if slash else 0.10)
		for tick in contact:
			if hits.size() != i:
				return _fail("双技提前命中或流血触发直接命中信号")
			await physics_frame
		if (hits.size() != i + 1 or hits[-1] != (24 if slash else 30)
				or visual.position != Vector2.DOWN * skill.lunge_px
				or not sound.playing or sound.stream != skill.hit_sound):
			return _fail("双技第 %d 次出手的命中帧、伤害、位移或音效错误" % (i + 1))
	print("[verify_combat] 撞击 %d 次，挥砍 %d 次" % [hits.count(30), hits.count(24)])
	if not hits.has(30) or not hits.has(24):
		return _fail("默认小兵连续出手未覆盖两种技能")
	return true


func _bleeding() -> bool:
	var turtle := board._turtle
	var visual := turtle.get_node("%Visual") as Node2D
	var arc := turtle.get_node("%CombatFeedback/SlashArc") as Node2D
	var health := turtle.get_node("%CombatFeedback/HealthBar/Health") as ProgressBar
	_single_skill(SLASH)
	_place(hero, turtle.cell + Vector2i.UP)
	turtle.hit_received.connect(_on_hit)
	var contact := _ticks(0.15)
	var refresh := _ticks(1.5)
	var interval := _ticks(1.0)
	var low := 1.0
	var high := 0.0
	# 首击定为第 0 帧。首跳后半秒再命中一次，刷新余下次数，跳伤仍对齐首击。
	for tick in range(-contact, 5 * interval + 1):
		if tick > -contact:
			await physics_frame
		if tick == -contact or tick == refresh - contact:
			if not board._try_action(hero, Vector2i.DOWN):
				return _fail("挥砍起手失败")
		var strikes := 0 if tick < 0 else (1 if tick < refresh else 2)
		var ticks := clampi(floori(float(tick) / interval), 0, 4)
		var active := tick >= 0 and tick < 4 * interval
		var glow := _bleed_glow(turtle)
		if (turtle.hp != 9999 - 24 * strikes - 2 * ticks or health.value != turtle.hp
				or effects.count(&"Effect.Hit") != strikes or effects.count(&"Effect.Bleed") != ticks
				or hits.size() != strikes or hits.count(24) != strikes or turtle.is_bleeding() != active):
			return _fail("流血时钟、伤害或信号错误，首击后第 %d 帧，剩 %d 血，直接命中 %s" % [tick, turtle.hp, hits])
		if (glow < 0.0 or glow > 1.0 or (not active and glow != 0.0)
				or hero.is_bleeding() or _bleed_glow(hero) != 0.0):
			return _fail("流血红光越界、残留或影响攻击者")
		if tick > _ticks(0.2) and tick < interval:
			low = minf(low, glow)
			high = maxf(high, glow)
		if tick == 0 or tick == refresh:
			if not arc.is_visible_in_tree() or visual.position != Vector2.DOWN * SLASH.recoil_px:
				return _fail("挥砍命中未同步显示刀光和受击位移")
		elif tick > 0 and tick % interval == 0 and tick <= 4 * interval:
			var label := _floating(turtle)
			if (not label or label.text != "-2" or arc.visible or visual.position != Vector2.ZERO
					or _flash(visual) != 0.0 or board._camera.offset != Vector2.ZERO):
				return _fail("流血跳伤飘字错误或重复触发命中表现")
	if is_equal_approx(low, high):
		return _fail("流血期间红光未动态变化")
	# 仅调整当前血量，直伤后剩 1 血，首跳应触发一次死亡并释放占格。
	turtle.hp = 25
	if not board._try_action(hero, Vector2i.DOWN):
		return _fail("致命流血场景无法起手")
	for tick in contact + interval:
		await physics_frame
	if hits != [24, 24, 24] or turtle.is_bleeding() or _bleed_glow(turtle) != 0.0:
		return _fail("致命流血重复发出命中信号或未清除状态")
	return await _fade(turtle, hero)


func _test() -> bool:
	if change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene")) != OK:
		return _fail("主场景加载失败")
	await scene_changed
	main = current_scene as Main
	if not await _start() or not await _conflicts():
		return false
	if not await _start() or not await _dual_skills():
		return false
	if not await _start() or not await _bleeding():
		return false
	if not await _start() or not await _turtle_target():
		return false
	if not await _start() or not await _duel(board._bandit, Vector2i.RIGHT, KEY_D, [25, 25, 25, 5], 8):
		return false
	if not await _start() or not await _duel(board._rogue, Vector2i.DOWN, KEY_S, [27, 27, 16], 1):
		return false
	# 仅压低本局小兵当前血量，保留技能、属性资源和实际反击流程。
	if not await _start():
		return false
	_single_skill(IMPACT)
	hero.hp = 1
	_place(board._bandit, hero.cell + Vector2i.RIGHT)
	board._set_selected(true)
	if not board._try_action(hero, Vector2i.RIGHT) or not await _counter(board._bandit, 1):
		return _fail("未能触发致命反击")
	if board._selected or main.hint.text != "HINT_DEAD":
		return _fail("小兵阵亡后未取消选择或未显示阵亡提示")
	if not await _fade(hero, board._bandit) or not await _start():
		return false
	main.get_node("%Back").pressed.emit()
	return true
