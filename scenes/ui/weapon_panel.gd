# weapon_panel.gd — UI showing available basic weapons and active state
extends CanvasLayer

var _container: HBoxContainer
var _bow_label: Label
var _sword_label: Label

func _ready() -> void:
	layer = 5
	_build_ui()

func _build_ui() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	margin.offset_bottom = -20
	add_child(margin)

	var center := CenterContainer.new()
	margin.add_child(center)

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.1, 0.15, 0.8)
	style.border_color = Color(0.3, 0.3, 0.35, 0.8)
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.border_width_left = 2
	style.border_width_right = 2
	style.set_corner_radius_all(12)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(vbox)

	var hint_label := Label.new()
	hint_label.text = "[Q] Swap Weapon"
	hint_label.add_theme_font_size_override("font_size", 10)
	hint_label.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5))
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(hint_label)

	_container = HBoxContainer.new()
	_container.add_theme_constant_override("separation", 24)
	vbox.add_child(_container)

	_bow_label = Label.new()
	_bow_label.text = "🏹 Bow"
	_bow_label.add_theme_font_size_override("font_size", 16)
	_container.add_child(_bow_label)

	_sword_label = Label.new()
	_sword_label.text = "⚔ Sword"
	_sword_label.add_theme_font_size_override("font_size", 16)
	_container.add_child(_sword_label)

func _process(_delta: float) -> void:
	var active: String = GameManager.active_basic_weapon
	
	if active == "basic_bow":
		_bow_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2)) # Highlight Yellow
		_bow_label.scale = Vector2(1.1, 1.1)
		_sword_label.add_theme_color_override("font_color", Color(0.4, 0.4, 0.4)) # Dimmed
		_sword_label.scale = Vector2(1.0, 1.0)
	else:
		_sword_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2)) # Highlight Yellow
		_sword_label.scale = Vector2(1.1, 1.1)
		_bow_label.add_theme_color_override("font_color", Color(0.4, 0.4, 0.4)) # Dimmed
		_bow_label.scale = Vector2(1.0, 1.0)
