class_name Backdrop
extends ColorRect
## The scrolling land under the fight. Its colour cast comes from the chosen
## zone, and the light fades from day toward dusk over the course of a level.

const SHADER: Shader = preload("res://shaders/ground_scroll.gdshader")
## Screen heights of ground covered per second. Things standing on the ground
## (tanks, trees) move down the screen at this rate times the screen height.
const SCROLL_SPEED: float = 0.22
const COLOR_SMOOTHING: float = 0.6
## The scroll position wraps here. Every scale in the shader times this is a
## whole number, so the wrap is invisible.
const TRAVEL_WRAP: float = 200.0
## How much of the zone's colour the ground takes on.
const TINT_STRENGTH: float = 0.5
## Ground brightness at the start and at the end of a zone's cycle.
const BRIGHTNESS: Vector2 = Vector2(0.98, 0.62)

var _material: ShaderMaterial = ShaderMaterial.new()
var _zone: BiomeDef
var _travel: float = 0.0
var _cycle: float = 0.0


func _ready() -> void:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_octaves = 4
	noise.frequency = 0.006
	var relief: NoiseTexture2D = NoiseTexture2D.new()
	relief.width = 512
	relief.height = 512
	relief.seamless = true
	relief.noise = noise
	_material.shader = SHADER
	_material.set_shader_parameter("relief", relief)
	material = _material
	resized.connect(_on_resized)
	_on_resized()


## Switches to a zone's terrain, at the start of its day.
func reset(zone: BiomeDef) -> void:
	_zone = zone
	_cycle = 0.0
	_material.set_shader_parameter("base_ground", _texture(zone.ground_base))
	_material.set_shader_parameter("low_ground", _texture(zone.ground_low))
	_material.set_shader_parameter("high_ground", _texture(zone.ground_high))
	_material.set_shader_parameter("water", 1.0 if zone.has_water else 0.0)
	_material.set_shader_parameter("snow", zone.snow)
	_apply_colors()


## speed is 1 in normal flight; pass less to slow the ground on menus.
## progress is how far through the level the run is, 0 to 1.
func advance(delta: float, speed: float, progress: float) -> void:
	_travel = fmod(_travel + SCROLL_SPEED * speed * delta, TRAVEL_WRAP)
	_material.set_shader_parameter("travel", _travel)
	_cycle = lerpf(_cycle, clampf(progress, 0.0, 1.0), 1.0 - exp(-COLOR_SMOOTHING * delta))
	_apply_colors()


## The colour cast applied to the ground right now; props on the ground use
## it too, so they sit in the same light.
func tint() -> Color:
	if _zone == null:
		return Color.WHITE
	var cast: Color = Color.WHITE.lerp(_zone.fog.sample(_cycle), TINT_STRENGTH)
	var brightness: float = lerpf(BRIGHTNESS.x, BRIGHTNESS.y, _cycle)
	return Color(cast.r * brightness, cast.g * brightness, cast.b * brightness)


func _texture(ground: BiomeDef.Ground) -> Texture2D:
	match ground:
		BiomeDef.Ground.DIRT:
			return Sprites.DIRT
		BiomeDef.Ground.SAND:
			return Sprites.SAND
	return Sprites.GRASS


func _apply_colors() -> void:
	if _zone == null:
		return
	_material.set_shader_parameter("tint", tint())
	_material.set_shader_parameter("haze_color", _zone.fog.sample(_cycle))


func _on_resized() -> void:
	_material.set_shader_parameter("aspect", size.x / maxf(size.y, 1.0))
