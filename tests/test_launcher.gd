extends SceneTree

const MAIN_MENU := preload("res://scenes/launcher/main_menu.tscn")
const ModuleCatalog := preload("res://scripts/launcher/module_catalog.gd")

var checks := 0
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var modules := ModuleCatalog.get_modules()
	_expect(modules.size() == 2, "catalog exposes the two planned first modules")
	var inventory_module := ModuleCatalog.get_module("inventory")
	_expect(inventory_module.get("title", "") == "Inventario GLoot", "inventory module can be resolved by id")
	_expect(ResourceLoader.exists(str(inventory_module.get("scene_path", ""))), "inventory module scene is registered and loadable")
	var explosion_module := ModuleCatalog.get_module("explosions")
	_expect(explosion_module.get("title", "") == "Esplosioni e ostacoli", "explosions module can be resolved by id")
	_expect(ResourceLoader.exists(str(explosion_module.get("scene_path", ""))), "explosions module scene is registered and loadable")
	_expect(ModuleCatalog.get_module("missing").is_empty(), "unknown module id returns an empty result")

	var menu := MAIN_MENU.instantiate()
	root.add_child(menu)
	await process_frame
	_expect(menu.get_node_or_null("MainMargin/MainColumn/ModuleList") != null, "launcher builds its module list")
	_expect(menu.get_node_or_null("MainMargin/MainColumn/ModulePanel") != null, "launcher builds its module host panel")

	var inventory_button := menu.find_child("module_inventory_button", true, false) as Button
	_expect(inventory_button != null, "inventory entry is visible in the launcher")
	if inventory_button != null:
		inventory_button.emit_signal("pressed")
		await process_frame
		_expect(menu.selected_module_id == "inventory", "inventory entry opens the correct module panel")
		_expect(menu.module_panel.visible and not menu.module_list.visible, "opening a module switches from menu to module panel")
		_expect(menu.launch_button.visible, "imported inventory module exposes its launch action")
		menu._return_to_menu()
		await process_frame
		_expect(menu.module_list.visible and not menu.module_panel.visible, "back navigation returns to the main menu")

	var explosions_button := menu.find_child("module_explosions_button", true, false) as Button
	_expect(explosions_button != null, "explosions entry is visible in the launcher")
	if explosions_button != null:
		explosions_button.emit_signal("pressed")
		await process_frame
		_expect(menu.selected_module_id == "explosions", "explosions entry opens the correct module panel")
		_expect(menu.launch_button.visible, "imported explosions module exposes its launch action")

	menu.free()
	print("TWO-PL launcher checks: %d, failures: %d" % [checks, failures])
	quit(1 if failures > 0 else 0)


func _expect(condition: bool, description: String) -> void:
	checks += 1
	if condition:
		print("PASS: " + description)
	else:
		failures += 1
		push_error("FAIL: " + description)
