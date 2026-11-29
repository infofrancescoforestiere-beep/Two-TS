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
			_chase_target()
			if global_position.distance_to(target.global_position) <= contact_radius:
				_begin_engulfing()
		State.ENGULFING:
			_update_engulfing(delta)

func _find_target() -> Node2D:
	for candidate in get_tree().get_nodes_in_group(target_group):
		if candidate is Node2D and is_instance_valid(candidate):
			return candidate as Node2D
	return null

func _chase_target() -> void:
	var previous_position := global_position
	var offset := target.global_position - global_position
	velocity = offset.normalized() * movement_speed
	move_and_slide()
	_record_reproduction_trail(previous_position, global_position)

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
