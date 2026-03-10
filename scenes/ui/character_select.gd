# character_select.gd — Character preview screen showing the current 3D model
extends CanvasLayer

var _preview_viewport: SubViewport
var _preview_character: Node3D # The 3D model root in the viewport
var _selected_skin: String = ""
var _skin_cards: Dictionary = {} # skin_id -> PanelContainer
var _back_callback: Callable # Called when returning to main menu

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 21
	_selected_skin = GameManager.selected_skin
	_build_ui()

func set_back_callback(callback: Callable) -> void:
	_back_callback = callback

func _build_ui() -> void:
	# ─── Full dark background ───
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.05, 0.08, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# ─── Main layout: left (preview) + right (skin grid) ───
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 40)
	margin.add_theme_constant_override("margin_right", 40)
	margin.add_theme_constant_override("margin_top", 30)
	margin.add_theme_constant_override("margin_bottom", 30)
	add_child(margin)

	var main_vbox := VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 16)
	margin.add_child(main_vbox)

	# ─── Title ───
	var title := Label.new()
	title.text = "🎨  CHARACTER SELECT"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	main_vbox.add_child(title)

	# ─── Content area: preview + skins side by side ───
	var content := HBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 30)
	main_vbox.add_child(content)

	# ═══════════════════════════════════════
	# LEFT SIDE — 3D Character Preview
	# ═══════════════════════════════════════
	var preview_panel := PanelContainer.new()
	preview_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_panel.size_flags_stretch_ratio = 1.0
	var preview_style := StyleBoxFlat.new()
	preview_style.bg_color = Color(0.06, 0.07, 0.1, 0.95)
	preview_style.border_color = Color(0.5, 0.6, 0.8, 0.4)
	preview_style.set_border_width_all(2)
	preview_style.set_corner_radius_all(16)
	preview_style.content_margin_top = 16
	preview_style.content_margin_bottom = 16
	preview_style.content_margin_left = 16
	preview_style.content_margin_right = 16
	preview_panel.add_theme_stylebox_override("panel", preview_style)
	content.add_child(preview_panel)

	# SubViewport for 3D preview
	var viewport_container := SubViewportContainer.new()
	viewport_container.stretch = true
	viewport_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	viewport_container.custom_minimum_size = Vector2(400, 500)
	preview_panel.add_child(viewport_container)

	_preview_viewport = SubViewport.new()
	_preview_viewport.size = Vector2i(400, 500)
	_preview_viewport.transparent_bg = true
	_preview_viewport.own_world_3d = true # Isolate from main scene
	_preview_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport_container.add_child(_preview_viewport)

	# Camera in the viewport
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.2, 4.0)
	cam.look_at(Vector3(0, 0.8, 0), Vector3.UP)
	cam.fov = 45
	cam.environment = Environment.new()
	cam.environment.background_mode = Environment.BG_COLOR
	cam.environment.background_color = Color(0.06, 0.07, 0.1)
	cam.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color = Color(0.8, 0.85, 0.95)
	cam.environment.ambient_light_energy = 0.8
	_preview_viewport.add_child(cam)

	# Light in the viewport
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-30, -45, 0)
	light.light_energy = 1.2
	_preview_viewport.add_child(light)

	# Character preview model container
	_preview_character = Node3D.new()
	_preview_viewport.add_child(_preview_character)

	# ═══════════════════════════════════════
	# RIGHT SIDE — Skin Grid
	# ═══════════════════════════════════════
	var skins_panel := PanelContainer.new()
	skins_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var skins_style := StyleBoxFlat.new()
	skins_style.bg_color = Color(0.06, 0.07, 0.1, 0.95)
	skins_style.border_color = Color(0.5, 0.6, 0.8, 0.3)
	skins_style.set_border_width_all(1)
	skins_style.set_corner_radius_all(16)
	skins_style.content_margin_top = 20
	skins_style.content_margin_bottom = 20
	skins_style.content_margin_left = 20
	skins_style.content_margin_right = 20
	skins_panel.add_theme_stylebox_override("panel", skins_style)
	content.add_child(skins_panel)

	var skins_vbox := VBoxContainer.new()
	skins_vbox.add_theme_constant_override("separation", 12)
	skins_panel.add_child(skins_vbox)

	var skins_title := Label.new()
	skins_title.text = "Choose Your Avatar"
	skins_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	skins_title.add_theme_font_size_override("font_size", 18)
	skins_title.add_theme_color_override("font_color", Color(0.7, 0.75, 0.8))
	skins_vbox.add_child(skins_title)

	# Grid of skin cards
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	skins_vbox.add_child(grid)

	for skin_id: String in GameManager.skins:
		var skin_data: Dictionary = GameManager.skins[skin_id]
		var card := _create_skin_card(skin_id, skin_data)
		grid.add_child(card)
		_skin_cards[skin_id] = card

	# ─── Bottom buttons ───
	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 20)
	main_vbox.add_child(btn_row)

	var select_btn := _make_button("✓  SELECT", Color(0.2, 0.75, 0.35), Vector2(200, 50))
	select_btn.add_theme_font_size_override("font_size", 20)
	select_btn.pressed.connect(_on_select)
	btn_row.add_child(select_btn)

	var back_btn := _make_button("←  BACK", Color(0.5, 0.5, 0.55), Vector2(160, 50))
	back_btn.add_theme_font_size_override("font_size", 18)
	back_btn.pressed.connect(_on_back)
	btn_row.add_child(back_btn)

	# Build initial preview
	_update_preview()
	_update_card_highlights()


