class_name PieceStats
extends Resource

@export var name: String = "unknow"

@export_range(1, 9999, 1, "or_greater") var max_hp: int = 1
@export_range(0, 9999, 1, "or_greater") var attack: int
@export_range(0, 9999, 1, "or_greater") var defense: int

# 技能
@export var skill: ImpactSkill
# 配置第二种技能后，每次有效出手随机二选一。
@export var alternate_skill: ImpactSkill


func choose_skill() -> ImpactSkill:
	if alternate_skill and randi_range(0, 1) == 1:
		return alternate_skill
	return skill
