# main.gd — 3D Main scene: infinite world, lighting, starter weapon, toggles
extends Node3D

@onready var player: CharacterBody3D = $Player

# ─── Infinite World ───
var _loaded_chunks: Dictionary = {} # Vector2i -> Node3D
var _chunk_size: float = 20.0
var _view_distance: int = 3 # chunks in each direction
var _last_player_chunk: Vector2i = Vector2i(-999, -999)

# ─── Toggle references ───
var _toggle_panel: Node = null
var _pause_menu: Node = null
var _attack_radius_ring: MeshInstance3D = null
var _sword_radius_ring: MeshInstance3D = null
var _debug_menu: Node = null

func _ready() -> void:
	_create_lighting()
	_create_start_menu()
	_create_toggle_panel()
	_create_pause_menu()
	_create_attack_radius_ring()
	_create_sword_radius_ring()
	_create_weapon_panel()
	_create_debug_menu()

	# Give starter weapon after one frame
	await get_tree().process_frame
	_give_starter_weapon()

func _process(_delta: float) -> void:
	if not is_instance_valid(player):
		return
	# Update infinite world chunks
	var player_chunk := Vector2i(
		int(floor(player.global_position.x / _chunk_size)),
		int(floor(player.global_position.z / _chunk_size)))
	if player_chunk != _last_player_chunk:
		_last_player_chunk = player_chunk
		_update_chunks(player_chunk)

	# Handle weapon swap
	if Input.is_action_just_pressed("swap_weapon"):
		if GameManager.active_basic_weapon == "basic_bow":
			GameManager.active_basic_weapon = "basic_sword"
		else:
			GameManager.active_basic_weapon = "basic_bow"

	# Update attack radius rings
	if _attack_radius_ring:
		_attack_radius_ring.visible = GameManager.show_attack_radius and GameManager.active_basic_weapon == "basic_bow"
		if _attack_radius_ring.visible:
			_attack_radius_ring.global_position = Vector3(
				player.global_position.x, 0.05, player.global_position.z)
				
	if _sword_radius_ring:
		_sword_radius_ring.visible = GameManager.show_sword_slash_area and GameManager.active_basic_weapon == "basic_sword"
		if _sword_radius_ring.visible:
			_sword_radius_ring.global_position = Vector3(
				player.global_position.x, 0.05, player.global_position.z)

func _give_starter_weapon() -> void:
	if not GameManager.ability_manager:
		return
		
	# Give Bow
	var bow := AbilityData.new()
	bow.id = "basic_bow"
	bow.name = "Basic Bow"
	bow.damage = 10.0
	bow.cooldown = 0.8
	bow.level = 1
	bow.scene_path = "res://scenes/abilities/BasicBow.tscn"
	GameManager.ability_manager.add_ability(bow)
	
	# Give Sword
	var sword := AbilityData.new()
	sword.id = "basic_sword"
	sword.name = "Basic Sword"
	sword.damage = 15.0
	sword.cooldown = 1.2
	sword.level = 1
	sword.scene_path = "res://scenes/abilities/BasicSword.tscn"
	GameManager.ability_manager.add_ability(sword)

# ═══════════════════════════════════════
# INFINITE WORLD — Chunk System
# ═══════════════════════════════════════

func _update_chunks(center: Vector2i) -> void:
	# Add new chunks in view
	for dx: int in range(-_view_distance, _view_distance + 1):
		for dz: int in range(-_view_distance, _view_distance + 1):
			var chunk_coord := Vector2i(center.x + dx, center.y + dz)
			if not _loaded_chunks.has(chunk_coord):
				_create_chunk(chunk_coord)

	# Remove far chunks
	var to_remove: Array[Vector2i] = []
	for coord: Vector2i in _loaded_chunks:
		if absi(coord.x - center.x) > _view_distance + 1 or absi(coord.y - center.y) > _view_distance + 1:
			to_remove.append(coord)
	for coord: Vector2i in to_remove:
		_loaded_chunks[coord].queue_free()
		_loaded_chunks.erase(coord)

