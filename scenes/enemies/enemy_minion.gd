# enemy_minion.gd — Fast, low-HP minion enemy
extends "res://scenes/enemies/enemy.gd"

# Minions are simple — they just chase faster
# All behavior is inherited from base enemy.gd
# Override _move_toward_player if you want special zigzag patterns

func _ready() -> void:
	super._ready()
