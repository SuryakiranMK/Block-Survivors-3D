# orbiting_shield.gd — 3D orbiting cube shields around the player
extends Node3D

var ability_data: AbilityData
var damage: float = 8.0
var rotation_speed: float = 2.0
var orbit_radius: float = 2.5
var shield_count: int = 1
var level: int = 1

var _shields: Array[Node3D] = []
var _shield_areas: Array[Area3D] = []
var _angle: float = 0.0
var _hit_cooldowns: Dictionary = {}

func initialize(data: AbilityData) -> void:
	ability_data = data
	damage = data.get_scaled_damage()
	level = data.level
	_create_shields()

func _create_shields() -> void:
	for s: Node in _shields:
		if is_instance_valid(s):
			s.queue_free()
	_shields.clear()
	for a: Node in _shield_areas:
		if is_instance_valid(a):
			a.queue_free()
	_shield_areas.clear()

	var count: int = shield_count + (level - 1)
	for i: int in count:
		# Visual mesh
		var shield_scene: PackedScene = preload("res://assets/shield/shield.gltf")
		var mesh_inst: Node3D = shield_scene.instantiate()
		mesh_inst.scale = Vector3(1.2, 1.2, 1.2)
		add_child(mesh_inst)
		_shields.append(mesh_inst)

		# Collision area
		var area := Area3D.new()
		area.collision_layer = 4
		area.collision_mask = 2
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(0.5, 0.5, 0.5)
		col.shape = shape
		area.add_child(col)
		area.body_entered.connect(_on_shield_hit)
		add_child(area)
		_shield_areas.append(area)

func _process(delta: float) -> void:
	if GameManager.is_paused or GameManager.is_game_over:
		return
	_angle += rotation_speed * delta
	var count: int = _shields.size()
	for i: int in count:
		if not is_instance_valid(_shields[i]):
			continue
		var angle_offset: float = (TAU / count) * i
		var pos := Vector3(
			cos(_angle + angle_offset) * orbit_radius,
			0.5,
			sin(_angle + angle_offset) * orbit_radius)
		_shields[i].position = pos
		if i < _shield_areas.size() and is_instance_valid(_shield_areas[i]):
			_shield_areas[i].position = pos
		# Spin the shield cube itself slower
		_shields[i].rotate_y(delta * 1.5)

	# Update hit cooldowns
	var to_remove: Array[int] = []
	for key: int in _hit_cooldowns:
		_hit_cooldowns[key] -= delta
		if _hit_cooldowns[key] <= 0:
			to_remove.append(key)
	for key: int in to_remove:
		_hit_cooldowns.erase(key)

func _on_shield_hit(body: Node3D) -> void:
	if not body.is_in_group("enemies"):
		return
	var enemy_id: int = body.get_instance_id()
	if _hit_cooldowns.has(enemy_id):
		return
	_hit_cooldowns[enemy_id] = 0.3
	if body.has_method("take_damage"):
		body.take_damage(damage)
		
	if "knockback_velocity" in body:
		var push_dir := body.global_position - global_position
		push_dir.y = 0
		if push_dir.length_squared() > 0.01:
			push_dir = push_dir.normalized()
		else:
			push_dir = Vector3.FORWARD
		body.knockback_velocity = push_dir * 12.0

func upgrade() -> void:
	level += 1
	if ability_data:
		ability_data.level = level
		damage = ability_data.get_scaled_damage()
	_create_shields()