func _create_chunk(coord: Vector2i) -> void:
	var chunk := Node3D.new()
	chunk.name = "Chunk_%d_%d" % [coord.x, coord.y]
	var world_pos := Vector3(coord.x * _chunk_size, 0, coord.y * _chunk_size)
	chunk.position = world_pos
	$World.add_child(chunk)
	_loaded_chunks[coord] = chunk

	# Ground tile
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(_chunk_size, _chunk_size)
	var ground_mat := StandardMaterial3D.new()
	var green_variation: float = randf_range(-0.02, 0.02)
	ground_mat.albedo_color = Color(0.36 + green_variation, 0.62 + green_variation, 0.22 + green_variation)
	ground_mat.roughness = 0.9
	plane.material = ground_mat
	ground.mesh = plane
	ground.position = Vector3(_chunk_size / 2.0, 0, _chunk_size / 2.0)
	chunk.add_child(ground)

	# Grid lines
	for i: int in range(0, int(_chunk_size), 2):
		var line_h := MeshInstance3D.new()
		var box_h := BoxMesh.new()
		box_h.size = Vector3(_chunk_size, 0.01, 0.03)
		var line_mat := StandardMaterial3D.new()
		line_mat.albedo_color = Color(0.25, 0.48, 0.18, 0.2)
		line_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		box_h.material = line_mat
		line_h.mesh = box_h
		line_h.position = Vector3(_chunk_size / 2.0, 0.01, float(i))
		chunk.add_child(line_h)

		var line_v := MeshInstance3D.new()
		var box_v := BoxMesh.new()
		box_v.size = Vector3(0.03, 0.01, _chunk_size)
		box_v.material = line_mat
		line_v.mesh = box_v
		line_v.position = Vector3(float(i), 0.01, _chunk_size / 2.0)
		chunk.add_child(line_v)

	# Grass patches
	var patch_count: int = randi_range(3, 5)
	for _i: int in patch_count:
		var patch := MeshInstance3D.new()
		var patch_box := BoxMesh.new()
		var s: float = randf_range(0.5, 1.8)
		patch_box.size = Vector3(s, 0.02, s)
		var patch_mat := StandardMaterial3D.new()
		patch_mat.albedo_color = Color(
			randf_range(0.22, 0.28), randf_range(0.42, 0.52), randf_range(0.12, 0.18), 0.4)
		patch_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		patch_box.material = patch_mat
		patch.mesh = patch_box
		patch.position = Vector3(
			randf_range(1, _chunk_size - 1), 0.005, randf_range(1, _chunk_size - 1))
		chunk.add_child(patch)

	# Seeded random for deterministic decoration
	var seed_val: int = coord.x * 73856093 + coord.y * 19349663
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	# Stone blocks — 0-2 per chunk (with collision)
	var stone_count: int = rng.randi_range(0, 2)
	for _i: int in stone_count:
		var stone_size := Vector3(
			rng.randf_range(0.6, 1.2), rng.randf_range(0.4, 0.8), rng.randf_range(0.6, 1.2))
		var stone_pos := Vector3(
			rng.randf_range(2, _chunk_size - 2),
			stone_size.y / 2.0,
			rng.randf_range(2, _chunk_size - 2))

		# Static body for collision
		var stone_body := StaticBody3D.new()
		stone_body.position = stone_pos
		stone_body.collision_layer = 8 # World obstacle layer
		stone_body.collision_mask = 0
		chunk.add_child(stone_body)

		var stone := MeshInstance3D.new()
		var stone_box := BoxMesh.new()
		stone_box.size = stone_size
		var stone_mat := StandardMaterial3D.new()
		stone_mat.albedo_color = Color(
			rng.randf_range(0.45, 0.55), rng.randf_range(0.45, 0.55), rng.randf_range(0.45, 0.55))
		stone_mat.roughness = 0.95
		stone_box.material = stone_mat
		stone.mesh = stone_box
		stone_body.add_child(stone)

		var stone_col := CollisionShape3D.new()
		var stone_shape := BoxShape3D.new()
		stone_shape.size = stone_size
		stone_col.shape = stone_shape
		stone_body.add_child(stone_col)

	# Tall grass — 3-8 per chunk
	var grass_count: int = rng.randi_range(3, 8)
	for _i: int in grass_count:
		var grass := MeshInstance3D.new()
		var grass_box := BoxMesh.new()
		grass_box.size = Vector3(0.08, rng.randf_range(0.2, 0.5), 0.08)
		var grass_mat := StandardMaterial3D.new()
		grass_mat.albedo_color = Color(
			rng.randf_range(0.15, 0.35), rng.randf_range(0.5, 0.75), rng.randf_range(0.05, 0.2))
		grass_box.material = grass_mat
		grass.mesh = grass_box
		grass.position = Vector3(
			rng.randf_range(1, _chunk_size - 1),
			grass_box.size.y / 2.0,
			rng.randf_range(1, _chunk_size - 1))
		chunk.add_child(grass)

	# Flowers — 0-4 per chunk
	var flower_count: int = rng.randi_range(0, 4)
	var flower_colors: Array[Color] = [
		Color(1.0, 0.3, 0.3), Color(1.0, 0.9, 0.2), Color(0.9, 0.4, 0.9),
		Color(0.3, 0.5, 1.0), Color(1.0, 1.0, 1.0), Color(1.0, 0.5, 0.1)]
	for _i: int in flower_count:
		var stem := MeshInstance3D.new()
		var stem_box := BoxMesh.new()
		stem_box.size = Vector3(0.04, 0.3, 0.04)
		var stem_mat := StandardMaterial3D.new()
		stem_mat.albedo_color = Color(0.2, 0.55, 0.15)
		stem_box.material = stem_mat
		stem.mesh = stem_box
		stem.position = Vector3(
			rng.randf_range(1, _chunk_size - 1), 0.15,
			rng.randf_range(1, _chunk_size - 1))
		chunk.add_child(stem)
		# Flower head
		var petal := MeshInstance3D.new()
		var petal_box := BoxMesh.new()
		petal_box.size = Vector3(0.18, 0.18, 0.18)
		var petal_mat := StandardMaterial3D.new()
		petal_mat.albedo_color = flower_colors[rng.randi_range(0, flower_colors.size() - 1)]
		petal_box.material = petal_mat
		petal.mesh = petal_box
		petal.position = Vector3(0, 0.2, 0)
		stem.add_child(petal)

	# Trees — 3-6 per chunk
	var tree_count: int = rng.randi_range(3, 6)
	for _i: int in tree_count:
		var tree_pos := Vector3(
			rng.randf_range(2, _chunk_size - 2), 0,
			rng.randf_range(2, _chunk_size - 2))
		_create_tree(chunk, tree_pos, rng)

