# game_over_screen.gd — Polished game over screen with stats, animations, and dark overlay
extends CanvasLayer

# ─── UI References (built in code for full control) ───
var _overlay: ColorRect
var _panel: PanelContainer
var _title_label: Label
var _subtitle_label: Label
var _time_label: Label
var _level_label: Label
var _kills_label: Label
var _retry_button: Button
var _quit_button: Button

func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10 # Above everything else
	GameManager.game_over.connect(_on_game_over)
	_build_ui()


func _build_ui() -> void:
	"""Build the entire game over UI procedurally for full style control."""

	# ─── Dark overlay with fade ───
	_overlay = ColorRect.new()
	_overlay.color = Color(0, 0, 0, 0) # Starts transparent, fades in
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_overlay)

	# ─── Main centered container ───
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	# ─── Panel with dark semi-transparent background ───
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(420, 0)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.08, 0.08, 0.12, 0.95)
	panel_style.border_color = Color(0.9, 0.25, 0.25, 0.8)
	panel_style.border_width_top = 3
	panel_style.border_width_bottom = 3
	panel_style.border_width_left = 3
	panel_style.border_width_right = 3
	panel_style.corner_radius_top_left = 16
	panel_style.corner_radius_top_right = 16
	panel_style.corner_radius_bottom_left = 16
	panel_style.corner_radius_bottom_right = 16
	panel_style.content_margin_top = 36
	panel_style.content_margin_bottom = 36
	panel_style.content_margin_left = 36
	panel_style.content_margin_right = 36
	panel_style.shadow_color = Color(0.9, 0.2, 0.2, 0.3)
	panel_style.shadow_size = 12
	_panel.add_theme_stylebox_override("panel", panel_style)
	_panel.scale = Vector2(0.5, 0.5) # Starts small, animates in
	_panel.modulate.a = 0.0
	center.add_child(_panel)

	# ─── Vertical layout ───
	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 12)
	_panel.add_child(vbox)

	# ─── Skull / death icon (text-based) ───
	var icon_label := Label.new()
	icon_label.text = "💀"
	icon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon_label.add_theme_font_size_override("font_size", 52)
	vbox.add_child(icon_label)

	# ─── Title ───
	_title_label = Label.new()
	_title_label.text = "YOU DIED"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 42)
	_title_label.add_theme_color_override("font_color", Color(0.95, 0.2, 0.2))
	vbox.add_child(_title_label)

	# ─── Subtitle ───
	_subtitle_label = Label.new()
	_subtitle_label.text = "The horde was too strong..."
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.add_theme_font_size_override("font_size", 16)
	_subtitle_label.add_theme_color_override("font_color", Color(0.6, 0.6, 0.65))
	vbox.add_child(_subtitle_label)

	# ─── Separator ───
	var sep := HSeparator.new()
	sep.add_theme_stylebox_override("separator", _make_separator_style())
	sep.custom_minimum_size.y = 20
	vbox.add_child(sep)

	# ─── Stats grid ───
	var stats_grid := GridContainer.new()
	stats_grid.columns = 2
	stats_grid.add_theme_constant_override("h_separation", 20)
	stats_grid.add_theme_constant_override("v_separation", 10)
	vbox.add_child(stats_grid)

	# Time survived
	stats_grid.add_child(_make_stat_title("⏱  Time Survived"))
	_time_label = _make_stat_value("0:00")
	stats_grid.add_child(_time_label)

	# Level reached
	stats_grid.add_child(_make_stat_title("⭐  Level Reached"))
	_level_label = _make_stat_value("1")
	stats_grid.add_child(_level_label)

	# Enemies killed (tracked via group count)
	stats_grid.add_child(_make_stat_title("⚔  Difficulty"))
	_kills_label = _make_stat_value("1.0x")
	stats_grid.add_child(_kills_label)

	# ─── Second separator ───
	var sep2 := HSeparator.new()
	sep2.add_theme_stylebox_override("separator", _make_separator_style())
	sep2.custom_minimum_size.y = 20
	vbox.add_child(sep2)

	# ─── Buttons container ───
	var btn_container := VBoxContainer.new()
	btn_container.add_theme_constant_override("separation", 10)
	vbox.add_child(btn_container)

	# Retry button
	_retry_button = _make_button("⚔  RETRY", Color(0.2, 0.7, 0.3))
	_retry_button.pressed.connect(_on_retry_pressed)
	btn_container.add_child(_retry_button)

	# Quit button
	_quit_button = _make_button("✖  QUIT", Color(0.7, 0.25, 0.25))
	_quit_button.pressed.connect(_on_quit_pressed)
	btn_container.add_child(_quit_button)


