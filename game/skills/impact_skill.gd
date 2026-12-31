class_name ImpactSkill
extends Resource

enum Kind { IMPACT, SLASH }

@export var kind: Kind = Kind.IMPACT
@export var base_damage: int

@export_group("Bleed")
@export_range(0, 60, 1) var bleed_ticks: int
@export_range(0.05, 10.0, 0.05, "suffix:s") var bleed_interval: float = 1.0
@export_range(1, 9999, 1) var bleed_damage: int = 1

@export_group("Timing")
## 后撤瞬间完成，前摇与冲刺时间共同决定加速曲线的总时长。
@export_range(0.01, 2.0, 0.01, "or_greater", "suffix:s") var windup_time: float = 0.04
@export_range(0.05, 2.0, 0.01, "or_greater", "suffix:s") var dash_time: float = 0.06
## 命中后仅停住双方棋面，白闪、飘字和镜头仍按正常时间播放。
@export_range(0.0, 0.2, 0.01, "suffix:s") var hit_stop_time: float = 0.05
@export_range(0.01, 2.0, 0.01, "or_greater", "suffix:s") var recovery_time: float = 0.23
@export_range(0.01, 2.0, 0.01, "or_greater", "suffix:s") var recoil_time: float = 0.12
## 白闪最多持续到受击回弹结束。
@export_range(0.01, 2.0, 0.01, "suffix:s") var flash_time: float = 0.08
@export_range(0.01, 3.0, 0.01, "or_greater", "suffix:s") var fade_time: float = 0.85

@export_group("Movement")
@export_range(0, 64, 0.5, "suffix:px") var retreat_px: float
@export_range(0, 64, 0.5, "suffix:px") var lunge_px: float
@export_range(0, 64, 0.5, "suffix:px") var recoil_px: float

@export_group("Damage Text")
@export_range(0.01, 3.0, 0.01, "or_greater", "suffix:s") var text_seconds: float = 0.38
@export_range(0, 128, 1, "suffix:px") var text_rise_px: float
@export var text_color: Color = Color.WHITE
@export_range(1, 64, 1, "suffix:px") var text_size: int = 24

@export_group("Audio")
@export var hit_sound: AudioStream
@export_range(-80, 6, 0.5, "suffix:dB") var sound_db: float


func damage(attack: int, defense: int) -> int:
	return maxi(1, attack + base_damage - defense)