func _create_tree(parent: Node3D, pos: Vector3, rng: RandomNumberGenerator) -> void:
	var tree_node := StaticBody3D.new()
	tree_node.position = pos
	tree_node.collision_layer = 8 # World obstacle layer
	tree_node.collision_mask = 0

	# Choose tree type (0=normal, 1=tall pine, 2=bush, 3=big oak)
	var tree_type: int = rng.randi_range(0, 3)
	var trunk_size := Vector3.ZERO # For collision shape
	var trunk_height: float = 0.0

	match tree_type:
		0: # Normal tree
			trunk_size = Vector3(0.4, 2.0, 0.4)
			trunk_height = 1.0
			var trunk := MeshInstance3D.new()
			var trunk_box := BoxMesh.new()
			trunk_box.size = trunk_size
			var trunk_mat := StandardMaterial3D.new()
			trunk_mat.albedo_color = Color(0.45, 0.3, 0.15)
			trunk_box.material = trunk_mat
			trunk.mesh = trunk_box
			trunk.position = Vector3(0, 1.0, 0)
			tree_node.add_child(trunk)
			for layer: int in 3:
				var leaves := MeshInstance3D.new()
				var leaf_box := BoxMesh.new()
				var sz: float = 2.0 - layer * 0.5
				leaf_box.size = Vector3(sz, 0.8, sz)
				var leaf_mat := StandardMaterial3D.new()
				leaf_mat.albedo_color = Color(
					rng.randf_range(0.15, 0.3), rng.randf_range(0.5, 0.7), rng.randf_range(0.1, 0.2))
				leaf_box.material = leaf_mat
				leaves.mesh = leaf_box
				leaves.position = Vector3(0, 2.0 + layer * 0.7, 0)
				tree_node.add_child(leaves)

		1: # Tall pine
			trunk_size = Vector3(0.3, 3.5, 0.3)
			trunk_height = 1.75
			var trunk := MeshInstance3D.new()
			var trunk_box := BoxMesh.new()
			trunk_box.size = trunk_size
			var trunk_mat := StandardMaterial3D.new()
			trunk_mat.albedo_color = Color(0.4, 0.25, 0.12)
			trunk_box.material = trunk_mat
			trunk.mesh = trunk_box
			trunk.position = Vector3(0, 1.75, 0)
			tree_node.add_child(trunk)
			for layer: int in 5:
				var leaves := MeshInstance3D.new()
				var leaf_box := BoxMesh.new()
				var sz: float = 1.8 - layer * 0.3
				leaf_box.size = Vector3(sz, 0.5, sz)
				var leaf_mat := StandardMaterial3D.new()
				leaf_mat.albedo_color = Color(0.1, rng.randf_range(0.4, 0.55), 0.1)
				leaf_box.material = leaf_mat
				leaves.mesh = leaf_box
				leaves.position = Vector3(0, 2.0 + layer * 0.55, 0)
				tree_node.add_child(leaves)

		2: # Small bush
			var bush_size := Vector3(
				rng.randf_range(1.0, 1.5), rng.randf_range(0.6, 1.0), rng.randf_range(1.0, 1.5))
			trunk_size = bush_size
			trunk_height = bush_size.y / 2.0
			var bush := MeshInstance3D.new()
			var bush_box := BoxMesh.new()
			bush_box.size = bush_size
			var bush_mat := StandardMaterial3D.new()
			bush_mat.albedo_color = Color(
				rng.randf_range(0.2, 0.35), rng.randf_range(0.5, 0.65), rng.randf_range(0.1, 0.2))
			bush_box.material = bush_mat
			bush.mesh = bush_box
			bush.position = Vector3(0, bush_size.y / 2.0, 0)
			tree_node.add_child(bush)

		3: # Big oak
			trunk_size = Vector3(0.6, 2.5, 0.6)
			trunk_height = 1.25
			var trunk := MeshInstance3D.new()
			var trunk_box := BoxMesh.new()
			trunk_box.size = trunk_size
			var trunk_mat := StandardMaterial3D.new()
			trunk_mat.albedo_color = Color(0.5, 0.35, 0.18)
			trunk_box.material = trunk_mat
			trunk.mesh = trunk_box
			trunk.position = Vector3(0, 1.25, 0)
			tree_node.add_child(trunk)
			var canopy := MeshInstance3D.new()
			var canopy_box := BoxMesh.new()
			canopy_box.size = Vector3(3.0, 1.5, 3.0)
			var canopy_mat := StandardMaterial3D.new()
			canopy_mat.albedo_color = Color(
				rng.randf_range(0.15, 0.25), rng.randf_range(0.45, 0.65), rng.randf_range(0.08, 0.18))
			canopy_box.material = canopy_mat
			canopy.mesh = canopy_box
			canopy.position = Vector3(0, 3.0, 0)
			tree_node.add_child(canopy)
			var top := MeshInstance3D.new()
			var top_box := BoxMesh.new()
			top_box.size = Vector3(2.0, 1.0, 2.0)
			top_box.material = canopy_mat
			top.mesh = top_box
			top.position = Vector3(0, 4.0, 0)
			tree_node.add_child(top)

	# Add collision shape for the trunk
	var col := CollisionShape3D.new()
	var col_shape := BoxShape3D.new()
	col_shape.size = trunk_size
	col.shape = col_shape
	col.position = Vector3(0, trunk_height, 0)
	tree_node.add_child(col)

	parent.add_child(tree_node)

