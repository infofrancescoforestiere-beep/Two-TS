extends RefCounted
class_name TWOPlModuleCatalog

const MODULES: Array[Dictionary] = [
	{
		"id": "inventory",
		"title": "Inventario GLoot",
		"description": "Zaino, stack, equipaggiamento dinamico, rimozione e salvataggio.",
		"status": "Porting nella suite in corso",
		"source": "Componente validato nel laboratorio e archiviato in Archivio-game."
	},
	{
		"id": "explosions",
		"title": "Esplosioni e ostacoli",
		"description": "Raggio cardinale/diagonale, muri, danno, immunità, oggetti distruttibili e catene.",
		"status": "Porting nella suite in corso",
		"source": "Componente validato nel laboratorio e archiviato in Archivio-game."
	}
]


static func get_modules() -> Array[Dictionary]:
	return MODULES.duplicate(true)


static func get_module(module_id: String) -> Dictionary:
	for module_data in MODULES:
		if str(module_data.get("id", "")) == module_id:
			return module_data.duplicate(true)
	return {}
