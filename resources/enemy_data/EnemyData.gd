# EnemyData.gd — Resource definition for enemy stats (3D)
class_name EnemyData
extends Resource

@export var name: String = ""
@export var max_hp: float = 20.0
@export var damage: float = 5.0
@export var speed: float = 3.0 # 3D units/sec
@export var xp_value: int = 5
@export var color: Color = Color.RED
@export var size_scale: float = 1.0
@export var mesh_size: Vector3 = Vector3(0.8, 1.0, 0.8)