# ═══════════════════════════════════════
# ATTACK RADIUS RING
# ═══════════════════════════════════════

func _create_attack_radius_ring() -> void:
	_attack_radius_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 11.8 # Matches bow range (12)
	torus.outer_radius = 12.0
	torus.rings = 64
	torus.ring_segments = 8
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1, 1, 1, 0.25)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	torus.material = mat
	_attack_radius_ring.mesh = torus
	_attack_radius_ring.visible = false
	_attack_radius_ring.name = "AttackRadiusRing"
	add_child(_attack_radius_ring)

func _create_sword_radius_ring() -> void:
	_sword_radius_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 3.8 # Matches sword range (4)
	torus.outer_radius = 4.0
	torus.rings = 64
	torus.ring_segments = 8
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1, 0.5, 0.2, 0.4) # Orange tint
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	torus.material = mat
	_sword_radius_ring.mesh = torus
	_sword_radius_ring.visible = false
	_sword_radius_ring.name = "SwordRadiusRing"
	add_child(_sword_radius_ring)

# ═══════════════════════════════════════
# UI SETUP
# ═══════════════════════════════════════

func _create_start_menu() -> void:
	var menu := CanvasLayer.new()
	menu.set_script(preload("res://scenes/ui/start_menu.gd"))
	menu.name = "StartMenu"
	add_child(menu)

func _create_toggle_panel() -> void:
	var panel_scene := CanvasLayer.new()
	panel_scene.set_script(preload("res://scenes/ui/toggle_panel.gd"))
	panel_scene.name = "TogglePanel"
	add_child(panel_scene)
	_toggle_panel = panel_scene

func _create_pause_menu() -> void:
	var menu := CanvasLayer.new()
	menu.set_script(preload("res://scenes/ui/pause_menu.gd"))
	menu.name = "PauseMenu"
	add_child(menu)
	_pause_menu = menu

func _create_weapon_panel() -> void:
	var wpanel := CanvasLayer.new()
	wpanel.set_script(preload("res://scenes/ui/weapon_panel.gd"))
	wpanel.name = "WeaponPanel"
	add_child(wpanel)

func _create_debug_menu() -> void:
	var debug := preload("res://scenes/ui/DebugMenu.tscn").instantiate()
	debug.name = "DebugMenu"
	add_child(debug)
	_debug_menu = debug

# ═══════════════════════════════════════
# LIGHTING
# ═══════════════════════════════════════

func _create_lighting() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	sun.name = "Sun"
	add_child(sun)

	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.5, 0.75, 1.0)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.6, 0.65, 0.7)
	environment.ambient_light_energy = 0.5
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.3
	environment.glow_bloom = 0.1
	env.environment = environment
	env.name = "WorldEnvironment"
	add_child(env)
