# bow_volley.gd — Arrow Rain: arrows fall from the sky in a radius around the player
# Similar to Clash Royale's arrow rain ability
extends Node3D

var ability_data: AbilityData
var damage: float = 12.0
var cooldown: float = 2.5
var spawn_range: float = 6.0 # Radius around the player where arrows rain
var fall_height: float = 10.0 # How high arrows spawn above ground
var fall_duration: float = 0.35 # How long each arrow takes to fall
var arrows_per_volley: int = 8 # Number of arrows per volley
var volley_spread_time: float = 0.4 # Arrows stagger over this duration
var level: int = 1
var _timer: float = 0.0

func initialize(data: AbilityData) -> void:
	ability_data = data
	damage = data.get_scaled_damage()
	cooldown = data.get_scaled_cooldown()
	level = data.level
	arrows_per_volley = 6 + level * 2

func _process(delta: float) -> void:
	if GameManager.is_paused or GameManager.is_game_over:
		return
	_timer -= delta
	if _timer <= 0:
		_timer = cooldown
		_rain_arrows()

func _rain_arrows() -> void:
	for i: int in arrows_per_volley:
		# Stagger arrow spawns across the volley_spread_time
		var delay: float = randf() * volley_spread_time
		get_tree().create_timer(delay).timeout.connect(_spawn_rain_arrow)


func _spawn_rain_arrow() -> void:
	# Pick a random landing spot within spawn_range of the player
	var offset := Vector3(
		randf_range(-spawn_range, spawn_range), 0,
		randf_range(-spawn_range, spawn_range))
	var land_pos: Vector3 = global_position + offset
	land_pos.y = 0.05 # Just above ground level

	# Start position: high above the landing spot, slightly offset for angled fall
	var start_pos: Vector3 = land_pos + Vector3(randf_range(-1.5, 1.5), fall_height, randf_range(-1.5, 1.5))

	var arrow := Area3D.new()
	arrow.collision_layer = 4 # player_projectiles
	arrow.collision_mask = 2 # enemy layer
	# Disable collision until the arrow lands (monitorable off during fall)
	arrow.monitoring = false

	# ─── Load the arrow model ───
	var arrow_scene: PackedScene = load("res://assets/arrow/arrow.gltf")
	var arrow_model := arrow_scene.instantiate() as Node3D

	var arrow_wrapper := Node3D.new()
	arrow_wrapper.name = "Wrapper"
	arrow.add_child(arrow_wrapper)

	arrow_model.scale = Vector3(0.7, 0.7, 0.7)
	arrow_wrapper.add_child(arrow_model)

	# ─── Trail particles ───
	var trail := GPUParticles3D.new()
	trail.amount = 16
	trail.lifetime = 0.25
	trail.explosiveness = 0.0
	trail.fixed_fps = 60
	trail.local_coords = false

	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0, 1, 0)
	mat.spread = 10.0
	mat.initial_velocity_min = 0.3
	mat.initial_velocity_max = 0.6
	mat.gravity = Vector3(0, -2, 0)
	mat.scale_min = 0.05
	mat.scale_max = 0.12
	mat.color = Color(1.0, 0.9, 0.5, 0.8)
	var color_ramp := GradientTexture1D.new()
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1.0, 0.95, 0.6, 1.0))
	gradient.set_color(1, Color(1.0, 0.6, 0.2, 0.0))
	color_ramp.gradient = gradient
	mat.color_ramp = color_ramp
	trail.process_material = mat

	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.05, 0.05)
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

	# Add to scene and set start position
	get_tree().current_scene.add_child(arrow)
	arrow.global_position = start_pos

	# Point the arrow model downward toward the landing spot
	var fall_dir: Vector3 = (land_pos - start_pos).normalized()
	arrow_wrapper.look_at(arrow.global_position + fall_dir, Vector3.UP)

	# Animate the arrow falling down with a tween
	var tween := arrow.create_tween()
	tween.tween_property(arrow, "global_position", land_pos, fall_duration).set_ease(Tween.EASE_IN)
	tween.tween_callback(_on_arrow_landed.bind(land_pos, arrow))


func _on_arrow_landed(pos: Vector3, arrow: Area3D) -> void:
	# Deal damage to all enemies near the landing spot
	var hit_radius: float = 1.0
	var enemies: Array[Node] = get_tree().get_nodes_in_group("enemies")
	for enemy: Node in enemies:
		if not is_instance_valid(enemy):
			continue
		var dist_xz: float = Vector2(
			pos.x - enemy.global_position.x,
			pos.z - enemy.global_position.z).length()
		if dist_xz <= hit_radius:
			if enemy.has_method("take_damage"):
				enemy.take_damage(damage)

	# Brief stick-in-ground effect, then remove
	if is_instance_valid(arrow):
		# Stop trail particles
		var trail_node := arrow.get_node_or_null("GPUParticles3D")
		if trail_node and trail_node is GPUParticles3D:
			(trail_node as GPUParticles3D).emitting = false

		var fade_tween := arrow.create_tween()
		fade_tween.tween_interval(0.5) # Arrow sticks in ground briefly
		fade_tween.tween_callback(arrow.queue_free)


func upgrade() -> void:
	level += 1
	if ability_data:
		ability_data.level = level
		damage = ability_data.get_scaled_damage()
		cooldown = ability_data.get_scaled_cooldown()
	arrows_per_volley = 6 + level * 2
	spawn_range = 6.0 + level * 0.5
