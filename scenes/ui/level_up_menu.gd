# level_up_menu.gd — Polished level-up menu with dark overlay and styled upgrade cards
# Fully procedural UI (no .tscn node dependencies)
extends CanvasLayer

var upgrade_pool: Array[UpgradeData] = []
var _cards: Array[Node] = []

# UI references (built in _build_ui)
var _overlay: ColorRect
var _panel: PanelContainer
var _title_label: Label
var _card_container: HBoxContainer

func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 8
	GameManager.level_up.connect(_on_level_up)
	_build_ui()
	_init_upgrade_pool()


func _build_ui() -> void:
	# ─── Dark overlay ───
	_overlay = ColorRect.new()
	_overlay.color = Color(0, 0, 0, 0) # Fades in
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_overlay)

	# ─── Centered vertical layout ───
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(700, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.06, 0.1, 0.95)
	style.border_color = Color(0.9, 0.75, 0.2, 0.6)
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.border_width_left = 2
	style.border_width_right = 2
	style.corner_radius_top_left = 16
	style.corner_radius_top_right = 16
	style.corner_radius_bottom_left = 16
	style.corner_radius_bottom_right = 16
	style.content_margin_top = 28
	style.content_margin_bottom = 28
	style.content_margin_left = 28
	style.content_margin_right = 28
	style.shadow_color = Color(0.9, 0.75, 0.2, 0.15)
	style.shadow_size = 10
	_panel.add_theme_stylebox_override("panel", style)
	_panel.scale = Vector2(0.5, 0.5)
	_panel.modulate.a = 0.0
	center.add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 16)
	_panel.add_child(vbox)

	# ─── Level up icon ───
	var icon := Label.new()
	icon.text = "⬆"
	icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon.add_theme_font_size_override("font_size", 40)
	vbox.add_child(icon)

	# ─── Title ───
	_title_label = Label.new()
	_title_label.text = "LEVEL UP!"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 32)
	_title_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	vbox.add_child(_title_label)

	# ─── Subtitle ───
	var subtitle := Label.new()
	subtitle.text = "Choose an upgrade:"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 15)
	subtitle.add_theme_color_override("font_color", Color(0.6, 0.6, 0.65))
	vbox.add_child(subtitle)

	# ─── Separator ───
	var sep := HSeparator.new()
	var sep_style := StyleBoxFlat.new()
	sep_style.bg_color = Color(0.4, 0.4, 0.45, 0.3)
	sep_style.content_margin_top = 1
	sep_style.content_margin_bottom = 1
	sep.add_theme_stylebox_override("separator", sep_style)
	sep.custom_minimum_size.y = 12
	vbox.add_child(sep)

	# ─── Card container ───
	_card_container = HBoxContainer.new()
	_card_container.alignment = BoxContainer.ALIGNMENT_CENTER
	_card_container.add_theme_constant_override("separation", 16)
	vbox.add_child(_card_container)


