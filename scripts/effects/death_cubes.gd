# death_cubes.gd — Scatter small colored cubes when an enemy dies
extends Node2D

var _color: Color = Color.RED
var _cube_count: int = 6
var _cubes: Array[Sprite2D] = []
var _velocities: Array[Vector2] = []
var _lifetime: float = 0.6

func _ready() -> void:
	# Generate small cube sprites that scatter outward
	for i: int in _cube_count:
		var cube := Sprite2D.new()
		var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		img.fill(_color)
		cube.texture = ImageTexture.create_from_image(img)
		cube.modulate = _color
		add_child(cube)
		_cubes.append(cube)
		
		# Random outward velocity
		var angle := randf() * TAU
		var speed := randf_range(60.0, 140.0)
		_velocities.append(Vector2.from_angle(angle) * speed)
	
	# Auto-free after lifetime
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, _lifetime)
	tween.tween_callback(queue_free)

func _process(delta: float) -> void:
	for i: int in _cubes.size():
		if is_instance_valid(_cubes[i]):
			_cubes[i].position += _velocities[i] * delta
			_velocities[i] *= 0.95 # Friction

func set_color(color: Color) -> void:
	_color = color