# ═══════════════════════════════════════
# UI HELPERS
# ═══════════════════════════════════════

func _make_stat_title(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", Color(0.65, 0.65, 0.7))
	return label


func _make_stat_value(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.8))
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label


func _make_separator_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.4, 0.4, 0.45, 0.3)
	style.content_margin_top = 1
	style.content_margin_bottom = 1
	return style


func _make_button(text: String, accent: Color) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(0, 48)
	btn.add_theme_font_size_override("font_size", 20)

	# Normal style
	var normal := StyleBoxFlat.new()
	normal.bg_color = accent.darkened(0.6)
	normal.border_color = accent
	normal.border_width_top = 2
	normal.border_width_bottom = 2
	normal.border_width_left = 2
	normal.border_width_right = 2
	normal.corner_radius_top_left = 10
	normal.corner_radius_top_right = 10
	normal.corner_radius_bottom_left = 10
	normal.corner_radius_bottom_right = 10
	normal.content_margin_left = 24
	normal.content_margin_right = 24
	btn.add_theme_stylebox_override("normal", normal)

	# Hover style
	var hover := normal.duplicate()
	hover.bg_color = accent.darkened(0.3)
	btn.add_theme_stylebox_override("hover", hover)

	# Pressed style
	var pressed := normal.duplicate()
	pressed.bg_color = accent.darkened(0.1)
	btn.add_theme_stylebox_override("pressed", pressed)

	# Focus style (same as hover)
	btn.add_theme_stylebox_override("focus", hover)

	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)

	return btn


# ═══════════════════════════════════════
# GAME OVER LOGIC
# ═══════════════════════════════════════

func _on_game_over() -> void:
	visible = true

	# ─── Populate stats ───
	var time: float = GameManager.time_survived
	@warning_ignore("INTEGER_DIVISION")
	var mins: int = int(time) / 60
	var secs: int = int(time) % 60
	_time_label.text = "%d:%02d" % [mins, secs]
	_level_label.text = "%d" % GameManager.level
	_kills_label.text = "%.1fx" % GameManager.difficulty_multiplier

	# ─── Dynamic subtitle based on survival time ───
	if time < 30:
		_subtitle_label.text = "That was quick..."
	elif time < 120:
		_subtitle_label.text = "A valiant effort."
	elif time < 300:
		_subtitle_label.text = "You fought bravely!"
	else:
		_subtitle_label.text = "A legendary survivor!"

	# ─── Animate in ───
	_animate_show()


func _animate_show() -> void:
	"""Smooth fade + scale animation for the game over panel."""
	# Overlay fade
	var overlay_tween := create_tween()
	overlay_tween.tween_property(_overlay, "color:a", 0.65, 0.6) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)

	# Panel scale + fade — delayed slightly
	var panel_tween := create_tween()
	panel_tween.set_parallel(true)
	panel_tween.tween_property(_panel, "scale", Vector2(1.0, 1.0), 0.5) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK).set_delay(0.2)
	panel_tween.tween_property(_panel, "modulate:a", 1.0, 0.4) \
		.set_ease(Tween.EASE_OUT).set_delay(0.2)
	panel_tween.tween_property(_panel, "pivot_offset", _panel.size / 2.0, 0.01)


func _on_retry_pressed() -> void:
	GameManager.reset_game()
	get_tree().reload_current_scene()


func _on_quit_pressed() -> void:
	get_tree().quit()
