# player.gd — 3D Minecraft-style player with body parts and walk animation
extends CharacterBody3D

signal health_changed(current_hp: float, max_hp: float)
signal player_died

var max_hp: float = 100.0
var current_hp: float = 100.0
var speed: float = 8.0

var is_invincible: bool = false
var invincibility_duration: float = 0.5
var _invincibility_timer: float = 0.0
var _flash_timer: float = 0.0

# ─── Character body parts ───
var _body_root: Node3D
var _head: MeshInstance3D
var _torso: MeshInstance3D
var _left_arm: Node3D # pivot point for arm swing
var _right_arm: Node3D
var _left_leg: Node3D # pivot point for leg swing
var _right_leg: Node3D
var _walk_time: float = 0.0
var _is_moving: bool = false

func _ready() -> void:
	add_to_group("player")
	GameManager.player = self
	max_hp = GameManager.get_stat("max_hp")
	current_hp = max_hp
	speed = GameManager.get_stat("speed")
	health_changed.emit(current_hp, max_hp)
	_create_character()

func _create_character() -> void:
	# Remove default empty mesh
	var old_mesh: MeshInstance3D = get_node_or_null("MeshInstance3D")
	if old_mesh:
		old_mesh.queue_free()

	# Remove old character model if rebuilding
	if _body_root and is_instance_valid(_body_root):
		remove_child(_body_root)
		_body_root.queue_free()
		_body_root = null

	_body_root = Node3D.new()
	_body_root.name = "CharacterModel"
	add_child(_body_root)

	# ─── Skin colors from selected skin ───
	var skin_data: Dictionary = GameManager.get_skin_colors()
	var skin_color: Color = skin_data.get("skin", Color(0.76, 0.6, 0.42))
	var shirt_color: Color = skin_data.get("shirt", Color(0.2, 0.75, 0.85))
	var pants_color: Color = skin_data.get("pants", Color(0.2, 0.2, 0.6))
	var shoe_color: Color = skin_data.get("shoes", Color(0.35, 0.35, 0.35))
	var hair_color: Color = skin_data.get("hair", Color(0.25, 0.15, 0.08))

	# ─── HEAD (0.5 x 0.5 x 0.5) ───
	_head = _make_box(Vector3(0.5, 0.5, 0.5), skin_color)
	_head.position = Vector3(0, 1.55, 0)
	_body_root.add_child(_head)

	# Face details on head
	# Eyes
	var left_eye := _make_box(Vector3(0.08, 0.08, 0.02), Color.WHITE)
	left_eye.position = Vector3(-0.1, 0.06, -0.26)
	_head.add_child(left_eye)
	var left_pupil := _make_box(Vector3(0.05, 0.05, 0.02), Color(0.15, 0.1, 0.5))
	left_pupil.position = Vector3(-0.1, 0.05, -0.27)
	_head.add_child(left_pupil)

	var right_eye := _make_box(Vector3(0.08, 0.08, 0.02), Color.WHITE)
	right_eye.position = Vector3(0.1, 0.06, -0.26)
	_head.add_child(right_eye)
	var right_pupil := _make_box(Vector3(0.05, 0.05, 0.02), Color(0.15, 0.1, 0.5))
	right_pupil.position = Vector3(0.1, 0.05, -0.27)
	_head.add_child(right_pupil)

	# Mouth
	var mouth := _make_box(Vector3(0.14, 0.04, 0.02), Color(0.5, 0.3, 0.25))
	mouth.position = Vector3(0, -0.1, -0.26)
	_head.add_child(mouth)

	# Hair (top of head)
	var hair := _make_box(Vector3(0.52, 0.12, 0.52), hair_color)
	hair.position = Vector3(0, 0.26, 0)
	_head.add_child(hair)

	# ─── TORSO (0.5 x 0.6 x 0.25) ───
	_torso = _make_box(Vector3(0.5, 0.6, 0.25), shirt_color)
	_torso.position = Vector3(0, 1.0, 0)
	_body_root.add_child(_torso)

	# ─── LEFT ARM (pivot at shoulder) ───
	_left_arm = Node3D.new()
	_left_arm.position = Vector3(-0.35, 1.25, 0) # Shoulder pivot
	_body_root.add_child(_left_arm)
	var la_mesh := _make_box(Vector3(0.2, 0.55, 0.2), skin_color)
	la_mesh.position = Vector3(0, -0.28, 0) # Hang down from pivot
	_left_arm.add_child(la_mesh)
	# Shirt sleeve on upper arm
	var la_sleeve := _make_box(Vector3(0.22, 0.2, 0.22), shirt_color)
	la_sleeve.position = Vector3(0, -0.08, 0)
	_left_arm.add_child(la_sleeve)

	# ─── RIGHT ARM ───
	_right_arm = Node3D.new()
	_right_arm.position = Vector3(0.35, 1.25, 0)
	_body_root.add_child(_right_arm)
	var ra_mesh := _make_box(Vector3(0.2, 0.55, 0.2), skin_color)
	ra_mesh.position = Vector3(0, -0.28, 0)
	_right_arm.add_child(ra_mesh)
	var ra_sleeve := _make_box(Vector3(0.22, 0.2, 0.22), shirt_color)
	ra_sleeve.position = Vector3(0, -0.08, 0)
	_right_arm.add_child(ra_sleeve)

	# ─── LEFT LEG (pivot at hip) ───
	_left_leg = Node3D.new()
	_left_leg.position = Vector3(-0.12, 0.7, 0) # Hip pivot
	_body_root.add_child(_left_leg)
	var ll_upper := _make_box(Vector3(0.22, 0.35, 0.22), pants_color)
	ll_upper.position = Vector3(0, -0.18, 0)
	_left_leg.add_child(ll_upper)
	var ll_lower := _make_box(Vector3(0.22, 0.35, 0.22), shoe_color)
	ll_lower.position = Vector3(0, -0.52, 0)
	_left_leg.add_child(ll_lower)

	# ─── RIGHT LEG ───
	_right_leg = Node3D.new()
	_right_leg.position = Vector3(0.12, 0.7, 0)
	_body_root.add_child(_right_leg)
	var rl_upper := _make_box(Vector3(0.22, 0.35, 0.22), pants_color)
	rl_upper.position = Vector3(0, -0.18, 0)
	_right_leg.add_child(rl_upper)
	var rl_lower := _make_box(Vector3(0.22, 0.35, 0.22), shoe_color)
	rl_lower.position = Vector3(0, -0.52, 0)
	_right_leg.add_child(rl_lower)

