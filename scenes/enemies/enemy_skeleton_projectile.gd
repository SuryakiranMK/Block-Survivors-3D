# enemy_skeleton_projectile.gd — Self-contained projectile for skeleton enemies (3D)
extends Area3D

var dir: Vector3 = Vector3.ZERO
var spd: float = 8.0
var dmg: float = 8.0
var lifetime: float = 6.0

func _ready() -> void:
	body_entered.connect(_on_hit)

func _physics_process(delta: float) -> void:
	global_position += dir * spd * delta
	lifetime -= delta
	if lifetime <= 0:
		queue_free()

func _on_hit(body: Node3D) -> void:
	if body.is_in_group("player") and body.has_method("take_damage"):
		body.take_damage(dmg)
	queue_free()
