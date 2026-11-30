extends CharacterBody2D
class_name TutorialSlime

signal state_changed(previous_state: int, new_state: int)
signal engulf_progress_changed(progress: float)
signal tutorial_game_over

enum State {
	DORMANT,
	CHASING,
	ENGULFING,
	CONSUMED
}

@export var target_group: StringName = &"playable_character"
@export var reproduction_enabled: bool = false
@export var reproduction_puddle_scene: PackedScene
@export_range(1.0, 4.0, 0.1) var reproduction_spacing_diameters: float = 2.0
@export_range(1.0, 2000.0, 1.0) var detection_radius: float = 300.0
@export_range(1.0, 500.0, 1.0) var movement_speed: float = 90.0
@export_range(12.0, 64.0, 1.0) var pathfinding_cell_size: float = 24.0
@export_range(0.0, 24.0, 1.0) var pathfinding_clearance: float = 4.0
@export_range(0.1, 2.0, 0.05) var pathfinding_repath_interval: float = 0.35
@export_range(2, 16, 1) var pathfinding_margin_cells: int = 6
@export_range(16, 128, 1) var pathfinding_max_grid_dimension: int = 96
@export_range(1.0, 200.0, 1.0) var contact_radius: float = 40.0
@export_range(0.1, 30.0, 0.1) var engulf_duration: float = 3.0
@export_range(1.0, 300.0, 1.0) var escape_distance: float = 64.0
@export_range(1.0, 500.0, 1.0) var escape_speed_threshold: float = 80.0
@export_range(0.0, 1.0, 0.01) var final_player_scale: float = 0.08
@export_range(16.0, 80.0, 1.0) var engulf_visual_radius: float = 38.0

var state: State = State.DORMANT
var target: Node2D
var engulf_elapsed: float = 0.0
var _initial_target_scale: Vector2 = Vector2.ONE
var _engulf_start_offset: Vector2 = Vector2.ZERO
var _game_over_emitted: bool = false
var _visual_time: float = 0.0
var _trail_distance_since_puddle: float = 0.0
var _trail_start_position: Vector2 = Vector2.ZERO
var _trail_start_initialized: bool = false
var _astar: AStarGrid2D
var _path_points: PackedVector2Array = PackedVector2Array()
var _path_index: int = 0
var _repath_elapsed: float = 0.0
var _last_path_target_position: Vector2 = Vector2.INF

func _ready() -> void:
	# Draw the engulfing mass in front of the player so it visibly closes around them.
	z_index = 1

func _process(delta: float) -> void:
	_visual_time += delta
	queue_redraw()

func _physics_process(delta: float) -> void:
	if state == State.CONSUMED:
		velocity = Vector2.ZERO
		return

	if not is_instance_valid(target):
		target = _find_target()
		if target == null:
			velocity = Vector2.ZERO
			return

	match state:
		State.DORMANT:
			if global_position.distance_to(target.global_position) <= detection_radius:
				_change_state(State.CHASING)
		State.CHASING:
			_chase_target(delta)
			if global_position.distance_to(target.global_position) <= contact_radius:
				_begin_engulfing()
		State.ENGULFING:
			_update_engulfing(delta)

func _find_target() -> Node2D:
	for candidate in get_tree().get_nodes_in_group(target_group):
		if candidate is Node2D and is_instance_valid(candidate):
			return candidate as Node2D
	return null

func _chase_target(delta: float) -> void:
	_repath_elapsed += delta
	var target_moved := _last_path_target_position == Vector2.INF or target.global_position.distance_to(_last_path_target_position) >= pathfinding_cell_size * 0.75
	if _path_points.is_empty() or _repath_elapsed >= pathfinding_repath_interval or target_moved:
		_rebuild_path()

	var previous_position := global_position
	var destination := target.global_position
	if not _path_points.is_empty():
		while _path_index < _path_points.size() - 1 and global_position.distance_to(_path_points[_path_index]) <= maxf(8.0, pathfinding_cell_size * 0.35):
			_path_index += 1
		if _path_index < _path_points.size():
			destination = _path_points[_path_index]

	var direction := destination - global_position
	if direction.length_squared() <= 1.0:
		velocity = Vector2.ZERO
	else:
		velocity = direction.normalized() * movement_speed
	move_and_slide()
	_record_reproduction_trail(previous_position, global_position)

