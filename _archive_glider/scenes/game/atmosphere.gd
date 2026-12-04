class_name Atmosphere
extends Node3D
## Everything that sets the mood: sky, fog, background ridges, drifting
## particles and the glider's own light. Colours follow the biome's
## day-to-night gradients as the run gets longer.

const SKY_SHADER: Shader = preload("res://shaders/sky_gradient.gdshader")
const WATER_SHADER: Shader = preload("res://shaders/water.gdshader")
## Background ridges, far to near: depth behind the play plane, height swing,
## noise frequency, height above the terrain's mean line, haze (0 to 1).
## The last one sits in front of the play plane as a foreground silhouette.
const LAYERS: Array[Array] = [
	[600.0, 110.0, 0.0015, 40.0, 0.72],
	[300.0, 50.0, 0.003, 0.0, 0.5],
	[130.0, 22.0, 0.005, -10.0, 0.28],
	[-30.0, 6.0, 0.01, -26.0, 0.0],
]
## Glider light strength at empty and full light.
const GLOW_ENERGY: Vector2 = Vector2(0.3, 2.6)
## Whole-scene brightness at empty and full light, so a fading glider visibly
## dims the world.
const EXPOSURE: Vector2 = Vector2(0.5, 1.0)
const EXPOSURE_SMOOTHING: float = 3.0
## The river is a single sheet that follows the camera.
const WATER_LENGTH: float = 900.0
## The river's near edge sits just behind the terrain's front face, so the
## ground hides it everywhere except in flooded valleys.
const WATER_NEAR_Z: float = TerrainStreamer.FRONT_Z - 0.1

var _biome: BiomeDef
var _profile: TerrainProfile
var _terrain: TerrainStreamer
var _hazards: HazardField
var _water: MeshInstance3D = MeshInstance3D.new()
var _water_material: ShaderMaterial = ShaderMaterial.new()
var _environment: Environment = Environment.new()
var _sky_material: ShaderMaterial = ShaderMaterial.new()
var _layers: Array[BackdropLayer] = []
var _drifters: Array[GPUParticles3D] = []
var _glow: OmniLight3D = OmniLight3D.new()
var _trail: GPUParticles3D


func _ready() -> void:
	_build_environment()
	for settings: Array in LAYERS:
		var layer: BackdropLayer = BackdropLayer.new()
		layer.setup(settings[0], settings[1], settings[2], settings[3], settings[4])
		add_child(layer)
		_layers.append(layer)
	_build_water()


## Hooks up the things the atmosphere colours or lights but does not own.
func attach(terrain: TerrainStreamer, hazards: HazardField, glider: Glider) -> void:
	_terrain = terrain
	_hazards = hazards
	_glow.omni_range = 46.0
	_glow.omni_attenuation = 1.3
	_glow.light_color = Color(1.0, 0.78, 0.5)
	_glow.shadow_enabled = false
	_glow.position = Vector3(0.0, 1.0, 7.0)
	glider.add_child(_glow)
	set_trail(Catalog.TRAILS[0])


## Swaps the glider's trail for the given cosmetic.
func set_trail(look: CosmeticDef) -> void:
	var glider: Node = _glow.get_parent()
	if _trail != null:
		_trail.queue_free()
	_trail = ParticleFactory.make_trail(look.amount, look.lifetime, look.color, look.dot_size)
	_trail.preprocess = 0.0
	_trail.emitting = false
	glider.add_child(_trail)


## Starts a new run in the given biome.
func reset(biome: BiomeDef, profile: TerrainProfile, run_seed: int, focus_x: float) -> void:
	_profile = profile
	if biome != _biome:
		_biome = biome
		_rebuild_drifters()
	_water.visible = biome.has_water
	_water.rotation.z = atan(-profile.mean_slope)
	for i: int in _layers.size():
		_layers[i].reset(profile, run_seed + 101 * (i + 1), focus_x)
	_environment.tonemap_exposure = EXPOSURE.y
	_trail.restart()
	_trail.emitting = false


