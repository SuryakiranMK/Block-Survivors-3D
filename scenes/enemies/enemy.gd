# enemy.gd — Base 3D Minecraft-style enemy with body parts and walk animation
extends CharacterBody3D

signal enemy_died(enemy: Node, xp_value: int)

var max_hp: float = 20.0
var current_hp: float = 20.0
var damage: float = 5.0
var speed: float = 3.0
var xp_value: int = 5
var enemy_color: Color = Color.RED
var mesh_size: Vector3 = Vector3(0.8, 1.0, 0.8)

var _player: Node3D = null
var _damage_cooldown: float = 0.0
var _damage_interval: float = 0.5
var knockback_velocity: Vector3 = Vector3.ZERO

# ─── Character body parts ───
var _body_root: Node3D
var _head: MeshInstance3D
var _left_arm: Node3D
var _right_arm: Node3D
var _left_leg: Node3D
var _right_leg: Node3D
var _walk_time: float = 0.0

func _ready() -> void:
	add_to_group("enemies")
	_player = get_tree().get_first_node_in_group("player") as Node3D

func initialize(data: EnemyData, difficulty_mult: float = 1.0) -> void:
	max_hp = data.max_hp * difficulty_mult
	current_hp = max_hp
	damage = data.damage * difficulty_mult
	speed = data.speed * (1.0 + (difficulty_mult - 1.0) * 0.3)
	xp_value = data.xp_value
	enemy_color = data.color
	mesh_size = data.mesh_size

	# Remove default empty MeshInstance3D
	var old_mesh: MeshInstance3D = get_node_or_null("MeshInstance3D")
	if old_mesh:
		old_mesh.queue_free()

	_create_character()

	if data.size_scale != 1.0:
		if _body_root:
			_body_root.scale = Vector3.ONE * data.size_scale

func _create_character() -> void:
	_body_root = Node3D.new()
	_body_root.name = "EnemyModel"
	add_child(_body_root)

	var body_color: Color = enemy_color
	var accent_color: Color = enemy_color.darkened(0.3)
	var eye_color := Color(0.9, 0.15, 0.1) # Red glowing eyes

	# ─── HEAD ───
	_head = _make_box(Vector3(0.45, 0.45, 0.45), body_color)
	_head.position = Vector3(0, 1.45, 0)
	_body_root.add_child(_head)

	# Glowing red eyes
	var left_eye := _make_box(Vector3(0.08, 0.06, 0.02), eye_color)
	left_eye.position = Vector3(-0.1, 0.04, -0.24)
	_head.add_child(left_eye)
	var right_eye := _make_box(Vector3(0.08, 0.06, 0.02), eye_color)
	right_eye.position = Vector3(0.1, 0.04, -0.24)
	_head.add_child(right_eye)

	# ─── TORSO ───
	var torso := _make_box(Vector3(0.45, 0.55, 0.22), accent_color)
	torso.position = Vector3(0, 0.95, 0)
	_body_root.add_child(torso)

	# ─── ARMS ───
	_left_arm = Node3D.new()
	_left_arm.position = Vector3(-0.32, 1.18, 0)
	_body_root.add_child(_left_arm)
	var la := _make_box(Vector3(0.18, 0.5, 0.18), body_color)
	la.position = Vector3(0, -0.25, 0)
	_left_arm.add_child(la)

	_right_arm = Node3D.new()
	_right_arm.position = Vector3(0.32, 1.18, 0)
	_body_root.add_child(_right_arm)
	var ra := _make_box(Vector3(0.18, 0.5, 0.18), body_color)
	ra.position = Vector3(0, -0.25, 0)
	_right_arm.add_child(ra)

	# ─── LEGS ───
	_left_leg = Node3D.new()
	_left_leg.position = Vector3(-0.1, 0.65, 0)
	_body_root.add_child(_left_leg)
	var ll := _make_box(Vector3(0.2, 0.65, 0.2), accent_color)
	ll.position = Vector3(0, -0.32, 0)
	_left_leg.add_child(ll)

	_right_leg = Node3D.new()
	_right_leg.position = Vector3(0.1, 0.65, 0)
	_body_root.add_child(_right_leg)
	var rl := _make_box(Vector3(0.2, 0.65, 0.2), accent_color)
	rl.position = Vector3(0, -0.32, 0)
	_right_leg.add_child(rl)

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
	if not is_instance_valid(_player):
		return
	_move_toward_player(delta)
	
	if knockback_velocity.length_squared() > 0.01:
		velocity = knockback_velocity
		move_and_slide()
		knockback_velocity = knockback_velocity.lerp(Vector3.ZERO, delta * 15.0)
		
	_handle_contact_damage(delta)
	_animate_walk(delta)