func _rebuild_path() -> void:
	_repath_elapsed = 0.0
	_last_path_target_position = target.global_position
	_path_points = PackedVector2Array()
	_path_index = 0

	var cell_size := maxf(pathfinding_cell_size, 12.0)
	var margin := cell_size * float(pathfinding_margin_cells)
	var start_position := global_position
	var end_position := target.global_position
	var bounds_min := Vector2(minf(start_position.x, end_position.x), minf(start_position.y, end_position.y)) - Vector2.ONE * margin
	var bounds_max := Vector2(maxf(start_position.x, end_position.x), maxf(start_position.y, end_position.y)) + Vector2.ONE * margin
	var grid_width := ceili((bounds_max.x - bounds_min.x) / cell_size) + 1
	var grid_height := ceili((bounds_max.y - bounds_min.y) / cell_size) + 1
	if grid_width > pathfinding_max_grid_dimension or grid_height > pathfinding_max_grid_dimension:
		return

	_astar = AStarGrid2D.new()
	_astar.region = Rect2i(0, 0, grid_width, grid_height)
	_astar.cell_size = Vector2.ONE * cell_size
	_astar.offset = bounds_min
	_astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.update()

	var space := get_world_2d().direct_space_state
	var probe_shape := CircleShape2D.new()
	probe_shape.radius = _get_body_radius() + pathfinding_clearance
	var excluded_rids: Array[RID] = [get_rid()]
	if is_instance_valid(target) and target is CollisionObject2D:
		excluded_rids.append((target as CollisionObject2D).get_rid())

	for y in range(grid_height):
		for x in range(grid_width):
			var cell_id := Vector2i(x, y)
			var world_point := _astar.get_point_position(cell_id)
			var query := PhysicsShapeQueryParameters2D.new()
			query.shape = probe_shape
			query.transform = Transform2D(0.0, world_point)
			query.collision_mask = collision_mask
			query.exclude = excluded_rids
			query.collide_with_bodies = true
			query.collide_with_areas = false
			if not space.intersect_shape(query, 1).is_empty():
				_astar.set_point_solid(cell_id, true)

	var start_id := _world_to_path_cell(start_position, bounds_min, cell_size)
	var goal_id := _world_to_path_cell(end_position, bounds_min, cell_size)
	if not _astar.is_in_boundsv(start_id) or not _astar.is_in_boundsv(goal_id):
		return
	_astar.set_point_solid(start_id, false)
	var walkable_goal := _find_nearest_walkable_goal(goal_id)
	if walkable_goal == Vector2i(-1, -1):
		return
	var path_ids := _astar.get_id_path(start_id, walkable_goal)
	if path_ids.is_empty():
		return
	for point_id in path_ids:
		_path_points.append(_astar.get_point_position(point_id))

func _find_nearest_walkable_goal(goal_id: Vector2i) -> Vector2i:
	if not _astar.is_point_solid(goal_id):
		return goal_id
	var best_cell := Vector2i(-1, -1)
	var best_distance := INF
	for radius in range(1, 5):
		for y in range(-radius, radius + 1):
			for x in range(-radius, radius + 1):
				if maxi(absi(x), absi(y)) != radius:
					continue
				var candidate := goal_id + Vector2i(x, y)
				if not _astar.is_in_boundsv(candidate) or _astar.is_point_solid(candidate):
					continue
				var distance := Vector2(candidate - goal_id).length_squared()
				if distance < best_distance:
					best_distance = distance
					best_cell = candidate
		if best_cell != Vector2i(-1, -1):
			return best_cell
	return best_cell

func _world_to_path_cell(world_position: Vector2, bounds_min: Vector2, cell_size: float) -> Vector2i:
	return Vector2i(
		floori((world_position.x - bounds_min.x) / cell_size),
		floori((world_position.y - bounds_min.y) / cell_size)
	)

func _get_body_radius() -> float:
	var collision_shape := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collision_shape != null and collision_shape.shape is CircleShape2D:
		return (collision_shape.shape as CircleShape2D).radius
	if collision_shape != null and collision_shape.shape is RectangleShape2D:
		var rectangle := collision_shape.shape as RectangleShape2D
		return maxf(rectangle.size.x, rectangle.size.y) * 0.5
	return 20.0

func _record_reproduction_trail(previous_position: Vector2, current_position: Vector2) -> void:
	if not reproduction_enabled or reproduction_puddle_scene == null:
		return

	var movement := current_position - previous_position
	var segment_length := movement.length()
	if segment_length <= 0.001:
		return

	var direction := movement / segment_length
	var spacing := _get_body_diameter() * reproduction_spacing_diameters
	var remaining := segment_length
	var segment_start := previous_position
	if not _trail_start_initialized:
		_trail_start_position = previous_position
		_trail_start_initialized = true

	while _trail_distance_since_puddle + remaining >= spacing:
		var distance_to_deposit := spacing - _trail_distance_since_puddle
		var deposit_path_position := segment_start + direction * distance_to_deposit
		# Use the actual point at the beginning of this travelled path interval.
		# This remains correct when the Slime turns or reverses direction.
		var puddle := reproduction_puddle_scene.instantiate() as Node2D
		get_parent().add_child(puddle)
		puddle.global_position = _trail_start_position
		_trail_start_position = deposit_path_position
		remaining -= distance_to_deposit
		segment_start = deposit_path_position
		_trail_distance_since_puddle = 0.0

	_trail_distance_since_puddle += remaining

