class_name DestructibleDoor
extends DestructibleObstacle

signal door_destroyed

var blocks_passage: bool = true

func _on_destroyed() -> void:
	blocks_passage = false
	door_destroyed.emit()
