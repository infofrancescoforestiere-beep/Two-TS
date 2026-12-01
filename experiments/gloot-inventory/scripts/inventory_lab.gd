extends Control

const PROTOSET_PATH := "res://data/two_item_prototypes.json"
const SAVE_PATH := "user://two_inventory_save.json"

var protoset: JSON
var inventory: Inventory
var weapon_slot: ItemSlot
var inventory_view: RichTextLabel
var status_view: Label
var test_results: Array[String] = []


func _ready() -> void:
	_build_interface()
	if not _load_protoset():
		return
	_run_regression_checks()
	_create_live_inventory()
	_refresh_inventory()
	if DisplayServer.get_name() == "headless":
		call_deferred("_exit_after_headless_checks")


func _build_interface() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)

	var title := Label.new()
	title.text = "TWO — Laboratorio inventario GLoot 3.0.1"
	title.add_theme_font_size_override("font_size", 26)
	column.add_child(title)

	var intro := Label.new()
	intro.text = "Scenario di prova ispirato al tutorial: raccolta, pile, equipaggiamento e salvataggio."
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(intro)

	var actions := HFlowContainer.new()
	actions.add_theme_constant_override("h_separation", 8)
	actions.add_theme_constant_override("v_separation", 8)
	column.add_child(actions)

	_add_button(actions, "Raccogli 5 pozioni", _on_add_potion)
	_add_button(actions, "Dividi pila (2)", _on_split_potion)
	_add_button(actions, "Raccogli spada", _on_add_sword)
	_add_button(actions, "Equipaggia spada", _on_equip_sword)
	_add_button(actions, "Rimuovi spada", _on_unequip_sword)
	_add_button(actions, "Salva", _on_save)
	_add_button(actions, "Carica", _on_load)

	var inventory_title := Label.new()
	inventory_title.text = "Inventario del giocatore"
	inventory_title.add_theme_font_size_override("font_size", 18)
	column.add_child(inventory_title)

	inventory_view = RichTextLabel.new()
	inventory_view.fit_content = true
	inventory_view.scroll_active = false
	inventory_view.custom_minimum_size = Vector2(0, 130)
	column.add_child(inventory_view)

	status_view = Label.new()
	status_view.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(status_view)


func _add_button(parent: Container, caption: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.pressed.connect(callback)
	parent.add_child(button)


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

	var sword := test_inventory.create_and_add_item("equipment/training_sword")
	var test_slot := ItemSlot.new()
	test_slot.name = "RegressionWeaponSlot"
	test_slot.protoset = protoset
	add_child(test_slot)
	var equipped := sword != null and test_slot.equip(sword)
	_check("Equipaggiamento oggetto", equipped)
	_check("Oggetto rimosso dall'inventario", sword != null and not test_inventory.has_item(sword))
	_check("Oggetto presente nello slot", test_slot.get_item() == sword)
	var unequipped := test_slot.clear()
	_check("Rimozione dallo slot", unequipped)
	_check("Oggetto liberato dallo slot", sword != null and sword.get_inventory() == null)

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


func _on_add_potion() -> void:
	var potion := inventory.create_item("consumables/potion")
	var added := inventory.add_item_automerge(potion)
	_push_status("Pozione raccolta." if added else "Impossibile aggiungere la pozione.")
	_refresh_inventory()


func _on_split_potion() -> void:
	var potion := _find_item_by_title("Pozione curativa")
	if potion == null or potion.get_stack_size() < 2:
		_push_status("Non c'è una pila di pozioni sufficiente da dividere.")
		return
	var split := inventory.split_stack(potion, 2)
	_push_status("Pila divisa." if split != null else "Divisione non riuscita.")
	_refresh_inventory()


func _on_add_sword() -> void:
	var sword := inventory.create_and_add_item("equipment/training_sword")
	_push_status("Spada raccolta." if sword != null else "Impossibile aggiungere la spada.")
	_refresh_inventory()


func _on_equip_sword() -> void:
	var sword := _find_item_by_title("Spada da allenamento")
	if sword == null:
		_push_status("Nessuna spada disponibile nell'inventario.")
		return
	var equipped := weapon_slot.equip(sword)
	_push_status("Spada equipaggiata." if equipped else "Equipaggiamento non riuscito.")
	_refresh_inventory()


func _on_unequip_sword() -> void:
	var sword := weapon_slot.get_item()
	if sword == null:
		_push_status("Lo slot arma è già vuoto.")
		return
	if weapon_slot.clear():
		var returned := inventory.add_item(sword)
		_push_status("Spada rimossa e restituita." if returned else "Slot liberato, ma inventario pieno.")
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
	_push_status("Inventario e slot salvati in " + SAVE_PATH)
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
	var save_data: Dictionary = parser.data
	var inventory_ok := inventory.deserialize(save_data.get("inventory", {}))
	var slot_ok := weapon_slot.deserialize(save_data.get("weapon_slot", {}))
	_push_status("Salvataggio caricato." if inventory_ok and slot_ok else "Caricamento incompleto.")
	_refresh_inventory()


func _find_item_by_title(item_title: String) -> InventoryItem:
	for item in inventory.get_items():
		if item.get_title() == item_title:
			return item
	return null


func _refresh_inventory() -> void:
	if inventory == null or inventory_view == null:
		return
	var lines: Array[String] = []
	for item in inventory.get_items():
		lines.append("• %s × %d" % [item.get_title(), item.get_stack_size()])
	if lines.is_empty():
		lines.append("(vuoto)")
	var equipped := weapon_slot.get_item()
	lines.append("")
	lines.append("Slot arma: " + (equipped.get_title() if equipped != null else "(vuoto)"))
	inventory_view.text = "\n".join(lines)


func _push_status(message: String) -> void:
	if status_view != null:
		status_view.text = message
