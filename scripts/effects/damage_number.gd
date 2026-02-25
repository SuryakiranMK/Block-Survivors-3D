# damage_number.gd — Floating damage number popup
extends Node2D

var _amount: float = 0.0
var _is_player_damage: bool = false

func _ready() -> void:
	# Create the label
	var label := Label.new()
	label.name = "Label"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 14)
	add_child(label)
	
	# Set text and color
	_update_display()
	
	# Animate: float up and fade out
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "position:y", position.y - 30, 0.6).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 0.0, 0.6).set_delay(0.2)
	tween.set_parallel(false)
	tween.tween_callback(queue_free)

func set_damage(amount: float, is_player_damage: bool = false) -> void:
	_amount = amount
	_is_player_damage = is_player_damage
	if is_inside_tree():
		_update_display()

func _update_display() -> void:
	if not has_node("Label"):
		return
	var label := $Label as Label
	label.text = str(int(_amount))
	
	if _is_player_damage:
		label.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3))  # Red
		label.add_theme_font_size_override("font_size", 16)
	else:
		label.add_theme_color_override("font_color", Color(1.0, 1.0, 0.3))  # Yellow
	
	# Random horizontal offset for variety
	position.x += randf_range(-8, 8)
