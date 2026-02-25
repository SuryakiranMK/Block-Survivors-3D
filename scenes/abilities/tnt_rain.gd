# tnt_rain.gd — 3D TNT cubes that fall from the sky and explode
extends Node3D

var ability_data: AbilityData
var damage: float = 30.0
var cooldown: float = 2.0
var explosion_radius: float = 3.0
var spawn_range: float = 6.0
var level: int = 1
var explosions_per_drop: int = 1
var _timer: float = 0.0

func initialize(data: AbilityData) -> void:
	ability_data = data
	damage = data.get_scaled_damage()
	cooldown = data.get_scaled_cooldown()
	level = data.level
	explosions_per_drop = level

func _process(delta: float) -> void:
	if GameManager.is_paused or GameManager.is_game_over:
		return
	_timer -= delta
	if _timer <= 0:
		_timer = cooldown
		_drop_tnt()

func _drop_tnt() -> void:
	for i: int in explosions_per_drop:
		var offset := Vector3(
			randf_range(-spawn_range, spawn_range), 0,
			randf_range(-spawn_range, spawn_range))
		var target_pos: Vector3 = global_position + offset
		target_pos.y = 0.4

		# Create TNT block
		var tnt := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.5, 0.6, 0.5)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.85, 0.2, 0.15)
		box.material = mat
		tnt.mesh = box
		tnt.global_position = target_pos + Vector3(0, 8, 0) # Start high
		get_tree().current_scene.add_child(tnt)

		# Animate fall
		var tween := tnt.create_tween()
		tween.tween_property(tnt, "global_position", target_pos, 0.4).set_ease(Tween.EASE_IN)
		tween.tween_callback(_explode.bind(target_pos, tnt))

func _explode(pos: Vector3, tnt_node: Node) -> void:
	if is_instance_valid(tnt_node):
		tnt_node.queue_free()

	# Screen shake
	var cam: Node = get_tree().current_scene.get_node_or_null("Camera3D")
	if cam and cam.has_method("shake"):
		cam.shake(0.4, 0.15)

	# Visual explosion — expanding sphere
	var explosion := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.6, 0.1, 0.8)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.4, 0.0)
	mat.emission_energy_multiplier = 3.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sphere.material = mat
	explosion.mesh = sphere
	explosion.global_position = pos
	get_tree().current_scene.add_child(explosion)

	var exp_tween := explosion.create_tween()
	exp_tween.set_parallel(true)
	exp_tween.tween_property(explosion, "scale", Vector3(6, 6, 6), 0.3)
	exp_tween.tween_property(mat, "albedo_color:a", 0.0, 0.3)
	exp_tween.set_parallel(false)
	exp_tween.tween_callback(explosion.queue_free)

	# Damage enemies in radius
	var enemies: Array[Node] = get_tree().get_nodes_in_group("enemies")
	for enemy: Node in enemies:
		if not is_instance_valid(enemy):
			continue
		var dist_xz: float = Vector2(
			pos.x - enemy.global_position.x,
			pos.z - enemy.global_position.z).length()
		if dist_xz <= explosion_radius:
			if enemy.has_method("take_damage"):
				enemy.take_damage(damage)

func upgrade() -> void:
	level += 1
	if ability_data:
		ability_data.level = level
		damage = ability_data.get_scaled_damage()
		cooldown = ability_data.get_scaled_cooldown()
	explosions_per_drop = level
	spawn_range = 6.0 + level * 1.0
