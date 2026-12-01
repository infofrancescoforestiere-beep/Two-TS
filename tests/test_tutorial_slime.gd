extends SceneTree

const SlimeScene = preload("res://scenes/tutorial_slime.tscn")
const SlimeScript = preload("res://scripts/tutorial_slime.gd")
const PuddleScene = preload("res://scenes/tutorial_slime_puddle.tscn")

class MockPlayer extends CharacterBody2D:
	var hearts: int = 3
	var damage_calls: int = 0
	var movement_input: Vector2 = Vector2.ZERO

	func _physics_process(_delta: float) -> void:
		velocity = movement_input.normalized() * 240.0
		move_and_slide()

	func take_damage(amount: int) -> void:
		if amount > 0:
			damage_calls += 1
			hearts = maxi(0, hearts - amount)

var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var world := Node2D.new()
	root.add_child(world)

	var slime = SlimeScene.instantiate()
	slime.reproduction_enabled = false
	slime.detection_radius = 100.0
	slime.movement_speed = 240.0
	slime.engulf_duration = 0.5
	world.add_child(slime)

	var player := MockPlayer.new()
	player.collision_layer = 1
	player.collision_mask = 0
	player.add_to_group(&"playable_character")
	player.position = Vector2(180.0, 0.0)
	var player_collision := CollisionShape2D.new()
	var player_shape := CircleShape2D.new()
	player_shape.radius = 15.0
	player_collision.shape = player_shape
	player.add_child(player_collision)
	world.add_child(player)

	var game_over_count := [0]
	var progress_values: Array[float] = []
	slime.tutorial_game_over.connect(func() -> void: game_over_count[0] += 1)
	slime.engulf_progress_changed.connect(func(value: float) -> void: progress_values.append(value))

	for _frame in range(3):
		await physics_frame
	_expect(slime.state == SlimeScript.State.DORMANT, "Slime must remain dormant while the player is outside detection range.")

	player.position = Vector2(80.0, 0.0)
	await physics_frame
	_expect(slime.state == SlimeScript.State.CHASING, "Slime must detect the player and enter chase state.")

	# The Slime must respect solid geometry instead of passing through walls.
	var wall := StaticBody2D.new()
	wall.collision_layer = 1
	wall.position = Vector2(40.0, 0.0)
	var wall_collision := CollisionShape2D.new()
	var wall_shape := RectangleShape2D.new()
	wall_shape.size = Vector2(10.0, 100.0)
	wall_collision.shape = wall_shape
	wall.add_child(wall_collision)
	world.add_child(wall)
	for _frame in range(20):
		await physics_frame
	_expect(slime.state == SlimeScript.State.CHASING, "A solid wall must prevent the Slime from starting engulfing through it.")
	_expect(slime.global_position.distance_to(player.global_position) > slime.contact_radius, "The Slime must remain separated from the player by the wall.")
	wall.queue_free()
	await physics_frame

	for _frame in range(120):
		await physics_frame
		if slime.state == SlimeScript.State.ENGULFING:
			break
	_expect(slime.state == SlimeScript.State.ENGULFING, "Slime must start engulfing on physical contact.")
	_expect(slime.get_slide_collision_count() > 0 or slime.global_position.distance_to(player.global_position) <= slime.contact_radius, "Slime must reach the player collision boundary before engulfing.")
	_expect(game_over_count[0] == 0, "Game Over must not happen at the start of engulfing.")

	# A player who moves outward can break free before the three-second engulfing sequence completes.
	player.movement_input = Vector2.RIGHT
	for _frame in range(30):
		await physics_frame
		if slime.state != SlimeScript.State.ENGULFING:
			break
	_expect(slime.state == SlimeScript.State.CHASING, "Moving away from the Slime must cancel engulfing before completion.")
	_expect(player.scale.is_equal_approx(Vector2.ONE), "Escaping must restore the player's original scale.")
	_expect(game_over_count[0] == 0, "Escaping before the timer ends must not trigger Game Over.")
	_expect(not progress_values.is_empty() and is_zero_approx(progress_values.back()), "Escaping must reset the engulf progress to zero.")

	# Re-enter the capture zone, then try to escape while a wall prevents enough outward movement.
	# The deadline must continue; repeatedly pushing against an obstacle cannot pause it.
	player.movement_input = Vector2.ZERO
	player.collision_mask = 1
	player.global_position = Vector2(80.0, 0.0)
	slime.global_position = Vector2.ZERO
	slime.state = SlimeScript.State.CHASING
	var escape_wall := StaticBody2D.new()
	escape_wall.collision_layer = 1
	escape_wall.position = Vector2(100.0, 0.0)
	var escape_wall_collision := CollisionShape2D.new()
	var escape_wall_shape := RectangleShape2D.new()
	escape_wall_shape.size = Vector2(10.0, 100.0)
	escape_wall_collision.shape = escape_wall_shape
	escape_wall.add_child(escape_wall_collision)
	world.add_child(escape_wall)

	for _frame in range(120):
		await physics_frame
		if slime.state == SlimeScript.State.ENGULFING:
			break
	_expect(slime.state == SlimeScript.State.ENGULFING, "The Slime must catch the player again after an escape.")
	player.movement_input = Vector2.RIGHT
	for _frame in range(45):
		await physics_frame
		if slime.state == SlimeScript.State.CONSUMED:
			break
	_expect(slime.state == SlimeScript.State.CONSUMED, "The engulfing deadline must expire even while the player keeps trying to escape against a wall.")
	_expect(game_over_count[0] == 1, "Tutorial Game Over signal must be emitted exactly once.")
	_expect(not progress_values.is_empty() and progress_values.back() >= 1.0, "Engulf progress must reach 100 percent.")
	_expect(player.scale.x < 0.2 and player.scale.y < 0.2, "Player must visibly shrink during engulfing.")
	_expect(player.hearts == 3 and player.damage_calls == 0, "Tutorial engulfing must trigger Game Over without applying standard heart damage.")

	# Only the original tutorial Slime leaves a puddle every two body diameters.
	var breeder = SlimeScene.instantiate()
	breeder.reproduction_enabled = true
	breeder.reproduction_puddle_scene = PuddleScene
	breeder.global_position = Vector2(500.0, 500.0)
	world.add_child(breeder)
	breeder._record_reproduction_trail(Vector2(500.0, 500.0), Vector2(579.0, 500.0))
	_expect(get_nodes_in_group(&"tutorial_slime_puddle").is_empty(), "No puddle may appear before the full empty-plus-puddle spacing has been travelled.")
	breeder._record_reproduction_trail(Vector2(579.0, 500.0), Vector2(580.0, 500.0))
	var puddles := get_nodes_in_group(&"tutorial_slime_puddle")
	_expect(puddles.size() == 1, "The original Slime must leave its first puddle after travelling two body diameters.")
	if puddles.size() == 1:
		_expect((puddles[0] as Node2D).global_position.is_equal_approx(Vector2(500.0, 500.0)), "The first puddle must be left behind at the start of the travelled trail.")
	breeder._record_reproduction_trail(Vector2(580.0, 500.0), Vector2(660.0, 500.0))
	puddles = get_nodes_in_group(&"tutorial_slime_puddle")
	_expect(puddles.size() == 2, "Each additional two body diameters travelled must leave one more puddle.")
	if not puddles.is_empty():
		var first_puddle = puddles[0]
		var spawned_slime = first_puddle.call("hatch") as Node2D
		var duplicate_spawn = first_puddle.call("hatch")
		_expect(spawned_slime != null, "A puddle must generate one Slime.")
		_expect(duplicate_spawn == null, "A puddle must never generate more than one Slime.")
		if spawned_slime != null:
			_expect(not bool(spawned_slime.get("reproduction_enabled")), "Slimes born from puddles must not reproduce.")

	# A curved path must deposit at the real path start, not behind the final segment's direction.
	var curved_breeder = SlimeScene.instantiate()
	curved_breeder.reproduction_enabled = true
	curved_breeder.reproduction_puddle_scene = PuddleScene
	curved_breeder.global_position = Vector2(900.0, 900.0)
	world.add_child(curved_breeder)
	curved_breeder._record_reproduction_trail(Vector2(900.0, 900.0), Vector2(940.0, 900.0))
	_expect(not _has_puddle_at(Vector2(900.0, 900.0)), "A curved trail must not deposit before two body diameters have been travelled.")
	curved_breeder._record_reproduction_trail(Vector2(940.0, 900.0), Vector2(940.0, 940.0))
	_expect(_has_puddle_at(Vector2(900.0, 900.0)), "A right-angle turn must leave the puddle at the true beginning of the travelled path.")
	curved_breeder._record_reproduction_trail(Vector2(940.0, 940.0), Vector2(860.0, 940.0))
	_expect(_has_puddle_at(Vector2(940.0, 940.0)), "A reversal must preserve the previous path point as the next puddle location.")

	# Automatic hatching uses a short test-only incubation; production defaults remain 3–5 seconds.
	var automatic_puddle = PuddleScene.instantiate()
	automatic_puddle.incubation_min_seconds = 0.1
	automatic_puddle.incubation_max_seconds = 0.1
	world.add_child(automatic_puddle)
	var automatic_hatch := [null]
	automatic_puddle.slime_hatched.connect(func(spawned: Node2D) -> void: automatic_hatch[0] = spawned)
	_expect(is_equal_approx(automatic_puddle.incubation_duration, 0.1), "The puddle must honor its configured incubation duration.")
	await create_timer(0.25).timeout
	await process_frame
	_expect(automatic_hatch[0] != null, "A puddle must hatch automatically when its incubation finishes.")
	if automatic_hatch[0] != null:
		_expect(not bool(automatic_hatch[0].get("reproduction_enabled")), "Automatically hatched Slimes must not reproduce.")
	_expect(not is_instance_valid(automatic_puddle), "An automatically hatched puddle must disappear after producing its Slime.")

	# A* pathfinding must route around a finite wall instead of repeatedly pushing into it.
	var path_slime = SlimeScene.instantiate()
	path_slime.reproduction_enabled = false
	path_slime.target_group = &"pathfinding_test_target"
	path_slime.detection_radius = 500.0
	path_slime.movement_speed = 180.0
	path_slime.pathfinding_repath_interval = 0.2
	path_slime.position = Vector2(-180.0, 0.0)
	world.add_child(path_slime)

	var path_player := MockPlayer.new()
	path_player.collision_layer = 1
	path_player.collision_mask = 0
	path_player.add_to_group(&"pathfinding_test_target")
	path_player.position = Vector2(180.0, 0.0)
	var path_player_collision := CollisionShape2D.new()
	var path_player_shape := CircleShape2D.new()
	path_player_shape.radius = 15.0
	path_player_collision.shape = path_player_shape
	path_player.add_child(path_player_collision)
	world.add_child(path_player)

	var path_wall := StaticBody2D.new()
	path_wall.collision_layer = 1
	path_wall.position = Vector2(0.0, 0.0)
	var path_wall_collision := CollisionShape2D.new()
	var path_wall_shape := RectangleShape2D.new()
	path_wall_shape.size = Vector2(24.0, 120.0)
	path_wall_collision.shape = path_wall_shape
	path_wall.add_child(path_wall_collision)
	world.add_child(path_wall)

	var maximum_detour_y := 0.0
	for _frame in range(300):
		await physics_frame
		maximum_detour_y = maxf(maximum_detour_y, absf(path_slime.global_position.y))
		if path_slime.state == SlimeScript.State.ENGULFING:
			break
	_expect(maximum_detour_y >= 70.0, "A* pathfinding must steer the Slime around the end of the wall.")
	_expect(path_slime.state == SlimeScript.State.ENGULFING, "The Slime must reach the player after navigating around the wall.")

	# A doorway is a solid boundary for enemies even when the player can cross it.
	var door_world := Node2D.new()
	root.add_child(door_world)

	var door_slime = SlimeScene.instantiate()
	door_slime.reproduction_enabled = false
	door_slime.target_group = &"door_test_target"
	door_slime.detection_radius = 500.0
	door_slime.movement_speed = 180.0
	door_slime.pathfinding_repath_interval = 0.2
	door_slime.collision_mask = 5 # Environment + enemy-only door blockers.
	door_slime.position = Vector2(-180.0, 0.0)
	door_world.add_child(door_slime)

	var door_player := MockPlayer.new()
	door_player.collision_layer = 1
	door_player.collision_mask = 1 # The player does not collide with enemy-only door blockers.
	door_player.add_to_group(&"door_test_target")
	door_player.position = Vector2(-100.0, 0.0)
	door_player.movement_input = Vector2.RIGHT
	var door_player_collision := CollisionShape2D.new()
	var door_player_shape := CircleShape2D.new()
	door_player_shape.radius = 15.0
	door_player_collision.shape = door_player_shape
	door_player.add_child(door_player_collision)
	door_world.add_child(door_player)

	# The two wall segments form a narrow doorway; the dedicated door blocker closes it for enemies.
	for wall_y in [-270.0, 270.0]:
		var room_wall := StaticBody2D.new()
		room_wall.collision_layer = 1
		room_wall.position = Vector2(0.0, wall_y)
		var room_wall_collision := CollisionShape2D.new()
		var room_wall_shape := RectangleShape2D.new()
		room_wall_shape.size = Vector2(24.0, 460.0)
		room_wall_collision.shape = room_wall_shape
		room_wall.add_child(room_wall_collision)
		door_world.add_child(room_wall)

	var enemy_door_blocker := StaticBody2D.new()
	enemy_door_blocker.collision_layer = 4 # Physics layer 3: enemy-only door blocker.
	enemy_door_blocker.position = Vector2.ZERO
	var enemy_door_collision := CollisionShape2D.new()
	var enemy_door_shape := RectangleShape2D.new()
	enemy_door_shape.size = Vector2(24.0, 80.0)
	enemy_door_collision.shape = enemy_door_shape
	enemy_door_blocker.add_child(enemy_door_collision)
	door_world.add_child(enemy_door_blocker)

	for _frame in range(120):
		await physics_frame
	_expect(door_player.global_position.x > 100.0, "The player must be able to cross a doorway that is blocked only for enemies.")
	_expect(door_slime.global_position.x < -20.0, "The Slime must treat the doorway as a solid wall and remain in its room.")
	_expect(door_slime.state == SlimeScript.State.CHASING, "The Slime must keep chasing without crossing the enemy-only door blocker.")

	door_world.free()

	world.free()
	if failures.is_empty():
		print("TWO-TS TESTS: PASS")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		print("TWO-TS TESTS: FAIL (%d)" % failures.size())
		quit(1)

func _has_puddle_at(position: Vector2) -> bool:
	for puddle in get_nodes_in_group(&"tutorial_slime_puddle"):
		if (puddle as Node2D).global_position.is_equal_approx(position):
			return true
	return false

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
