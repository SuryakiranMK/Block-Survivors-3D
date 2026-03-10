# ability_manager.gd — Manages active abilities (3D)
extends Node3D

var active_abilities: Dictionary[String, Node] = {}

func _ready() -> void:
	GameManager.ability_manager = self

func add_ability(data: AbilityData) -> void:
	if active_abilities.has(data.id):
		upgrade_ability(data.id)
		return
	if data.scene_path.is_empty():
		return
	var scene: PackedScene = load(data.scene_path)
	if not scene:
		return
	var ability: Node = scene.instantiate()
	add_child(ability)
	if ability.has_method("initialize"):
		ability.initialize(data)
	active_abilities[data.id] = ability

func upgrade_ability(id: String) -> void:
	if not active_abilities.has(id):
		return
	var ability: Node = active_abilities[id]
	if ability.has_method("upgrade"):
		ability.upgrade()

func has_ability(id: String) -> bool:
	return active_abilities.has(id)

func get_ability(id: String) -> Node:
	return active_abilities.get(id, null)

func get_active_ability_ids() -> Array[String]:
	return active_abilities.keys()
