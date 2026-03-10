# debug_menu.gd
extends CanvasLayer

@onready var check_spawn: CheckButton = %CheckSpawn
@onready var check_movement: CheckButton = %CheckMovement
@onready var check_damage: CheckButton = %CheckDamage
@onready var btn_add_shield: Button = %BtnAddShield
@onready var btn_add_aura: Button = %BtnAddAura
@onready var btn_close: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/BtnClose

func _ready() -> void:
	visible = false
	
	check_spawn.toggled.connect(_on_spawn_toggled)
	check_movement.toggled.connect(_on_movement_toggled)
	check_damage.toggled.connect(_on_damage_toggled)
	
	btn_add_shield.pressed.connect(_on_add_shield)
	btn_add_aura.pressed.connect(_on_add_aura)
	btn_close.pressed.connect(hide_menu)
	
func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("ui_accept"): # Enter key
		if visible:
			hide_menu()
		else:
			show_menu()

func show_menu() -> void:
	visible = true
	get_tree().paused = true
	
	# Sync UI with values
	check_spawn.button_pressed = GameManager.debug_enable_spawning
	check_movement.button_pressed = GameManager.debug_enable_movement
	check_damage.button_pressed = GameManager.debug_player_takes_damage

func hide_menu() -> void:
	visible = false
	get_tree().paused = GameManager.is_paused

func _on_spawn_toggled(toggled_on: bool) -> void:
	GameManager.debug_enable_spawning = toggled_on

func _on_movement_toggled(toggled_on: bool) -> void:
	GameManager.debug_enable_movement = toggled_on

func _on_damage_toggled(toggled_on: bool) -> void:
	GameManager.debug_player_takes_damage = toggled_on

func _on_add_shield() -> void:
	if GameManager.ability_manager:
		var ability := AbilityData.new()
		ability.id = "orbiting_shield"
		ability.name = "Orbiting Shield"
		ability.damage = 8.0
		ability.cooldown = 0.0
		ability.level = 1
		ability.scene_path = "res://scenes/abilities/OrbitingShield.tscn"
		
		GameManager.ability_manager.add_ability(ability)

func _on_add_aura() -> void:
	if GameManager.ability_manager:
		var ability := AbilityData.new()
		ability.id = "redstone_aura"
		ability.name = "Redstone Aura"
		ability.damage = 5.0
		ability.cooldown = 1.0
		ability.level = 1
		ability.scene_path = "res://scenes/abilities/RedstoneAura.tscn"
		
		GameManager.ability_manager.add_ability(ability)
