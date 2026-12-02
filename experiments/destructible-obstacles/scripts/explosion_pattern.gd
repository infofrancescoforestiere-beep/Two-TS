class_name ExplosionPattern
extends RefCounted

@export_range(2, 4, 1) var cardinal_radius: int = 3
@export_range(1, 99, 1) var damage: int = 1

func get_affected_cells(center: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = [center]
	var seen: Dictionary = {center: true}
	var cardinal_directions: Array[Vector2i] = [
		Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT
	]
	for direction in cardinal_directions:
		for distance in range(1, clampi(cardinal_radius, 2, 4) + 1):
			_add_unique(cells, seen, center + direction * distance)
	for x in [-1, 1]:
		for y in [-1, 1]:
			_add_unique(cells, seen, center + Vector2i(x, y))
	return cells

func detonate(center: Vector2i, obstacles: Array[DestructibleObstacle]) -> Array[DestructibleObstacle]:
	var affected_cells: Dictionary = {}
	for cell in get_affected_cells(center):
		affected_cells[cell] = true
	var hit_obstacles: Array[DestructibleObstacle] = []
	for obstacle in obstacles:
		if obstacle == null or obstacle.is_destroyed:
			continue
		var reached: bool = false
		for occupied_cell in obstacle.get_occupied_cells():
			if affected_cells.has(occupied_cell):
				reached = true
				break
		if reached:
			# Destructible props never absorb or attenuate the blast.
			# Each object is hit once per detonation, regardless of footprint.
			obstacle.receive_explosion(damage)
			hit_obstacles.append(obstacle)
	return hit_obstacles

func _add_unique(cells: Array[Vector2i], seen: Dictionary, cell: Vector2i) -> void:
	if seen.has(cell):
		return
	seen[cell] = true
	cells.append(cell)
