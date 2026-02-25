# hud.gd — Polished HUD with styled HP/XP bars, timer, and level display (fully procedural)
extends CanvasLayer

var _hp_bar: ProgressBar
var _hp_label: Label
var _xp_bar: ProgressBar
var _timer_label: Label
var _level_label: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	GameManager.xp_changed.connect(_on_xp_changed)
	GameManager.time_updated.connect(_on_time_updated)
	# Connect to player health signal after a frame
	await get_tree().process_frame
	var player: Node = get_tree().get_first_node_in_group("player")
	if player:
		player.health_changed.connect(_on_health_changed)


func _build_ui() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_bottom", 16)
	add_child(margin)

	var outer_vbox := VBoxContainer.new()
	margin.add_child(outer_vbox)

	# ═══════════════════════════════════════
	# TOP BAR — HP, Timer, Level
	# ═══════════════════════════════════════
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 16)
	outer_vbox.add_child(top_bar)

	# ─── HP bar with label overlay ───
	var hp_container := PanelContainer.new()
	var hp_style := StyleBoxFlat.new()
	hp_style.bg_color = Color(0.08, 0.08, 0.12, 0.85)
	hp_style.border_color = Color(0.8, 0.2, 0.2, 0.5)
	hp_style.border_width_top = 1
	hp_style.border_width_bottom = 1
	hp_style.border_width_left = 1
	hp_style.border_width_right = 1
	hp_style.corner_radius_top_left = 8
	hp_style.corner_radius_top_right = 8
	hp_style.corner_radius_bottom_left = 8
	hp_style.corner_radius_bottom_right = 8
	hp_style.content_margin_left = 4
	hp_style.content_margin_right = 4
	hp_style.content_margin_top = 2
	hp_style.content_margin_bottom = 2
	hp_container.add_theme_stylebox_override("panel", hp_style)
	top_bar.add_child(hp_container)

	_hp_bar = ProgressBar.new()
	_hp_bar.custom_minimum_size = Vector2(220, 26)
	_hp_bar.max_value = 100.0
	_hp_bar.value = 100.0
	_hp_bar.show_percentage = false

	# HP bar fill styling
	var hp_fill := StyleBoxFlat.new()
	hp_fill.bg_color = Color(0.85, 0.2, 0.2)
	hp_fill.corner_radius_top_left = 6
	hp_fill.corner_radius_top_right = 6
	hp_fill.corner_radius_bottom_left = 6
	hp_fill.corner_radius_bottom_right = 6
	_hp_bar.add_theme_stylebox_override("fill", hp_fill)

	var hp_bg := StyleBoxFlat.new()
	hp_bg.bg_color = Color(0.15, 0.08, 0.08, 0.8)
	hp_bg.corner_radius_top_left = 6
	hp_bg.corner_radius_top_right = 6
	hp_bg.corner_radius_bottom_left = 6
	hp_bg.corner_radius_bottom_right = 6
	_hp_bar.add_theme_stylebox_override("background", hp_bg)

	hp_container.add_child(_hp_bar)

	# HP text overlay
	_hp_label = Label.new()
	_hp_label.text = "100 / 100"
	_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hp_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hp_label.add_theme_font_size_override("font_size", 13)
	_hp_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	_hp_bar.add_child(_hp_label)

	# ─── Timer label (styled) ───
	var timer_panel := PanelContainer.new()
	var timer_style := StyleBoxFlat.new()
	timer_style.bg_color = Color(0.08, 0.08, 0.12, 0.85)
	timer_style.corner_radius_top_left = 8
	timer_style.corner_radius_top_right = 8
	timer_style.corner_radius_bottom_left = 8
	timer_style.corner_radius_bottom_right = 8
	timer_style.content_margin_left = 14
	timer_style.content_margin_right = 14
	timer_style.content_margin_top = 4
	timer_style.content_margin_bottom = 4
	timer_panel.add_theme_stylebox_override("panel", timer_style)
	top_bar.add_child(timer_panel)

	_timer_label = Label.new()
	_timer_label.text = "⏱ 0:00"
	_timer_label.add_theme_font_size_override("font_size", 16)
	_timer_label.add_theme_color_override("font_color", Color(0.8, 0.85, 0.9))
	timer_panel.add_child(_timer_label)

	# ─── Level label (styled) ───
	var level_panel := PanelContainer.new()
	var level_style := StyleBoxFlat.new()
	level_style.bg_color = Color(0.08, 0.08, 0.12, 0.85)
	level_style.border_color = Color(0.9, 0.75, 0.2, 0.4)
	level_style.border_width_top = 1
	level_style.border_width_bottom = 1
	level_style.border_width_left = 1
	level_style.border_width_right = 1
	level_style.corner_radius_top_left = 8
	level_style.corner_radius_top_right = 8
	level_style.corner_radius_bottom_left = 8
	level_style.corner_radius_bottom_right = 8
	level_style.content_margin_left = 14
	level_style.content_margin_right = 14
	level_style.content_margin_top = 4
	level_style.content_margin_bottom = 4
	level_panel.add_theme_stylebox_override("panel", level_style)
	top_bar.add_child(level_panel)

	_level_label = Label.new()
	_level_label.text = "⭐ Lv. 1"
	_level_label.add_theme_font_size_override("font_size", 16)
	_level_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	level_panel.add_child(_level_label)

	# ═══════════════════════════════════════
	# SPACER
	# ═══════════════════════════════════════
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer_vbox.add_child(spacer)

	# ═══════════════════════════════════════
	# BOTTOM BAR — XP
	# ═══════════════════════════════════════
	var bottom_bar := HBoxContainer.new()
	bottom_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	outer_vbox.add_child(bottom_bar)

	var xp_container := PanelContainer.new()
	var xp_panel_style := StyleBoxFlat.new()
	xp_panel_style.bg_color = Color(0.08, 0.08, 0.12, 0.85)
	xp_panel_style.corner_radius_top_left = 8
	xp_panel_style.corner_radius_top_right = 8
	xp_panel_style.corner_radius_bottom_left = 8
	xp_panel_style.corner_radius_bottom_right = 8
	xp_panel_style.content_margin_left = 4
	xp_panel_style.content_margin_right = 4
	xp_panel_style.content_margin_top = 2
	xp_panel_style.content_margin_bottom = 2
	xp_container.add_theme_stylebox_override("panel", xp_panel_style)
	bottom_bar.add_child(xp_container)

	_xp_bar = ProgressBar.new()
	_xp_bar.custom_minimum_size = Vector2(400, 18)
	_xp_bar.max_value = 20.0
	_xp_bar.value = 0.0
	_xp_bar.show_percentage = false

	var xp_fill := StyleBoxFlat.new()
	xp_fill.bg_color = Color(0.2, 0.85, 0.4)
	xp_fill.corner_radius_top_left = 6
	xp_fill.corner_radius_top_right = 6
	xp_fill.corner_radius_bottom_left = 6
	xp_fill.corner_radius_bottom_right = 6
	_xp_bar.add_theme_stylebox_override("fill", xp_fill)

	var xp_bg := StyleBoxFlat.new()
	xp_bg.bg_color = Color(0.08, 0.15, 0.08, 0.8)
	xp_bg.corner_radius_top_left = 6
	xp_bg.corner_radius_top_right = 6
	xp_bg.corner_radius_bottom_left = 6
	xp_bg.corner_radius_bottom_right = 6
	_xp_bar.add_theme_stylebox_override("background", xp_bg)

	xp_container.add_child(_xp_bar)


# ═══════════════════════════════════════
# SIGNAL HANDLERS
# ═══════════════════════════════════════

func _on_health_changed(current: float, max_val: float) -> void:
	if _hp_bar:
		_hp_bar.max_value = max_val
		_hp_bar.value = current
	if _hp_label:
		_hp_label.text = "%d / %d" % [int(current), int(max_val)]

func _on_xp_changed(current: int, to_next: int) -> void:
	if _xp_bar:
		_xp_bar.max_value = to_next
		_xp_bar.value = current
	if _level_label:
		_level_label.text = "⭐ Lv. %d" % GameManager.level

func _on_time_updated(time: float) -> void:
	if _timer_label:
		@warning_ignore("INTEGER_DIVISION")
		var mins: int = int(time) / 60
		var secs: int = int(time) % 60
		_timer_label.text = "⏱ %d:%02d" % [mins, secs]
