extends MarginContainer
## Keeps its children clear of notches and system bars on phones.

@export var padding: int = 24


func _ready() -> void:
	get_viewport().size_changed.connect(_apply)
	_apply()


func _apply() -> void:
	var left: float = padding
	var top: float = padding
	var right: float = padding
	var bottom: float = padding
	# Desktop reports the whole screen here, which says nothing about the window.
	if OS.has_feature("mobile"):
		var window_size: Vector2 = DisplayServer.window_get_size()
		var safe: Rect2 = DisplayServer.get_display_safe_area()
		var to_canvas: Vector2 = get_viewport_rect().size / window_size
		left += safe.position.x * to_canvas.x
		top += safe.position.y * to_canvas.y
		right += maxf(window_size.x - safe.end.x, 0.0) * to_canvas.x
		bottom += maxf(window_size.y - safe.end.y, 0.0) * to_canvas.y
	add_theme_constant_override("margin_left", roundi(left))
	add_theme_constant_override("margin_top", roundi(top))
	add_theme_constant_override("margin_right", roundi(right))
	add_theme_constant_override("margin_bottom", roundi(bottom))
