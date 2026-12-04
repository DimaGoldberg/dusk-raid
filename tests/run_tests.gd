extends SceneTree
## Headless test runner:
##   godot --headless --path . -s res://tests/run_tests.gd
## Runs every test_* method of every res://tests/test_*.gd and exits non-zero
## if anything fails.

const TEST_DIR: String = "res://tests"


## Tests run on the first frame rather than in _init, because scripts that
## mention an autoload (SaveService, GameState...) only compile once the
## autoloads exist.
func _process(_delta: float) -> bool:
	var checks: int = 0
	var failed: int = 0
	for file: String in DirAccess.get_files_at(TEST_DIR):
		if not file.begins_with("test_") or not file.ends_with(".gd") or file == "test_base.gd":
			continue
		var script: GDScript = load(TEST_DIR.path_join(file))
		if script == null or not script.can_instantiate():
			print("FAIL  %s could not be loaded" % file)
			failed += 1
			continue
		for method: Dictionary in script.get_script_method_list():
			var method_name: String = method["name"]
			if not method_name.begins_with("test_"):
				continue
			var test: RefCounted = script.new()
			test.call(method_name)
			checks += test.checks
			# A test that stops on a script error never reaches its checks.
			if test.checks == 0:
				test.failures.append("made no checks (did it stop on an error?)")
			if test.failures.is_empty():
				print("ok    %s.%s" % [file, method_name])
			else:
				failed += 1
				print("FAIL  %s.%s" % [file, method_name])
				for failure: String in test.failures:
					print("        %s" % failure)
	print("%d checks, %d failed tests" % [checks, failed])
	quit(1 if failed > 0 else 0)
	return true
