# game_manager.gd — Global singleton managing game state (3D version)
extends Node

# ─── Signals ───
signal difficulty_changed(multiplier: float)
signal xp_changed(current_xp: int, xp_to_next: int)
signal level_up(new_level: int)
signal game_over
signal time_updated(time: float)

# ─── Game State ───
var time_survived: float = 0.0
var is_game_over: bool = false
var is_paused: bool = false

# ─── Difficulty Scaling ───
var difficulty_multiplier: float = 1.0
var scaling_rate: float = 0.25

# ─── XP & Leveling ───
var xp: int = 0
var level: int = 1
var xp_to_next_level: int = 20
var base_xp_requirement: int = 20
var xp_growth_rate: float = 1.2

# ─── Player Stats ───
var player_stats: Dictionary[String, float] = {
	"max_hp": 100.0,
	"speed": 8.0, # 3D units per second (was 200px in 2D)
	"damage_mult": 1.0,
	"pickup_range": 4.0, # 3D units (was 80px)
	"armor": 0.0,
	"crit_chance": 0.05, # 5% base crit chance
	"crit_damage_mult": 0.25, # 25% bonus damage on crit
}

# ─── References ───
var player: Node = null
var ability_manager: Node = null

# ─── Skin System ───
var selected_skin: String = "steve"
var skins: Dictionary = {
	"steve": {
		"name": "Steve", "skin": Color(0.76, 0.6, 0.42),
		"shirt": Color(0.2, 0.75, 0.85), "pants": Color(0.2, 0.2, 0.6),
		"shoes": Color(0.35, 0.35, 0.35), "hair": Color(0.25, 0.15, 0.08),
		"eye": Color(0.15, 0.1, 0.5)
	},
	"alex": {
		"name": "Alex", "skin": Color(0.82, 0.65, 0.48),
		"shirt": Color(0.35, 0.7, 0.3), "pants": Color(0.45, 0.3, 0.2),
		"shoes": Color(0.3, 0.25, 0.2), "hair": Color(0.85, 0.45, 0.15),
		"eye": Color(0.2, 0.5, 0.2)
	},
	"warrior": {
		"name": "Warrior", "skin": Color(0.72, 0.55, 0.4),
		"shirt": Color(0.6, 0.15, 0.15), "pants": Color(0.35, 0.12, 0.12),
		"shoes": Color(0.25, 0.12, 0.1), "hair": Color(0.15, 0.1, 0.08),
		"eye": Color(0.6, 0.15, 0.1)
	},
	"mage": {
		"name": "Mage", "skin": Color(0.7, 0.6, 0.5),
		"shirt": Color(0.4, 0.15, 0.7), "pants": Color(0.25, 0.1, 0.45),
		"shoes": Color(0.2, 0.15, 0.3), "hair": Color(0.5, 0.5, 0.55),
		"eye": Color(0.5, 0.2, 0.8)
	},
	"gold_knight": {
		"name": "Gold Knight", "skin": Color(0.7, 0.58, 0.4),
		"shirt": Color(0.9, 0.75, 0.2), "pants": Color(0.7, 0.55, 0.15),
		"shoes": Color(0.5, 0.4, 0.1), "hair": Color(0.8, 0.7, 0.3),
		"eye": Color(0.6, 0.5, 0.1)
	},
	"shadow": {
		"name": "Shadow", "skin": Color(0.2, 0.18, 0.22),
		"shirt": Color(0.1, 0.1, 0.12), "pants": Color(0.08, 0.08, 0.1),
		"shoes": Color(0.05, 0.05, 0.07), "hair": Color(0.12, 0.1, 0.15),
		"eye": Color(0.6, 0.1, 0.8)
	},
}

func get_skin_colors() -> Dictionary:
	return skins.get(selected_skin, skins["steve"])

# ─── Toggle States (accessible globally) ───
var show_damage_numbers: bool = true
var show_attack_radius: bool = false
var auto_attack_enabled: bool = true

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_input_actions()

func _process(delta: float) -> void:
	if is_game_over or is_paused:
		return
	time_survived += delta
	time_updated.emit(time_survived)
	var new_multiplier: float = 1.0 + (time_survived / 60.0) * scaling_rate
	if absf(new_multiplier - difficulty_multiplier) > 0.01:
		difficulty_multiplier = new_multiplier
		difficulty_changed.emit(difficulty_multiplier)

func add_xp(amount: int) -> void:
	xp += amount
	xp_changed.emit(xp, xp_to_next_level)
	while xp >= xp_to_next_level:
		xp -= xp_to_next_level
		level += 1
		xp_to_next_level = int(base_xp_requirement * pow(xp_growth_rate, level - 1))
		xp_changed.emit(xp, xp_to_next_level)
		level_up.emit(level)

func modify_stat(stat_name: String, value: float) -> void:
	if player_stats.has(stat_name):
		player_stats[stat_name] += value

func get_stat(stat_name: String) -> float:
	return player_stats.get(stat_name, 0.0)

func pause_game() -> void:
	is_paused = true
	get_tree().paused = true

func resume_game() -> void:
	is_paused = false
	get_tree().paused = false

func trigger_game_over() -> void:
	is_game_over = true
	game_over.emit()
	pause_game()

func reset_game() -> void:
	time_survived = 0.0
	difficulty_multiplier = 1.0
	is_game_over = false
	is_paused = false
	xp = 0
	level = 1
	xp_to_next_level = base_xp_requirement
	player_stats = {
		"max_hp": 100.0,
		"speed": 8.0,
		"damage_mult": 1.0,
		"pickup_range": 4.0,
		"armor": 0.0,
	}
	get_tree().paused = false

func _ensure_input_actions() -> void:
	"""Register input actions programmatically as a fallback."""
	var actions: Dictionary[String, int] = {
		"move_up": KEY_W,
		"move_down": KEY_S,
		"move_left": KEY_A,
		"move_right": KEY_D,
		"toggle_range": KEY_TAB,
		"pause": KEY_ESCAPE,
	}
	for action_name: String in actions:
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)
			var event := InputEventKey.new()
			event.keycode = actions[action_name] as Key
			InputMap.action_add_event(action_name, event)
