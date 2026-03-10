# redstone_beam.gd — 3D continuous laser beam
extends Node3D

var ability_data: AbilityData
var damage_per_tick: float = 5.0
var tick_rate: float = 0.15
var beam_range: float = 10.0
var level: int = 1

var _tick_timer: float = 0.0
var _beam_mesh: MeshInstance3D = null
var _beam_mat: StandardMaterial3D = null
var _target: Node3D = null

# Cooldown and Duration Mechanics
var fire_duration: float = 1.0 # Fires for 1 second
var cooldown: float = 3.0 # Waits for 3 seconds
var _is_firing: bool = false
var _state_timer: float = 0.0

func initialize(data: AbilityData) -> void:
	ability_data = data
	damage_per_tick = data.get_scaled_damage() * 0.3
	level = data.level
	beam_range = 8.0 + level * 1.5

func _ready() -> void:
	# Create the beam mesh
	_beam_mesh = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.06
	cyl.bottom_radius = 0.06
	cyl.height = 1.0
	_beam_mat = StandardMaterial3D.new()
	_beam_mat.albedo_color = Color(1.0, 0.15, 0.15, 0.9)
	_beam_mat.emission_enabled = true
	_beam_mat.emission = Color(1.0, 0.2, 0.1)
	_beam_mat.emission_energy_multiplier = 4.0
	_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beam_mat.no_depth_test = true
	cyl.material = _beam_mat
	_beam_mesh.mesh = cyl
	_beam_mesh.visible = false
	# Add beam to the scene root so it's independent of player rotation
	add_child(_beam_mesh)

func _process(delta: float) -> void:
	if GameManager.is_paused or GameManager.is_game_over:
		_beam_mesh.visible = false
		return
		
	# Handle State Machine (Firing vs Cooldown)
	_state_timer -= delta
	
	if _is_firing:
		if _state_timer <= 0:
			# Stop firing, start cooldown
			_is_firing = false
			_state_timer = cooldown
			_beam_mesh.visible = false
			return
	else:
		if _state_timer <= 0:
			# Finish cooldown, start firing
			_is_firing = true
			_state_timer = fire_duration
		else:
			# Still cooling down
			_beam_mesh.visible = false
			return

	_target = _find_nearest_enemy()
	if not is_instance_valid(_target):
		_beam_mesh.visible = false
		return

	_beam_mesh.visible = true

	# Get start (player position) and end (enemy position)
	var start: Vector3 = global_position + Vector3(0, 0.5, 0)
	var end: Vector3 = _target.global_position + Vector3(0, 0.5, 0)
	var diff: Vector3 = end - start
	var dist: float = diff.length()

	if dist < 0.1:
		_beam_mesh.visible = false
		return

	# Position beam at the midpoint between start and end
	_beam_mesh.global_position = (start + end) / 2.0

	# The CylinderMesh extends along +Y by default
	# We need to rotate it so +Y points from start to end
	var up_dir: Vector3 = diff.normalized()
	# Build a transform that points +Y along up_dir
	var beam_basis := Basis()
	if absf(up_dir.dot(Vector3.UP)) < 0.99:
		beam_basis = Basis.looking_at(-up_dir, Vector3.UP)
		beam_basis = beam_basis.rotated(beam_basis.x, PI / 2.0)
	else:
		beam_basis = Basis.looking_at(-up_dir, Vector3.FORWARD)
		beam_basis = beam_basis.rotated(beam_basis.x, PI / 2.0)

	_beam_mesh.global_basis = beam_basis

	# Scale Y to match distance
	_beam_mesh.scale = Vector3(1, dist, 1)

	# Pulsate beam width
	var pulse: float = 1.0 + sin(Time.get_ticks_msec() * 0.01) * 0.4
	_beam_mesh.scale.x = pulse
	_beam_mesh.scale.z = pulse

	# Deal damage on tick
	_tick_timer -= delta
	if _tick_timer <= 0:
		_tick_timer = tick_rate
		_deal_piercing_damage()

func _find_nearest_enemy() -> Node3D:
	var enemies: Array[Node] = get_tree().get_nodes_in_group("enemies")
	var nearest: Node3D = null
	var nearest_dist: float = beam_range
	for enemy: Node in enemies:
		if not is_instance_valid(enemy):
			continue
		var dist: float = global_position.distance_to(enemy.global_position)
		if dist < nearest_dist:
			nearest_dist = dist
			nearest = enemy as Node3D
	return nearest

func _deal_piercing_damage() -> void:
	if not is_instance_valid(_target):
		return
	var start: Vector3 = global_position
	var beam_dir: Vector3 = (_target.global_position - start)
	beam_dir.y = 0
	if beam_dir.length() < 0.01:
		return
	beam_dir = beam_dir.normalized()

	var enemies: Array[Node] = get_tree().get_nodes_in_group("enemies")
	for enemy: Node in enemies:
		if not is_instance_valid(enemy):
			continue
		var to_enemy: Vector3 = enemy.global_position - start
		to_enemy.y = 0
		var dist: float = to_enemy.length()
		if dist > beam_range or dist < 0.1:
			continue
		var proj: float = to_enemy.dot(beam_dir)
		if proj < 0:
			continue
		# Cross product for perpendicular distance
		var cross: Vector3 = to_enemy.cross(beam_dir)
		var perp: float = cross.length()
		if perp < 1.0:
			if enemy.has_method("take_damage"):
				enemy.take_damage(damage_per_tick)

func upgrade() -> void:
	level += 1
	if ability_data:
		ability_data.level = level
		damage_per_tick = ability_data.get_scaled_damage() * 0.3
	beam_range = 8.0 + level * 1.5
	fire_duration = 1.0 + (level * 0.2) # Fires slightly longer
	cooldown = maxf(1.0, 3.0 - (level * 0.2)) # Less cooldown per level
