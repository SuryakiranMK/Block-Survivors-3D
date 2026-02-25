# enemy_projectile_manager.gd — Singleton that moves and handles ALL enemy projectiles
# Uses DISTANCE-BASED hit detection (same proven approach as contact damage)
# No Area3D signals, no collision layers — just simple distance checks that always work
extends Node

const HIT_RADIUS: float = 0.8 # How close projectile must be to player to hit

func _physics_process(delta: float) -> void:
	var player: Node3D = GameManager.player
	if not is_instance_valid(player):
		return

	for proj: Node in get_tree().get_nodes_in_group("enemy_projectiles"):
		if not is_instance_valid(proj):
			continue

		# ─── Move projectile ───
		var dir: Vector3 = proj.get_meta("direction")
		var spd: float = proj.get_meta("speed")
		proj.global_position += dir * spd * delta

		# ─── Lifetime check ───
		var lt: float = proj.get_meta("lifetime") - delta
		proj.set_meta("lifetime", lt)
		if lt <= 0:
			proj.queue_free()
			continue

		# ─── Distance-based hit detection (guaranteed to work!) ───
		var dist_xz: float = Vector2(
			proj.global_position.x - player.global_position.x,
			proj.global_position.z - player.global_position.z).length()

		if dist_xz < HIT_RADIUS:
			var dmg: float = proj.get_meta("damage")
			if player.has_method("take_damage"):
				player.take_damage(dmg)
			proj.queue_free()
