extends SceneTree

const ObstacleScript = preload("res://scripts/modules/explosions/destructible_obstacle.gd")
const DoorScript = preload("res://scripts/modules/explosions/destructible_door.gd")
const ChargeScript = preload("res://scripts/modules/explosions/explosive_charge.gd")
const ExplosionScript = preload("res://scripts/modules/explosions/explosion_pattern.gd")
const StatusEffectScript = preload("res://scripts/modules/explosions/explosion_status_effect.gd")

var checks: int = 0
var failures: int = 0
var created_nodes: Array[Node] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_test_default_one_hit_destroys_obstacle()
	_test_two_consecutive_stones_both_destroy()
	_test_diagonals_include_center_and_one_cell()
	_test_diagonal_count_one_is_center_only()
	_test_cardinal_count_includes_center()
	_test_maximum_cardinal_count_reaches_four_cells()
	_test_outside_radius_is_not_hit()
	_test_multi_cell_obstacle_is_hit_once()
	_test_high_hp_obstacle_needs_multiple_explosions()
	_test_door_opens_when_destroyed()
	_test_destroyed_obstacle_is_not_hit_again()
	_test_solid_wall_blocks_blast()
	_test_blast_stays_inside_room_or_corridor()
	_test_wall_blocks_diagonal_corner_blast()
	_test_player_takes_one_heart()
	_test_player_damage_requires_blast_contact()
	_test_player_damage_respects_walls_and_room_bounds()
	_test_soldier_is_immune_to_explosion_damage()
	_test_chain_detonates_charges_in_sequence()
	_test_chain_does_not_repeat_or_cross_walls()
	_test_chain_respects_each_charge_pattern()
	_test_status_can_target_center_only()
	_test_status_can_target_full_blast_footprint()
	_test_status_footprint_respects_walls_and_room_bounds()
	await _test_visual_lab_integration()
	_cleanup_created_nodes()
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

func _test_diagonals_include_center_and_one_cell() -> void:
	var center = _obstacle(Vector2i.ZERO)
	var diagonal = _obstacle(Vector2i(1, 1))
	var outside_diagonal = _obstacle(Vector2i(2, 2))
	var hit = _explosion().detonate(Vector2i.ZERO, [center, diagonal, outside_diagonal], _room())
	_expect(hit.size() == 2 and center.is_destroyed and diagonal.is_destroyed and not outside_diagonal.is_destroyed, "diagonal count two means center plus one cell on each diagonal ray")

func _test_diagonal_count_one_is_center_only() -> void:
	var diagonal = _obstacle(Vector2i(1, 1))
	var explosion = _explosion()
	explosion.diagonal_cells = 1
	var affected = explosion.get_affected_cells(Vector2i.ZERO, _room())
	_expect(not affected.has(Vector2i(1, 1)) and affected.has(Vector2i.ZERO), "diagonal count one includes only the shared center")

func _test_cardinal_count_includes_center() -> void:
	var center = _obstacle(Vector2i.ZERO)
	var at_two = _obstacle(Vector2i(2, 0))
	var at_three = _obstacle(Vector2i(3, 0))
	var hit = _explosion(3).detonate(Vector2i.ZERO, [center, at_two, at_three], _room())
	_expect(hit.size() == 2 and center.is_destroyed and at_two.is_destroyed and not at_three.is_destroyed, "cardinal count three means center plus two cells in each cardinal direction")

func _test_maximum_cardinal_count_reaches_four_cells() -> void:
	var at_four = _obstacle(Vector2i(4, 0))
	var at_five = _obstacle(Vector2i(5, 0))
	var hit = _explosion(5).detonate(Vector2i.ZERO, [at_four, at_five], _room())
	_expect(hit.size() == 1 and at_four.is_destroyed and not at_five.is_destroyed, "maximum cardinal count five reaches four cells beyond the center")

func _test_outside_radius_is_not_hit() -> void:
	var outside = _obstacle(Vector2i(0, 4))
	_explosion(3).detonate(Vector2i.ZERO, [outside], _room())
	_expect(not outside.is_destroyed and outside.hit_points == 1, "objects outside the blast footprint are unaffected")

func _test_multi_cell_obstacle_is_hit_once() -> void:
	var large = _obstacle(Vector2i(1, 0))
	var footprint: Array[Vector2i] = [Vector2i.ZERO, Vector2i(1, 0), Vector2i(2, 0)]
	large.occupied_cells = footprint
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
	created_nodes.append(door)
	door.kind = ObstacleScript.Kind.DOOR
	door.max_hit_points = 1
	door._ready()
	_explosion().detonate(Vector2i.ZERO, [door], _room())
	_expect(door.is_destroyed and not door.blocks_passage, "a one-HP destructible door stops blocking passage after a bomb")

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
	var behind_wall = _obstacle(Vector2i(3, 0))
	var hit = _explosion().detonate(
		Vector2i.ZERO,
		[before_wall, behind_wall],
		_room(),
		[Vector2i(2, 0)]
	)
	_expect(hit.size() == 1 and before_wall.is_destroyed and not behind_wall.is_destroyed, "solid wall stops the blast from reaching destructible props behind it")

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

