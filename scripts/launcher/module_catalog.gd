extends RefCounted
class_name TWOPlModuleCatalog

const MODULES: Array[Dictionary] = [
	{
		"id": "inventory",
		"title": "Inventario GLoot",
		"description": "Zaino, stack, equipaggiamento dinamico, rimozione e salvataggio.",
		"status": "Modulo importato — collaudo automatico in corso",
		"source": "GLoot 3.0.1 MIT, fissato al commit c687406b7b2b21e8967d60e1dc7303216a5f6fe2.",
		"scene_path": "res://scenes/modules/inventory_lab.tscn"
	},
	{
		"id": "explosions",
		"title": "Esplosioni e ostacoli",
		"description": "Raggio cardinale/diagonale, muri, danno, immunità, oggetti distruttibili e catene.",
		"status": "Modulo importato — test automatici superati",
		"source": "Prototipo trasferito dal branch validato e archiviato in Archivio-game.",
		"scene_path": "res://scenes/modules/explosions_lab.tscn"
	}
]


static func get_modules() -> Array[Dictionary]:
	return MODULES.duplicate(true)


static func get_module(module_id: String) -> Dictionary:
	for module_data in MODULES:
		if str(module_data.get("id", "")) == module_id:
			return module_data.duplicate(true)
	return {}