func _get_body_diameter() -> float:
	var collision_shape := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collision_shape != null and collision_shape.shape is CircleShape2D:
		return (collision_shape.shape as CircleShape2D).radius * 2.0
	if collision_shape != null and collision_shape.shape is RectangleShape2D:
		var rectangle := collision_shape.shape as RectangleShape2D
		return maxf(rectangle.size.x, rectangle.size.y)
	return 40.0

func _begin_engulfing() -> void:
	velocity = Vector2.ZERO
	engulf_elapsed = 0.0
	_initial_target_scale = target.scale
	_engulf_start_offset = target.global_position - global_position
	_change_state(State.ENGULFING)
	engulf_progress_changed.emit(0.0)

func _update_engulfing(delta: float) -> void:
	if not is_instance_valid(target):
		return

	# The three-second deadline continues even while the player is struggling outward.
	engulf_elapsed = minf(engulf_elapsed + delta, engulf_duration)
	var progress := clampf(engulf_elapsed / engulf_duration, 0.0, 1.0)
	var scale_factor := lerpf(1.0, final_player_scale, progress)
	target.scale = _initial_target_scale * scale_factor

	# Once the full capture duration has elapsed, escape is no longer possible.
	if progress >= 1.0:
		_change_state(State.CONSUMED)
		if not _game_over_emitted:
			_game_over_emitted = true
			engulf_progress_changed.emit(1.0)
			tutorial_game_over.emit()
		return

	var target_offset := target.global_position - global_position
	var outward_direction := target_offset.normalized()
	var target_body := target as CharacterBody2D
	if target_body != null and outward_direction.length_squared() > 0.001:
		var escape_velocity := target_body.velocity.dot(outward_direction)
		if escape_velocity >= escape_speed_threshold:
			# Outward movement is allowed, but it does not pause the engulfing deadline.
			if target_offset.length() >= escape_distance:
				_cancel_engulfing()
				return
			engulf_progress_changed.emit(progress)
			return

	var pull_progress := 1.0 - pow(1.0 - progress, 2.0)
	# The victim is drawn into the Slime instead of being consumed from a distance.
	target.global_position = global_position + _engulf_start_offset * (1.0 - pull_progress)
	engulf_progress_changed.emit(progress)

func _cancel_engulfing() -> void:
	if is_instance_valid(target):
		target.scale = _initial_target_scale
	engulf_elapsed = 0.0
	_engulf_start_offset = Vector2.ZERO
	engulf_progress_changed.emit(0.0)
	_change_state(State.CHASING)

func _draw() -> void:
	var progress := 0.0
	if state == State.ENGULFING:
		progress = clampf(engulf_elapsed / engulf_duration, 0.0, 1.0)
	elif state == State.CONSUMED:
		progress = 1.0

	var base_radius := lerpf(22.0, engulf_visual_radius, progress)
	var wobble := sin(_visual_time * (5.0 if state == State.CHASING else 2.8)) * (2.0 + progress * 2.0)
	var body_radius := base_radius + wobble
	var points := PackedVector2Array()
	const POINT_COUNT := 24
	for index in range(POINT_COUNT):
		var angle := TAU * float(index) / float(POINT_COUNT)
		var unevenness := 1.0 + 0.075 * sin(angle * 3.0 + _visual_time * 2.0)
		points.append(Vector2(cos(angle) * body_radius * unevenness, sin(angle) * body_radius * 0.82 * unevenness))

	var body_color := Color("#73b94f")
	body_color.a = 0.88 if state == State.ENGULFING else 1.0
	draw_colored_polygon(points, body_color)
	for index in range(POINT_COUNT):
		var next_index := (index + 1) % POINT_COUNT
		draw_line(points[index], points[next_index], Color("#365c2d"), 2.5, true)

	# Two simple eyes keep the placeholder readable before final art is produced.
	var eye_offset := minf(8.0, body_radius * 0.28)
	draw_circle(Vector2(-eye_offset, -4.0), 3.2, Color("#f4f0dc"))
	draw_circle(Vector2(eye_offset, -4.0), 3.2, Color("#f4f0dc"))
	draw_circle(Vector2(-eye_offset, -4.0), 1.5, Color("#20251b"))
	draw_circle(Vector2(eye_offset, -4.0), 1.5, Color("#20251b"))

	# A wet highlight makes the body read as gelatin rather than a solid blob.
	draw_ellipse_placeholder(Vector2(-body_radius * 0.28, -body_radius * 0.34), Vector2(body_radius * 0.22, body_radius * 0.10), Color(1.0, 1.0, 1.0, 0.28))

func draw_ellipse_placeholder(center: Vector2, radii: Vector2, color: Color) -> void:
	var highlight := PackedVector2Array()
	for index in range(12):
		var angle := TAU * float(index) / 12.0
		highlight.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(highlight, color)

func _change_state(next_state: State) -> void:
	if state == next_state:
		return
	var previous := state
	state = next_state
	state_changed.emit(previous, state)
