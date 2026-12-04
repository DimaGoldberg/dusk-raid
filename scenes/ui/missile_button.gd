extends Control
## The on-screen missile button. It only draws itself; the game reads taps
## directly so a second finger can fire while the first one steers.

var _count: int = -1
var _ready_share: float = 1.0


## Shows how many missiles are left and how far the launcher has reloaded.
func show_state(count: int, ready_share: float) -> void:
	if count == _count and is_equal_approx(ready_share, _ready_share):
		return
	_count = count
	_ready_share = ready_share
	queue_redraw()


func _draw() -> void:
	var centre: Vector2 = size * 0.5
	var radius: float = minf(size.x, size.y) * 0.5
	var armed: bool = _count > 0
	var accent: Color = UiKit.ACCENT if armed else UiKit.INK_SOFT
	draw_circle(centre, radius, Color(UiKit.PANEL, 0.7))
	draw_arc(centre, radius - 3.0, -PI * 0.5, -PI * 0.5 + TAU * _ready_share, 40, accent, 5.0)
	# A missile silhouette, nose up.
	var icon: Vector2 = centre + Vector2(0, -16)
	draw_colored_polygon(PackedVector2Array([
		icon + Vector2(0, -34), icon + Vector2(9, -13), icon + Vector2(9, 14),
		icon + Vector2(19, 28), icon + Vector2(-19, 28), icon + Vector2(-9, 14), icon + Vector2(-9, -13),
	]), accent)
	var font: Font = get_theme_default_font()
	var text: String = str(maxi(_count, 0))
	var text_size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1.0, 34)
	draw_string(font, Vector2(centre.x - text_size.x * 0.5, centre.y + 52.0), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, 34, UiKit.INK)
