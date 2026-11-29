extends Node2D
class_name TutorialSlimePuddle

const TutorialSlimeScene = preload("res://scenes/tutorial_slime.tscn")

var _hatched: bool = false
var _visual_time: float = 0.0

func _ready() -> void:
	add_to_group(&"tutorial_slime_puddle")

func _process(delta: float) -> void:
	_visual_time += delta
	queue_redraw()

func hatch() -> Node2D:
	if _hatched or not is_inside_tree():
		return null
	_hatched = true
	var slime := TutorialSlimeScene.instantiate() as Node2D
	slime.set("reproduction_enabled", false)
	get_parent().add_child(slime)
	slime.global_position = global_position
	queue_free()
	return slime

func _draw() -> void:
	var pulse := 1.0 + sin(_visual_time * 2.2) * 0.035
	var outline := Color("#365c2d")
	var body := Color("#78b84d")
	body.a = 0.86
	draw_ellipse(Vector2.ZERO, Vector2(19.0, 10.0) * pulse, outline)
	draw_ellipse(Vector2.ZERO, Vector2(16.0, 7.0) * pulse, body)
	draw_ellipse(Vector2(-4.0, -2.0), Vector2(5.0, 1.8), Color(1.0, 1.0, 1.0, 0.25))

func draw_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for index in range(20):
		var angle := TAU * float(index) / 20.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)