func _test_player_takes_one_heart() -> void:
	var explosion = _explosion()
	_expect(explosion.get_player_damage_hearts() == 1, "standard explosion deals one full heart when contact is established")
	_expect(explosion.get_player_damage_hearts_at(Vector2i.ZERO, Vector2i.ZERO, _room()) == 1, "player on the detonation cell receives one full heart")
	_expect(explosion.get_player_damage_hearts_at(Vector2i(2, 0), Vector2i.ZERO, _room()) == 1, "player on a reached cardinal cell receives one full heart")

func _test_player_damage_requires_blast_contact() -> void:
	var explosion = _explosion()
	_expect(explosion.get_player_damage_hearts_at(Vector2i(1, 1), Vector2i.ZERO, _room()) == 1, "player on a reached diagonal cell receives one full heart")
	_expect(explosion.get_player_damage_hearts_at(Vector2i(0, 4), Vector2i.ZERO, _room()) == 0, "player outside the blast footprint receives no damage")

func _test_player_damage_respects_walls_and_room_bounds() -> void:
	var explosion = _explosion()
	var narrow_room: Array[Vector2i] = [Vector2i.ZERO, Vector2i(1, 0), Vector2i(2, 0)]
	_expect(explosion.get_player_damage_hearts_at(Vector2i(2, 0), Vector2i.ZERO, narrow_room, [Vector2i(2, 0)]) == 0, "player behind a solid wall receives no blast damage")
	_expect(explosion.get_player_damage_hearts_at(Vector2i(0, 1), Vector2i.ZERO, narrow_room) == 0, "player outside the supplied room receives no blast damage")

func _test_soldier_is_immune_to_explosion_damage() -> void:
	var explosion = _explosion()
	_expect(explosion.get_player_damage_hearts(true) == 0, "an explosion-immune class such as the Soldier takes no explosion damage")
	_expect(explosion.get_player_damage_hearts_at(Vector2i(1, 0), Vector2i.ZERO, _room(), [], true) == 0, "the Soldier remains immune even while inside the blast footprint")

func _test_chain_detonates_charges_in_sequence() -> void:
	var pattern = _explosion()
	var first = _charge(Vector2i.ZERO, pattern)
	var second = _charge(Vector2i(2, 0), pattern)
	var third = _charge(Vector2i(4, 0), pattern)
	var obstacle = _obstacle(Vector2i(4, 1))
	var charges: Array[ExplosiveCharge] = [first, second, third]
	var triggered = pattern.detonate_chain(first, charges, [obstacle], _room())
	_expect(triggered.size() == 3 and first.has_detonated and second.has_detonated and third.has_detonated, "a blast triggers nearby charges and their blasts continue the chain")
	_expect(obstacle.is_destroyed, "each chained charge applies its own blast damage")

func _test_chain_does_not_repeat_or_cross_walls() -> void:
	var pattern = _explosion()
	var first = _charge(Vector2i.ZERO, pattern)
	var near_wall = _charge(Vector2i(1, 0), pattern)
	var behind_wall = _charge(Vector2i(3, 0), pattern)
	var charges: Array[ExplosiveCharge] = [near_wall, behind_wall]
	var narrow_room: Array[Vector2i] = [
		Vector2i.ZERO, Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0)
	]
	var triggered = pattern.detonate_chain(first, charges, [], narrow_room, [Vector2i(2, 0)])
	var repeated = pattern.detonate_chain(first, charges, [], narrow_room, [Vector2i(2, 0)])
	_expect(triggered.size() == 2 and near_wall.has_detonated and not behind_wall.has_detonated, "solid walls prevent a chain reaction from reaching charges behind them")
	_expect(repeated.is_empty(), "a charge can detonate only once even when the chain is requested again")

func _test_chain_respects_each_charge_pattern() -> void:
	var standard = _explosion()
	var short_pattern = _explosion(2)
	var first = _charge(Vector2i.ZERO, standard)
	var second = _charge(Vector2i(2, 0), short_pattern)
	var third = _charge(Vector2i(4, 0), standard)
	var charges: Array[ExplosiveCharge] = [second, third]
	var triggered = standard.detonate_chain(first, charges, [], _room())
	_expect(triggered.size() == 2 and second.has_detonated and not third.has_detonated, "each charge uses its own configured blast pattern for chain reach")

