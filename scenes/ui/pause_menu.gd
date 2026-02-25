# pause_menu.gd — Polished pause overlay with dark panel and styled buttons
extends CanvasLayer

var _overlay: ColorRect
var _panel: PanelContainer

func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	_build_ui()

func _build_ui() -> void:
	# ─── Dark overlay ───
	_overlay = ColorRect.new()
	_overlay.color = Color(0, 0, 0, 0.55)
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_overlay)

	# ─── Centered panel ───
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(320, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.08, 0.12, 0.95)
	style.border_color = Color(0.5, 0.6, 0.9, 0.6)
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.border_width_left = 2
	style.border_width_right = 2
	style.corner_radius_top_left = 16
	style.corner_radius_top_right = 16
	style.corner_radius_bottom_left = 16
	style.corner_radius_bottom_right = 16
	style.content_margin_top = 32
	style.content_margin_bottom = 32
	style.content_margin_left = 32
	style.content_margin_right = 32
	style.shadow_color = Color(0.3, 0.4, 0.8, 0.15)
	style.shadow_size = 8
	_panel.add_theme_stylebox_override("panel", style)
	center.add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 12)
	_panel.add_child(vbox)

	# ─── Pause icon ───
	var icon := Label.new()
	icon.text = "⏸"
	icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon.add_theme_font_size_override("font_size", 42)
	vbox.add_child(icon)

	# ─── Title ───
	var title := Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color(0.8, 0.85, 1.0))
	vbox.add_child(title)

	# ─── Separator ───
	var sep := HSeparator.new()
	var sep_style := StyleBoxFlat.new()
	sep_style.bg_color = Color(0.4, 0.4, 0.5, 0.3)
	sep_style.content_margin_top = 1
	sep_style.content_margin_bottom = 1
	sep.add_theme_stylebox_override("separator", sep_style)
	sep.custom_minimum_size.y = 20
	vbox.add_child(sep)

	# ─── Buttons ───
	var resume_btn := _make_button("▶  RESUME", Color(0.2, 0.7, 0.4))
	resume_btn.pressed.connect(_on_resume)
	vbox.add_child(resume_btn)

	var restart_btn := _make_button("↻  RESTART", Color(0.7, 0.6, 0.2))
	restart_btn.pressed.connect(_on_restart)
	vbox.add_child(restart_btn)

	var exit_btn := _make_button("✖  EXIT", Color(0.7, 0.25, 0.25))
	exit_btn.pressed.connect(_on_exit)
	vbox.add_child(exit_btn)


func _make_button(text: String, accent: Color) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(0, 46)
	btn.add_theme_font_size_override("font_size", 18)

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


func show_menu() -> void:
	visible = true

func hide_menu() -> void:
	visible = false

func _on_resume() -> void:
	visible = false
	GameManager.resume_game()

func _on_restart() -> void:
	visible = false
	GameManager.reset_game()
	get_tree().reload_current_scene()

func _on_exit() -> void:
	get_tree().quit()