func _init_upgrade_pool() -> void:
	# ── Weapons ──
	var shield_upgrade := UpgradeData.new()
	shield_upgrade.id = "orbiting_shield"
	shield_upgrade.name = "Orbiting Shields"
	shield_upgrade.description = "Rotating shields damage nearby enemies"
	shield_upgrade.category = UpgradeData.Category.WEAPON
	shield_upgrade.rarity = UpgradeData.Rarity.COMMON
	shield_upgrade.weight = 10.0
	shield_upgrade.max_level = 5
	shield_upgrade.ability_scene = "res://scenes/abilities/OrbitingShield.tscn"
	var shield_data := AbilityData.new()
	shield_data.id = "orbiting_shield"
	shield_data.name = "Orbiting Shields"
	shield_data.damage = 15.0
	shield_data.cooldown = 0.3
	shield_data.scene_path = "res://scenes/abilities/OrbitingShield.tscn"
	shield_upgrade.ability_data = shield_data
	upgrade_pool.append(shield_upgrade)

	var beam_upgrade := UpgradeData.new()
	beam_upgrade.id = "redstone_beam"
	beam_upgrade.name = "Redstone Beam"
	beam_upgrade.description = "Continuous laser that pierces enemies"
	beam_upgrade.category = UpgradeData.Category.WEAPON
	beam_upgrade.rarity = UpgradeData.Rarity.RARE
	beam_upgrade.weight = 7.0
	beam_upgrade.max_level = 5
	beam_upgrade.ability_scene = "res://scenes/abilities/RedstoneBeam.tscn"
	var beam_data := AbilityData.new()
	beam_data.id = "redstone_beam"
	beam_data.name = "Redstone Beam"
	beam_data.damage = 5.0
	beam_data.cooldown = 0.15
	beam_data.scene_path = "res://scenes/abilities/RedstoneBeam.tscn"
	beam_upgrade.ability_data = beam_data
	upgrade_pool.append(beam_upgrade)

	var tnt_upgrade := UpgradeData.new()
	tnt_upgrade.id = "tnt_rain"
	tnt_upgrade.name = "TNT Rain"
	tnt_upgrade.description = "Random explosions around you"
	tnt_upgrade.category = UpgradeData.Category.WEAPON
	tnt_upgrade.rarity = UpgradeData.Rarity.RARE
	tnt_upgrade.weight = 7.0
	tnt_upgrade.max_level = 5
	tnt_upgrade.ability_scene = "res://scenes/abilities/TNTRain.tscn"
	var tnt_data := AbilityData.new()
	tnt_data.id = "tnt_rain"
	tnt_data.name = "TNT Rain"
	tnt_data.damage = 30.0
	tnt_data.cooldown = 2.0
	tnt_data.scene_path = "res://scenes/abilities/TNTRain.tscn"
	tnt_upgrade.ability_data = tnt_data
	upgrade_pool.append(tnt_upgrade)

	var basic_bow_upgrade := UpgradeData.new()
	basic_bow_upgrade.id = "basic_bow"
	basic_bow_upgrade.name = "Basic Bow"
	basic_bow_upgrade.description = "Fires arrows at nearest enemies"
	basic_bow_upgrade.category = UpgradeData.Category.WEAPON
	basic_bow_upgrade.rarity = UpgradeData.Rarity.COMMON
	basic_bow_upgrade.weight = 10.0
	basic_bow_upgrade.max_level = 5
	basic_bow_upgrade.ability_scene = "res://scenes/abilities/BasicBow.tscn"
	var basic_bow_data := AbilityData.new()
	basic_bow_data.id = "basic_bow"
	basic_bow_data.name = "Basic Bow"
	basic_bow_data.damage = 10.0
	basic_bow_data.cooldown = 0.8
	basic_bow_data.scene_path = "res://scenes/abilities/BasicBow.tscn"
	basic_bow_upgrade.ability_data = basic_bow_data
	upgrade_pool.append(basic_bow_upgrade)
	
	var basic_sword_upgrade := UpgradeData.new()
	basic_sword_upgrade.id = "basic_sword"
	basic_sword_upgrade.name = "Basic Sword"
	basic_sword_upgrade.description = "Melee slash in front of you"
	basic_sword_upgrade.category = UpgradeData.Category.WEAPON
	basic_sword_upgrade.rarity = UpgradeData.Rarity.COMMON
	basic_sword_upgrade.weight = 10.0
	basic_sword_upgrade.max_level = 5
	basic_sword_upgrade.ability_scene = "res://scenes/abilities/BasicSword.tscn"
	var basic_sword_data := AbilityData.new()
	basic_sword_data.id = "basic_sword"
	basic_sword_data.name = "Basic Sword"
	basic_sword_data.damage = 15.0
	basic_sword_data.cooldown = 1.2
	basic_sword_data.scene_path = "res://scenes/abilities/BasicSword.tscn"
	basic_sword_upgrade.ability_data = basic_sword_data
	upgrade_pool.append(basic_sword_upgrade)

	var bow_upgrade := UpgradeData.new()
	bow_upgrade.id = "bow_volley"
	bow_upgrade.name = "Bow Volley"
	bow_upgrade.description = "Rain arrows from the sky"
	bow_upgrade.category = UpgradeData.Category.WEAPON
	bow_upgrade.rarity = UpgradeData.Rarity.RARE
	bow_upgrade.weight = 7.0
	bow_upgrade.max_level = 5
	bow_upgrade.ability_scene = "res://scenes/abilities/BowVolley.tscn"
	var bow_data := AbilityData.new()
	bow_data.id = "bow_volley"
	bow_data.name = "Bow Volley"
	bow_data.damage = 12.0
	bow_data.cooldown = 2.5
	bow_data.scene_path = "res://scenes/abilities/BowVolley.tscn"
	bow_upgrade.ability_data = bow_data
	upgrade_pool.append(bow_upgrade)

	# ── Enchantments ──
	var speed_upgrade := UpgradeData.new()
	speed_upgrade.id = "swift_boots"
	speed_upgrade.name = "Swift Boots"
	speed_upgrade.description = "+15% movement speed"
	speed_upgrade.category = UpgradeData.Category.ENCHANTMENT
	speed_upgrade.rarity = UpgradeData.Rarity.COMMON
	speed_upgrade.weight = 10.0
	speed_upgrade.max_level = 3
	speed_upgrade.stat_modifiers = {"speed": 1.2}
	upgrade_pool.append(speed_upgrade)

	var armor_upgrade := UpgradeData.new()
	armor_upgrade.id = "iron_skin"
	armor_upgrade.name = "Iron Skin"
	armor_upgrade.description = "+3 armor"
	armor_upgrade.category = UpgradeData.Category.ENCHANTMENT
	armor_upgrade.rarity = UpgradeData.Rarity.COMMON
	armor_upgrade.weight = 10.0
	armor_upgrade.max_level = 5
	armor_upgrade.stat_modifiers = {"armor": 3.0}
	upgrade_pool.append(armor_upgrade)

	var magnet_upgrade := UpgradeData.new()
	magnet_upgrade.id = "magnet"
	magnet_upgrade.name = "Magnet"
	magnet_upgrade.description = "+25% pickup range"
	magnet_upgrade.category = UpgradeData.Category.ENCHANTMENT
	magnet_upgrade.rarity = UpgradeData.Rarity.COMMON
	magnet_upgrade.weight = 8.0
	magnet_upgrade.max_level = 3
	magnet_upgrade.stat_modifiers = {"pickup_range": 1.0}
	upgrade_pool.append(magnet_upgrade)

	var power_upgrade := UpgradeData.new()
	power_upgrade.id = "power_crystal"
	power_upgrade.name = "Power Crystal"
	power_upgrade.description = "+10% damage"
	power_upgrade.category = UpgradeData.Category.ENCHANTMENT
	power_upgrade.rarity = UpgradeData.Rarity.RARE
	power_upgrade.weight = 7.0
	power_upgrade.max_level = 5
	power_upgrade.stat_modifiers = {"damage_mult": 0.1}
	upgrade_pool.append(power_upgrade)

	var crit_chance_upgrade := UpgradeData.new()
	crit_chance_upgrade.id = "lucky_strike"
	crit_chance_upgrade.name = "Lucky Strike"
	crit_chance_upgrade.description = "+3% critical hit chance"
	crit_chance_upgrade.category = UpgradeData.Category.ENCHANTMENT
	crit_chance_upgrade.rarity = UpgradeData.Rarity.RARE
	crit_chance_upgrade.weight = 6.0
	crit_chance_upgrade.max_level = 5
	crit_chance_upgrade.stat_modifiers = {"crit_chance": 0.03}
	upgrade_pool.append(crit_chance_upgrade)

	var crit_damage_upgrade := UpgradeData.new()
	crit_damage_upgrade.id = "critical_force"
	crit_damage_upgrade.name = "Critical Force"
	crit_damage_upgrade.description = "+15% critical damage"
	crit_damage_upgrade.category = UpgradeData.Category.ENCHANTMENT
	crit_damage_upgrade.rarity = UpgradeData.Rarity.RARE
	crit_damage_upgrade.weight = 6.0
	crit_damage_upgrade.max_level = 5
	crit_damage_upgrade.stat_modifiers = {"crit_damage_mult": 0.15}
	upgrade_pool.append(crit_damage_upgrade)

	# ── Consumables ──
	var heal_upgrade := UpgradeData.new()
	heal_upgrade.id = "heal_potion"
	heal_upgrade.name = "Healing Potion"
	heal_upgrade.description = "Restore 30 HP"
	heal_upgrade.category = UpgradeData.Category.CONSUMABLE
	heal_upgrade.rarity = UpgradeData.Rarity.COMMON
	heal_upgrade.weight = 12.0
	heal_upgrade.max_level = 99
	upgrade_pool.append(heal_upgrade)

	var hp_boost := UpgradeData.new()
	hp_boost.id = "hp_boost"
	hp_boost.name = "HP Boost"
	hp_boost.description = "+20 max HP and full heal"
	hp_boost.category = UpgradeData.Category.CONSUMABLE
	hp_boost.rarity = UpgradeData.Rarity.EPIC
	hp_boost.weight = 4.0
	hp_boost.max_level = 99
	upgrade_pool.append(hp_boost)