func _move_toward_player(_delta: float) -> void:
	if not GameManager.debug_enable_movement:
		return
		
	var dir := Vector3.ZERO
	dir.x = _player.global_position.x - global_position.x
	dir.z = _player.global_position.z - global_position.z
	if dir.length() > 0.1:
		dir = dir.normalized()
	velocity = dir * speed
	velocity.y = 0
	move_and_slide()
	position.y = 0.0

	# Face player
	if _body_root and dir.length() > 0.01:
		var target_angle: float = atan2(dir.x, dir.z)
		_body_root.rotation.y = lerp_angle(_body_root.rotation.y, target_angle, 0.1)

func _animate_walk(delta: float) -> void:
	if not _body_root:
		return
	_walk_time += delta * 8.0
	var swing: float = sin(_walk_time) * 0.6
	if _left_arm:
		_left_arm.rotation.x = swing
	if _right_arm:
		_right_arm.rotation.x = - swing
	if _left_leg:
		_left_leg.rotation.x = - swing
	if _right_leg:
		_right_leg.rotation.x = swing

func _handle_contact_damage(delta: float) -> void:
	_damage_cooldown -= delta
	if _damage_cooldown > 0:
		return
	var dist_xz: float = Vector2(
		global_position.x - _player.global_position.x,
		global_position.z - _player.global_position.z).length()
	if dist_xz < 1.2:
		if _player.has_method("take_damage"):
			_player.take_damage(damage)
			_damage_cooldown = _damage_interval

func take_damage(amount: float) -> void:
	var final_damage: float = amount * GameManager.player_stats.get("damage_mult", 1.0)

	# ─── Critical Hit Roll ───
	var is_crit: bool = false
	var crit_chance: float = GameManager.player_stats.get("crit_chance", 0.05)
	if randf() < crit_chance:
		is_crit = true
		var crit_mult: float = 1.0 + GameManager.player_stats.get("crit_damage_mult", 0.25)
		final_damage *= crit_mult

	current_hp -= final_damage
	_flash_hit()
	_spawn_damage_number(final_damage, is_crit)
	if current_hp <= 0:
		die()

func _flash_hit() -> void:
	if _body_root:
		# Quick white flash
		_body_root.visible = false
		var tween := create_tween()
		tween.tween_callback(func() -> void:
			if is_instance_valid(_body_root):
				_body_root.visible = true).set_delay(0.05)

func _spawn_damage_number(amount: float, is_crit: bool = false) -> void:
	if not GameManager.show_damage_numbers or not is_inside_tree():
		return
	var label := Label3D.new()
	label.text = str(int(amount)) + ("!" if is_crit else "")
	label.font_size = 96 if is_crit else 64
	label.pixel_size = 0.01
	if is_crit:
		label.modulate = Color(1.0, 0.15, 0.1) # Bright red for crits
	else:
		label.modulate = Color(1.0, 1.0, 0.3) # Yellow for normal
	label.outline_modulate = Color(0, 0, 0)
	label.outline_size = 12
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.global_position = global_position + Vector3(randf_range(-0.3, 0.3), 2.0, randf_range(-0.3, 0.3))
	get_tree().current_scene.add_child(label)
	var tween := label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y + 1.5, 0.6)
	tween.tween_property(label, "modulate:a", 0.0, 0.6)
	tween.set_parallel(false)
	tween.tween_callback(label.queue_free)

func die() -> void:
	enemy_died.emit(self , xp_value)
	_spawn_death_effect()
	_spawn_xp_gem()
	queue_free()

func _spawn_death_effect() -> void:
	if not is_inside_tree(): return
	for i: int in 6:
		var cube := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.15, 0.15, 0.15)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = enemy_color
		box.material = mat
		cube.mesh = box
		cube.global_position = global_position + Vector3(
			randf_range(-0.3, 0.3), randf_range(0.3, 1.2), randf_range(-0.3, 0.3))
		get_tree().current_scene.add_child(cube)
		var target_pos: Vector3 = cube.global_position + Vector3(
			randf_range(-1.5, 1.5), randf_range(-0.5, 0.5), randf_range(-1.5, 1.5))
		var tween := cube.create_tween()
		tween.set_parallel(true)
		tween.tween_property(cube, "global_position", target_pos, 0.5)
		tween.tween_property(cube, "scale", Vector3.ZERO, 0.5)
		tween.set_parallel(false)
		tween.tween_callback(cube.queue_free)

func _spawn_xp_gem() -> void:
	if not is_inside_tree(): return
	var gem_scene := preload("res://scenes/pickups/XPGem.tscn")
	var gem: Node3D = gem_scene.instantiate()
	gem.global_position = global_position
	gem.set("xp_value", xp_value)
	get_tree().current_scene.add_child(gem)
