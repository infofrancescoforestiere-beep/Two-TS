extends Control

const PROTOSET_PATH := "res://data/inventory/two_item_prototypes.json"
const SAVE_PATH := "user://two_inventory_save.json"
const INVENTORY_MENU_SCENE := preload("res://scenes/modules/inventory_menu.tscn")

var protoset: JSON
var inventory: Inventory
var weapon_slot: ItemSlot
var body_slot: ItemSlot
var equipment_slots: Dictionary = {}
var inventory_menu: InventoryMenu
var home_screen: MarginContainer
var open_inventory_button: Button
var status_view: Label
var test_results: Array[String] = []


func _ready() -> void:
	if not _load_protoset():
		return
	_create_live_inventory()
	_build_home_screen()
	_create_inventory_menu()
	_run_regression_checks()
	_refresh_lab_status("Laboratorio inventario pronto.")
	if DisplayServer.get_name() == "headless" and get_tree().current_scene == self:
		call_deferred("_exit_after_headless_checks")


func _load_protoset() -> bool:
	protoset = JSON.new()
	var parse_error := protoset.parse(FileAccess.get_file_as_string(PROTOSET_PATH))
	if parse_error != OK:
		push_error("Impossibile leggere il catalogo oggetti: " + protoset.get_error_message())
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

	body_slot = ItemSlot.new()
	body_slot.name = "BodySlot"
	body_slot.protoset = protoset
	add_child(body_slot)

	equipment_slots = {
		"weapon": weapon_slot,
		"body": body_slot
	}


func _build_home_screen() -> void:
	home_screen = MarginContainer.new()
	home_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	home_screen.add_theme_constant_override("margin_left", 24)
	home_screen.add_theme_constant_override("margin_top", 20)
	home_screen.add_theme_constant_override("margin_right", 24)
	home_screen.add_theme_constant_override("margin_bottom", 20)
	add_child(home_screen)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	home_screen.add_child(column)

	var title := Label.new()
	title.text = "TWO — Laboratorio inventario"
	title.add_theme_font_size_override("font_size", 28)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)

	var introduction := Label.new()
	introduction.text = "Il menu inventario è un componente separato e riutilizzabile. Aprilo per provare zaino ed equipaggiamento; gli strumenti qui sotto servono soltanto a simulare le operazioni del laboratorio."
	introduction.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	introduction.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(introduction)

	open_inventory_button = _add_button(column, "Apri inventario", _open_inventory_menu)
	open_inventory_button.custom_minimum_size = Vector2(0, 72)

	var lab_heading := Label.new()
	lab_heading.text = "Strumenti di prova — non fanno parte del menu finale"
	lab_heading.add_theme_font_size_override("font_size", 19)
	column.add_child(lab_heading)

	var lab_actions := HFlowContainer.new()
	lab_actions.add_theme_constant_override("h_separation", 8)
	lab_actions.add_theme_constant_override("v_separation", 8)
	column.add_child(lab_actions)

	_add_button(lab_actions, "Raccogli 5 pozioni", _on_add_potion)
	_add_button(lab_actions, "Raccogli spada", _on_add_sword)
	_add_button(lab_actions, "Raccogli armatura", _on_add_armor)
	_add_button(lab_actions, "Salva stato", _on_save)
	_add_button(lab_actions, "Carica stato", _on_load)

	var suite_back_button := _add_button(column, "Torna al menu suite", _return_to_launcher)
	suite_back_button.custom_minimum_size = Vector2(0, 58)

	status_view = Label.new()
	status_view.custom_minimum_size = Vector2(0, 36)
	status_view.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_view.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(status_view)


func _create_inventory_menu() -> void:
	inventory_menu = INVENTORY_MENU_SCENE.instantiate() as InventoryMenu
	add_child(inventory_menu)
	inventory_menu.configure_slots(inventory, equipment_slots)
	inventory_menu.close_requested.connect(_on_inventory_menu_closed)
	inventory_menu.hide()


