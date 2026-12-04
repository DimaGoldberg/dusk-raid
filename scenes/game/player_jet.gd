class_name PlayerJet
extends Node2D
## The player's fighter. It chases a steering point the player drags around,
## so a thumb never has to sit on top of the jet.

const REPAINT: Shader = preload("res://shaders/repaint.gdshader")
## Half the jet's length; barrels, engines and lights are placed in units of it.
const JET_SIZE: float = 46.0
## Width of the jet's sprite on screen.
const SPRITE_WIDTH: float = 124.0
## How far the jet may get from the screen edges.
const EDGE_MARGIN: float = 30.0
## Width of the shield bubble shown while the jet cannot be hurt.
const SHIELD_WIDTH: float = 176.0
## Sideways position of the two engines, in units of JET_SIZE.
const ENGINE_OUT: float = 0.3

var tuning: CombatTuning
## Where the jet is heading; it eases toward this every frame.
var steer_point: Vector2 = Vector2.ZERO
## Seconds of safety left after a hit or a continue.
var invulnerable: float = 0.0
var flying: bool = false
## Armour lost so far; shows as battle damage on the hull.
var damage: int = 0

var _shape: CosmeticDef.Shape = CosmeticDef.Shape.DART
var _texture: Texture2D = Sprites.JETS[CosmeticDef.Shape.DART]
var _flame_color: Color = Color(1.0, 0.8, 0.45)
var _paint: ShaderMaterial = ShaderMaterial.new()
var _time: float = 0.0
## The 3D model, for a craft that has one; null for the sprite jets.
var _model: ModelStage = null


func _init() -> void:
	_paint.shader = REPAINT
	material = _paint


func set_look(jet: CosmeticDef, exhaust: CosmeticDef) -> void:
	_shape = jet.shape
	if _model != null:
		_model.queue_free()
		_model = null
	_model = JetModel.build(jet)
	if _model != null:
		add_child(_model)
		_texture = _model.get_texture()
		# The model keeps its own colours.
		material = null
	else:
		_texture = Sprites.JETS[jet.shape]
		material = _paint
	_paint.set_shader_parameter("paint", jet.color)
	_flame_color = exhaust.color
	queue_redraw()


func place(at: Vector2) -> void:
	position = at
	steer_point = at
	invulnerable = 0.0
	rotation = 0.0


## Moves the steering point by a finger or key movement, kept on screen.
func steer(by: Vector2, bounds: Rect2) -> void:
	var area: Rect2 = bounds.grow(-EDGE_MARGIN)
	steer_point = (steer_point + by).clamp(area.position, area.end)


func advance(delta: float) -> void:
	_time += delta
	invulnerable = maxf(invulnerable - delta, 0.0)
	var before: float = position.x
	position = position.lerp(steer_point, 1.0 - exp(-tuning.follow_rate * delta))
	# Bank into sideways movement.
	var slide: float = (position.x - before) / maxf(delta, 0.0001)
	rotation = lerpf(rotation, clampf(slide / 2200.0, -0.35, 0.35), 1.0 - exp(-12.0 * delta))
	if _model != null:
		_model.fly(delta, rotation, flying)
	queue_redraw()


## Where a barrel's shots start. out is how far from the centre line the
## barrel sits, in units of the tuning's barrel offset; negative is left.
func barrel(out: float) -> Vector2:
	return position + Vector2(out * tuning.barrel_offset, -JET_SIZE * 0.6)


## Adds this frame's engine glow and wingtip lights.
func add_lights() -> void:
	if not visible:
		return
	if flying:
		var flicker: float = 0.8 + 0.2 * sin(_time * 55.0)
		for side: float in [-ENGINE_OUT, ENGINE_OUT]:
			GlowLayer.light(_world(Vector2(side, 1.35)), JET_SIZE * 0.6 * flicker, Color(_flame_color, 0.8))
		GlowLayer.light(_world(Vector2(0.0, 1.6)), JET_SIZE * 1.7, Color(_flame_color, 0.18))
	# Red on the left wing and green on the right, as on a real aircraft.
	var blink: float = 0.5 + 0.5 * sin(_time * 5.0)
	GlowLayer.light(_world(Vector2(-1.2, 0.5)), 12.0, Color(1.0, 0.25, 0.2, blink))
	GlowLayer.light(_world(Vector2(1.2, 0.5)), 12.0, Color(0.3, 1.0, 0.4, blink))


## A point given in units of JET_SIZE, in the playfield's coordinates.
func _world(point: Vector2) -> Vector2:
	return position + (point * JET_SIZE).rotated(rotation)


func _draw() -> void:
	var facing: float = Sprites.JET_ANGLES.get(_shape, 0.0)
	var width: float = SPRITE_WIDTH if _model == null else SPRITE_WIDTH * _model.image_scale
	# The shadow stays put on the ground however the jet banks.
	Sprites.draw_shadow(self, _texture, Vector2.ZERO, width, facing, Sprites.SHADOW_OFFSET.rotated(-rotation))
	if flying:
		# A white-hot core; the coloured glow around it comes from add_lights().
		var length: float = 1.0 + 0.3 * sin(_time * 60.0)
		for side: float in [-ENGINE_OUT, ENGINE_OUT]:
			draw_colored_polygon(PackedVector2Array([
				Vector2(side - 0.1, 1.0) * JET_SIZE, Vector2(side + 0.1, 1.0) * JET_SIZE,
				Vector2(side, 1.0 + length) * JET_SIZE,
			]), Color(1.0, 0.97, 0.9, 0.9))
	Sprites.draw(self, _texture, Vector2.ZERO, width, facing)
	var marks: Array = Sprites.JET_DAMAGE.get(_shape, [])
	if damage > 0 and not marks.is_empty():
		Sprites.draw(self, marks[mini(damage, marks.size()) - 1], Vector2.ZERO, SPRITE_WIDTH, facing)
	# A shield bubble shows the safety window after a hit; it flickers as it runs out.
	if invulnerable > 0.0:
		var strength: float = clampf(invulnerable, 0.0, 1.0) * (0.7 + 0.3 * sin(_time * 30.0))
		Sprites.draw(self, Sprites.SHIELD, Vector2(0.0, -6.0), SHIELD_WIDTH, 0.0, Color(0.7, 0.9, 1.0, strength))
