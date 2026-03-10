# enemy_skeleton.gd — Skeleton archer: keeps distance from player and fires projectiles
# Projectile movement/damage handled by EnemyProjectileManager singleton
extends "res://scenes/enemies/enemy.gd"

# ─── Combat ranges ───
var preferred_distance: float = 5.0
var max_shoot_range: float = 10.0 # Won't shoot if further than this
var shoot_cooldown: float = 2.5
var _shoot_timer: float = 0.0
var projectile_speed: float = 8.0
var projectile_damage: float = 10.0

func _ready() -> void:
	super._ready()
	_shoot_timer = shoot_cooldown

func _move_toward_player(_delta: float) -> void:
	if not is_instance_valid(_player):
		return
	if not GameManager.debug_enable_movement:
		return

	var to_player := Vector3(
		_player.global_position.x - global_position.x,
		0.0,
		_player.global_position.z - global_position.z)
	var dist: float = to_player.length()
	var dir: Vector3 = to_player.normalized() if dist > 0.1 else Vector3.ZERO

	# Stay at preferred distance — chase if far, retreat if close, strafe if in range
	if dist > preferred_distance + 2.0:
		velocity = dir * speed
	elif dist < preferred_distance - 2.0:
		velocity = - dir * speed * 0.5
	else:
		# Strafe sideways in the sweet spot
		velocity = dir.rotated(Vector3.UP, PI / 2.0) * speed * 0.3

	velocity.y = 0.0
	move_and_slide()
	position.y = mesh_size.y * 0.5

	# Face player
	if _body_root and dir.length() > 0.01:
		var target_angle: float = atan2(dir.x, dir.z)
		_body_root.rotation.y = lerp_angle(_body_root.rotation.y, target_angle, 0.1)

func _physics_process(delta: float) -> void:
	super._physics_process(delta)

	# Only shoot if close enough
	_shoot_timer -= delta
	if _shoot_timer <= 0.0 and is_instance_valid(_player):
		var dist_to_player: float = global_position.distance_to(_player.global_position)
		if dist_to_player <= max_shoot_range:
			_shoot_timer = shoot_cooldown
			_fire_projectile()
		else:
			_shoot_timer = 0.5 # Re-check soon

func _fire_projectile() -> void:
	if not is_instance_valid(_player):
		return

	var dir := Vector3(
		_player.global_position.x - global_position.x,
		0.0,
		_player.global_position.z - global_position.z).normalized()

	# ─── Create a simple Node3D projectile (NOT Area3D) ───
	# No physics needed — EnemyProjectileManager handles movement + distance-based damage
	var proj := Node3D.new()
	proj.global_position = global_position + Vector3(0, 0.5, 0)

	# Visual — glowing fireball sphere
	var mesh_inst := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.15
	sphere.height = 0.30
	sphere.radial_segments = 8
	sphere.rings = 4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.25, 0.15)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.35, 0.1)
	mat.emission_energy_multiplier = 3.0
	sphere.material = mat
	mesh_inst.mesh = sphere
	proj.add_child(mesh_inst)

	# Smaller trail/glow sphere behind
	var trail := MeshInstance3D.new()
	var trail_sphere := SphereMesh.new()
	trail_sphere.radius = 0.08
	trail_sphere.height = 0.16
	var trail_mat := StandardMaterial3D.new()
	trail_mat.albedo_color = Color(1.0, 0.5, 0.2, 0.6)
	trail_mat.emission_enabled = true
	trail_mat.emission = Color(1.0, 0.4, 0.1)
	trail_mat.emission_energy_multiplier = 2.0
	trail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	trail_sphere.material = trail_mat
	trail.mesh = trail_sphere
	trail.position = - dir * 0.2 # Slightly behind the main sphere
	proj.add_child(trail)

	# Store data as meta for the manager to read
	proj.set_meta("direction", dir)
	proj.set_meta("speed", projectile_speed)
	proj.set_meta("damage", projectile_damage)
	proj.set_meta("lifetime", 6.0)

	# Add to group so manager processes it
	proj.add_to_group("enemy_projectiles")

	# Add to scene
	get_tree().current_scene.add_child(proj)
