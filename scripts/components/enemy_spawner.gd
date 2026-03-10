# enemy_spawner.gd — Spawns 3D enemies with formula-based difficulty, wave sizes, and horde events
extends Node3D

# ─── Signals ───
signal horde_spawned(count: int)

# ─── Spawn Positioning ───
@export var spawn_distance_min: float = 28.0 # Well outside camera view (~15u visible)
@export var spawn_distance_max: float = 40.0
@export var spawn_jitter: float = 3.0 # Random offset so enemies don't form perfect circles

# ─── Wave Spawning ───
@export var base_spawn_interval: float = 1.5 # Seconds between waves
@export var min_spawn_interval: float = 0.25 # Floor — never faster than this
@export var base_wave_size: int = 1 # Starting enemies per wave
@export var max_enemies: int = 200 # Hard cap on total alive enemies

# ─── Horde Event ───
@export var horde_check_interval: float = 20.0 # Check every ~20 seconds
@export var base_horde_chance: float = 0.15 # 15% starting chance
@export var max_horde_chance: float = 0.60 # Cap at 60%
@export var horde_spawn_radius: float = 20.0 # Circle radius for horde spawns (outside camera)
@export var base_horde_count: int = 8 # Base enemies in a horde ring

# ─── Internal State ───
var enemy_types: Array[Dictionary] = []
var _spawn_timer: float = 0.0
var _horde_timer: float = 0.0
var _player: Node3D = null
var _enemy_scene: PackedScene = preload("res://scenes/enemies/Enemy.tscn")

func _ready() -> void:
	# ─── Define enemy types with spawn weights ───
	var zombie_data := EnemyData.new()
	zombie_data.name = "Zombie"
	zombie_data.max_hp = 15.0
	zombie_data.damage = 5.0
	zombie_data.speed = 4.0
	zombie_data.xp_value = 3
	zombie_data.color = Color(0.3, 0.7, 0.3)
	zombie_data.size_scale = 0.9
	zombie_data.mesh_size = Vector3(0.7, 0.9, 0.7)

	var skeleton_data := EnemyData.new()
	skeleton_data.name = "Skeleton"
	skeleton_data.max_hp = 10.0
	skeleton_data.damage = 3.0
	skeleton_data.speed = 2.5
	skeleton_data.xp_value = 5
	skeleton_data.color = Color(0.85, 0.85, 0.75)
	skeleton_data.size_scale = 0.9
	skeleton_data.mesh_size = Vector3(0.6, 1.1, 0.6)

	var golem_data := EnemyData.new()
	golem_data.name = "Golem"
	golem_data.max_hp = 60.0
	golem_data.damage = 12.0
	golem_data.speed = 1.5
	golem_data.xp_value = 10
	golem_data.color = Color(0.5, 0.35, 0.25)
	golem_data.size_scale = 1.3
	golem_data.mesh_size = Vector3(1.0, 1.4, 1.0)

	enemy_types = [
		{"data": zombie_data, "weight": 60.0, "script": "res://scenes/enemies/enemy_zombie.gd"},
		{"data": skeleton_data, "weight": 5.0, "script": "res://scenes/enemies/enemy_skeleton.gd"},
		{"data": golem_data, "weight": 15.0, "script": "res://scenes/enemies/enemy_golem.gd"},
	]

	# Stagger initial timers slightly
	_spawn_timer = 0.5
	_horde_timer = horde_check_interval


func _process(delta: float) -> void:
	if GameManager.is_paused or GameManager.is_game_over:
		return
		
	if not GameManager.debug_enable_spawning:
		return

	if not _player:
		_player = get_tree().get_first_node_in_group("player") as Node3D
		return

	var difficulty: float = GameManager.difficulty_multiplier

	# ─── Regular wave spawning ───
	_spawn_timer -= delta
	if _spawn_timer <= 0:
		_spawn_timer = _get_spawn_interval(difficulty)
		_spawn_wave(difficulty)

	# ─── Horde event check ───
	_horde_timer -= delta
	if _horde_timer <= 0:
		_horde_timer = horde_check_interval
		_try_horde_event(difficulty)


