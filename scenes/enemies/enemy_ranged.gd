# enemy_ranged.gd — Ranged mage: 4-phase AI with fireball attacks
# Uses same distance-based damage system as skeleton (via EnemyProjectileManager)
extends "res://scenes/enemies/enemy.gd"

# ─── Behavior Distances ───
var attack_range: float = 8.0
var min_distance: float = 4.0
var sweet_spot_margin: float = 1.0

# ─── Shooting ───
var shoot_cooldown: float = 2.0
var _shoot_timer: float = 0.0
var projectile_speed: float = 10.0
var projectile_damage: float = 8.0

# ─── Phase ───
enum Phase {CHASE, ATTACK, KITE, STRAFE}
var _current_phase: Phase = Phase.CHASE


func _ready() -> void:
	super._ready()
	_shoot_timer = shoot_cooldown


func _move_toward_player(_delta: float) -> void:
	if not is_instance_valid(_player):
		return

	var to_player := Vector3(
		_player.global_position.x - global_position.x,
		0.0,
		_player.global_position.z - global_position.z)
	var dist: float = to_player.length()
	var dir: Vector3 = to_player.normalized() if dist > 0.1 else Vector3.ZERO

	if dist > attack_range + sweet_spot_margin:
		_current_phase = Phase.CHASE
	elif dist < min_distance:
		_current_phase = Phase.KITE
	elif dist > attack_range - sweet_spot_margin:
		_current_phase = Phase.STRAFE
	else:
		_current_phase = Phase.ATTACK

	match _current_phase:
		Phase.CHASE:
			velocity = dir * speed
		Phase.ATTACK:
			velocity = Vector3.ZERO
		Phase.KITE:
			velocity = - dir * speed * 0.6
		Phase.STRAFE:
			velocity = dir.rotated(Vector3.UP, PI / 2.0) * speed * 0.3

	velocity.y = 0.0
	move_and_slide()
	position.y = 0.5

	if _body_root and dir.length() > 0.01:
		var target_angle: float = atan2(dir.x, dir.z)
		_body_root.rotation.y = lerp_angle(_body_root.rotation.y, target_angle, 0.1)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_shoot_timer -= delta
	if _shoot_timer <= 0 and _current_phase != Phase.CHASE and is_instance_valid(_player):
		var dist_to_player: float = global_position.distance_to(_player.global_position)
		if dist_to_player <= attack_range + 2.0: # Only shoot when reasonably close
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

	# Simple Node3D projectile — NOT Area3D, no physics needed
	var proj := Node3D.new()
	proj.global_position = global_position + Vector3(0, 0.5, 0)

	# Visual — purple magic orb
	var mesh_inst := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.12
	sphere.height = 0.24
	sphere.radial_segments = 8
	sphere.rings = 4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.7, 0.2, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.6, 0.15, 0.9)
	mat.emission_energy_multiplier = 3.0
	sphere.material = mat
	mesh_inst.mesh = sphere
	proj.add_child(mesh_inst)

	# Trail glow
	var trail := MeshInstance3D.new()
	var trail_sph := SphereMesh.new()
	trail_sph.radius = 0.07
	trail_sph.height = 0.14
	var trail_mat := StandardMaterial3D.new()
	trail_mat.albedo_color = Color(0.8, 0.3, 1.0, 0.5)
	trail_mat.emission_enabled = true
	trail_mat.emission = Color(0.5, 0.1, 0.8)
	trail_mat.emission_energy_multiplier = 2.0
	trail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	trail_sph.material = trail_mat
	trail.mesh = trail_sph
	trail.position = - dir * 0.15
	proj.add_child(trail)

	# Data for the manager
	proj.set_meta("direction", dir)
	proj.set_meta("speed", projectile_speed)
	proj.set_meta("damage", projectile_damage)
	proj.set_meta("lifetime", 6.0)
	proj.add_to_group("enemy_projectiles")

	get_tree().current_scene.add_child(proj)
