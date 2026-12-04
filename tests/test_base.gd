extends RefCounted
## Minimal test base for the headless runner (tests/run_tests.gd). The assert
## names match GUT's, so a test file moves to GUT by changing its extends line.

var checks: int = 0
var failures: Array[String] = []


func assert_true(condition: bool, text: String = "") -> void:
	checks += 1
	if not condition:
		failures.append(text if text != "" else "expected true")


func assert_false(condition: bool, text: String = "") -> void:
	assert_true(not condition, text if text != "" else "expected false")


func assert_eq(got: Variant, expected: Variant, text: String = "") -> void:
	assert_true(got == expected, "%s: got %s, expected %s" % [text, got, expected])


func assert_gt(got: float, limit: float, text: String = "") -> void:
	assert_true(got > limit, "%s: got %s, expected more than %s" % [text, got, limit])


func assert_lt(got: float, limit: float, text: String = "") -> void:
	assert_true(got < limit, "%s: got %s, expected less than %s" % [text, got, limit])


func assert_almost_eq(got: float, expected: float, tolerance: float, text: String = "") -> void:
	assert_true(absf(got - expected) <= tolerance,
			"%s: got %s, expected %s within %s" % [text, got, expected, tolerance])
