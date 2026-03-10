# player.gd — 3D player using assets/player.gltf model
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

# ─── Character model ───
var _body_root: Node3D
var _anim_player: AnimationPlayer
var _is_moving: bool = false
var _face_override_timer: float = 0.0
var weapon_mount: Node3D

func _ready() -> void:
	add_to_group("player")
	GameManager.player = self
	max_hp = GameManager.get_stat("max_hp")
	current_hp = max_hp
	speed = GameManager.get_stat("speed")
	health_changed.emit(current_hp, max_hp)
	# Remove old static model if present
	var old_model := get_node_or_null("blockbench_export")
	if old_model:
		old_model.name = "old_model_deleting"
		old_model.queue_free()
	# We keep the AnimationPlayer so we can use the 'walking' animation
	_anim_player = get_node_or_null("AnimationPlayer")
	
	# Load selected model
	var skin_data: Dictionary = GameManager.skins.get(GameManager.selected_skin, GameManager.skins["steve"])
	var model_path: String = skin_data.get("model_path", "res://assets/player.gltf")
	var model_scene: PackedScene = load(model_path)
	
	if model_scene:
		_body_root = model_scene.instantiate()
		_body_root.name = "blockbench_export"
		add_child(_body_root)
		if _anim_player:
			_anim_player.root_node = _anim_player.get_path_to(_body_root)
	# Create a mount point for weapons in the player's hand
	weapon_mount = Node3D.new()
	weapon_mount.name = "WeaponMount"
	# Position roughly at the right hand/arm of the blockbench model
	weapon_mount.position = Vector3(-0.4, 0.8, -0.3)
	_body_root.add_child(weapon_mount)
	
	# Remove the empty MeshInstance3D placeholder if present
	var old_mesh: MeshInstance3D = get_node_or_null("MeshInstance3D")
	if old_mesh: old_mesh.queue_free()

func _physics_process(delta: float) -> void:
	if GameManager.is_paused:
		return
	
	if _face_override_timer > 0:
		_face_override_timer -= delta
		
	_handle_movement()
	_handle_invincibility(delta)
	_animate_walk(delta)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if GameManager.is_game_over: return
		var level_up_menu: Node = get_tree().current_scene.get_node_or_null("LevelUpMenu")
		if level_up_menu and level_up_menu.visible: return
		var pause_menu: Node = get_tree().current_scene.get_node_or_null("PauseMenu")
		
		if GameManager.is_paused:
			GameManager.resume_game()
			if pause_menu and pause_menu.has_method("hide_menu"): pause_menu.hide_menu()
		else:
			GameManager.pause_game()
			if pause_menu and pause_menu.has_method("show_menu"): pause_menu.show_menu()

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
	position.y = 0.0 # Keep on ground

	# Rotate character (only if not currently overridden by an attack)
	if _is_moving and _body_root and _face_override_timer <= 0:
		var target_angle: float = atan2(input_dir.x, input_dir.z)
		_body_root.rotation.y = lerp_angle(_body_root.rotation.y, target_angle, 0.15)

func face_target(target_pos: Vector3, duration: float = 0.5) -> void:
	if not _body_root: return
	_face_override_timer = duration
	var dir := (target_pos - global_position).normalized()
	# The model's "forward" depends on how it was exported, usually negative Z is forward.
	# Standard atan2 for godot Y rotation uses x and z
	var target_angle: float = atan2(dir.x, dir.z)
	var tw := create_tween()
	tw.tween_property(_body_root, "rotation:y", target_angle, 0.1).set_ease(Tween.EASE_OUT)

func _animate_walk(delta: float) -> void:
	if not _body_root: return
	
	# The base height required to stop Steve from clipping into the floor
	var base_height: float = 0.75
	
	if _is_moving:
		if _anim_player:
			if _anim_player.current_animation != "walking":
				_anim_player.play("walking")
			_body_root.position.y = base_height
		else:
			# Fallback procedural bounce
			_body_root.position.y = base_height
	else:
		if _anim_player and _anim_player.is_playing():
			_anim_player.stop()
			# Reset all limb rotations to 0 degrees
			for limb_name in ["left_arm2", "left_sleeve2", "right_arm2", "right_sleeve2",
				"left_leg2", "left_pants2", "right_leg2", "right_pants2"]:
				var limb: Node3D = _body_root.get_node_or_null(limb_name)
				if limb:
					limb.rotation = Vector3.ZERO
		_body_root.position.y = base_height

func _handle_invincibility(delta: float) -> void:
	if not is_invincible: return
	_invincibility_timer -= delta
	_flash_timer -= delta
	if _flash_timer <= 0:
		_flash_timer = 0.08
		if _body_root: _body_root.visible = !_body_root.visible
	if _invincibility_timer <= 0:
		is_invincible = false
		if _body_root: _body_root.visible = true

# ─── Damage Handling ───

func take_damage(amount: float) -> void:
	if not GameManager.debug_player_takes_damage:
		return
		
	# Quick invulnerability flash
	if _invincibility_timer > 0.0: # Changed from _invuln_timer to _invincibility_timer to match existing variable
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
		if _anim_player: _anim_player.stop()
		player_died.emit()
		GameManager.trigger_game_over()

func heal(amount: float) -> void:
	current_hp = minf(current_hp + amount, max_hp)
	health_changed.emit(current_hp, max_hp)

func _spawn_damage_number(amount: float) -> void:
	if not GameManager.show_damage_numbers or not is_inside_tree(): return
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
