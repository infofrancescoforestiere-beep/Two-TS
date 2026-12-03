extends Node2D

const TILE_SIZE: int = 48
const GRID_ORIGIN := Vector2(120, 150)
const GRID_WIDTH: int = 13
const GRID_HEIGHT: int = 9

var pattern: ExplosionPattern
var room_cells: Array[Vector2i] = []
var wall_cells: Array[Vector2i] = []
var obstacles: Array[DestructibleObstacle] = []
var charges: Array[ExplosiveCharge] = []
var last_blast_cells: Array[Vector2i] = []
var player_cell := Vector2i(9, 4)
var player_damage_hearts: int = 0
var soldier_immune: bool = false
var status_message: String = "Tre cariche pronte: premi SPAZIO per innescare la catena."


func _ready() -> void:
	pattern = ExplosionPattern.new()
	_build_room()
	_reset_demo()
	_add_launcher_return_button()


func _add_launcher_return_button() -> void:
	var overlay := CanvasLayer.new()
	overlay.layer = 10
	add_child(overlay)
	var back_button := Button.new()
	back_button.text = "← Menu suite"
	back_button.position = Vector2(16, 16)
	back_button.custom_minimum_size = Vector2(150, 44)
	back_button.focus_mode = Control.FOCUS_ALL
	back_button.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://scenes/launcher/main_menu.tscn")
	)
	overlay.add_child(back_button)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE:
				_detonate_next_chain()
			KEY_R:
				_reset_demo()
			KEY_I:
				soldier_immune = not soldier_immune
				status_message = "Immunita Soldato: %s" % ("ATTIVA" if soldier_immune else "disattivata")
				queue_redraw()
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			var cell := _mouse_to_cell(event.position)
			if _is_floor_cell(cell):
				_place_charge(cell)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			var cell := _mouse_to_cell(event.position)
			_remove_charge_at(cell)


func _build_room() -> void:
	room_cells.clear()
	wall_cells.clear()
	for x in range(1, GRID_WIDTH - 1):
		for y in range(1, GRID_HEIGHT - 1):
			room_cells.append(Vector2i(x, y))
	# A solid wall segment blocks the upper diagonal route.
	wall_cells.append(Vector2i(6, 2))
	# Keep the wall cell in the room bounds so it acts as an opaque blocker.


func _reset_demo() -> void:
	for obstacle in obstacles:
		if is_instance_valid(obstacle):
			obstacle.queue_free()
	for charge in charges:
		if is_instance_valid(charge):
			charge.queue_free()
	obstacles.clear()
	charges.clear()
	last_blast_cells.clear()
	player_damage_hearts = 0
	soldier_immune = false

	_add_obstacle(DestructibleObstacle.Kind.VASE, Vector2i(4, 3), 1)
	_add_obstacle(DestructibleObstacle.Kind.ROCK, Vector2i(5, 5), 1)
	_add_obstacle(DestructibleObstacle.Kind.SKULL, Vector2i(7, 3), 1)
	_add_obstacle(DestructibleObstacle.Kind.FURNITURE, Vector2i(8, 5), 2)
	_add_door(Vector2i(9, 2))

	_place_charge(Vector2i(3, 4), false)
	_place_charge(Vector2i(5, 4), false)
	_place_charge(Vector2i(7, 4), false)
	status_message = "Tre cariche pronte: premi SPAZIO per innescare la catena."
	queue_redraw()


func _add_obstacle(kind: int, cell: Vector2i, hp: int) -> void:
	var obstacle := DestructibleObstacle.new()
	obstacle.kind = kind
	obstacle.cell_position = cell
	obstacle.max_hit_points = hp
	add_child(obstacle)
	obstacles.append(obstacle)


func _add_door(cell: Vector2i) -> void:
	var door := DestructibleDoor.new()
	door.kind = DestructibleObstacle.Kind.DOOR
	door.cell_position = cell
	door.max_hit_points = 1
	add_child(door)
	obstacles.append(door)


func _place_charge(cell: Vector2i, announce: bool = true) -> void:
	if not _is_floor_cell(cell) or _charge_at(cell) != null:
		return
	var charge := ExplosiveCharge.new()
	charge.cell_position = cell
	charge.explosion_pattern = pattern
	add_child(charge)
	charges.append(charge)
	if announce:
		status_message = "Carica aggiunta in %s. SPAZIO: innesca la prima carica." % cell
	queue_redraw()


func _remove_charge_at(cell: Vector2i) -> void:
	var charge := _charge_at(cell)
	if charge == null:
		return
	charges.erase(charge)
	charge.queue_free()
	status_message = "Carica rimossa."
	queue_redraw()


func _detonate_next_chain() -> void:
	var starting_charge: ExplosiveCharge
	for charge in charges:
		if is_instance_valid(charge) and not charge.has_detonated:
			starting_charge = charge
			break
	if starting_charge == null:
		status_message = "Nessuna carica attiva. Premi R per ricominciare."
		queue_redraw()
		return

	var detonated := pattern.detonate_chain(
		starting_charge, charges, obstacles, room_cells, wall_cells
	)
	last_blast_cells.clear()
	var damage_taken := 0
	for charge in detonated:
		var charge_pattern := charge.explosion_pattern as ExplosionPattern
		var footprint := charge_pattern.get_affected_cells(
			charge.cell_position, room_cells, wall_cells
		)
		for cell in footprint:
			if not last_blast_cells.has(cell):
				last_blast_cells.append(cell)
		damage_taken += charge_pattern.get_player_damage_hearts_at(
			player_cell, charge.cell_position, room_cells, wall_cells, soldier_immune
		)
	player_damage_hearts += damage_taken
	status_message = "Catena: %d cariche. Danno giocatore: %d cuore/i%s." % [
		detonated.size(),
		damage_taken,
		" (Soldato immune)" if soldier_immune else ""
	]
	queue_redraw()