# ═══════════════════════════════════════
# WAVE SPAWNING
# ═══════════════════════════════════════

func _get_spawn_interval(difficulty: float) -> float:
	"""Interval shrinks with difficulty but never goes below minimum."""
	var interval: float = base_spawn_interval / (1.0 + difficulty * 0.3)
	return maxf(interval, min_spawn_interval)


func _get_wave_size(difficulty: float) -> int:
	"""Wave size grows continuously with difficulty."""
	return base_wave_size + int(difficulty * 1.5)


func _spawn_wave(difficulty: float) -> void:
	"""Spawn a group of enemies in random positions around the player."""
	var current_count: int = get_tree().get_nodes_in_group("enemies").size()
	var wave_size: int = _get_wave_size(difficulty)

	for i: int in wave_size:
		if current_count + i >= max_enemies:
			break
		_spawn_single_enemy(_get_random_spawn_position(), difficulty)


# ═══════════════════════════════════════
# HORDE EVENT
# ═══════════════════════════════════════

func _try_horde_event(difficulty: float) -> void:
	"""Roll for a horde event — chance increases with difficulty."""
	var chance: float = minf(base_horde_chance + difficulty * 0.05, max_horde_chance)
	if randf() > chance:
		return # No horde this time

	var current_count: int = get_tree().get_nodes_in_group("enemies").size()
	var horde_count: int = base_horde_count + int(difficulty * 3.0)
	var spawned: int = 0

	# Spawn enemies in a full circle around the player
	for i: int in horde_count:
		if current_count + spawned >= max_enemies:
			break
		var angle: float = (float(i) / float(horde_count)) * TAU
		# Add slight variation so it's not a perfect ring
		var radius: float = horde_spawn_radius + randf_range(-2.0, 2.0)
		var offset := Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
		var spawn_pos: Vector3 = _player.global_position + offset
		spawn_pos.y = 0.5
		_spawn_single_enemy(spawn_pos, difficulty)
		spawned += 1

	if spawned > 0:
		horde_spawned.emit(spawned)


# ═══════════════════════════════════════
# SPAWN HELPERS
# ═══════════════════════════════════════

func _get_random_spawn_position() -> Vector3:
	"""Random position outside camera view with jitter so it's not a perfect circle."""
	var angle: float = randf() * TAU
	var dist: float = randf_range(spawn_distance_min, spawn_distance_max)
	var jitter := Vector3(
		randf_range(-spawn_jitter, spawn_jitter),
		0.0,
		randf_range(-spawn_jitter, spawn_jitter))
	var pos: Vector3 = _player.global_position + Vector3(
		cos(angle) * dist, 0.5, sin(angle) * dist) + jitter
	pos.y = 0.5
	return pos


func _spawn_single_enemy(spawn_pos: Vector3, difficulty: float) -> void:
	"""Instantiate one enemy at spawn_pos with difficulty scaling applied."""
	var type_info: Dictionary = _pick_weighted_type()

	var enemy: Node = _enemy_scene.instantiate()
	var script_res: Resource = load(type_info.script)
	if script_res:
		enemy.set_script(script_res)
	get_tree().current_scene.add_child(enemy)
	enemy.global_position = spawn_pos
	enemy.initialize(type_info.data, difficulty)


func _pick_weighted_type() -> Dictionary:
	"""Select a random enemy type using weights."""
	var total_weight: float = 0.0
	for t: Dictionary in enemy_types:
		total_weight += t.weight
	var roll: float = randf() * total_weight
	var cumulative: float = 0.0
	for t: Dictionary in enemy_types:
		cumulative += t.weight
		if roll <= cumulative:
			return t
	return enemy_types[0]
