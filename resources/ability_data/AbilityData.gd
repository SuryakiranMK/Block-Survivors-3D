# AbilityData.gd — Resource definition for ability configuration (3D)
class_name AbilityData
extends Resource

@export var id: String = ""
@export var name: String = ""
@export var damage: float = 10.0
@export var cooldown: float = 1.0
@export var area: float = 3.0
@export var level: int = 1
@export var max_level: int = 5
@export var damage_scaling: float = 1.2
@export var cooldown_scaling: float = 0.9
@export var scene_path: String = ""
@export var evolution_id: String = ""

func get_scaled_damage() -> float:
	return damage * pow(damage_scaling, level - 1)

func get_scaled_cooldown() -> float:
	return cooldown * pow(cooldown_scaling, level - 1)
