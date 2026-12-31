class_name CombatAbilities
extends AbilitySystemComponent

const HIT: StringName = GameplayTags.Effect_Hit
const BLEED: StringName = GameplayTags.Effect_Bleed


class Strike extends GameplayAbility:
	signal started(skill: ImpactSkill)

	func _activate_ability() -> bool:
		started.emit(current_event_payload as ImpactSkill)
		return true


class SkillEffect extends GameplayEffect:
	var skill: ImpactSkill


var _bleed_effect: SkillEffect = SkillEffect.new()
var _bleed: ActiveGameplayEffect
var _bleed_frame: int = -1

@onready var _piece: CombatPiece = get_parent() as CombatPiece


func _ready() -> void:
	super()
	set_process(false)
	gameplay_event_received.connect(_on_combat_event)
	active_effect_removed.connect(_on_effect_removed)
	var primary: ImpactSkill = _piece.stats.skill
	var alternate: ImpactSkill = _piece.stats.alternate_skill
	if primary:
		_equip(primary)
	if alternate and (not primary or alternate.kind != primary.kind):
		_equip(alternate)

	_bleed_effect.policy = GameplayEffect.DurationPolicy.TURN_BASED
	_bleed_effect.stacking_policy = GameplayEffect.StackingPolicy.REFRESH_DURATION
	_bleed_effect.max_stacks = 1
	_bleed_effect.granted_tags = [BLEED]


func _equip(skill: ImpactSkill) -> void:
	var strike: Strike = Strike.new()
	strike.ability_tag = _ability_tag(skill)
	strike.started.connect(_piece.start_attack)
	# GameplayAbility 在进入树时自动向父组件注册。
	add_child(strike)


func _ability_tag(skill: ImpactSkill) -> StringName:
	if skill.kind == ImpactSkill.Kind.SLASH:
		return GameplayTags.Ability_Slash
	return GameplayTags.Ability_Impact


func activate(skill: ImpactSkill) -> bool:
	return skill != null and try_activate_abilities_by_tag(_ability_tag(skill), skill)


func receive(attacker: CombatPiece, skill: ImpactSkill) -> void:
	var source: AbilitySystemComponent = attacker.get_node(^"%Abilities") as AbilitySystemComponent
	var context: GameplayEffectContext = GameplayEffectContext.new(source, attacker)
	var hit: SkillEffect = SkillEffect.new()
	hit.skill = skill
	hit.event_tags = [HIT]
	source.apply_effect_spec_to_target(GameplayEffectSpec.new(hit, context), self)
	if _piece.hp <= 0 or skill.bleed_ticks <= 0:
		return

	if not is_bleeding():
		_bleed_frame = Engine.get_physics_frames()
	_bleed_effect.skill = skill
	_bleed_effect.duration_turns = skill.bleed_ticks
	_bleed_effect.period = skill.bleed_interval
	var spec: GameplayEffectSpec = GameplayEffectSpec.new(_bleed_effect, context)
	_bleed = source.apply_effect_spec_to_target(spec, self)
	# 插件在施加和刷新时也派发事件，应用后再注入标签，避免立即跳伤。
	_bleed.spec.inject_tag(BLEED)


func _on_combat_event(tag: StringName, payload: Variant) -> void:
	var spec: GameplayEffectSpec = payload as GameplayEffectSpec
	if tag == HIT:
		_piece.take_hit(spec.context.causer as CombatPiece, (spec.effect_def as SkillEffect).skill)
	elif tag == BLEED:
		_piece.take_bleed(_bleed_effect.skill)


func advance(delta: float) -> void:
	if not is_bleeding() or _bleed_frame == Engine.get_physics_frames():
		return
	# 每个间隔推进一回合。刷新只更新剩余回合，保留下一跳的时钟。
	_bleed.time_until_next_tick -= delta
	while is_bleeding() and _bleed.time_until_next_tick <= 1e-9:
		_bleed.time_until_next_tick += _bleed.spec.period
		advance_turn()


func is_bleeding() -> bool:
	return has_tag_exact(BLEED)


func clear_effects() -> void:
	remove_active_effect(_bleed)


func _on_effect_removed(effect: ActiveGameplayEffect) -> void:
	if effect == _bleed:
		_bleed = null
