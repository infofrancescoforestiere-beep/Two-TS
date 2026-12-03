class_name InventoryMenu
extends Control

signal close_requested

var inventory: Inventory
var weapon_slot: ItemSlot
var equipment_slots: Dictionary = {}
var equipment_list: VBoxContainer
var tabs: TabContainer
var tab_nav_buttons: Array[Button] = []
var close_button: Button
var inventory_list: VBoxContainer
var details_title: Label
var details_description: Label
var details_quantity: Label
var split_amount: SpinBox
var split_minus_button: Button
var split_plus_button: Button
var split_button: Button
var equip_button: Button
var equipment_label: Label
var equipment_description: Label
var unequip_button: Button
var status_view: Label
var selected_item: InventoryItem
var selected_item_button: Button


func _ready() -> void:
	_build_interface()
	hide()


func configure(inventory_ref: Inventory, weapon_slot_ref: ItemSlot) -> void:
	configure_slots(inventory_ref, {"weapon": weapon_slot_ref})


func configure_slots(inventory_ref: Inventory, slots: Dictionary) -> void:
	inventory = inventory_ref
	equipment_slots.clear()
	for slot_type in slots.keys():
		var slot = slots[slot_type]
		if slot is ItemSlot:
			equipment_slots[str(slot_type)] = slot
	weapon_slot = equipment_slots.get("weapon", null)
	refresh_view()


func open_menu() -> void:
	refresh_view()
	show()
	tabs.current_tab = 0
	_refresh_tab_navigation()
	close_button.grab_focus()


func close_menu() -> void:
	hide()
	close_requested.emit()


func refresh_view() -> void:
	if not is_instance_valid(inventory):
		return
	for slot in equipment_slots.values():
		if not is_instance_valid(slot):
			return
	_refresh_inventory()
	_refresh_equipment()


func _build_interface() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_bottom", 14)
	add_child(margin)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)

	var header := HBoxContainer.new()
	column.add_child(header)

	var title := Label.new()
	title.text = "TWO — Inventario"
	title.add_theme_font_size_override("font_size", 28)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	close_button = _add_button(header, "Chiudi", close_menu)
	close_button.custom_minimum_size = Vector2(120, 64)

	var navigation := HBoxContainer.new()
	navigation.add_theme_constant_override("separation", 6)
	column.add_child(navigation)
	var navigation_labels := ["Zaino", "Equipaggiamento"]
	for index in range(navigation_labels.size()):
		var nav_button := _add_button(navigation, navigation_labels[index], Callable(self, "_switch_tab").bind(index))
		nav_button.custom_minimum_size = Vector2(0, 64)
		nav_button.toggle_mode = true
		nav_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab_nav_buttons.append(nav_button)

	tabs = TabContainer.new()
	tabs.tabs_visible = false
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(tabs)

	_build_inventory_tab()
	_build_equipment_tab()
	status_view = Label.new()
	status_view.custom_minimum_size = Vector2(0, 36)
	status_view.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_view.text = "Inventario pronto."
	column.add_child(status_view)
	tabs.current_tab = 0
	tabs.tab_changed.connect(_on_tab_changed)
	_refresh_tab_navigation()