# ═══════════════════════════════════════
# LEVEL UP FLOW
# ═══════════════════════════════════════

func _on_level_up(_new_level: int) -> void:
	_show_upgrades()

func _show_upgrades() -> void:
	Engine.time_scale = 0.3
	await get_tree().create_timer(0.3).timeout
	Engine.time_scale = 1.0
	GameManager.pause_game()
	visible = true

	if _title_label:
		_title_label.text = "LEVEL UP!"

	# Clear old cards
	for card: Node in _cards:
		if is_instance_valid(card):
			card.queue_free()
	_cards.clear()

	# Create new cards
	var picks: Array[UpgradeData] = _pick_upgrades(3)
	for upgrade: UpgradeData in picks:
		var card := _create_card(upgrade)
		if _card_container:
			_card_container.add_child(card)
		_cards.append(card)

	# Animate in
	_animate_show()


func _animate_show() -> void:
	var overlay_tween := create_tween()
	overlay_tween.tween_property(_overlay, "color:a", 0.5, 0.4) \
		.set_ease(Tween.EASE_OUT)

	var panel_tween := create_tween()
	panel_tween.set_parallel(true)
	panel_tween.tween_property(_panel, "scale", Vector2(1.0, 1.0), 0.4) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK).set_delay(0.1)
	panel_tween.tween_property(_panel, "modulate:a", 1.0, 0.3) \
		.set_ease(Tween.EASE_OUT).set_delay(0.1)


