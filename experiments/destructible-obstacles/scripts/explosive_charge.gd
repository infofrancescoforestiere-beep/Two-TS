class_name ExplosiveCharge
extends Node2D

signal detonated(charge: ExplosiveCharge)

@export var cell_position: Vector2i = Vector2i.ZERO
@export var explosion_pattern: Resource

var has_detonated: bool = false


func trigger_detonation() -> bool:
	if has_detonated:
		return false
	has_detonated = true
	detonated.emit(self)
	return true