func _build_inventory_tab() -> void:
	var page := HBoxContainer.new()
	page.add_theme_constant_override("separation", 12)
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_child(page)
	tabs.set_tab_title(tabs.get_tab_count() - 1, "Zaino")

	var list_panel := PanelContainer.new()
	list_panel.custom_minimum_size = Vector2(250, 0)
	list_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(list_panel)

	var list_column := VBoxContainer.new()
	list_column.add_theme_constant_override("separation", 8)
	list_panel.add_child(list_column)

	var list_title := Label.new()
	list_title.text = "Oggetti posseduti"
	list_title.add_theme_font_size_override("font_size", 20)
	list_column.add_child(list_title)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_column.add_child(scroll)

	inventory_list = VBoxContainer.new()
	inventory_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inventory_list.add_theme_constant_override("separation", 6)
	scroll.add_child(inventory_list)

	var detail_panel := PanelContainer.new()
	detail_panel.custom_minimum_size = Vector2(250, 0)
	detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(detail_panel)

	var detail_column := VBoxContainer.new()
	detail_column.add_theme_constant_override("separation", 10)
	detail_panel.add_child(detail_column)

	var detail_heading := Label.new()
	detail_heading.text = "Dettagli"
	detail_heading.add_theme_font_size_override("font_size", 20)
	detail_column.add_child(detail_heading)

	details_title = Label.new()
	details_title.text = "Nessun oggetto selezionato"
	details_title.add_theme_font_size_override("font_size", 18)
	details_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_column.add_child(details_title)

	details_description = Label.new()
	details_description.text = "Scegli un oggetto dall'elenco per visualizzarne le informazioni."
	details_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_column.add_child(details_description)

	details_quantity = Label.new()
	details_quantity.text = ""
	detail_column.add_child(details_quantity)

	var actions := HFlowContainer.new()
	actions.add_theme_constant_override("h_separation", 8)
	actions.add_theme_constant_override("v_separation", 8)
	detail_column.add_child(actions)

	split_amount = SpinBox.new()
	split_amount.min_value = 1
	split_amount.max_value = 4
	split_amount.value = 2
	split_amount.step = 1
	split_amount.prefix = "Qtà "
	split_amount.focus_mode = Control.FOCUS_ALL
	split_amount.value_changed.connect(_on_split_amount_changed)
	split_minus_button = _add_button(actions, "−", _on_split_amount_decrement)
	split_minus_button.custom_minimum_size = Vector2(64, 64)
	split_amount.custom_minimum_size = Vector2(110, 64)
	split_amount.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	actions.add_child(split_amount)
	split_plus_button = _add_button(actions, "+", _on_split_amount_increment)
	split_plus_button.custom_minimum_size = Vector2(64, 64)
	split_button = _add_button(actions, "Dividi pila", _on_split_selected)
	equip_button = _add_button(actions, "Equipaggia", _on_equip_selected)
	split_button.disabled = true
	equip_button.disabled = true


func _build_equipment_tab() -> void:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 12)
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_child(page)
	tabs.set_tab_title(tabs.get_tab_count() - 1, "Equipaggiamento")

	var heading := Label.new()
	heading.text = "Equipaggiamento"
	heading.add_theme_font_size_override("font_size", 22)
	page.add_child(heading)

	var explanation := Label.new()
	explanation.text = "Gli oggetti equipaggiati occupano uno slot dedicato e non restano nello zaino."
	explanation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(explanation)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)

	equipment_list = VBoxContainer.new()
	equipment_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	equipment_list.add_theme_constant_override("separation", 8)
	scroll.add_child(equipment_list)


