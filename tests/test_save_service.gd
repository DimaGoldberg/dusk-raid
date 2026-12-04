extends "res://tests/test_base.gd"

const SaveServiceScript: GDScript = preload("res://autoload/save_service.gd")
## A separate file, so tests never touch the player's real save.
const TEST_PATH: String = "user://test_save.cfg"


func _make_service() -> Node:
	var service: Node = SaveServiceScript.new()
	service.path = TEST_PATH
	service.load_data()
	return service


func _remove_file() -> void:
	if FileAccess.file_exists(TEST_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))


func test_starts_empty_without_a_file() -> void:
	_remove_file()
	var service: Node = _make_service()
	assert_eq(service.best_score, 0.0, "best distance")
	assert_eq(service.credits, 0, "credits")
	service.free()


func test_best_distance_only_goes_up() -> void:
	_remove_file()
	var service: Node = _make_service()
	assert_true(service.record_run(500.0, 0), "first run should be a best")
	assert_false(service.record_run(300.0, 0), "shorter run should not be a best")
	assert_eq(service.best_score, 500.0, "best after a shorter run")
	assert_true(service.record_run(800.0, 0), "longer run should be a best")
	service.free()
	_remove_file()


func test_orbs_add_up_across_runs() -> void:
	_remove_file()
	var service: Node = _make_service()
	service.record_run(100.0, 7)
	service.record_run(100.0, 5)
	assert_eq(service.credits, 12, "banked credits")
	service.free()
	_remove_file()


func test_progress_survives_a_reload() -> void:
	_remove_file()
	var first: Node = _make_service()
	first.record_run(1234.5, 42)
	first.free()
	var second: Node = _make_service()
	assert_almost_eq(second.best_score, 1234.5, 0.001, "best distance after reload")
	assert_eq(second.credits, 42, "credits after reload")
	second.free()
	_remove_file()
