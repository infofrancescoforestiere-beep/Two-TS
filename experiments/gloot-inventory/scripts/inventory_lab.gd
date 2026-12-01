extends Control

const PROTOSET_PATH := "res://data/two_item_prototypes.json"
const SAVE_PATH := "user://two_inventory_save.json"

var protoset: JSON
var inventory: Inventory
var weapon_slot: ItemSlot
var menu_root: MarginContainer
var home_screen: CenterContainer
var home_open_button: Button
var close_button: Button
var tabs: TabContainer
var tab_nav_buttons: Array[Button] = []
var inventory_list: VBoxContainer
var details_title: Label
var details_description: Label
var details_quantity: Label
var split_button: Button
var split_minus_button: Button
var split_plus_button: Button
var equip_button: Button
var equipment_label: Label
var equipment_description: Label
var unequip_button: Button
var status_view: Label
var selected_item: InventoryItem
var selected_item_button: Button
var split_amount: SpinBox
var test_results: Array[String] = []


func _ready() -> void:
	if not _load_protoset():
		return
	_create_live_inventory()
	_build_interface()
	_run_regression_checks()
	_refresh_inventory()
	if DisplayServer.get_name() == "headless":
		call_deferred("_exit_after_headless_checks")


func _build_interface() -> void:
	home_screen = CenterContainer.new()
	home_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(home_screen)

	var home_panel := VBoxContainer.new()
	home_panel.custom_minimum_size = Vector2(280, 0)
	home_panel.add_theme_constant_override("separation", 12)
	home_screen.add_child(home_panel)

	var home_title := Label.new()
	home_title.text = "TWO — Laboratorio inventario"
	home_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	home_title.add_theme_font_size_override("font_size", 26)
	home_panel.add_child(home_title)

	var home_hint := Label.new()
	home_hint.text = "Menu inventario di prova. Premi il pulsante per aprirlo; Esc / Indietro lo chiude quando è aperto."
	home_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	home_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	home_panel.add_child(home_hint)

	home_open_button = _add_button(home_panel, "Apri inventario", _open_inventory_menu)
	home_open_button.custom_minimum_size = Vector2(0, 68)

	menu_root = MarginContainer.new()
	menu_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_root.add_theme_constant_override("margin_left", 18)
	menu_root.add_theme_constant_override("margin_top", 14)
	menu_root.add_theme_constant_override("margin_right", 18)
	menu_root.add_theme_constant_override("margin_bottom", 14)
	add_child(menu_root)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	menu_root.add_child(column)

	var header := HBoxContainer.new()
	column.add_child(header)

	var title := Label.new()
	title.text = "TWO — Inventario"
	title.add_theme_font_size_override("font_size", 28)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var platform_hint := Label.new()
	platform_hint.text = "Touch • Mouse • Tastiera • Controller"
	platform_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	platform_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	platform_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	header.add_child(platform_hint)

	close_button = _add_button(header, "Chiudi", _close_inventory_menu)
	close_button.custom_minimum_size = Vector2(120, 64)

	var help := Label.new()
	help.text = "Seleziona gli oggetti per consultarli e usare le azioni disponibili. Su PC usa Tab/frecce/Invio o il controller; su Android tocca i controlli."
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(help)

	var navigation := HBoxContainer.new()
	navigation.add_theme_constant_override("separation", 6)
	column.add_child(navigation)
	var navigation_labels := ["Zaino", "Equipaggiamento", "Raccolta", "Salvataggio"]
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
	_build_pickup_tab()
	_build_save_tab()

	status_view = Label.new()
	status_view.custom_minimum_size = Vector2(0, 30)
	status_view.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_view.text = "Inventario pronto."
	column.add_child(status_view)

	tabs.current_tab = 0
	tabs.tab_changed.connect(_on_tab_changed)
	_refresh_tab_navigation()
	menu_root.hide()
	home_screen.show()
	home_open_button.grab_focus()


func _switch_tab(index: int) -> void:
	tabs.current_tab = index
	_refresh_tab_navigation()


func _on_tab_changed(index: int) -> void:
	_refresh_tab_navigation()


