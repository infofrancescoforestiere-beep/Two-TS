class_name ExplosionPattern
extends Resource

@export_range(2, 4, 1) var cardinal_radius: int = 3
@export_range(1, 99, 1) var damage: int = 1

func get_affected_cells(
	center: Vector2i,
	room_cells: Array[Vector2i],
	blocking_wall_cells: Array[Vector2i] = []
) -> Array[Vector2i]:
	var room: Dictionary = _to_set(room_cells)
	var walls: Dictionary = _to_set(blocking_wall_cells)
	var cells: Array[Vector2i] = []
	var seen: Dictionary = {}
	if not room.has(center) or walls.has(center):
		return cells
	_add_unique(cells, seen, center)

	var cardinal_directions: Array[Vector2i] = [
		Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT
	]
	for direction in cardinal_directions:
		for distance in range(1, clampi(cardinal_radius, 2, 4) + 1):
			var target: Vector2i = center + direction * distance
			if not room.has(target) or walls.has(target):
				break
			_add_unique(cells, seen, target)

	for x in [-1, 1]:
		for y in [-1, 1]:
			var diagonal: Vector2i = center + Vector2i(x, y)
			var horizontal_side: Vector2i = center + Vector2i(x, 0)
			var vertical_side: Vector2i = center + Vector2i(0, y)
			if not room.has(diagonal) or walls.has(diagonal):
				continue
			# Do not let the diagonal part of the blast slip around a wall corner.
			if not room.has(horizontal_side) or walls.has(horizontal_side):
				continue
			if not room.has(vertical_side) or walls.has(vertical_side):
				continue
			_add_unique(cells, seen, diagonal)
	return cells


func detonate(
	center: Vector2i,
	obstacles: Array[DestructibleObstacle],
	room_cells: Array[Vector2i],
	blocking_wall_cells: Array[Vector2i] = []
) -> Array[DestructibleObstacle]:
	var affected_cells: Dictionary = _to_set(
		get_affected_cells(center, room_cells, blocking_wall_cells)
	)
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


func _to_set(cells: Array[Vector2i]) -> Dictionary:
	var result: Dictionary = {}
	for cell in cells:
		result[cell] = true
	return result


func _add_unique(cells: Array[Vector2i], seen: Dictionary, cell: Vector2i) -> void:
	if seen.has(cell):
		return
	seen[cell] = true
	cells.append(cell)
