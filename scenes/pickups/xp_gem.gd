# xp_gem.gd — 3D glowing XP orb (Minecraft-style) with magnet effect and merge system
extends Area3D

# ─── XP Value ───
var xp_value: int = 5
var base_xp_value: int = 5 # Original value before merging

# ─── Merge System ───
var merge_level: int = 0 # 0–5, each merge increases level
const MAX_MERGE_LEVEL: int = 5
const MERGE_RADIUS: float = 2.0 # How close gems must be to merge
const MERGE_CHECK_INTERVAL: float = 0.5 # Seconds between merge scans
var _merge_timer: float = 0.0
var _is_merging: bool = false # True while being absorbed by another gem
var _merge_target: Node3D = null # The gem we're moving toward to merge into

# ─── Magnet / Pickup ───
var _is_magnetized: bool = false
var _player: Node3D = null
var _magnet_speed: float = 12.0
var _bob_time: float = 0.0

# ─── Visual References ───
var _mesh_inst: MeshInstance3D = null
var _material: StandardMaterial3D = null

# ─── Level Visual Data ───
# [radius, color, emission_color, emission_energy]
# Smaller scale values to prevent oversized orbs
const LEVEL_VISUALS: Array = [
	[0.12, Color(0.2, 1.0, 0.3), Color(0.1, 0.8, 0.2), 2.0], # Level 0 — small green
	[0.15, Color(0.3, 1.0, 0.4), Color(0.2, 0.9, 0.3), 2.5], # Level 1
	[0.18, Color(0.4, 1.0, 0.5), Color(0.3, 1.0, 0.4), 3.0], # Level 2
	[0.22, Color(0.3, 0.9, 0.8), Color(0.2, 0.8, 0.7), 3.5], # Level 3 — teal
	[0.26, Color(0.3, 0.7, 1.0), Color(0.2, 0.6, 1.0), 4.0], # Level 4 — blue
	[0.30, Color(1.0, 0.85, 0.2), Color(1.0, 0.75, 0.1), 5.0], # Level 5 — gold
]

const BASE_RADIUS: float = 0.12 # Must match LEVEL_VISUALS[0][0]


func _ready() -> void:
	add_to_group("xp_gems")
	collision_layer = 16 # pickups
	collision_mask = 1 # player
	body_entered.connect(_on_body_entered)
	_player = get_tree().get_first_node_in_group("player") as Node3D

	# Create glowing orb visual (Minecraft XP style — sphere)
	_mesh_inst = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = BASE_RADIUS
	sphere.height = BASE_RADIUS * 2.0
	sphere.radial_segments = 12
	sphere.rings = 6
	_material = StandardMaterial3D.new()
	_material.albedo_color = Color(0.2, 1.0, 0.3)
	_material.emission_enabled = true
	_material.emission = Color(0.1, 0.8, 0.2)
	_material.emission_energy_multiplier = 2.0
	sphere.material = _material
	_mesh_inst.mesh = sphere
	add_child(_mesh_inst)

	# Collision
	var col := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.3
	col.shape = shape
	add_child(col)

	position.y = 0.3

	# Stagger merge timer so all gems don't check on the same frame
	_merge_timer = randf_range(0.0, MERGE_CHECK_INTERVAL)


func _physics_process(delta: float) -> void:
	# ─── If being absorbed into another gem, just move toward target ───
	if _is_merging:
		if not is_instance_valid(_merge_target):
			_is_merging = false
			_merge_target = null
			return
		var dir: Vector3 = (_merge_target.global_position - global_position)
		if dir.length() < 0.3:
			_complete_merge_into_target()
			return
		global_position += dir.normalized() * 15.0 * delta
		return

	if not is_instance_valid(_player):
		return

	# ─── Bobbing animation ───
	_bob_time += delta * 3.0
	position.y = 0.3 + sin(_bob_time) * 0.1

	# ─── Spin ───
	rotate_y(delta * 2.0)

	# ─── Magnet pickup ───
	var dist: float = Vector2(
		global_position.x - _player.global_position.x,
		global_position.z - _player.global_position.z).length()
	var pickup_range: float = GameManager.get_stat("pickup_range")

	if dist < pickup_range:
		_is_magnetized = true

	if _is_magnetized:
		var dir: Vector3 = (_player.global_position - global_position).normalized()
		global_position += dir * _magnet_speed * delta
		if dist < 0.8:
			_collect()
		return # Don't try to merge while being picked up

	# ─── Merge scan (only when not magnetized) ───
	_merge_timer -= delta
	if _merge_timer <= 0:
		_merge_timer = MERGE_CHECK_INTERVAL
		_scan_for_merge()


# ═══════════════════════════════════════
# MERGE SYSTEM
# ═══════════════════════════════════════

func _scan_for_merge() -> void:
	"""Find the nearest eligible gem and start merging toward it."""
	if merge_level >= MAX_MERGE_LEVEL:
		return

	var best_gem: Node3D = null
	var best_dist: float = MERGE_RADIUS

	for gem: Node in get_tree().get_nodes_in_group("xp_gems"):
		if gem == self:
			continue
		if gem.get("_is_merging") == true:
			continue
		if gem.get("merge_level") != null and gem.merge_level >= MAX_MERGE_LEVEL:
			continue

		var d: float = global_position.distance_to(gem.global_position)
		if d < best_dist:
			best_dist = d
			best_gem = gem as Node3D

	if best_gem != null:
		var their_level: int = best_gem.get("merge_level") if best_gem.get("merge_level") != null else 0
		if merge_level < their_level or (merge_level == their_level and get_instance_id() < best_gem.get_instance_id()):
			_is_merging = true
			_merge_target = best_gem


func _complete_merge_into_target() -> void:
	"""Give our XP to the target gem and destroy ourselves."""
	if is_instance_valid(_merge_target) and _merge_target.has_method("absorb_gem"):
		_merge_target.absorb_gem(xp_value, merge_level)
	queue_free()


func absorb_gem(incoming_xp: int, _incoming_level: int) -> void:
	"""Receive XP from a merging gem and level up."""
	xp_value += incoming_xp
	merge_level = mini(merge_level + 1, MAX_MERGE_LEVEL)
	_update_visuals()


func _update_visuals() -> void:
	"""Update orb size, color, and glow based on merge level."""
	if not _mesh_inst or not _material:
		return

	var level_data: Array = LEVEL_VISUALS[merge_level]
	var new_radius: float = level_data[0]
	var new_color: Color = level_data[1]
	var new_emission: Color = level_data[2]
	var new_energy: float = level_data[3]

	# Scale the mesh instance (ratio of new radius to base radius)
	var scale_factor: float = new_radius / BASE_RADIUS
	var tween := create_tween()
	tween.tween_property(_mesh_inst, "scale", Vector3.ONE * scale_factor, 0.2) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)

	_material.albedo_color = new_color
	_material.emission = new_emission
	_material.emission_energy_multiplier = new_energy


# ═══════════════════════════════════════
# PICKUP
# ═══════════════════════════════════════

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		_collect()


func _collect() -> void:
	GameManager.add_xp(xp_value)
	queue_free()
