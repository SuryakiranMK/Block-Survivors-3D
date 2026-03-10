# basic_bow.gd — Player's basic passive targeted attack
# Fires visible arrows with trail particles that piece or stick into enemies
extends Node3D

var ability_data: AbilityData
var damage: float = 10.0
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
	arrows_per_shot = 1 + level / 3

func _process(delta: float) -> void:
	if GameManager.is_paused or GameManager.is_game_over:
		return
		
	# Only tick cooldown if bow is active weapon
	if GameManager.active_basic_weapon != "basic_bow":
		return
		
	_timer -= delta
	if _timer <= 0:
		_timer = cooldown
		_fire_volley()

func _fire_volley() -> void:
	var targets: Array[Node3D] = _find_nearest_enemies(arrows_per_shot)
	if targets.is_empty():
		return
		
	# Face the nearest enemy
	if targets.size() > 0:
		var target: Node3D = targets[0]
		var player: Node = get_tree().get_first_node_in_group("player")
		if player and player.has_method("face_target"):
			player.face_target(target.global_position, 0.4)

	# Stagger spawning slightly for multishot
	for i: int in targets.size():
		var delay: float = 0.05 * i
		if delay > 0:
			get_tree().create_timer(delay).timeout.connect(_spawn_arrow.bind(targets[i]))
		else:
			_spawn_arrow(targets[i])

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

	# ─── Load the new Minecraft Arrow GLB model ───
	var arrow_scene: PackedScene = load("res://assets/arrow/arrow.gltf")
	var arrow_model := arrow_scene.instantiate() as Node3D
	
	# Create a wrapper. We rotate arrow_wrapper toward the target,
	# and we rotate arrow_model INSIDE it to face the correct way.
	var arrow_wrapper := Node3D.new()
	arrow_wrapper.name = "Wrapper"
	arrow.add_child(arrow_wrapper)
	
	# Scale the arrow
	arrow_model.scale = Vector3(0.7, 0.7, 0.7)
	
	# Rotate the arrow mesh so its tip points "Forward" (negative Z axis).
	arrow_model.rotation_degrees.y = 0
	
	arrow_wrapper.add_child(arrow_model)
	
	# ─── Trail particles ───
	var trail := GPUParticles3D.new()
	trail.amount = 20
	trail.lifetime = 0.3
	trail.explosiveness = 0.0
	trail.fixed_fps = 60
	trail.local_coords = false
	
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0, 0, 0)
	mat.spread = 5.0
	mat.initial_velocity_min = 0.2
	mat.initial_velocity_max = 0.5
	mat.gravity = Vector3(0, -1, 0)
	mat.scale_min = 0.08
	mat.scale_max = 0.15
	mat.color = Color(1.0, 0.9, 0.5, 0.9)
	var color_ramp := GradientTexture1D.new()
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1.0, 0.95, 0.6, 1.0))
	gradient.set_color(1, Color(1.0, 0.6, 0.2, 0.0))
	color_ramp.gradient = gradient
	mat.color_ramp = color_ramp
	trail.process_material = mat
	
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.06, 0.06)
	var mesh_mat := StandardMaterial3D.new()
	mesh_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mesh_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh_mat.albedo_color = Color(1.0, 0.9, 0.5)
	mesh_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material = mesh_mat
	trail.draw_pass_1 = mesh
	
	arrow.add_child(trail)

	# Collision shape
	var col := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.35
	col.shape = shape
	arrow.add_child(col)

	# Store movement data
	arrow.set_meta("direction", dir)
	arrow.set_meta("speed", projectile_speed)
	arrow.set_meta("damage", damage)
	arrow.set_meta("lifetime", 3.0)

	# Connect hit signal BEFORE add_child
	arrow.body_entered.connect(_on_arrow_hit.bind(arrow))
	arrow.add_to_group("arrows")

	# Add to scene tree first, then set position so global_position is valid
	get_tree().current_scene.add_child(arrow)
	arrow.global_position = global_position + Vector3(0, 0.6, 0)

	# Rotate the arrow wrapper to face the direction of travel
	arrow_wrapper.look_at(arrow.global_position + dir, Vector3.UP)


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
		# Keep arrow visually rotated to face its movement direction
		var wrapper := arrow.get_node_or_null("Wrapper")
		if wrapper:
			wrapper.look_at(arrow.global_position + dir, Vector3.UP)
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
	arrows_per_shot = 1 + level / 3
