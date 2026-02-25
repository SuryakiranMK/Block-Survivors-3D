# start_menu.gd — Polished start menu with dark theme, animations, and title glow
extends CanvasLayer

var _title: Label
var _play_btn: Button
var _content: CenterContainer # Store so we can hide/show

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20
	get_tree().paused = true
	_build_ui()

func _build_ui() -> void:
	# ─── Full-screen dark background ───
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.05, 0.08, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# ─── Subtle vignette overlay ───
	var vignette := ColorRect.new()
	vignette.color = Color(0, 0, 0, 0.3)
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(vignette)

	# ─── Centered content ───
	_content = CenterContainer.new()
	_content.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_content)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 16)
	_content.add_child(vbox)

	# ─── Game icon ───
	var icon := Label.new()
	icon.text = "⚔"
	icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon.add_theme_font_size_override("font_size", 64)
	vbox.add_child(icon)

	# ─── Title ───
	_title = Label.new()
	_title.text = "BLOCK SURVIVORS"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 56)
	_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	vbox.add_child(_title)

	# ─── Subtitle ───
	var subtitle := Label.new()
	subtitle.text = "Voxel Auto-Battler"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 18)
	subtitle.add_theme_color_override("font_color", Color(0.5, 0.55, 0.65))
	vbox.add_child(subtitle)

	# ─── Spacer ───
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 40)
	vbox.add_child(spacer)

	# ─── Play button ───
	_play_btn = _make_button("⚔  START GAME", Color(0.2, 0.75, 0.35), Vector2(280, 56))
	_play_btn.add_theme_font_size_override("font_size", 24)
	_play_btn.pressed.connect(_on_play)
	vbox.add_child(_play_btn)

	# ─── Customize button ───
	var customize_btn := _make_button("🎨  CUSTOMIZE", Color(0.6, 0.4, 0.9), Vector2(280, 48))
	customize_btn.add_theme_font_size_override("font_size", 18)
	customize_btn.pressed.connect(_on_customize)
	vbox.add_child(customize_btn)

	# ─── Exit button ───
	var exit_btn := _make_button("✖  EXIT", Color(0.5, 0.5, 0.55), Vector2(280, 44))
	exit_btn.add_theme_font_size_override("font_size", 16)
	exit_btn.pressed.connect(func() -> void: get_tree().quit())
	vbox.add_child(exit_btn)

	# ─── Controls info ───
	var spacer2 := Control.new()
	spacer2.custom_minimum_size = Vector2(0, 30)
	vbox.add_child(spacer2)

	var controls := Label.new()
	controls.text = "WASD to move  •  ESC to pause  •  Auto-attack enabled"
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.add_theme_font_size_override("font_size", 13)
	controls.add_theme_color_override("font_color", Color(0.35, 0.38, 0.45))
	vbox.add_child(controls)

	# ─── Animate title pulse ───
	_animate_title()


func _make_button(text: String, accent: Color, min_size: Vector2 = Vector2(220, 48)) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = min_size

	var normal := StyleBoxFlat.new()
	normal.bg_color = accent.darkened(0.6)
	normal.border_color = accent
	normal.border_width_top = 2
	normal.border_width_bottom = 2
	normal.border_width_left = 2
	normal.border_width_right = 2
	normal.corner_radius_top_left = 12
	normal.corner_radius_top_right = 12
	normal.corner_radius_bottom_left = 12
	normal.corner_radius_bottom_right = 12
	normal.content_margin_left = 20
	normal.content_margin_right = 20
	btn.add_theme_stylebox_override("normal", normal)

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = accent.darkened(0.3)
	btn.add_theme_stylebox_override("hover", hover)

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = accent.darkened(0.1)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)

	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	return btn


func _animate_title() -> void:
	if not _title:
		return
	var tween := create_tween().set_loops()
	tween.tween_property(_title, "modulate", Color(1.0, 0.95, 0.7, 1.0), 1.5) \
		.set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_title, "modulate", Color(1.0, 1.0, 1.0, 1.0), 1.5) \
		.set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)


func _on_play() -> void:
	# Rebuild player with selected skin before starting
	var player: Node = get_tree().get_first_node_in_group("player")
	if player and player.has_method("_create_character"):
		player._create_character()
	get_tree().paused = false
	queue_free()


func _on_customize() -> void:
	# Hide ourselves, open character select, come back when done
	visible = false
	var char_select := CanvasLayer.new()
	char_select.set_script(load("res://scenes/ui/character_select.gd"))
	char_select.set_back_callback(func() -> void:
		visible = true)
	get_tree().current_scene.add_child(char_select)