func _animate_hide() -> void:
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(_overlay, "color:a", 0.0, 0.2)
	tween.tween_property(_panel, "scale", Vector2(0.8, 0.8), 0.2)
	tween.tween_property(_panel, "modulate:a", 0.0, 0.2)
	tween.set_parallel(false)
	tween.tween_callback(func() -> void:
		visible = false
		GameManager.resume_game())


# ═══════════════════════════════════════
# UPGRADE SELECTION
# ═══════════════════════════════════════

func _pick_upgrades(count: int) -> Array[UpgradeData]:
	var available: Array[UpgradeData] = []
	for u: UpgradeData in upgrade_pool:
		if u.can_upgrade():
			available.append(u)
	var picks: Array[UpgradeData] = []
	var used_ids: Array[String] = []
	for i: int in count:
		if available.is_empty():
			break
		var total_weight: float = 0.0
		for u: UpgradeData in available:
			if u.id not in used_ids:
				total_weight += u.weight
		if total_weight <= 0:
			break
		var roll: float = randf() * total_weight
		var cumulative: float = 0.0
		for u: UpgradeData in available:
			if u.id in used_ids:
				continue
			cumulative += u.weight
			if roll <= cumulative:
				picks.append(u)
				used_ids.append(u.id)
				break
	return picks