func _charge_at(cell: Vector2i) -> ExplosiveCharge:
	for charge in charges:
		if is_instance_valid(charge) and not charge.has_detonated and charge.cell_position == cell:
			return charge
	return null


func _is_floor_cell(cell: Vector2i) -> bool:
	return room_cells.has(cell) and not wall_cells.has(cell)


func _mouse_to_cell(position: Vector2) -> Vector2i:
	var local_position := position - GRID_ORIGIN
	return Vector2i(floori(local_position.x / TILE_SIZE), floori(local_position.y / TILE_SIZE))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(960, 720)), Color("#111722"), true)
	draw_string(ThemeDB.fallback_font, Vector2(48, 52), "TWO — LABORATORIO ESPLOSIONI", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("#f0f3f8"))
	draw_string(ThemeDB.fallback_font, Vector2(48, 82), "Click sinistro: piazza carica   |   Click destro: rimuovi   |   SPAZIO: detona catena   |   R: reset   |   I: immunita Soldato", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#b7c3d4"))
	draw_string(ThemeDB.fallback_font, Vector2(48, 112), "Cardinali: %d (centro incluso)   Diagonali: %d (centro incluso)   Danno: %d cuore" % [pattern.cardinal_cells, pattern.diagonal_cells, pattern.player_damage_hearts], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#8fa2ba"))

	for x in range(GRID_WIDTH):
		for y in range(GRID_HEIGHT):
			var cell := Vector2i(x, y)
			var rect := _cell_rect(cell)
			if wall_cells.has(cell):
				draw_rect(rect, Color("#657184"), true)
				draw_rect(rect, Color("#9aa7b8"), false, 2.0)
				continue
			if _is_floor_cell(cell):
				draw_rect(rect, Color("#263445"), true)
				draw_rect(rect, Color("#40536a"), false, 1.0)
			else:
				draw_rect(rect, Color("#18212d"), true)
				draw_rect(rect, Color("#303b4b"), false, 1.0)

	for cell in last_blast_cells:
		draw_rect(_cell_rect(cell).grow(-3), Color(1.0, 0.58, 0.12, 0.42), true)
		draw_rect(_cell_rect(cell).grow(-3), Color("#ffb454"), false, 2.0)

	for obstacle in obstacles:
		if not is_instance_valid(obstacle) or obstacle.is_destroyed:
			continue
		_draw_obstacle(obstacle)

	for charge in charges:
		if not is_instance_valid(charge) or charge.has_detonated:
			continue
		var center := _cell_center(charge.cell_position)
		draw_circle(center, 15.0, Color("#df5264"))
		draw_arc(center, 15.0, 0.0, TAU, 32, Color("#ffd2d8"), 2.0)
		draw_circle(center + Vector2(5, -12), 3.5, Color("#ffd36a"))

	var player_center := _cell_center(player_cell)
	draw_circle(player_center, 14.0, Color("#65b8ff"))
	draw_arc(player_center, 14.0, 0.0, TAU, 32, Color.WHITE, 2.0)
	draw_string(ThemeDB.fallback_font, player_center + Vector2(-4, 5), "P", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#102033"))

	var immune_label := "ON" if soldier_immune else "OFF"
	draw_string(ThemeDB.fallback_font, Vector2(48, 640), "Giocatore: %d cuore/i persi   |   Immunita Soldato: %s" % [player_damage_hearts, immune_label], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#f0f3f8"))
	draw_string(ThemeDB.fallback_font, Vector2(48, 680), status_message, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#ffcf83"))


func _draw_obstacle(obstacle: DestructibleObstacle) -> void:
	var center := _cell_center(obstacle.cell_position)
	var tint := Color("#a7b0bd")
	var glyph := "?"
	match obstacle.kind:
		DestructibleObstacle.Kind.ROCK:
			tint = Color("#a5a9b0")
			glyph = "R"
		DestructibleObstacle.Kind.VASE:
			tint = Color("#d69a58")
			glyph = "V"
		DestructibleObstacle.Kind.SKULL:
			tint = Color("#e6dfc9")
			glyph = "S"
		DestructibleObstacle.Kind.FURNITURE:
			tint = Color("#9b704d")
			glyph = "F"
		DestructibleObstacle.Kind.DOOR:
			var door := obstacle as DestructibleDoor
			tint = Color("#d5a34d") if door.blocks_passage else Color("#5dba8b")
			glyph = "D" if door.blocks_passage else "/"
	draw_rect(Rect2(center - Vector2(16, 16), Vector2(32, 32)), tint, true)
	draw_rect(Rect2(center - Vector2(16, 16), Vector2(32, 32)), Color("#111722"), false, 2.0)
	draw_string(ThemeDB.fallback_font, center + Vector2(-5, 5), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#17202b"))
	if obstacle.max_hit_points > 1:
		draw_string(ThemeDB.fallback_font, center + Vector2(-7, 27), "%d/%d" % [obstacle.hit_points, obstacle.max_hit_points], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE)


func _cell_rect(cell: Vector2i) -> Rect2:
	return Rect2(GRID_ORIGIN + Vector2(cell) * TILE_SIZE, Vector2(TILE_SIZE, TILE_SIZE))


func _cell_center(cell: Vector2i) -> Vector2:
	return GRID_ORIGIN + (Vector2(cell) + Vector2(0.5, 0.5)) * TILE_SIZE