func _make_box(size: Vector3, color: Color) -> MeshInstance3D:
	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.85
	box.material = mat
	mesh_inst.mesh = box
	return mesh_inst

func _physics_process(delta: float) -> void:
	if GameManager.is_paused:
		return
	_handle_movement()
	_handle_invincibility(delta)
	_animate_walk(delta)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if GameManager.is_game_over:
			return
		# Don't allow ESC to toggle pause while level-up menu is open
		var level_up_menu: Node = get_tree().current_scene.get_node_or_null("LevelUpMenu")
		if level_up_menu and level_up_menu.visible:
			return
		var pause_menu: Node = get_tree().current_scene.get_node_or_null("PauseMenu")
		if GameManager.is_paused:
			GameManager.resume_game()
			if pause_menu and pause_menu.has_method("hide_menu"):
				pause_menu.hide_menu()
		else:
			GameManager.pause_game()
			if pause_menu and pause_menu.has_method("show_menu"):
				pause_menu.show_menu()


func _handle_movement() -> void:
	var input_dir := Vector3.ZERO
	input_dir.x = Input.get_axis("move_left", "move_right")
	input_dir.z = Input.get_axis("move_up", "move_down")
	_is_moving = input_dir.length() > 0.1
	if _is_moving:
		input_dir = input_dir.normalized()
	speed = GameManager.get_stat("speed")
	velocity = input_dir * speed
	velocity.y = 0
	move_and_slide()
	position.y = 0.0 # Feet on ground (character mesh starts at y=0)

	# Rotate character to face movement direction
	if _is_moving and _body_root:
		var target_angle: float = atan2(input_dir.x, input_dir.z)
		_body_root.rotation.y = lerp_angle(_body_root.rotation.y, target_angle, 0.15)

