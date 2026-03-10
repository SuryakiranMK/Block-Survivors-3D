# toggle_panel.gd — On-screen toggle buttons for game features
extends CanvasLayer

var _dmg_check: CheckBox
var _radius_check: CheckBox
var _sword_check: CheckBox
var _auto_check: CheckBox

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 5
	_build_ui()

func _build_ui() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	margin.anchor_left = 1.0
	margin.anchor_right = 1.0
	margin.offset_left = -185
	margin.offset_right = -10
	margin.offset_top = 10
	margin.offset_bottom = 120
	add_child(margin)

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.1, 0.15, 0.7)
	style.set_corner_radius_all(8)
	panel.add_theme_stylebox_override("panel", style)
	margin.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	panel.add_child(vbox)

	_dmg_check = CheckBox.new()
	_dmg_check.text = "Damage Numbers"
	_dmg_check.button_pressed = GameManager.show_damage_numbers
	_dmg_check.add_theme_font_size_override("font_size", 12)
	_dmg_check.toggled.connect(func(on: bool) -> void: GameManager.show_damage_numbers = on)
	vbox.add_child(_dmg_check)

	_radius_check = CheckBox.new()
	_radius_check.text = "Bow Radius"
	_radius_check.button_pressed = GameManager.show_attack_radius
	_radius_check.add_theme_font_size_override("font_size", 12)
	_radius_check.toggled.connect(func(on: bool) -> void: GameManager.show_attack_radius = on)
	vbox.add_child(_radius_check)

	_sword_check = CheckBox.new()
	_sword_check.text = "Sword Radius"
	_sword_check.button_pressed = GameManager.show_sword_slash_area
	_sword_check.add_theme_font_size_override("font_size", 12)
	_sword_check.toggled.connect(func(on: bool) -> void: GameManager.show_sword_slash_area = on)
	vbox.add_child(_sword_check)

	_auto_check = CheckBox.new()
	_auto_check.text = "Auto Attack"
	_auto_check.button_pressed = GameManager.auto_attack_enabled
	_auto_check.add_theme_font_size_override("font_size", 12)
	_auto_check.toggled.connect(func(on: bool) -> void:
		GameManager.auto_attack_enabled = on
		if GameManager.ability_manager:
			for aid: String in GameManager.ability_manager.active_abilities:
				var ab: Node = GameManager.ability_manager.active_abilities[aid]
				if is_instance_valid(ab):
					ab.set_process(on)
					ab.set_physics_process(on))
	vbox.add_child(_auto_check)
