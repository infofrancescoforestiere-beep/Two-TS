extends SceneTree

const SlimeScene = preload("res://scenes/tutorial_slime.tscn")
const SlimeScript = preload("res://scripts/tutorial_slime.gd")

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
	wall_shape.size = Vector2(10.0, 1000.0)
	wall_collision.shape = wall_shape
	wall.add_child(wall_collision)
	world.add_child(wall)
	for _frame in range(20):
		await physics_frame
	_expect(slime.state == SlimeScript.State.CHASING, "A solid wall must prevent the Slime from starting engulfing through it.")
	_expect(slime.global_position.distance_to(player.global_position) > slime.contact_radius, "The Slime must remain separated from the player by the wall.")
	wall.collision_layer = 0
	wall.position = Vector2(-1000.0, 0.0)
	slime.global_position = Vector2.ZERO
	slime.velocity = Vector2.ZERO
	await physics_frame

	# A finite obstacle must be navigable: the Slime should go around it instead of remaining stuck.
	var path_wall := StaticBody2D.new()
	path_wall.collision_layer = 1
	path_wall.position = Vector2(40.0, 0.0)
	var path_wall_collision := CollisionShape2D.new()
	var path_wall_shape := RectangleShape2D.new()
	path_wall_shape.size = Vector2(10.0, 100.0)
	path_wall_collision.shape = path_wall_shape
	path_wall.add_child(path_wall_collision)
	world.add_child(path_wall)
	for _frame in range(180):
		await physics_frame
		if slime.state == SlimeScript.State.ENGULFING:
			break
	print("PATH DEBUG slime=", slime.global_position, " player=", player.global_position, " velocity=", slime.velocity, " state=", slime.state, " avoid=", slime._find_avoidance_direction((player.global_position - slime.global_position).normalized()), " direct_clear=", slime._is_corridor_clear((player.global_position - slime.global_position).normalized(), minf(slime.global_position.distance_to(player.global_position), slime.avoidance_probe_distance)))
	_expect(slime.state == SlimeScript.State.ENGULFING, "The Slime must navigate around a finite wall and reach the player.")
	path_wall.free()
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

	world.free()
	if failures.is_empty():
		print("TWO-TS TESTS: PASS")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		print("TWO-TS TESTS: FAIL (%d)" % failures.size())
		quit(1)

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
