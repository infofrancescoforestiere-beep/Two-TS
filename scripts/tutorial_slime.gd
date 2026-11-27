extends CharacterBody2D
class_name TutorialSlime

signal state_changed(previous_state: int, new_state: int)
signal engulf_progress_changed(progress: float)
signal tutorial_game_over

enum State {
	DORMANT,
	CHASING,
	ENGULFING,
	DEFEATED
}

@export var target_group: StringName = &"playable_character"
@export_range(1.0, 2000.0, 1.0) var detection_radius: float = 300.0
@export_range(1.0, 500.0, 1.0) var movement_speed: float = 90.0
@export_range(1.0, 200.0, 1.0) var contact_radius: float = 22.0
@export_range(0.1, 30.0, 0.1) var engulf_duration: float = 3.0
@export_range(0.0, 1.0, 0.01) var final_player_scale: float = 0.08

var state: State = State.DORMANT
var target: Node2D
var engulf_elapsed: float = 0.0
var _initial_target_scale: Vector2 = Vector2.ONE
var _game_over_emitted: bool = false

func _physics_process(delta: float) -> void:
	if state == State.DEFEATED:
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
	var offset := target.global_position - global_position
	velocity = offset.normalized() * movement_speed
	move_and_slide()

func _begin_engulfing() -> void:
	velocity = Vector2.ZERO
	engulf_elapsed = 0.0
	_initial_target_scale = target.scale
	_change_state(State.ENGULFING)
	engulf_progress_changed.emit(0.0)

func _update_engulfing(delta: float) -> void:
	engulf_elapsed = minf(engulf_elapsed + delta, engulf_duration)
	var progress := clampf(engulf_elapsed / engulf_duration, 0.0, 1.0)
	if is_instance_valid(target):
		var scale_factor := lerpf(1.0, final_player_scale, progress)
		target.scale = _initial_target_scale * scale_factor
	engulf_progress_changed.emit(progress)
	if progress >= 1.0:
		_change_state(State.DEFEATED)
		if not _game_over_emitted:
			_game_over_emitted = true
			tutorial_game_over.emit()

func _change_state(next_state: State) -> void:
	if state == next_state:
		return
	var previous := state
	state = next_state
	state_changed.emit(previous, state)