# ═══════════════════════════════════════
# SKIN CARD
# ═══════════════════════════════════════

func _create_skin_card(skin_id: String, skin_data: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(120, 140)

	var style := _make_card_style(false)
	card.add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 6)
	card.add_child(vbox)

	# Mini character preview using a SubViewport
	var viewport_container := SubViewportContainer.new()
	viewport_container.stretch = true
	viewport_container.custom_minimum_size = Vector2(80, 100)
	viewport_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(viewport_container)

	var viewport := SubViewport.new()
	viewport.size = Vector2i(100, 120)
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport_container.add_child(viewport)

	# Camera for mini preview
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.2, 2.5)
	cam.look_at(Vector3(0, 0.9, 0), Vector3.UP)
	cam.fov = 35
	viewport.add_child(cam)

	# Light for mini preview
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-40, -30, 0)
	light.light_energy = 1.0
	viewport.add_child(light)

	# Load the actual player model for this skin
	var model_path: String = skin_data.get("model_path", "res://assets/player.gltf")
	var model_scene: PackedScene = load(model_path)
	if model_scene:
		var model: Node3D = model_scene.instantiate()
		model.scale = Vector3(0.5, 0.5, 0.5)
		model.position = Vector3(0, -0.2, 0)
		viewport.add_child(model)

	# Name
	var name_label := Label.new()
	name_label.text = skin_data.name
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 14)
	name_label.add_theme_color_override("font_color", Color.WHITE)
	vbox.add_child(name_label)

	# Click handler
	var btn := Button.new()
	btn.flat = true
	btn.set_anchors_preset(Control.PRESET_FULL_RECT)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.pressed.connect(_on_skin_selected.bind(skin_id))
	card.add_child(btn)

	return card


func _make_card_style(selected: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	if selected:
		style.bg_color = Color(0.15, 0.18, 0.28, 0.95)
		style.border_color = Color(1.0, 0.85, 0.2, 0.9)
		style.set_border_width_all(3)
		style.shadow_color = Color(1.0, 0.85, 0.2, 0.2)
		style.shadow_size = 6
	else:
		style.bg_color = Color(0.1, 0.1, 0.15, 0.9)
		style.border_color = Color(0.3, 0.3, 0.35)
		style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_top = 12
	style.content_margin_bottom = 8
	style.content_margin_left = 8
	style.content_margin_right = 8
	return style


# ═══════════════════════════════════════
# 3D PREVIEW
# ═══════════════════════════════════════

func _update_preview() -> void:
	# Remove old preview IMMEDIATELY (not deferred) to prevent double character
	var old_children: Array[Node] = _preview_character.get_children()
	for child: Node in old_children:
		_preview_character.remove_child(child)
		child.queue_free()

	# Load the player model
	var skin_data: Dictionary = GameManager.skins.get(_selected_skin, GameManager.skins["steve"])
	var model_path: String = skin_data.get("model_path", "res://assets/player.gltf")
	var model_scene: PackedScene = load(model_path)
	
	if model_scene:
		var model: Node3D = model_scene.instantiate()
		model.scale = Vector3(1.0, 1.0, 1.0) # Ensure no weird scaling
		model.position = Vector3(0, 0, 0) # Base position
		
		# If the model has an animation player, play walking or idle
		var anim: AnimationPlayer = model.get_node_or_null("AnimationPlayer")
		if anim and anim.has_animation("walking"):
			anim.play("walking")
			
		_preview_character.add_child(model)

# ═══════════════════════════════════════
# INTERACTIONS
# ═══════════════════════════════════════

func _on_skin_selected(skin_id: String) -> void:
	_selected_skin = skin_id
	_update_preview()
	_update_card_highlights()

	# Animate the selected card
	var card: PanelContainer = _skin_cards.get(skin_id)
	if card:
		var tw := card.create_tween()
		tw.tween_property(card, "scale", Vector2(1.08, 1.08), 0.1) \
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tw.tween_property(card, "scale", Vector2.ONE, 0.1)

func _update_card_highlights() -> void:
	for skin_id: String in _skin_cards:
		var card: PanelContainer = _skin_cards[skin_id]
		var selected: bool = (skin_id == _selected_skin)
		card.add_theme_stylebox_override("panel", _make_card_style(selected))

func _on_select() -> void:
	GameManager.selected_skin = _selected_skin
	_on_back()

func _on_back() -> void:
	if _back_callback.is_valid():
		_back_callback.call()
	queue_free()


# ═══════════════════════════════════════
# ROTATING PREVIEW
# ═══════════════════════════════════════

func _process(delta: float) -> void:
	if _preview_character:
		_preview_character.rotate_y(delta * 0.8)


# ═══════════════════════════════════════
# BUTTON HELPER
# ═══════════════════════════════════════

func _make_button(text: String, accent: Color, min_size: Vector2) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = min_size

	var normal := StyleBoxFlat.new()
	normal.bg_color = accent.darkened(0.6)
	normal.border_color = accent
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(12)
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
