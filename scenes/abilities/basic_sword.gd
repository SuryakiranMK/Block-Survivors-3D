# basic_sword.gd — Player's basic passive melee attack
# Swings a sword in an arc in front of the player
extends Node3D

var ability_data: AbilityData
var damage: float = 15.0
var cooldown: float = 1.2
var attack_radius: float = 4.0 # Range of the slash
var level: int = 1
var _timer: float = 0.0

# Visuals
var _slash_mesh: MeshInstance3D
var _slash_mat: StandardMaterial3D

func initialize(data: AbilityData) -> void:
	ability_data = data
	damage = data.get_scaled_damage()
	cooldown = data.get_scaled_cooldown()
	level = data.level
	_setup_visuals()

func _setup_visuals() -> void:
	# Create a wide, thin box to represent the slash arc
	_slash_mesh = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(attack_radius * 1.5, 0.2, attack_radius * 0.8)
	_slash_mat = StandardMaterial3D.new()
	_slash_mat.albedo_color = Color(1.0, 0.8, 0.2, 0.0) # Start invisible
	_slash_mat.emission_enabled = true
	_slash_mat.emission = Color(1.0, 0.5, 0.0)
	_slash_mat.emission_energy_multiplier = 2.0
	_slash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	box.material = _slash_mat
	_slash_mesh.mesh = box
	
	# Position it in front of the player
	_slash_mesh.position = Vector3(0, 0.8, -attack_radius * 0.5)
	add_child(_slash_mesh)

func _process(delta: float) -> void:
	if GameManager.is_paused or GameManager.is_game_over:
		return
	
	# Only tick cooldown if sword is active weapon
	if GameManager.active_basic_weapon != "basic_sword":
		return
		
	_timer -= delta
	if _timer <= 0:
		_timer = cooldown
		_swing_sword()

func _swing_sword() -> void:
	var enemies: Array[Node] = get_tree().get_nodes_in_group("enemies")
	
	# Find nearest enemy to face
	var nearest_enemy: Node3D = null
	var min_dist: float = attack_radius + 1.0
	for enemy: Node in enemies:
		if is_instance_valid(enemy):
			var dist: float = global_position.distance_to(enemy.global_position)
			if dist <= attack_radius and dist < min_dist:
				min_dist = dist
				nearest_enemy = enemy as Node3D
				
	# Face the nearest enemy
	if nearest_enemy:
		var player: Node = get_tree().get_first_node_in_group("player")
		if player and player.has_method("face_target"):
			player.face_target(nearest_enemy.global_position, 0.4)

	# 1. Visual Swing Animation
	_slash_mat.albedo_color.a = 0.8
	
	# Quick swing animation for the slash arc
	self.rotation_degrees.y = 60
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self , "rotation_degrees:y", -60, 0.2).set_ease(Tween.EASE_OUT)
	tween.tween_property(_slash_mat, "albedo_color:a", 0.0, 0.2).set_delay(0.1)
	
	tween.set_parallel(false)
		
	tween.tween_callback(func() -> void: self.rotation_degrees.y = 0)

	# 2. Damage calculation
	for enemy: Node in enemies:
		if not is_instance_valid(enemy):
			continue
			
		# Check distance
		var dist: float = global_position.distance_to(enemy.global_position)
		if dist > attack_radius:
			continue
			
		# Check angle (is enemy in front of us?)
		# The player "forward" is typically negative Z in Godot 3D
		var dir_to_enemy: Vector3 = (enemy.global_position - global_position).normalized()
		var player_forward: Vector3 = - global_transform.basis.z
		
		# Dot product > 0 means they are in the front 180 degrees
		if dir_to_enemy.dot(player_forward) > 0.2: # roughly front 150 degrees
			if enemy.has_method("take_damage"):
				enemy.take_damage(damage)


func upgrade() -> void:
	level += 1
	if ability_data:
		ability_data.level = level
		damage = ability_data.get_scaled_damage()
		cooldown = ability_data.get_scaled_cooldown()
	
	# Also slightly increase radius per level
	attack_radius = 4.0 + (level * 0.2)
	if _slash_mesh and _slash_mesh.mesh is BoxMesh:
		var box: BoxMesh = _slash_mesh.mesh as BoxMesh
		box.size = Vector3(attack_radius * 1.5, 0.2, attack_radius * 0.8)
		_slash_mesh.position = Vector3(0, 0.8, -attack_radius * 0.5)
