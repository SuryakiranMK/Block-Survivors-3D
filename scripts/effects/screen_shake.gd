# screen_shake.gd — Camera screen shake effect
# Attach this script to the Camera2D node
extends Camera2D

var _shake_intensity: float = 0.0
var _shake_duration: float = 0.0
var _original_offset: Vector2 = Vector2.ZERO

func _ready() -> void:
	_original_offset = offset

func _process(delta: float) -> void:
	if _shake_duration > 0:
		_shake_duration -= delta
		offset = _original_offset + Vector2(
			randf_range(-_shake_intensity, _shake_intensity),
			randf_range(-_shake_intensity, _shake_intensity)
		)
		# Decay intensity
		_shake_intensity = lerp(_shake_intensity, 0.0, delta * 5.0)
	else:
		offset = _original_offset

func shake(intensity: float = 5.0, duration: float = 0.2) -> void:
	"""Trigger a screen shake effect."""
	_shake_intensity = maxf(_shake_intensity, intensity)
	_shake_duration = maxf(_shake_duration, duration)
