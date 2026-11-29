extends Node2D
class_name TutorialSlimePuddle

signal slime_hatched(slime: Node2D)

const TutorialSlimeScene = preload("res://scenes/tutorial_slime_offspring.tscn")

@export_range(0.1, 30.0, 0.1) var incubation_min_seconds: float = 3.0
@export_range(0.1, 30.0, 0.1) var incubation_max_seconds: float = 5.0

var incubation_duration: float = 0.0
var _hatched: bool = false
var _incubation_elapsed: float = 0.0
var _visual_time: float = 0.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	add_to_group(&"tutorial_slime_puddle")
	_rng.randomize()
	var lower_bound := maxf(0.1, incubation_min_seconds)
	var upper_bound := maxf(lower_bound, incubation_max_seconds)
	incubation_duration = _rng.randf_range(lower_bound, upper_bound)

func _process(delta: float) -> void:
	if _hatched:
		return
	_incubation_elapsed += delta
	_visual_time += delta
	if _incubation_elapsed >= incubation_duration:
		hatch()
		return
	queue_redraw()

func hatch() -> Node2D:
	if _hatched or not is_inside_tree():
		return null
	_hatched = true
	var slime := TutorialSlimeScene.instantiate() as Node2D
	get_parent().add_child(slime)
	slime.global_position = global_position
	slime_hatched.emit(slime)
	queue_free()
	return slime

func _draw() -> void:
	# The puddle stays almost still during incubation, then visibly swells before hatching.
	var pulse_progress := 0.0
	if incubation_duration > 0.0:
		var pulse_start := maxf(incubation_duration - 1.2, 0.0)
		pulse_progress = clampf((_incubation_elapsed - pulse_start) / minf(1.2, incubation_duration), 0.0, 1.0)
	var pulse := 1.0 + sin(_visual_time * 8.0) * 0.12 * pulse_progress
	var outline := Color("#365c2d")
	var body := Color("#78b84d")
	body.a = 0.86
	draw_ellipse(Vector2.ZERO, Vector2(19.0, 10.0) * pulse, outline)
	draw_ellipse(Vector2.ZERO, Vector2(16.0, 7.0) * pulse, body)
	draw_ellipse(Vector2(-4.0, -2.0), Vector2(5.0, 1.8), Color(1.0, 1.0, 1.0, 0.25))
	if pulse_progress > 0.45:
		var bubble_alpha := (pulse_progress - 0.45) / 0.55
		draw_circle(Vector2(-11.0, -8.0 - sin(_visual_time * 7.0) * 2.0), 2.0, Color(0.72, 0.92, 0.55, bubble_alpha))
		draw_circle(Vector2(10.0, -7.0 - sin(_visual_time * 6.0 + 1.0) * 2.0), 1.5, Color(0.72, 0.92, 0.55, bubble_alpha))

func draw_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for index in range(20):
		var angle := TAU * float(index) / 20.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)
