extends SceneTree

const SOURCE_DIR := "res://addons/gloot/addons/gloot"
const SOURCE_LICENSE := "res://addons/gloot/LICENSE"
const TARGET_DIR := "res://addons/gloot_runtime"
const REVISION_MARKER := ".upstream_revision"
const EXPECTED_REVISION := "c687406b7b2b21e8967d60e1dc7303216a5f6fe2"
const TEXT_EXTENSIONS := ["gd", "cfg", "tres", "tscn", "gdshader", "gdshaderinc", "json", "txt", "md", "svg", "xml"]

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(SOURCE_DIR)):
		_fail("GLoot upstream submodule is missing. Run: git submodule update --init experiments/gloot-inventory/addons/gloot")
		return
	if not FileAccess.file_exists(SOURCE_LICENSE):
		_fail("GLoot upstream LICENSE file is missing.")
		return

	var target_absolute := ProjectSettings.globalize_path(TARGET_DIR)
	if DirAccess.dir_exists_absolute(target_absolute):
		var marker_path := TARGET_DIR.path_join(REVISION_MARKER)
		if not FileAccess.file_exists(marker_path):
			_fail("Refusing to overwrite addons/gloot_runtime because it is not marked as a generated GLoot copy.")
			return

	if not _copy_directory(SOURCE_DIR, TARGET_DIR):
		_fail("Could not copy the pinned GLoot addon into addons/gloot_runtime.")
		return
	if DirAccess.copy_absolute(ProjectSettings.globalize_path(SOURCE_LICENSE), ProjectSettings.globalize_path(TARGET_DIR.path_join("LICENSE"))) != OK:
		_fail("Could not copy the upstream MIT license.")
		return

	var marker := FileAccess.open(TARGET_DIR.path_join(REVISION_MARKER), FileAccess.WRITE)
	if marker == null:
		_fail("Could not write the GLoot source revision marker.")
		return
	marker.store_string(EXPECTED_REVISION)
	marker.close()
	print("Prepared GLoot %s in %s" % [EXPECTED_REVISION, TARGET_DIR])
	quit(0)


func _copy_directory(source_path: String, destination_path: String) -> bool:
	var source := DirAccess.open(source_path)
	if source == null:
		return false
	var destination_absolute := ProjectSettings.globalize_path(destination_path)
	if DirAccess.make_dir_recursive_absolute(destination_absolute) != OK and not DirAccess.dir_exists_absolute(destination_absolute):
		return false

	for file_name in source.get_files():
		var source_file := source_path.path_join(file_name)
		var destination_file := destination_path.path_join(file_name)
		var extension := file_name.get_extension().to_lower()
		if TEXT_EXTENSIONS.has(extension):
			var input := FileAccess.open(source_file, FileAccess.READ)
			if input == null:
				return false
			var contents := input.get_as_text()
			input.close()
			contents = contents.replace("res://addons/gloot/", "res://addons/gloot_runtime/")
			var output := FileAccess.open(destination_file, FileAccess.WRITE)
			if output == null:
				return false
			output.store_string(contents)
			output.close()
		elif DirAccess.copy_absolute(ProjectSettings.globalize_path(source_file), ProjectSettings.globalize_path(destination_file)) != OK:
			return false

	for directory_name in source.get_directories():
		if directory_name == ".git":
			continue
		if not _copy_directory(
			source_path.path_join(directory_name),
			destination_path.path_join(directory_name)
		):
			return false
	return true


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
