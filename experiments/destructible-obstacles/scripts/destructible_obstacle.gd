class_name DestructibleObstacle
extends Node2D

signal destroyed(obstacle: DestructibleObstacle)

enum Kind { ROCK, VASE, SKULL, FURNITURE, DOOR, OTHER }

@export var kind: Kind = Kind.OTHER
@export_range(1, 999, 1) var max_hit_points: int = 1
@export var cell_position: Vector2i = Vector2i.ZERO
@export var occupied_cells: Array[Vector2i] = [Vector2i.ZERO]

var hit_points: int
var is_destroyed: bool = false

func _ready() -> void:
	hit_points = maxi(1, max_hit_points)

func get_occupied_cells() -> Array[Vector2i]:
	if occupied_cells.is_empty():
		return [cell_position]
	var result: Array[Vector2i] = []
	for offset in occupied_cells:
		result.append(cell_position + offset)
	return result

func receive_explosion(damage: int = 1) -> bool:
	if is_destroyed or damage <= 0:
		return false
	hit_points = maxi(0, hit_points - damage)
	if hit_points == 0:
		is_destroyed = true
		_on_destroyed()
		destroyed.emit(self)
	return true

func _on_destroyed() -> void:
	pass
