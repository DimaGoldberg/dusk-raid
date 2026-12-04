class_name GlowLayer
extends Node2D
## Soft additive light for everything that should glow: exhausts, shots,
## explosions, pickups. Anything may call GlowLayer.light() while the game
## updates; the spots are drawn once and forgotten at the start of the next
## frame.

static var _current: GlowLayer
static var _spot_texture: GradientTexture2D

var _positions: PackedVector2Array = PackedVector2Array()
var _radii: PackedFloat32Array = PackedFloat32Array()
var _colors: PackedColorArray = PackedColorArray()


func _init() -> void:
	material = additive_material()


func _enter_tree() -> void:
	_current = self


func _exit_tree() -> void:
	if _current == self:
		_current = null


## Adds a glowing spot for this frame. Does nothing when no layer is on
## screen, which is the case in unit tests.
static func light(at: Vector2, radius: float, color: Color) -> void:
	if _current == null:
		return
	_current._positions.append(at)
	_current._radii.append(radius)
	_current._colors.append(color)


## Forgets last frame's spots. Call before anything adds new ones.
func begin_frame() -> void:
	_positions.clear()
	_radii.clear()
	_colors.clear()
	queue_redraw()


## A soft round spot: bright in the middle, fading to nothing at the edge.
static func spot_texture() -> GradientTexture2D:
	if _spot_texture == null:
		var gradient: Gradient = Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
		gradient.colors = PackedColorArray([
			Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.14), Color(1, 1, 1, 0),
		])
		_spot_texture = GradientTexture2D.new()
		_spot_texture.gradient = gradient
		_spot_texture.fill = GradientTexture2D.FILL_RADIAL
		_spot_texture.fill_from = Vector2(0.5, 0.5)
		_spot_texture.fill_to = Vector2(1.0, 0.5)
		_spot_texture.width = 64
		_spot_texture.height = 64
	return _spot_texture


static func additive_material() -> CanvasItemMaterial:
	var blend: CanvasItemMaterial = CanvasItemMaterial.new()
	blend.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return blend


## Draws one spot on any canvas item; for nodes that are additive themselves.
static func draw_spot(canvas: CanvasItem, at: Vector2, radius: float, color: Color) -> void:
	canvas.draw_texture_rect(spot_texture(), Rect2(at - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, color)


func _draw() -> void:
	for i: int in _positions.size():
		draw_spot(self, _positions[i], _radii[i], _colors[i])
