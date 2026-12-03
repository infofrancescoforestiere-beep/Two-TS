class_name ExplosionPattern
extends Resource

const StatusEffectScript = preload("res://scripts/modules/explosions/explosion_status_effect.gd")

@export_range(2, 5, 1) var cardinal_cells: int = 3
@export_range(1, 2, 1) var diagonal_cells: int = 2
@export_range(1, 99, 1) var damage: int = 1
@export_range(0, 99, 1) var player_damage_hearts: int = 1
@export var status_effects: Array[ExplosionStatusEffect] = []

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
	var cardinal_steps: int = maxi(0, clampi(cardinal_cells, 2, 5) - 1)
	for direction in cardinal_directions:
		for distance in range(1, cardinal_steps + 1):
			var target: Vector2i = center + direction * distance
			if not room.has(target) or walls.has(target):
				break
			_add_unique(cells, seen, target)

	var diagonal_steps: int = maxi(0, clampi(diagonal_cells, 1, 2) - 1)
	for x in [-1, 1]:
		for y in [-1, 1]:
			var previous: Vector2i = center
			for distance in range(1, diagonal_steps + 1):
				var diagonal: Vector2i = center + Vector2i(x, y) * distance
				var horizontal_side: Vector2i = previous + Vector2i(x, 0)
				var vertical_side: Vector2i = previous + Vector2i(0, y)
				if not room.has(diagonal) or walls.has(diagonal):
					break
				# Do not let a diagonal blast slip around a solid wall corner.
				if not room.has(horizontal_side) or walls.has(horizontal_side):
					break
				if not room.has(vertical_side) or walls.has(vertical_side):
					break
				_add_unique(cells, seen, diagonal)
				previous = diagonal
	return cells


func detonate(
	center: Vector2i,
	obstacles: Array[DestructibleObstacle],
	room_cells: Array[Vector2i],
	blocking_wall_cells: Array[Vector2i] = []
) -> Array[DestructibleObstacle]:
	var affected_cells: Array[Vector2i] = get_affected_cells(
		center, room_cells, blocking_wall_cells
	)
	return _damage_obstacles_in_cells(affected_cells, obstacles)


func detonate_chain(
	starting_charge: ExplosiveCharge,
	charges: Array[ExplosiveCharge],
	obstacles: Array[DestructibleObstacle],
	room_cells: Array[Vector2i],
	blocking_wall_cells: Array[Vector2i] = []
) -> Array[ExplosiveCharge]:
	var detonated_charges: Array[ExplosiveCharge] = []
	if starting_charge == null:
		return detonated_charges

	var pending: Array[ExplosiveCharge] = [starting_charge]
	var processed: Array[ExplosiveCharge] = []
	while not pending.is_empty():
		var charge: ExplosiveCharge = pending.pop_front()
		if charge == null or processed.has(charge) or charge.has_detonated:
			continue
		processed.append(charge)

		var charge_pattern: ExplosionPattern = self
		if charge.explosion_pattern is ExplosionPattern:
			charge_pattern = charge.explosion_pattern as ExplosionPattern
		var blast_cells: Array[Vector2i] = charge_pattern.get_affected_cells(
			charge.cell_position, room_cells, blocking_wall_cells
		)
		if blast_cells.is_empty():
			continue
		if not charge.trigger_detonation():
			continue

		detonated_charges.append(charge)
		charge_pattern._damage_obstacles_in_cells(blast_cells, obstacles)
		for candidate in charges:
			if candidate == null or candidate.has_detonated:
				continue
			if processed.has(candidate) or pending.has(candidate):
				continue
			if blast_cells.has(candidate.cell_position):
				pending.append(candidate)
	return detonated_charges


func _damage_obstacles_in_cells(
	affected_cells: Array[Vector2i],
	obstacles: Array[DestructibleObstacle]
) -> Array[DestructibleObstacle]:
	var affected: Dictionary = _to_set(affected_cells)
	var hit_obstacles: Array[DestructibleObstacle] = []
	for obstacle in obstacles:
		if obstacle == null or obstacle.is_destroyed:
			continue
		var reached: bool = false
		for occupied_cell in obstacle.get_occupied_cells():
			if affected.has(occupied_cell):
				reached = true
				break
		if reached:
			# Destructible props never absorb or attenuate the blast.
			# Each object is hit once per detonation, regardless of footprint.
			obstacle.receive_explosion(damage)
			hit_obstacles.append(obstacle)
	return hit_obstacles


func get_player_damage_hearts(is_explosion_immune: bool = false) -> int:
	if is_explosion_immune:
		return 0
	return player_damage_hearts


func get_player_damage_hearts_at(
	player_cell: Vector2i,
	center: Vector2i,
	room_cells: Array[Vector2i],
	blocking_wall_cells: Array[Vector2i] = [],
	is_explosion_immune: bool = false
) -> int:
	if is_explosion_immune:
		return 0
	var blast_cells: Array[Vector2i] = get_affected_cells(
		center, room_cells, blocking_wall_cells
	)
	if not blast_cells.has(player_cell):
		return 0
	return player_damage_hearts


func get_status_placements(
	center: Vector2i,
	room_cells: Array[Vector2i],
	blocking_wall_cells: Array[Vector2i] = []
) -> Array[Dictionary]:
	var blast_cells: Array[Vector2i] = get_affected_cells(
		center, room_cells, blocking_wall_cells
	)
	var placements: Array[Dictionary] = []
	if blast_cells.is_empty():
		return placements
	for effect in status_effects:
		if effect == null or effect.effect_id == &"":
			continue
		var target_cells: Array[Vector2i] = [center]
		if effect.placement == StatusEffectScript.Placement.BLAST_FOOTPRINT:
			target_cells = blast_cells.duplicate()
		placements.append({
			"effect_id": effect.effect_id,
			"cells": target_cells
		})
	return placements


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