func _add_button(parent: Container, caption: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(0, 64)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_ALL
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


func _open_inventory_menu() -> void:
	home_screen.hide()
	inventory_menu.open_menu()


func _return_to_launcher() -> void:
	get_tree().change_scene_to_file("res://scenes/launcher/main_menu.tscn")


func _on_inventory_menu_closed() -> void:
	home_screen.show()
	open_inventory_button.grab_focus()


func _on_add_potion() -> void:
	var potion := inventory.create_item("consumables_potion")
	if potion == null:
		_refresh_lab_status("Impossibile creare la pozione.")
		return
	var added := inventory.add_item_automerge(potion)
	inventory_menu.refresh_view()
	_refresh_lab_status("Pozione raccolta." if added else "Impossibile aggiungere la pozione.")


func _on_add_sword() -> void:
	var sword := inventory.create_and_add_item("equipment_training_sword")
	inventory_menu.refresh_view()
	_refresh_lab_status("Spada raccolta." if sword != null else "Impossibile aggiungere la spada.")


func _on_add_armor() -> void:
	var armor := inventory.create_and_add_item("equipment_training_armor")
	inventory_menu.refresh_view()
	_refresh_lab_status("Armatura raccolta." if armor != null else "Impossibile aggiungere l'armatura.")


func _on_save() -> void:
	var serialized_slots: Dictionary = {}
	for slot_type in equipment_slots.keys():
		serialized_slots[slot_type] = equipment_slots[slot_type].serialize()
	var save_data := {
		"inventory": inventory.serialize(),
		"equipment_slots": serialized_slots
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		_refresh_lab_status("Salvataggio non riuscito.")
		return
	file.store_string(JSON.stringify(save_data))
	file.close()
	_refresh_lab_status("Stato del laboratorio salvato sul dispositivo.")


func _on_load() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		_refresh_lab_status("Nessun salvataggio trovato.")
		return

	var parser := JSON.new()
	var parse_error := parser.parse(FileAccess.get_file_as_string(SAVE_PATH))
	if parse_error != OK:
		_refresh_lab_status("Il file di salvataggio non è un JSON valido.")
		return
	if typeof(parser.data) != TYPE_DICTIONARY:
		_refresh_lab_status("Il salvataggio non contiene un oggetto JSON valido.")
		return

	var save_data: Dictionary = parser.data
	var inventory_data = save_data.get("inventory", null)
	var slots_data = save_data.get("equipment_slots", {})
	# Accept saves from the earlier single-weapon-slot prototype.
	if typeof(slots_data) != TYPE_DICTIONARY or slots_data.is_empty():
		slots_data = {"weapon": save_data.get("weapon_slot", {})}
	if typeof(inventory_data) != TYPE_DICTIONARY or typeof(slots_data) != TYPE_DICTIONARY:
		_refresh_lab_status("Il salvataggio non contiene i dati richiesti per inventario ed equipaggiamento.")
		return

	var inventory_ok := inventory.deserialize(inventory_data)
	var slots_ok := true
	if inventory_ok:
		protoset = inventory.protoset
		for slot_type in equipment_slots.keys():
			var slot_data = slots_data.get(slot_type, {})
			if typeof(slot_data) != TYPE_DICTIONARY or not restore_item_slot(equipment_slots[slot_type], slot_data, str(slot_type)):
				slots_ok = false

	inventory_menu.refresh_view()
	_refresh_lab_status("Salvataggio caricato." if inventory_ok and slots_ok else "Caricamento incompleto.")

func restore_item_slot(target_slot: ItemSlot, slot_data: Dictionary, expected_slot_type: String) -> bool:
	if target_slot == null or typeof(slot_data) != TYPE_DICTIONARY:
		return false
	if target_slot.get_item() != null:
		target_slot.clear()
	target_slot.protoset = protoset
	if not slot_data.has("item"):
		return true
	if typeof(slot_data["item"]) != TYPE_DICTIONARY:
		return false

	var restored_item := InventoryItem.new()
	if not restored_item.deserialize(slot_data["item"]):
		return false
	# GLoot 3.0.1 deserializes the item's protoset into a new JSON resource.
	# Rebind it to the host protoset before ItemSlot.equip(), which checks
	# protoset object identity rather than equivalent JSON content.
	restored_item.protoset = protoset
	if not inventory_menu.can_equip_item(restored_item, expected_slot_type):
		return false
	return target_slot.equip(restored_item)


func _refresh_lab_status(message: String) -> void:
	if status_view != null:
		status_view.text = message


func _run_regression_checks() -> void:
	test_results.clear()
	var test_inventory := Inventory.new()
	test_inventory.name = "RegressionInventory"
	test_inventory.protoset = protoset
	add_child(test_inventory)

	var potion := test_inventory.create_and_add_item("consumables_potion")
	_check("Creazione pozione", potion != null)
	_check("Prototipo pozione riconosciuto", potion != null and potion.get_title() == "Pozione curativa")
	if potion != null:
		_check("Quantità iniziale 5", potion.get_stack_size() == 5)
		_check("Limite pila 10", potion.get_max_stack_size() == 10)
		var split := test_inventory.split_stack(potion, 2)
		_check("Divisione pila", split != null)
		if split != null:
			_check("Pila originale ridotta a 3", potion.get_stack_size() == 3)
			_check("Nuova pila da 2", split.get_stack_size() == 2)

	var extra_potion := test_inventory.create_item("consumables_potion")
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
	var test_body_slot := ItemSlot.new()
	test_body_slot.name = "RegressionBodySlot"
	test_body_slot.protoset = protoset
	add_child(test_body_slot)
	_check("Slot arma rifiuta la pozione", potion != null and not inventory_menu.can_equip_weapon(potion))

	var sword := test_inventory.create_and_add_item("equipment_training_sword")
	_check("Prototipo arma e slot_type riconosciuti", sword != null and sword.get_title() == "Spada da allenamento" and str(sword.get_property("slot_type", "")) == "weapon")
	var equipped := sword != null and inventory_menu.equip_item_into_weapon_slot(test_inventory, test_slot, sword)
	_check("Equipaggiamento oggetto", equipped)
	_check("Oggetto rimosso dall'inventario", sword != null and not test_inventory.has_item(sword))
	_check("Oggetto presente nello slot", test_slot.get_item() == sword)

	var replacement_sword := test_inventory.create_and_add_item("equipment_training_sword")
	var replaced := replacement_sword != null and inventory_menu.equip_item_into_weapon_slot(test_inventory, test_slot, replacement_sword)
	_check("Sostituzione arma senza perdere quella precedente", replaced and test_inventory.has_item(sword) and test_slot.get_item() == replacement_sword)

	var slot_snapshot := test_slot.serialize()
	var round_trip_slot := ItemSlot.new()
	round_trip_slot.name = "RoundTripWeaponSlot"
	round_trip_slot.protoset = protoset
	add_child(round_trip_slot)
	var slot_round_trip_ok := restore_item_slot(round_trip_slot, slot_snapshot, "weapon")
	var restored_weapon := round_trip_slot.get_item()
	_check("Deserializzazione effettiva dello slot arma", slot_round_trip_ok)
	_check("Ripristino dell'identità dell'arma equipaggiata", restored_weapon != null and restored_weapon.get_title() == replacement_sword.get_title())
	round_trip_slot.free()

	var unequipped := test_slot.clear()
	_check("Rimozione dallo slot", unequipped)
	_check("Oggetto liberato dallo slot", replacement_sword != null and replacement_sword.get_inventory() == null)


	var returned_to_test_inventory := test_inventory.add_item(replacement_sword)
	_check("Arma di prova nuovamente disponibile nello zaino", returned_to_test_inventory)

	var ui_menu := INVENTORY_MENU_SCENE.instantiate() as InventoryMenu
	add_child(ui_menu)
	ui_menu.configure_slots(test_inventory, {"weapon": test_slot, "body": test_body_slot})
	ui_menu.open_menu()
	_check("Apertura del menu inventario", ui_menu.visible)
	_check("Menu con sezioni Zaino ed Equipaggiamento", ui_menu.tabs.get_tab_count() == 2)

	ui_menu._switch_tab(1)
	_check("Navigazione alla sezione Equipaggiamento", ui_menu.tabs.current_tab == 1)
	ui_menu._switch_tab(0)
	_check("Ritorno alla sezione Zaino", ui_menu.tabs.current_tab == 0)

	var ui_stack_item: InventoryItem = null
	for candidate in test_inventory.get_items():
		if candidate.get_stack_size() > 1:
			ui_stack_item = candidate
			break
	var ui_stack_selection := Button.new()
	ui_stack_selection.toggle_mode = true
	if ui_stack_item != null:
		ui_menu._on_select_item(ui_stack_item, ui_stack_selection)
	_check("Selezione oggetto e visualizzazione dettagli", ui_stack_item != null and ui_menu.details_title.text == ui_stack_item.get_title())
	var item_count_before_ui_split := test_inventory.get_item_count()
	if ui_stack_item != null:
		ui_menu._on_split_selected()
	var ui_split_item := ui_menu.selected_item
	_check("Divisione pila tramite il menu", ui_stack_item != null and test_inventory.get_item_count() == item_count_before_ui_split + 1 and ui_split_item != null and test_inventory.has_item(ui_split_item))
	ui_stack_selection.free()

	var ui_weapon_selection := Button.new()
	ui_weapon_selection.toggle_mode = true
	ui_menu._on_select_item(replacement_sword, ui_weapon_selection)
	ui_menu._on_equip_selected()
	_check("Equipaggiamento tramite il menu", test_slot.get_item() == replacement_sword and not test_inventory.has_item(replacement_sword))
	ui_menu._on_unequip_weapon()
	_check("Rimozione arma tramite il menu", test_slot.get_item() == null and test_inventory.has_item(replacement_sword))
	ui_weapon_selection.free()

	var armor := test_inventory.create_and_add_item("equipment_training_armor")
	_check("Prototipo armatura e slot corpo riconosciuti", armor != null and armor.get_title() == "Armatura da allenamento" and str(armor.get_property("slot_type", "")) == "body")
	var ui_armor_selection := Button.new()
	ui_armor_selection.toggle_mode = true
	if armor != null:
		ui_menu._on_select_item(armor, ui_armor_selection)
		ui_menu._on_equip_selected()
	var body_equipped := armor != null and test_body_slot.get_item() == armor and not test_inventory.has_item(armor)
	_check("Il menu indirizza l'armatura allo slot corpo", body_equipped)
	_check("Lo slot corpo rifiuta un'arma", not ui_menu.can_equip_item(replacement_sword, "body"))
	var body_snapshot := test_body_slot.serialize()
	var round_trip_body_slot := ItemSlot.new()
	round_trip_body_slot.name = "RoundTripBodySlot"
	round_trip_body_slot.protoset = protoset
	var body_round_trip_ok := restore_item_slot(round_trip_body_slot, body_snapshot, "body")
	var restored_armor := round_trip_body_slot.get_item()
	_check("Ripristino dell'armatura nello slot corpo", body_round_trip_ok and restored_armor != null and restored_armor.get_title() == "Armatura da allenamento")
	round_trip_body_slot.free()
	var body_unequipped := ui_menu.unequip_item_from_slot(test_inventory, test_body_slot)
	_check("Rimozione dallo slot corpo", body_unequipped and test_body_slot.get_item() == null and test_inventory.has_item(armor))
	ui_armor_selection.free()

	ui_menu.close_menu()
	_check("Chiusura del menu inventario", not ui_menu.visible)
	ui_menu.free()

	print("=== TWO / GLoot regression checks ===")
	for result in test_results:
		print(result)
	print("=== End GLoot regression checks ===")

	test_body_slot.free()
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
		push_warning("Test fallito: " + description)