func _add_button(parent: Container, caption: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(0, 64)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_ALL
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


func _switch_tab(index: int) -> void:
	tabs.current_tab = index
	_refresh_tab_navigation()


func _on_tab_changed(_index: int) -> void:
	_refresh_tab_navigation()


func _refresh_tab_navigation() -> void:
	for index in range(tab_nav_buttons.size()):
		tab_nav_buttons[index].button_pressed = index == tabs.current_tab


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close_menu()
		get_viewport().set_input_as_handled()


func _on_select_item(item: InventoryItem, source_button: Button) -> void:
	if is_instance_valid(selected_item_button):
		selected_item_button.button_pressed = false
	selected_item = item
	selected_item_button = source_button
	selected_item_button.button_pressed = true
	_refresh_details()


func _on_split_amount_decrement() -> void:
	split_amount.value = max(split_amount.min_value, split_amount.value - 1)
	_refresh_split_controls()


func _on_split_amount_increment() -> void:
	split_amount.value = min(split_amount.max_value, split_amount.value + 1)
	_refresh_split_controls()


func _on_split_amount_changed(_value: float) -> void:
	_refresh_split_controls()


func _refresh_split_controls() -> void:
	if selected_item == null:
		split_minus_button.disabled = true
		split_plus_button.disabled = true
		return
	var stack_size := selected_item.get_stack_size()
	split_minus_button.disabled = stack_size < 2 or split_amount.value <= split_amount.min_value
	split_plus_button.disabled = stack_size < 2 or split_amount.value >= split_amount.max_value


func _on_split_selected() -> void:
	if selected_item == null or selected_item.get_stack_size() < 2:
		_push_status("Seleziona una pila con almeno due oggetti.")
		return
	var amount := int(split_amount.value)
	if amount < 1 or amount >= selected_item.get_stack_size():
		_push_status("La quantità da dividere deve essere inferiore alla pila.")
		return
	var split := inventory.split_stack(selected_item, amount)
	if split == null:
		_push_status("Divisione della pila non riuscita.")
		return
	selected_item = split
	_push_status("Pila divisa: nuova pila da %d." % amount)
	refresh_view()


func _on_equip_selected() -> void:
	if selected_item == null:
		_push_status("Seleziona un oggetto.")
		return
	var slot_type := _find_compatible_slot_type(selected_item)
	if slot_type.is_empty():
		_push_status("Nessuno slot sbloccato è compatibile con questo oggetto.")
		return
	var target_slot: ItemSlot = equipment_slots[slot_type]
	var item_title := selected_item.get_title()
	if equip_item_into_slot(inventory, target_slot, selected_item, slot_type):
		selected_item = null
		selected_item_button = null
		_push_status(item_title + " equipaggiato nello slot " + _slot_display_name(slot_type) + ".")
	else:
		_push_status("Equipaggiamento non riuscito: l'oggetto precedente è stato conservato.")
	refresh_view()


func equip_item_into_slot(target_inventory: Inventory, target_slot: ItemSlot, item: InventoryItem, expected_slot_type: String) -> bool:
	if not can_equip_item(item, expected_slot_type):
		return false

	var previous_item := target_slot.get_item()
	if previous_item != null:
		if not target_slot.clear():
			return false
		if not target_inventory.add_item(previous_item):
			target_slot.equip(previous_item)
			return false

	if target_slot.equip(item):
		return true

	if previous_item != null:
		target_inventory.remove_item(previous_item)
		target_slot.equip(previous_item)
	return false


func equip_item_into_weapon_slot(target_inventory: Inventory, target_slot: ItemSlot, item: InventoryItem) -> bool:
	return equip_item_into_slot(target_inventory, target_slot, item, "weapon")


func can_equip_item(item: InventoryItem, expected_slot_type: String) -> bool:
	return item != null and not expected_slot_type.is_empty() and str(item.get_property("slot_type", "")) == expected_slot_type


func can_equip_weapon(item: InventoryItem) -> bool:
	return can_equip_item(item, "weapon")


func _on_unequip_weapon() -> void:
	_on_unequip_slot("weapon")


func _on_unequip_slot(slot_type: String) -> void:
	if not equipment_slots.has(slot_type):
		return
	var target_slot: ItemSlot = equipment_slots[slot_type]
	if unequip_item_from_slot(inventory, target_slot):
		_push_status(_slot_display_name(slot_type) + " rimosso e restituito allo zaino.")
	else:
		_push_status("Restituzione non riuscita: l'oggetto è rimasto equipaggiato.")
	refresh_view()


func unequip_item_from_slot(target_inventory: Inventory, target_slot: ItemSlot) -> bool:
	if target_slot == null:
		return false
	var equipped := target_slot.get_item()
	if equipped == null or not target_slot.clear():
		return false
	if target_inventory.add_item(equipped):
		return true
	target_slot.equip(equipped)
	return false


func _find_compatible_slot_type(item: InventoryItem) -> String:
	for slot_type in equipment_slots.keys():
		if can_equip_item(item, str(slot_type)):
			return str(slot_type)
	return ""


func _slot_display_name(slot_type: String) -> String:
	match slot_type:
		"body":
			return "Corpo"
		"legs":
			return "Gambe"
		"feet":
			return "Piedi"
		"head":
			return "Testa"
		"weapon":
			return "Arma"
		"gloves":
			return "Guanti"
		"ring":
			return "Anello"
		"necklace":
			return "Collana"
		_:
			return slot_type.capitalize()


func _refresh_inventory() -> void:
	for child in inventory_list.get_children():
		child.queue_free()

	var items := inventory.get_items()
	if items.is_empty():
		var empty_label := Label.new()
		empty_label.text = "Lo zaino è vuoto."
		empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		inventory_list.add_child(empty_label)
	else:
		for item in items:
			var caption := item.get_title()
			if item.get_max_stack_size() > 1:
				caption += "   × " + str(item.get_stack_size())
			var item_button := Button.new()
			item_button.text = caption
			item_button.custom_minimum_size = Vector2(0, 68)
			item_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			item_button.focus_mode = Control.FOCUS_ALL
			item_button.toggle_mode = true
			item_button.button_pressed = item == selected_item
			item_button.pressed.connect(_on_select_item.bind(item, item_button))
			inventory_list.add_child(item_button)
			if item == selected_item:
				selected_item_button = item_button

	if selected_item != null and not inventory.has_item(selected_item):
		selected_item = null
		selected_item_button = null
	_refresh_details()


func _refresh_details() -> void:
	if selected_item == null:
		details_title.text = "Nessun oggetto selezionato"
		details_description.text = "Scegli un oggetto dall'elenco per visualizzarne le informazioni."
		details_quantity.text = ""
		split_button.disabled = true
		equip_button.disabled = true
		split_amount.editable = false
		split_minus_button.disabled = true
		split_plus_button.disabled = true
		return

	details_title.text = selected_item.get_title()
	details_description.text = str(selected_item.get_property("description", "Nessuna descrizione disponibile."))
	details_quantity.text = "Quantità: %d" % selected_item.get_stack_size()
	var stack_size := selected_item.get_stack_size()
	split_amount.max_value = max(1, stack_size - 1)
	split_amount.value = min(int(split_amount.value), int(split_amount.max_value))
	split_amount.editable = stack_size > 1
	_refresh_split_controls()
	split_button.disabled = stack_size < 2
	equip_button.disabled = _find_compatible_slot_type(selected_item).is_empty()


func _push_status(message: String) -> void:
	if status_view != null:
		status_view.text = message


func _refresh_equipment() -> void:
	for child in equipment_list.get_children():
		child.queue_free()
	if equipment_slots.is_empty():
		var empty_label := Label.new()
		empty_label.text = "Nessuno slot equipaggiamento disponibile."
		equipment_list.add_child(empty_label)
		return

	var slot_types := equipment_slots.keys()
	slot_types.sort()
	for slot_key in slot_types:
		var slot_type := str(slot_key)
		var target_slot: ItemSlot = equipment_slots[slot_key]
		var equipped := target_slot.get_item()

		var panel := PanelContainer.new()
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		equipment_list.add_child(panel)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		panel.add_child(row)

		var details := VBoxContainer.new()
		details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		details.add_theme_constant_override("separation", 4)
		row.add_child(details)

		var title := Label.new()
		title.add_theme_font_size_override("font_size", 18)
		title.text = _slot_display_name(slot_type) + ": " + (equipped.get_title() if equipped != null else "(vuoto)")
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		details.add_child(title)

		var description := Label.new()
		description.text = str(equipped.get_property("description", "Nessuna descrizione disponibile.")) if equipped != null else "Nessun oggetto equipaggiato."
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		details.add_child(description)

		var remove_button := _add_button(row, "Rimuovi", Callable(self, "_on_unequip_slot").bind(slot_type))
		remove_button.custom_minimum_size = Vector2(120, 64)
		remove_button.disabled = equipped == null
