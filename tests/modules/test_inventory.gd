extends SceneTree

const INVENTORY_LAB := preload("res://scenes/modules/inventory_lab.tscn")

var checks := 0
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var lab := INVENTORY_LAB.instantiate()
	root.add_child(lab)
	await process_frame

	var results: Array = lab.get("test_results")
	_expect(results.size() == 37, "inventory lab exposes all 37 regression checks")
	var failed_results: Array[String] = []
	for result in results:
		if str(result).begins_with("[FAIL]"):
			failed_results.append(str(result))
	_expect(failed_results.is_empty(), "all inventory assertions pass")
	if not failed_results.is_empty():
		for failure in failed_results:
			push_error(failure)

	lab.queue_free()
	await process_frame
	await process_frame
	print("TWO-PL inventory runner checks: %d, failures: %d" % [checks, failures])
	quit(1 if failures > 0 else 0)


func _expect(condition: bool, description: String) -> void:
	checks += 1
	if condition:
		print("PASS: " + description)
	else:
		failures += 1
		push_error("FAIL: " + description)
