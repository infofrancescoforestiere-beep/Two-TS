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
	print("Destructible obstacle checks: %d, failures: %d" % [checks, failures])
	quit(1 if failures > 0 else 0)

func _test_default_one_hit_destroys_obstacle() -> void:
	var obstacle = _obstacle(Vector2i(1, 0))
	_explosion().detonate(Vector2i.ZERO, [obstacle])
	_expect(obstacle.is_destroyed and obstacle.hit_points == 0, "1 HP obstacle is destroyed by one explosion")

func _test_two_consecutive_stones_both_destroy() -> void:
	var first = _obstacle(Vector2i(1, 0), ObstacleScript.Kind.ROCK)
	var second = _obstacle(Vector2i(2, 0), ObstacleScript.Kind.ROCK)
	var hit = _explosion().detonate(Vector2i.ZERO, [first, second])
	_expect(hit.size() == 2 and first.is_destroyed and second.is_destroyed, "consecutive destructible obstacles do not attenuate the blast")

func _test_diagonals_are_reached() -> void:
	var diagonal = _obstacle(Vector2i(1, 1))
	var outside_diagonal = _obstacle(Vector2i(2, 1))
	var hit = _explosion().detonate(Vector2i.ZERO, [diagonal, outside_diagonal])
	_expect(hit.size() == 1 and diagonal.is_destroyed and not outside_diagonal.is_destroyed, "only the four immediate diagonal cells are reached")

func _test_cardinal_radius_is_configurable() -> void:
	var at_two = _obstacle(Vector2i(2, 0))
	var at_three = _obstacle(Vector2i(3, 0))
	var at_four = _obstacle(Vector2i(4, 0))
	_explosion(2).detonate(Vector2i.ZERO, [at_two, at_three, at_four])
	_expect(at_two.is_destroyed and not at_three.is_destroyed and not at_four.is_destroyed, "cardinal radius can be set to two cells")

func _test_outside_radius_is_not_hit() -> void:
	var outside = _obstacle(Vector2i(0, 4))
	_explosion(3).detonate(Vector2i.ZERO, [outside])
	_expect(not outside.is_destroyed and outside.hit_points == 1, "objects outside the blast footprint are unaffected")

func _test_multi_cell_obstacle_is_hit_once() -> void:
	var large = _obstacle(Vector2i(1, 0))
	large.occupied_cells = [Vector2i.ZERO, Vector2i(1, 0), Vector2i(2, 0)]
	large.max_hit_points = 2
	large.hit_points = 2
	_explosion().detonate(Vector2i.ZERO, [large])
	_expect(large.hit_points == 1 and not large.is_destroyed, "a multi-cell object receives one hit, not one hit per occupied cell")

func _test_high_hp_obstacle_needs_multiple_explosions() -> void:
	var reinforced = _obstacle(Vector2i(1, 0))
	reinforced.max_hit_points = 3
	reinforced.hit_points = 3
	var explosion = _explosion()
	explosion.detonate(Vector2i.ZERO, [reinforced])
	explosion.detonate(Vector2i.ZERO, [reinforced])
	_expect(reinforced.hit_points == 1 and not reinforced.is_destroyed, "higher-HP objects can survive multiple explosions")
	explosion.detonate(Vector2i.ZERO, [reinforced])
	_expect(reinforced.is_destroyed, "higher-HP object is destroyed when its hit points reach zero")

func _test_door_opens_when_destroyed() -> void:
	var door = DoorScript.new()
	door.kind = ObstacleScript.Kind.DOOR
	door.max_hit_points = 1
	door._ready()
	_explosion().detonate(Vector2i.ZERO, [door])
	_expect(door.is_destroyed and not door.blocks_passage, "a one-HP destructible door stops blocking passage after a bomb")
	door.free()

func _test_destroyed_obstacle_is_not_hit_again() -> void:
	var obstacle = _obstacle(Vector2i(1, 0))
	var calls: Array[DestructibleObstacle] = []
	obstacle.destroyed.connect(func(item): calls.append(item))
	var explosion = _explosion()
	explosion.detonate(Vector2i.ZERO, [obstacle])
	explosion.detonate(Vector2i.ZERO, [obstacle])
	_expect(calls.size() == 1 and obstacle.hit_points == 0, "destroyed obstacle emits its event only once")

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

func _expect(condition: bool, description: String) -> void:
	checks += 1
	if condition:
		print("PASS: " + description)
	else:
		failures += 1
		push_error("FAIL: " + description)