func _animate_walk(delta: float) -> void:
	if not _body_root:
		return
	if _is_moving:
		_walk_time += delta * 10.0 # Animation speed
		var swing: float = sin(_walk_time) * 0.7 # Amplitude in radians

		# Arms swing opposite to legs
		if _left_arm:
			_left_arm.rotation.x = swing
		if _right_arm:
			_right_arm.rotation.x = - swing
		if _left_leg:
			_left_leg.rotation.x = - swing
		if _right_leg:
			_right_leg.rotation.x = swing

		# Slight head bob
		if _head:
			_head.position.y = 1.55 + absf(sin(_walk_time * 2.0)) * 0.03

		# Slight body bounce
		_body_root.position.y = absf(sin(_walk_time * 2.0)) * 0.04
	else:
		# Idle — smoothly return to neutral
		_walk_time = 0.0
		if _left_arm:
			_left_arm.rotation.x = lerpf(_left_arm.rotation.x, 0.0, 0.2)
		if _right_arm:
			_right_arm.rotation.x = lerpf(_right_arm.rotation.x, 0.0, 0.2)
		if _left_leg:
			_left_leg.rotation.x = lerpf(_left_leg.rotation.x, 0.0, 0.2)
		if _right_leg:
			_right_leg.rotation.x = lerpf(_right_leg.rotation.x, 0.0, 0.2)
		if _head:
			_head.position.y = lerpf(_head.position.y, 1.55, 0.2)
		_body_root.position.y = lerpf(_body_root.position.y, 0.0, 0.2)

func _handle_invincibility(delta: float) -> void:
	if not is_invincible:
		return
	_invincibility_timer -= delta
	_flash_timer -= delta
	if _flash_timer <= 0:
		_flash_timer = 0.08
		if _body_root:
			_body_root.visible = !_body_root.visible
	if _invincibility_timer <= 0:
		is_invincible = false
		if _body_root:
			_body_root.visible = true

# ─── Damage Handling ───

func take_damage(amount: float) -> void:
	if is_invincible or GameManager.is_paused:
		return
	var armor: float = GameManager.get_stat("armor")
	var final_damage: float = maxf(amount - armor, 1.0)
	current_hp -= final_damage
	current_hp = maxf(current_hp, 0.0)
	health_changed.emit(current_hp, max_hp)
	_spawn_damage_number(final_damage)
	is_invincible = true
	_invincibility_timer = invincibility_duration
	_flash_timer = 0.0
	if current_hp <= 0:
		player_died.emit()
		GameManager.trigger_game_over()

func heal(amount: float) -> void:
	current_hp = minf(current_hp + amount, max_hp)
	health_changed.emit(current_hp, max_hp)

func _spawn_damage_number(amount: float) -> void:
	if not GameManager.show_damage_numbers:
		return
	var label := Label3D.new()
	label.text = str(int(amount))
	label.font_size = 64
	label.pixel_size = 0.01
	label.modulate = Color(1.0, 0.3, 0.3)
	label.outline_modulate = Color(0, 0, 0)
	label.outline_size = 12
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.global_position = global_position + Vector3(randf_range(-0.3, 0.3), 2.5, randf_range(-0.3, 0.3))
	get_tree().current_scene.add_child(label)
	var tween := label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y + 2.0, 0.8)
	tween.tween_property(label, "modulate:a", 0.0, 0.8)
	tween.set_parallel(false)
	tween.tween_callback(label.queue_free)
