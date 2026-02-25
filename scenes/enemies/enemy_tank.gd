# enemy_tank.gd — Slow, high-HP tank enemy
extends "res://scenes/enemies/enemy.gd"

# Tank enemies are slow but beefy.
# All stats come from EnemyData resource (high HP, low speed).
# Override behavior here if you want charge attacks, etc.

func _ready() -> void:
	super._ready()