func _refresh_tab_navigation() -> void:
	for index in range(tab_nav_buttons.size()):
		tab_nav_buttons[index].button_pressed = index == tabs.current_tab


func _open_inventory_menu() -> void:
	home_screen.hide()
	menu_root.show()
	tabs.current_tab = 0
	close_button.grab_focus()


func _close_inventory_menu() -> void:
	menu_root.hide()
	home_screen.show()
	home_open_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and menu_root.visible:
		_close_inventory_menu()
		get_viewport().set_input_as_handled()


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

	equipment_label = Label.new()
	equipment_label.text = "Slot arma: (vuoto)"
	equipment_label.add_theme_font_size_override("font_size", 18)
	page.add_child(equipment_label)

	equipment_description = Label.new()
	equipment_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(equipment_description)

	unequip_button = _add_button(page, "Rimuovi arma e riportala nello zaino", _on_unequip_sword)
	unequip_button.custom_minimum_size = Vector2(0, 64)
	unequip_button.disabled = true


func _build_pickup_tab() -> void:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 12)
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_child(page)
	tabs.set_tab_title(tabs.get_tab_count() - 1, "Raccolta")

	var heading := Label.new()
	heading.text = "Oggetti di prova"
	heading.add_theme_font_size_override("font_size", 22)
	page.add_child(heading)

	var explanation := Label.new()
	explanation.text = "Questi pulsanti simulano la raccolta durante una run. Le pozioni possono formare pile; la spada può essere equipaggiata nello slot arma."
	explanation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(explanation)

	_add_button(page, "Raccogli 5 pozioni curative", _on_add_potion)
	_add_button(page, "Raccogli spada da allenamento", _on_add_sword)


func _build_save_tab() -> void:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 12)
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_child(page)
	tabs.set_tab_title(tabs.get_tab_count() - 1, "Salvataggio")

	var heading := Label.new()
	heading.text = "Salvataggio locale"
	heading.add_theme_font_size_override("font_size", 22)
	page.add_child(heading)

	var explanation := Label.new()
	explanation.text = "Salva o ripristina lo zaino e lo slot arma sul dispositivo. Il file di prova è separato dai dati del gioco ufficiale."
	explanation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(explanation)

	_add_button(page, "Salva inventario", _on_save)
	_add_button(page, "Carica inventario", _on_load)


