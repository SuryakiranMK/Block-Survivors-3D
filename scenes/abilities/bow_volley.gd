# bow_volley.gd — Minecraft-style arrow volley that auto-targets nearest enemies
# Fires visible arrows with trail particles that pierce or stick into enemies
extends Node3D

var ability_data: AbilityData
var damage: float = 12.0
var cooldown: float = 0.8
var projectile_speed: float = 18.0
var attack_radius: float = 12.0 # Only target enemies within this range
var level: int = 1
var arrows_per_shot: int = 1
var _timer: float = 0.0

func initialize(data: AbilityData) -> void:
	ability_data = data
	damage = data.get_scaled_damage()
	cooldown = data.get_scaled_cooldown()
	level = data.level
	@warning_ignore("INTEGER_DIVISION")
	arrows_per_shot = 1 + level / 2

func _process(delta: float) -> void:
	if GameManager.is_paused or GameManager.is_game_over:
		return
	_timer -= delta
	if _timer <= 0:
		_timer = cooldown
		_fire_volley()

func _fire_volley() -> void:
	var targets: Array[Node3D] = _find_nearest_enemies(arrows_per_shot)
	if targets.is_empty():
		return
	for target: Node3D in targets:
		_spawn_arrow(target)


func _find_nearest_enemies(count: int) -> Array[Node3D]:
	var enemies: Array[Node] = get_tree().get_nodes_in_group("enemies")
	var sorted: Array[Dictionary] = []
	for enemy: Node in enemies:
		if is_instance_valid(enemy):
			var dist: float = global_position.distance_to(enemy.global_position)
			if dist <= attack_radius: # Only target enemies within range
				sorted.append({"enemy": enemy, "dist": dist})
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.dist < b.dist)
	var result: Array[Node3D] = []
	for i: int in mini(count, sorted.size()):
		result.append(sorted[i].enemy as Node3D)
	return result


func _spawn_arrow(target: Node3D) -> void:
	var dir: Vector3 = (target.global_position - global_position)
	dir.y = 0
	if dir.length() < 0.01:
		return
	dir = dir.normalized()

	var arrow := Area3D.new()
	arrow.collision_layer = 4 # player_projectiles
	arrow.collision_mask = 2 # enemy layer

	# ─── Arrow root (rotated toward target) ───
	var arrow_model := Node3D.new()
	arrow.add_child(arrow_model)

	# Arrow shaft — brown wooden stick
	var shaft := MeshInstance3D.new()
	var shaft_box := BoxMesh.new()
	shaft_box.size = Vector3(0.08, 0.08, 0.7)
	var shaft_mat := StandardMaterial3D.new()
	shaft_mat.albedo_color = Color(0.55, 0.35, 0.15)
	shaft_box.material = shaft_mat
	shaft.mesh = shaft_box
	arrow_model.add_child(shaft)

	# Arrow tip — iron/diamond colored point
	var tip := MeshInstance3D.new()
	var tip_box := BoxMesh.new()
	tip_box.size = Vector3(0.14, 0.14, 0.18)
	var tip_mat := StandardMaterial3D.new()
	tip_mat.albedo_color = Color(0.75, 0.8, 0.85)
	tip_mat.emission_enabled = true
	tip_mat.emission = Color(0.5, 0.55, 0.6)
	tip_mat.emission_energy_multiplier = 0.8
	tip_box.material = tip_mat
	tip.mesh = tip_box
	tip.position = Vector3(0, 0, -0.4)
	arrow_model.add_child(tip)

	# Feather fletching — red
	var feather1 := MeshInstance3D.new()
	var f_box := BoxMesh.new()
	f_box.size = Vector3(0.16, 0.04, 0.12)
	var f_mat := StandardMaterial3D.new()
	f_mat.albedo_color = Color(0.85, 0.15, 0.15)
	f_box.material = f_mat
	feather1.mesh = f_box
	feather1.position = Vector3(0, 0.04, 0.3)
	arrow_model.add_child(feather1)

	# Second feather (rotated 90°)
	var feather2 := MeshInstance3D.new()
	var f_box2 := BoxMesh.new()
	f_box2.size = Vector3(0.04, 0.16, 0.12)
	f_box2.material = f_mat
	feather2.mesh = f_box2
	feather2.position = Vector3(0.04, 0, 0.3)
	arrow_model.add_child(feather2)

	# Collision shape
	var col := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.35
	col.shape = shape
	arrow.add_child(col)

	# Set position BEFORE add_child
	arrow.global_position = global_position + Vector3(0, 0.6, 0)

	# Rotate the arrow model to face the direction of travel
	# look_at needs a valid position, so we do it on the model child
	arrow_model.look_at(arrow_model.global_position + dir, Vector3.UP)

	# Store movement data
	arrow.set_meta("direction", dir)
	arrow.set_meta("speed", projectile_speed)
	arrow.set_meta("damage", damage)
	arrow.set_meta("lifetime", 3.0)

	# Connect hit signal BEFORE add_child
	arrow.body_entered.connect(_on_arrow_hit.bind(arrow))
	arrow.add_to_group("arrows")

	# Add to scene tree LAST
	get_tree().current_scene.add_child(arrow)


func _physics_process(delta: float) -> void:
	# Move all arrows
	for arrow: Node in get_tree().get_nodes_in_group("arrows"):
		if not is_instance_valid(arrow):
			continue
		var dir: Vector3 = arrow.get_meta("direction")
		var spd: float = arrow.get_meta("speed")
		var lt: float = arrow.get_meta("lifetime") - delta
		arrow.set_meta("lifetime", lt)
		arrow.global_position += dir * spd * delta
		if lt <= 0:
			arrow.queue_free()


func _on_arrow_hit(body: Node3D, arrow: Area3D) -> void:
	if not body.is_in_group("enemies"):
		return
	var arrow_damage: float = arrow.get_meta("damage")
	if body.has_method("take_damage"):
		body.take_damage(arrow_damage)
	if is_instance_valid(arrow):
		arrow.queue_free()


func upgrade() -> void:
	level += 1
	if ability_data:
		ability_data.level = level
		damage = ability_data.get_scaled_damage()
		cooldown = ability_data.get_scaled_cooldown()
	@warning_ignore("INTEGER_DIVISION")
	arrows_per_shot = 1 + level / 2