func _create_card(upgrade: UpgradeData) -> PanelContainer:
	var rarity_color: Color = upgrade.get_rarity_color()

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(190, 240)

	# ─── Card background ───
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.1, 0.15, 0.95)
	style.border_color = rarity_color.darkened(0.2)
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.border_width_left = 2
	style.border_width_right = 2
	style.corner_radius_top_left = 12
	style.corner_radius_top_right = 12
	style.corner_radius_bottom_left = 12
	style.corner_radius_bottom_right = 12
	style.content_margin_top = 16
	style.content_margin_bottom = 16
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.shadow_color = rarity_color * Color(1, 1, 1, 0.15)
	style.shadow_size = 6
	card.add_theme_stylebox_override("panel", style)

	# ─── Hover style ───
	var hover_style := style.duplicate() as StyleBoxFlat
	hover_style.bg_color = Color(0.16, 0.16, 0.24, 0.98)
	hover_style.border_color = rarity_color.lightened(0.2)
	hover_style.border_width_top = 3
	hover_style.border_width_bottom = 3
	hover_style.border_width_left = 3
	hover_style.border_width_right = 3
	hover_style.shadow_size = 10

	# ─── Card content ───
	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 8)
	card.add_child(vbox)

	# Rarity badge
	var rarity_label := Label.new()
	match upgrade.rarity:
		UpgradeData.Rarity.COMMON: rarity_label.text = "COMMON"
		UpgradeData.Rarity.RARE: rarity_label.text = "★ RARE"
		UpgradeData.Rarity.EPIC: rarity_label.text = "★★ EPIC"
	rarity_label.add_theme_color_override("font_color", rarity_color)
	rarity_label.add_theme_font_size_override("font_size", 11)
	rarity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(rarity_label)

	# Category icon
	var cat_icon := Label.new()
	match upgrade.category:
		UpgradeData.Category.WEAPON: cat_icon.text = "⚔"
		UpgradeData.Category.ENCHANTMENT: cat_icon.text = "✦"
		UpgradeData.Category.CONSUMABLE: cat_icon.text = "🧪"
	cat_icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cat_icon.add_theme_font_size_override("font_size", 28)
	vbox.add_child(cat_icon)

	# Name
	var name_label := Label.new()
	name_label.text = upgrade.name
	name_label.add_theme_font_size_override("font_size", 17)
	name_label.add_theme_color_override("font_color", Color.WHITE)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	vbox.add_child(name_label)

	# Description
	var desc_label := Label.new()
	desc_label.text = upgrade.description
	desc_label.add_theme_font_size_override("font_size", 12)
	desc_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.75))
	desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	vbox.add_child(desc_label)

	# Level indicator (non-consumables only)
	if upgrade.category != UpgradeData.Category.CONSUMABLE:
		var level_label := Label.new()
		level_label.text = "Lv. %d → %d" % [upgrade.current_level, upgrade.current_level + 1]
		level_label.add_theme_font_size_override("font_size", 12)
		level_label.add_theme_color_override("font_color", Color(0.5, 0.9, 0.5))
		level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox.add_child(level_label)

	# Click hint
	var hint := Label.new()
	hint.text = "[ Click ]"
	hint.add_theme_font_size_override("font_size", 10)
	hint.add_theme_color_override("font_color", Color(0.4, 0.4, 0.45))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(hint)

	# ─── Clickable overlay with hover effects ───
	var click_btn := Button.new()
	click_btn.flat = true
	click_btn.set_anchors_preset(Control.PRESET_FULL_RECT)
	click_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	click_btn.pressed.connect(_on_card_selected.bind(upgrade))

	click_btn.mouse_entered.connect(func() -> void:
		card.add_theme_stylebox_override("panel", hover_style)
		var tw := card.create_tween()
		tw.tween_property(card, "scale", Vector2(1.06, 1.06), 0.12) \
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD))
	click_btn.mouse_exited.connect(func() -> void:
		card.add_theme_stylebox_override("panel", style)
		var tw := card.create_tween()
		tw.tween_property(card, "scale", Vector2.ONE, 0.12) \
			.set_ease(Tween.EASE_OUT))

	card.add_child(click_btn)
	return card


func _on_card_selected(upgrade: UpgradeData) -> void:
	upgrade.current_level += 1
	match upgrade.category:
		UpgradeData.Category.WEAPON:
			if GameManager.ability_manager and upgrade.ability_data:
				GameManager.ability_manager.add_ability(upgrade.ability_data)
		UpgradeData.Category.ENCHANTMENT:
			for stat_name: String in upgrade.stat_modifiers:
				GameManager.modify_stat(stat_name, upgrade.stat_modifiers[stat_name])
			var player: Node = get_tree().get_first_node_in_group("player")
			if player and upgrade.stat_modifiers.has("max_hp"):
				player.max_hp = GameManager.get_stat("max_hp")
				player.heal(upgrade.stat_modifiers["max_hp"])
		UpgradeData.Category.CONSUMABLE:
			_apply_consumable(upgrade)

	_animate_hide()


func _apply_consumable(upgrade: UpgradeData) -> void:
	var player: Node = get_tree().get_first_node_in_group("player")
	if not player:
		return
	match upgrade.id:
		"heal_potion": player.heal(30.0)
		"hp_boost":
			GameManager.modify_stat("max_hp", 20.0)
			player.max_hp = GameManager.get_stat("max_hp")
			player.current_hp = player.max_hp
			player.health_changed.emit(player.current_hp, player.max_hp)
