extends Control

const ModuleCatalog = preload("res://scripts/launcher/module_catalog.gd")

var module_list: VBoxContainer
var module_panel: PanelContainer
var module_title: Label
var module_description: Label
var module_status: Label
var module_source: Label
var launch_button: Button
var selected_module_id: String = ""


func _ready() -> void:
	_build_interface()


func _build_interface() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var background := ColorRect.new()
	background.name = "Background"
	background.color = Color("#171d29")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var margin := MarginContainer.new()
	margin.name = "MainMargin"
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 48)
	margin.add_theme_constant_override("margin_top", 36)
	margin.add_theme_constant_override("margin_right", 48)
	margin.add_theme_constant_override("margin_bottom", 36)
	add_child(margin)

	var column := VBoxContainer.new()
	column.name = "MainColumn"
	column.add_theme_constant_override("separation", 18)
	margin.add_child(column)

	var title := Label.new()
	title.name = "AppTitle"
	title.text = "THE WRONG ONE — PC LAUNCH"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color("#f1f4fa"))
	column.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Suite desktop di sviluppo e collaudo"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 18)
	subtitle.add_theme_color_override("font_color", Color("#aebbd0"))
	column.add_child(subtitle)

	module_list = VBoxContainer.new()
	module_list.name = "ModuleList"
	module_list.add_theme_constant_override("separation", 12)
	column.add_child(module_list)

	for module_data in ModuleCatalog.get_modules():
		var button := Button.new()
		button.name = "module_%s_button" % str(module_data["id"])
		button.text = "%s   —   %s" % [str(module_data["title"]), str(module_data["status"])]
		button.custom_minimum_size = Vector2(0, 76)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.focus_mode = Control.FOCUS_ALL
		button.pressed.connect(_open_module.bind(module_data))
		module_list.add_child(button)

	var footer := Label.new()
	footer.text = "Godot 4.4.1  |  Branch TWO-PL  |  Banco di prova, non build del gioco finale"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_color_override("font_color", Color("#8997ad"))
	column.add_child(footer)

	module_panel = PanelContainer.new()
	module_panel.name = "ModulePanel"
	module_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	module_panel.hide()
	column.add_child(module_panel)

	var panel_column := VBoxContainer.new()
	panel_column.name = "ModuleDetails"
	panel_column.add_theme_constant_override("separation", 16)
	module_panel.add_child(panel_column)

	module_title = Label.new()
	module_title.name = "ModuleTitle"
	module_title.add_theme_font_size_override("font_size", 26)
	panel_column.add_child(module_title)

	module_description = Label.new()
	module_description.name = "ModuleDescription"
	module_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	module_description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel_column.add_child(module_description)

	module_status = Label.new()
	module_status.name = "ModuleStatus"
	module_status.add_theme_font_size_override("font_size", 18)
	module_status.add_theme_color_override("font_color", Color("#ffd27a"))
	panel_column.add_child(module_status)

	module_source = Label.new()
	module_source.name = "ModuleSource"
	module_source.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	module_source.add_theme_color_override("font_color", Color("#aebbd0"))
	panel_column.add_child(module_source)

	launch_button = Button.new()
	launch_button.name = "LaunchModuleButton"
	launch_button.text = "Apri modulo interattivo"
	launch_button.custom_minimum_size = Vector2(0, 58)
	launch_button.focus_mode = Control.FOCUS_ALL
	launch_button.pressed.connect(_launch_selected_module)
	panel_column.add_child(launch_button)

	var back_button := Button.new()
	back_button.name = "BackButton"
	back_button.text = "Torna al menu"
	back_button.custom_minimum_size = Vector2(0, 58)
	back_button.focus_mode = Control.FOCUS_ALL
	back_button.pressed.connect(_return_to_menu)
	panel_column.add_child(back_button)


func _open_module(module_data: Dictionary) -> void:
	selected_module_id = str(module_data.get("id", ""))
	module_title.text = str(module_data.get("title", "Modulo"))
	module_description.text = str(module_data.get("description", ""))
	module_status.text = str(module_data.get("status", "Stato non definito"))
	module_source.text = str(module_data.get("source", ""))
	launch_button.visible = not str(module_data.get("scene_path", "")).is_empty()
	module_list.hide()
	module_panel.show()
	if launch_button.visible:
		launch_button.grab_focus()
	else:
		module_panel.get_node("ModuleDetails/BackButton").grab_focus()


func _launch_selected_module() -> void:
	var module_data := ModuleCatalog.get_module(selected_module_id)
	var scene_path := str(module_data.get("scene_path", ""))
	if scene_path.is_empty() or not ResourceLoader.exists(scene_path):
		module_status.text = "Scena del modulo non disponibile."
		return
	var error := get_tree().change_scene_to_file(scene_path)
	if error != OK:
		module_status.text = "Avvio del modulo non riuscito (codice %d)." % error


func _return_to_menu() -> void:
	module_panel.hide()
	module_list.show()
	var first_button := module_list.get_child(0) as Button
	if first_button != null:
		first_button.grab_focus()
	selected_module_id = ""
