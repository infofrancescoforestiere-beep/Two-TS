extends SceneTree

const ObstacleScript = preload("res://scripts/destructible_obstacle.gd")
const DoorScript = preload("res://scripts/destructible_door.gd")
const ExplosionScript = preload("res://scripts/explosion_pattern.gd")

var checks: int = 0
var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_test_default_one_hit_destroys_obstacle()
	_test_two_consecutive_stones_both_destroy()
	_test_diagonals_are_reached()
	_test_cardinal_radius_is_configurable()
	_test_outside_radius_is_not_hit()
	_test_multi_cell_obstacle_is_hit_once()
	_test_high_hp_obstacle_needs_multiple_explosions()
	_test_door_opens_when_destroyed()
	_test_destroyed_obstacle_is_not_hit_again()
	_test_solid_wall_blocks_blast()
	_test_blast_stays_inside_room_or_corridor()
	_test_wall_blocks_diagonal_corner_blast()
	print("Destructible obstacle checks: %d, failures: %d" % [checks, failures])
	quit(1 if failures > 0 else 0)

func _test_default_one_hit_destroys_obstacle() -> void:
	var obstacle = _obstacle(Vector2i(1, 0))
	_explosion().detonate(Vector2i.ZERO, [obstacle], _room())
	_expect(obstacle.is_destroyed and obstacle.hit_points == 0, "1 HP obstacle is destroyed by one explosion")

func _test_two_consecutive_stones_both_destroy() -> void:
	var first = _obstacle(Vector2i(1, 0), ObstacleScript.Kind.ROCK)
	var second = _obstacle(Vector2i(2, 0), ObstacleScript.Kind.ROCK)
	var hit = _explosion().detonate(Vector2i.ZERO, [first, second], _room())
	_expect(hit.size() == 2 and first.is_destroyed and second.is_destroyed, "consecutive destructible obstacles do not attenuate the blast")

func _test_diagonals_are_reached() -> void:
	var diagonal = _obstacle(Vector2i(1, 1))
	var outside_diagonal = _obstacle(Vector2i(2, 1))
	var hit = _explosion().detonate(Vector2i.ZERO, [diagonal, outside_diagonal], _room())
	_expect(hit.size() == 1 and diagonal.is_destroyed and not outside_diagonal.is_destroyed, "only the four immediate diagonal cells are reached")

func _test_cardinal_radius_is_configurable() -> void:
	var at_two = _obstacle(Vector2i(2, 0))
	var at_three = _obstacle(Vector2i(3, 0))
	var at_four = _obstacle(Vector2i(4, 0))
	_explosion(2).detonate(Vector2i.ZERO, [at_two, at_three, at_four], _room())
	_expect(at_two.is_destroyed and not at_three.is_destroyed and not at_four.is_destroyed, "cardinal radius can be set to two cells")

func _test_outside_radius_is_not_hit() -> void:
	var outside = _obstacle(Vector2i(0, 4))
	_explosion(3).detonate(Vector2i.ZERO, [outside], _room())
	_expect(not outside.is_destroyed and outside.hit_points == 1, "objects outside the blast footprint are unaffected")

func _test_multi_cell_obstacle_is_hit_once() -> void:
	var large = _obstacle(Vector2i(1, 0))
	large.occupied_cells = [Vector2i.ZERO, Vector2i(1, 0), Vector2i(2, 0)]
	large.max_hit_points = 2
	large.hit_points = 2
	_explosion().detonate(Vector2i.ZERO, [large], _room())
	_expect(large.hit_points == 1 and not large.is_destroyed, "a multi-cell object receives one hit, not one hit per occupied cell")

func _test_high_hp_obstacle_needs_multiple_explosions() -> void:
	var reinforced = _obstacle(Vector2i(1, 0))
	reinforced.max_hit_points = 3
	reinforced.hit_points = 3
	var explosion = _explosion()
	explosion.detonate(Vector2i.ZERO, [reinforced], _room())
	explosion.detonate(Vector2i.ZERO, [reinforced], _room())
	_expect(reinforced.hit_points == 1 and not reinforced.is_destroyed, "higher-HP objects can survive multiple explosions")
	explosion.detonate(Vector2i.ZERO, [reinforced], _room())
	_expect(reinforced.is_destroyed, "higher-HP object is destroyed when its hit points reach zero")

func _test_door_opens_when_destroyed() -> void:
	var door = DoorScript.new()
	door.kind = ObstacleScript.Kind.DOOR
	door.max_hit_points = 1
	door._ready()
	_explosion().detonate(Vector2i.ZERO, [door], _room())
	_expect(door.is_destroyed and not door.blocks_passage, "a one-HP destructible door stops blocking passage after a bomb")
	door.free()

func _test_destroyed_obstacle_is_not_hit_again() -> void:
	var obstacle = _obstacle(Vector2i(1, 0))
	var calls: Array[DestructibleObstacle] = []
	obstacle.destroyed.connect(func(item): calls.append(item))
	var explosion = _explosion()
	explosion.detonate(Vector2i.ZERO, [obstacle], _room())
	explosion.detonate(Vector2i.ZERO, [obstacle], _room())
	_expect(calls.size() == 1 and obstacle.hit_points == 0, "destroyed obstacle emits its event only once")

func _test_solid_wall_blocks_blast() -> void:
	var before_wall = _obstacle(Vector2i(1, 0))
	var behind_wall = _obstacle(Vector2i(2, 0))
	var hit = _explosion().detonate(
		Vector2i.ZERO,
		[before_wall, behind_wall],
		_room(),
		[Vector2i(1, 0)]
	)
	_expect(hit.is_empty() and not before_wall.is_destroyed and not behind_wall.is_destroyed, "solid wall cell blocks blast and is not treated as a destructible prop")

func _test_blast_stays_inside_room_or_corridor() -> void:
	var inside = _obstacle(Vector2i(1, 0))
	var adjacent_room = _obstacle(Vector2i(2, 0))
	var room_cells: Array[Vector2i] = [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var hit = _explosion().detonate(Vector2i.ZERO, [inside, adjacent_room], room_cells)
	_expect(hit.size() == 1 and inside.is_destroyed and not adjacent_room.is_destroyed, "blast cannot leave the supplied room or corridor cell set")

func _test_wall_blocks_diagonal_corner_blast() -> void:
	var diagonal = _obstacle(Vector2i(1, 1))
	var hit = _explosion().detonate(
		Vector2i.ZERO,
		[diagonal],
		_room(),
		[Vector2i(1, 0)]
	)
	_expect(hit.is_empty() and not diagonal.is_destroyed, "diagonal blast cannot slip around a solid wall corner")

func _obstacle(cell: Vector2i, kind: int = ObstacleScript.Kind.OTHER) -> DestructibleObstacle:
	var obstacle = ObstacleScript.new()
	obstacle.cell_position = cell
	obstacle.kind = kind
	obstacle.max_hit_points = 1
	obstacle._ready()
	return obstacle

func _explosion(radius: int = 3) -> ExplosionPattern:
	var explosion = ExplosionScript.new()
	explosion.cardinal_radius = radius
	return explosion

func _room() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x in range(-5, 6):
		for y in range(-5, 6):
			cells.append(Vector2i(x, y))
	return cells

func _expect(condition: bool, description: String) -> void:
	checks += 1
	if condition:
		print("PASS: " + description)
	else:
		failures += 1
		push_error("FAIL: " + description)