## Call every frame. focus is the point the camera looks at.
func update(distance: float, light: float, focus: Vector3, flying: bool, delta: float) -> void:
	var at: float = _biome.cycle_position(distance)
	var fog: Color = _biome.fog.sample(at)
	var silhouette: Color = _biome.silhouette.sample(at)

	_sky_material.set_shader_parameter("top_color", _biome.sky_top.sample(at))
	_sky_material.set_shader_parameter("horizon_color", _biome.sky_horizon.sample(at))
	_sky_material.set_shader_parameter("aurora_color", _biome.aurora_color)
	_sky_material.set_shader_parameter("stars",
			smoothstep(_biome.stars_range.x, _biome.stars_range.y, at))
	_sky_material.set_shader_parameter("aurora",
			smoothstep(_biome.aurora_range.x, _biome.aurora_range.y, at))
	_environment.fog_light_color = fog
	var face: Color = _biome.ground_face.sample(at)
	var rim: Color = _biome.rim.sample(at)
	_terrain.set_colors(_biome.ground_top.sample(at), face, rim)
	_hazards.set_spire_color(face.lerp(silhouette, 0.5))
	if _water.visible:
		_water.position = Vector3(focus.x, _profile.water_height(focus.x), 0.0)
		_water_material.set_shader_parameter("sky_color", _biome.sky_horizon.sample(at))
		_water_material.set_shader_parameter("deep_color", face)
		_water_material.set_shader_parameter("glint_color", rim)
	for layer: BackdropLayer in _layers:
		layer.set_colors(silhouette, fog)
		layer.update_focus(focus.x)

	_glow.light_energy = lerpf(GLOW_ENERGY.x, GLOW_ENERGY.y, light)
	var exposure: float = lerpf(EXPOSURE.x, EXPOSURE.y, light)
	_environment.tonemap_exposure = lerpf(_environment.tonemap_exposure, exposure,
			1.0 - exp(-EXPOSURE_SMOOTHING * delta))
	_trail.emitting = flying
	for drifter: GPUParticles3D in _drifters:
		drifter.position = focus + drifter.get_meta("offset", Vector3.ZERO)


func _build_environment() -> void:
	_sky_material.shader = SKY_SHADER
	var sky: Sky = Sky.new()
	sky.sky_material = _sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	_environment.background_mode = Environment.BG_SKY
	_environment.sky = sky
	# The terrain shader supplies its own ambient term, so nothing needs the
	# sky's lighting and it is never re-rendered for that.
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.ambient_light_color = Color.BLACK
	_environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	_environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_environment.glow_enabled = true
	_environment.glow_intensity = 0.9
	_environment.glow_bloom = 0.06
	_environment.glow_hdr_threshold = 1.0
	_environment.fog_enabled = true
	_environment.fog_mode = Environment.FOG_MODE_DEPTH
	_environment.fog_depth_begin = 230.0
	_environment.fog_depth_end = 1500.0
	_environment.fog_density = 0.45
	_environment.fog_sky_affect = 0.0
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = _environment
	add_child(world)


func _build_water() -> void:
	var half: float = WATER_LENGTH * 0.5
	var far_z: float = TerrainStreamer.BACK_Z
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# The surface, then the cut face of the water below its near edge.
	var corners: Array[Vector3] = [
		Vector3(-half, 0.0, far_z), Vector3(half, 0.0, far_z),
		Vector3(half, 0.0, WATER_NEAR_Z), Vector3(-half, 0.0, WATER_NEAR_Z),
		Vector3(-half, 0.0, WATER_NEAR_Z), Vector3(half, 0.0, WATER_NEAR_Z),
		Vector3(half, -300.0, WATER_NEAR_Z), Vector3(-half, -300.0, WATER_NEAR_Z),
	]
	var across: Array[float] = [0.0, 0.0, 1.0, 1.0, 2.0, 2.0, 2.0, 2.0]
	for quad: int in 2:
		for corner: int in [0, 1, 2, 0, 2, 3]:
			surface.set_uv(Vector2(0.0, across[quad * 4 + corner]))
			surface.add_vertex(corners[quad * 4 + corner])
	_water_material.shader = WATER_SHADER
	_water.mesh = surface.commit()
	_water.material_override = _water_material
	_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_water.visible = false
	add_child(_water)


func _rebuild_drifters() -> void:
	for drifter: GPUParticles3D in _drifters:
		drifter.queue_free()
	_drifters.clear()
	_add_drifter(ParticleFactory.make_drift(40, 6.0, _biome.firefly_color, 0.9,
			Vector3(110.0, 32.0, 24.0), Vector3.ZERO, 1.6), Vector3(40.0, 0.0, -8.0))
	_add_drifter(ParticleFactory.make_drift(50, 8.0, _biome.dust_color, 0.45,
			Vector3(120.0, 45.0, 30.0), Vector3(-1.5, 0.3, 0.0), 0.6), Vector3(40.0, 5.0, 10.0))
	match _biome.weather:
		BiomeDef.Weather.RAIN:
			_add_drifter(ParticleFactory.make_fall(140, 1.4, Color(0.7, 0.8, 1.0, 0.5), 0.9,
					Vector3(110.0, 4.0, 26.0), Vector3(-10.0, -62.0, 0.0), true), Vector3(60.0, 48.0, 0.0))
		BiomeDef.Weather.SNOW:
			_add_drifter(ParticleFactory.make_fall(120, 7.0, Color(1.0, 1.0, 1.0, 0.85), 0.55,
					Vector3(130.0, 4.0, 30.0), Vector3(-3.0, -11.0, 0.0), false), Vector3(60.0, 46.0, 0.0))


func _add_drifter(drifter: GPUParticles3D, offset: Vector3) -> void:
	drifter.set_meta("offset", offset)
	add_child(drifter)
	_drifters.append(drifter)
