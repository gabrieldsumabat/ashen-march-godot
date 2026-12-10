class_name TestCase
extends RefCounted
## Base for every test file. The runner calls each method named when_..._then_... on a fresh
## instance, so tests never share state.

var failures: Array[String] = []


func expect(condition: bool, message := "expected true") -> void:
	if not condition:
		failures.append(message)


func expect_false(condition: bool, message := "expected false") -> void:
	if condition:
		failures.append(message)


func expect_eq(actual: Variant, expected: Variant, message := "") -> void:
	if typeof(actual) != typeof(expected) or actual != expected:
		failures.append("%s expected <%s> got <%s>" % [message, str(expected), str(actual)])


func expect_ne(actual: Variant, unexpected: Variant, message := "") -> void:
	if typeof(actual) == typeof(unexpected) and actual == unexpected:
		failures.append("%s did not expect <%s>" % [message, str(actual)])


func expect_near(actual: float, expected: float, tolerance: float, message := "") -> void:
	if absf(actual - expected) > tolerance:
		failures.append("%s expected %f ± %f got %f" % [message, expected, tolerance, actual])


func expect_same_ground(actual: Ground, expected: Ground, message := "") -> void:
	var same := actual == expected or (actual != null and expected != null and actual.pos == expected.pos and actual.radius == expected.radius)
	if not same:
		failures.append("%s expected ground <%s> got <%s>" % [message, _ground(expected), _ground(actual)])


static func _ground(g: Ground) -> String:
	return "none" if g == null else "%s reaching %s" % [g.pos, g.radius]


func expect_has(collection: Variant, value: Variant, message := "") -> void:
	if not (value in collection):
		failures.append("%s expected %s to contain <%s>" % [message, str(collection), str(value)])


func expect_lacks(collection: Variant, value: Variant, message := "") -> void:
	if value in collection:
		failures.append("%s expected %s not to contain <%s>" % [message, str(collection), str(value)])