func _add_button(parent: Container, caption: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(0, 64)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_ALL
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


func _load_protoset() -> bool:
	protoset = JSON.new()
	var parse_error := protoset.parse(FileAccess.get_file_as_string(PROTOSET_PATH))
	if parse_error != OK:
		_push_status("ERRORE: impossibile leggere il catalogo oggetti: " + protoset.get_error_message())
		return false
	return true


func _create_live_inventory() -> void:
	inventory = Inventory.new()
	inventory.name = "PlayerInventory"
	inventory.protoset = protoset
	add_child(inventory)

	weapon_slot = ItemSlot.new()
	weapon_slot.name = "WeaponSlot"
	weapon_slot.protoset = protoset
	add_child(weapon_slot)


func _run_regression_checks() -> void:
	test_results.clear()
	var test_inventory := Inventory.new()
	test_inventory.name = "RegressionInventory"
	test_inventory.protoset = protoset
	add_child(test_inventory)

	var potion := test_inventory.create_and_add_item("consumables/potion")
	_check("Creazione pozione", potion != null)
	if potion != null:
		_check("Quantità iniziale 5", potion.get_stack_size() == 5)
		_check("Limite pila 10", potion.get_max_stack_size() == 10)
		var split := test_inventory.split_stack(potion, 2)
		_check("Divisione pila", split != null)
		if split != null:
			_check("Pila originale ridotta a 3", potion.get_stack_size() == 3)
			_check("Nuova pila da 2", split.get_stack_size() == 2)

	var extra_potion := test_inventory.create_item("consumables/potion")
	var merge_ok := test_inventory.add_item_automerge(extra_potion)
	_check("Fusione automatica delle pile", merge_ok)
	var potion_total := 0
	for stack in test_inventory.get_items():
		if stack.get_title() == "Pozione curativa":
			potion_total += stack.get_stack_size()
	_check("Quantità conservata dopo la fusione", potion_total == 10)

	var serialized_text := JSON.stringify(test_inventory.serialize())
	var parsed_save := JSON.new()
	var parse_result := parsed_save.parse(serialized_text)
	_check("Serializzazione JSON", parse_result == OK)

	var restored := Inventory.new()
	restored.name = "RestoredInventory"
	add_child(restored)
	var restored_ok := false
	if parse_result == OK:
		restored_ok = restored.deserialize(parsed_save.data)
	_check("Ripristino inventario", restored_ok)
	_check("Ripristino delle pile", restored.get_item_count() == test_inventory.get_item_count())

	var test_slot := ItemSlot.new()
	test_slot.name = "RegressionWeaponSlot"
	test_slot.protoset = protoset
	add_child(test_slot)
	_check("Slot arma rifiuta la pozione", potion != null and not _can_equip_weapon(potion))
	var sword := test_inventory.create_and_add_item("equipment/training_sword")
	var equipped := sword != null and _equip_item_in_weapon_slot(test_inventory, test_slot, sword)
	_check("Equipaggiamento oggetto", equipped)
	_check("Oggetto rimosso dall'inventario", sword != null and not test_inventory.has_item(sword))
	_check("Oggetto presente nello slot", test_slot.get_item() == sword)
	var replacement_sword := test_inventory.create_and_add_item("equipment/training_sword")
	var replaced := replacement_sword != null and _equip_item_in_weapon_slot(test_inventory, test_slot, replacement_sword)
	_check("Sostituzione arma senza perdere quella precedente", replaced and test_inventory.has_item(sword) and test_slot.get_item() == replacement_sword)
	var slot_snapshot := test_slot.serialize()
	var slot_round_trip_ok := false
	if slot_snapshot.has("item"):
		var slot_item_copy := InventoryItem.new()
		slot_round_trip_ok = slot_item_copy.deserialize(slot_snapshot["item"])
		if slot_round_trip_ok:
			slot_item_copy.protoset = protoset
			var round_trip_slot := ItemSlot.new()
			round_trip_slot.protoset = protoset
			add_child(round_trip_slot)
			slot_round_trip_ok = round_trip_slot.equip(slot_item_copy)
			round_trip_slot.free()
	_check("Salvataggio e ripristino dello slot arma", slot_round_trip_ok)
	var unequipped := test_slot.clear()
	_check("Rimozione dallo slot", unequipped)
	_check("Oggetto liberato dallo slot", replacement_sword != null and replacement_sword.get_inventory() == null)

	print("=== TWO / GLoot regression checks ===")
	for result in test_results:
		print(result)
	print("=== End GLoot regression checks ===")

	test_slot.free()
	restored.free()
	test_inventory.free()


func _exit_after_headless_checks() -> void:
	var has_failures := false
	for result in test_results:
		if result.begins_with("[FAIL]"):
			has_failures = true
			break
	get_tree().quit(1 if has_failures else 0)


func _check(description: String, passed: bool) -> void:
	var line := ("[PASS] " if passed else "[FAIL] ") + description
	test_results.append(line)
	if not passed:
		_push_status("Test fallito: " + description)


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
	if not is_instance_valid(selected_item):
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
	else:
		selected_item = split
		_push_status("Pila divisa: selezionata la nuova pila da %d." % amount)
	_refresh_inventory()


func _on_equip_selected() -> void:
	if selected_item == null:
		_push_status("Seleziona prima un oggetto.")
		return
	if not _can_equip_weapon(selected_item):
		_push_status("Solo gli oggetti compatibili con lo slot arma possono essere equipaggiati.")
		return
	var item_title := selected_item.get_title()
	if _equip_item_in_weapon_slot(inventory, weapon_slot, selected_item):
		selected_item = null
		selected_item_button = null
		_push_status(item_title + " equipaggiato nello slot arma.")
	else:
		_push_status("Equipaggiamento non riuscito: l'arma precedente è stata conservata.")
	_refresh_inventory()


func _equip_item_in_weapon_slot(target_inventory: Inventory, target_slot: ItemSlot, item: InventoryItem) -> bool:
	if not _can_equip_weapon(item):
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


func _on_add_potion() -> void:
	var potion := inventory.create_item("consumables/potion")
	if potion == null:
		_push_status("Impossibile creare la pozione.")
		return
	var added := inventory.add_item_automerge(potion)
	_push_status("Pozione raccolta." if added else "Impossibile aggiungere la pozione.")
	_refresh_inventory()


func _on_add_sword() -> void:
	var sword := inventory.create_and_add_item("equipment/training_sword")
	_push_status("Spada raccolta." if sword != null else "Impossibile aggiungere la spada.")
	_refresh_inventory()


func _on_unequip_sword() -> void:
	var sword := weapon_slot.get_item()
	if sword == null:
		_push_status("Lo slot arma è già vuoto.")
		return
	if weapon_slot.clear():
		var returned := inventory.add_item(sword)
		if returned:
			_push_status("Spada rimossa e restituita allo zaino.")
		else:
			weapon_slot.equip(sword)
			_push_status("Restituzione non riuscita: la spada è rimasta equipaggiata.")
	else:
		_push_status("Impossibile liberare lo slot.")
	_refresh_inventory()


func _on_save() -> void:
	var save_data := {
		"inventory": inventory.serialize(),
		"weapon_slot": weapon_slot.serialize()
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		_push_status("Salvataggio non riuscito.")
		return
	file.store_string(JSON.stringify(save_data))
	file.close()
	_push_status("Zaino e slot arma salvati sul dispositivo.")
	_refresh_inventory()


func _on_load() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		_push_status("Nessun salvataggio trovato.")
		return
	var parser := JSON.new()
	var parse_error := parser.parse(FileAccess.get_file_as_string(SAVE_PATH))
	if parse_error != OK:
		_push_status("Il file di salvataggio non è un JSON valido.")
		return
	if typeof(parser.data) != TYPE_DICTIONARY:
		_push_status("Il salvataggio non contiene un oggetto JSON valido.")
		return
	var save_data: Dictionary = parser.data
	var inventory_data = save_data.get("inventory", null)
	var slot_data = save_data.get("weapon_slot", {})
	if typeof(inventory_data) != TYPE_DICTIONARY or typeof(slot_data) != TYPE_DICTIONARY:
		_push_status("Il salvataggio non contiene i dati richiesti per inventario ed equipaggiamento.")
		return

	var inventory_ok := inventory.deserialize(inventory_data)
	var slot_ok := false
	if inventory_ok:
		protoset = inventory.protoset
		weapon_slot.clear()
		weapon_slot.protoset = protoset
		if slot_data.has("item"):
			if typeof(slot_data["item"]) == TYPE_DICTIONARY:
				var restored_slot_item := InventoryItem.new()
				slot_ok = restored_slot_item.deserialize(slot_data["item"])
				if slot_ok and _can_equip_weapon(restored_slot_item):
					restored_slot_item.protoset = protoset
					slot_ok = weapon_slot.equip(restored_slot_item)
				else:
					slot_ok = false
		else:
			slot_ok = true
	selected_item = null
	_push_status("Salvataggio caricato." if inventory_ok and slot_ok else "Caricamento incompleto.")
	_refresh_inventory()


func _refresh_inventory() -> void:
	if inventory_list == null:
		return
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
	_refresh_equipment()


func _refresh_details() -> void:
	if details_title == null:
		return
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
	equip_button.disabled = not _can_equip_weapon(selected_item)


func _can_equip_weapon(item: InventoryItem) -> bool:
	return item != null and str(item.get_property("slot_type", "")) == "weapon"


func _refresh_equipment() -> void:
	if equipment_label == null:
		return
	var equipped := weapon_slot.get_item()
	if equipped == null:
		equipment_label.text = "Slot arma: (vuoto)"
		equipment_description.text = "Nessuna arma equipaggiata."
		unequip_button.disabled = true
		return
	equipment_label.text = "Slot arma: " + equipped.get_title()
	equipment_description.text = str(equipped.get_property("description", "Nessuna descrizione disponibile."))
	unequip_button.disabled = false


func _push_status(message: String) -> void:
	if status_view != null:
		status_view.text = message
	elif not message.is_empty():
		push_warning(message)
