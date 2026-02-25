# camera_controller.gd — Top-down Camera3D that follows the player
extends Camera3D

@export var follow_speed: float = 5.0
@export var offset: Vector3 = Vector3(0, 18, 12)

var _target: Node3D = null
var _shake_intensity: float = 0.0
var _shake_duration: float = 0.0

func _ready() -> void:
	# Point camera downward at an angle
	rotation_degrees = Vector3(-55, 0, 0)

func _process(delta: float) -> void:
	if not _target:
		_target = get_tree().get_first_node_in_group("player") as Node3D
		if _target:
			global_position = _target.global_position + offset
		return

	# Smooth follow
	var target_pos: Vector3 = _target.global_position + offset
	global_position = global_position.lerp(target_pos, follow_speed * delta)

	# Screen shake
	if _shake_duration > 0:
		_shake_duration -= delta
		var shake_offset := Vector3(
			randf_range(-_shake_intensity, _shake_intensity),
			randf_range(-_shake_intensity, _shake_intensity) * 0.3,
			randf_range(-_shake_intensity, _shake_intensity)
		)
		global_position += shake_offset
		_shake_intensity *= 0.9

func shake(intensity: float = 0.3, duration: float = 0.2) -> void:
	_shake_intensity = maxf(_shake_intensity, intensity)
	_shake_duration = maxf(_shake_duration, duration)