func _test_status_can_target_center_only() -> void:
	var explosion = _explosion()
	var flame = StatusEffectScript.new()
	flame.effect_id = &"fire"
	flame.placement = StatusEffectScript.Placement.CENTER
	explosion.status_effects.append(flame)
	var placements = explosion.get_status_placements(Vector2i.ZERO, _room())
	_expect(placements.size() == 1 and placements[0].effect_id == &"fire" and placements[0].cells == [Vector2i.ZERO], "a center-only status can describe a flame at the detonation cell")

func _test_status_can_target_full_blast_footprint() -> void:
	var explosion = _explosion()
	var gas = StatusEffectScript.new()
	gas.effect_id = &"gas"
	gas.placement = StatusEffectScript.Placement.BLAST_FOOTPRINT
	explosion.status_effects.append(gas)
	var placements = explosion.get_status_placements(Vector2i.ZERO, _room())
	var cells: Array[Vector2i] = placements[0].cells
	_expect(placements.size() == 1 and cells.has(Vector2i.ZERO) and cells.has(Vector2i(2, 0)) and cells.has(Vector2i(1, 1)), "a gas-like status can describe the complete blast footprint")

func _test_status_footprint_respects_walls_and_room_bounds() -> void:
	var explosion = _explosion()
	var gas = StatusEffectScript.new()
	gas.effect_id = &"gas"
	gas.placement = StatusEffectScript.Placement.BLAST_FOOTPRINT
	explosion.status_effects.append(gas)
	var room_cells: Array[Vector2i] = [Vector2i.ZERO, Vector2i(1, 0), Vector2i(2, 0)]
	var placements = explosion.get_status_placements(Vector2i.ZERO, room_cells, [Vector2i(2, 0)])
	var cells: Array[Vector2i] = placements[0].cells
	_expect(cells.has(Vector2i(1, 0)) and not cells.has(Vector2i(2, 0)), "status coverage uses the same wall and room boundaries as the blast")

func _obstacle(cell: Vector2i, kind: int = ObstacleScript.Kind.OTHER) -> DestructibleObstacle:
	var obstacle = ObstacleScript.new()
	created_nodes.append(obstacle)
	obstacle.cell_position = cell
	obstacle.kind = kind
	obstacle.max_hit_points = 1
	obstacle._ready()
	return obstacle

func _charge(cell: Vector2i, pattern: ExplosionPattern) -> ExplosiveCharge:
	var charge = ChargeScript.new()
	created_nodes.append(charge)
	charge.cell_position = cell
	charge.explosion_pattern = pattern
	return charge

func _cleanup_created_nodes() -> void:
	for node in created_nodes:
		if is_instance_valid(node):
			node.free()
	created_nodes.clear()

func _explosion(cardinal_count: int = 3) -> ExplosionPattern:
	var explosion = ExplosionScript.new()
	explosion.cardinal_cells = cardinal_count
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


func _test_visual_lab_integration() -> void:
	var packed_scene := load("res://scenes/modules/explosions_lab.tscn") as PackedScene
	if packed_scene == null:
		_expect(false, "visual lab scene can be loaded")
		return
	var lab := packed_scene.instantiate()
	root.add_child(lab)
	await process_frame

	var initial_charges: Array = lab.get("charges")
	_expect(initial_charges.size() == 3, "visual lab starts with three demonstration charges")

	lab.call("_detonate_next_chain")
	var charges_after_detonation: Array = lab.get("charges")
	var all_detonated: bool = true
	for charge in charges_after_detonation:
		if not charge.has_detonated:
			all_detonated = false
	_expect(all_detonated, "visual lab resolves the three-charge chain reaction")
	_expect(lab.get("player_damage_hearts") == 1, "visual lab applies one heart of damage to a player caught by the final blast")

	var obstacles_in_lab: Array = lab.get("obstacles")
	var door_still_closed: bool = false
	var reinforced_prop_damaged: bool = false
	for obstacle in obstacles_in_lab:
		if obstacle is DestructibleDoor:
			door_still_closed = obstacle.blocks_passage and not obstacle.is_destroyed
		if obstacle.kind == DestructibleObstacle.Kind.FURNITURE:
			reinforced_prop_damaged = obstacle.hit_points == 1 and not obstacle.is_destroyed
	_expect(door_still_closed, "visual lab keeps a door intact when the blast does not reach it")
	_expect(reinforced_prop_damaged, "visual lab applies one hit to a reinforced prop in the blast")

	lab.call("_reset_demo")
	await process_frame
	lab.set("soldier_immune", true)
	lab.call("_detonate_next_chain")
	_expect(lab.get("player_damage_hearts") == 0, "visual lab applies no explosion damage when Soldier immunity is enabled")

	lab.queue_free()
	await process_frame
