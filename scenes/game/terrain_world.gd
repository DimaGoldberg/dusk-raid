class_name TerrainWorld
extends Node3D
## The 3D land under the fight. A camera looks straight down and flies
## forward over generated ground: water, shore, open land and hills, with
## scenery from the 3TD Tropical pack (see assets/tropical/License.txt). Each
## zone looks different; its settings are in ZoneLooks.
##
## The 2D game is drawn over this. The camera is set up so that the ground
## moves down the screen exactly as fast as the 2D backdrop did, which keeps
## tanks (drawn in 2D) planted on the 3D ground.

const GROUND_SHADER: Shader = preload("res://shaders/terrain.gdshader")
const SNOWY_SHADER: Shader = preload("res://shaders/snowy_model.gdshader")
const MODELS: String = "res://assets/tropical/"
## Metres of ground seen from the top of the screen to the bottom.
const VIEW_HEIGHT: float = 64.0
const FIELD_OF_VIEW: float = 45.0
## The noise map that shapes the land, and how many metres one repeat covers.
const RELIEF_SIZE: int = 512
const RELIEF_METRES: float = 180.0
## Scenery is placed in rows this far apart, planted this far ahead of the view.
const ROW_STEP: float = 2.5
const PLANT_AHEAD: float = 1.4
## Ground plane size; it follows the camera so it never runs out.
const GROUND_SIZE: float = 600.0
## Out of every try at a spot by the water, how often a jetty is built there.
const JETTY_CHANCE: float = 0.05

var active: bool = false
## The zone's look now showing; see ZoneLooks.
var look: Dictionary = ZoneLooks.PALM_COAST

var _camera: Camera3D = Camera3D.new()
var _sun: DirectionalLight3D = DirectionalLight3D.new()
var _environment: Environment = Environment.new()
var _ground: MeshInstance3D = MeshInstance3D.new()
var _ground_material: ShaderMaterial = ShaderMaterial.new()
var _relief: Image
var _relief_offset: Vector2 = Vector2.ZERO
## Scenery layers already built, by model name (with "+snow" for snowy copies).
var _built: Dictionary = {}
## For each of the look's kinds, in order: its layer and the slot the next one goes into.
var _layers: Array[MultiMeshInstance3D] = []
var _next_slot: PackedInt32Array = PackedInt32Array()
var _planted_to: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	visible = false
	_camera.fov = FIELD_OF_VIEW
	_camera.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	_camera.far = 400.0
	_camera.current = false
	add_child(_camera)
	_sun.rotation_degrees = Vector3(-55.0, 35.0, 0.0)
	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.directional_shadow_max_distance = 220.0
	add_child(_sun)
	_environment.background_mode = Environment.BG_COLOR
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world_environment: WorldEnvironment = WorldEnvironment.new()
	world_environment.environment = _environment
	add_child(world_environment)
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(GROUND_SIZE, GROUND_SIZE)
	_ground_material.shader = GROUND_SHADER
	_ground.mesh = plane
	_ground.material_override = _ground_material
	_ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ground)


## Shows a zone's land and starts a fresh stretch of it for this seed.
func activate(run_seed: int, zone_id: String) -> void:
	if _relief == null:
		_make_relief()
	look = ZoneLooks.for_zone(zone_id)
	_apply_look()
	_rng.seed = run_seed
	_relief_offset = Vector2(_rng.randf(), _rng.randf())
	_ground_material.set_shader_parameter("relief_offset", _relief_offset)
	_camera.position = Vector3(0.0, camera_height(), 0.0)
	_planted_to = VIEW_HEIGHT
	_plant_up_to(-VIEW_HEIGHT * PLANT_AHEAD)
	visible = true
	active = true
	_camera.current = true
	_follow_camera()


func deactivate() -> void:
	visible = false
	active = false
	_camera.current = false


## Flies the camera on. speed is the ground's speed factor (1 in flight);
## progress is how far through the level the run is, 0 to 1, and turns the
## day toward evening.
func advance(delta: float, speed: float, progress: float) -> void:
	_camera.position.z -= Backdrop.SCROLL_SPEED * VIEW_HEIGHT * speed * delta
	_follow_camera()
	_plant_up_to(_camera.position.z - VIEW_HEIGHT * PLANT_AHEAD)
	var evening: float = clampf(progress, 0.0, 1.0)
	_sun.light_color = (look["sun"][0] as Color).lerp(look["sun"][1], evening)
	_sun.light_energy = lerpf(look["sun_energy"].x, look["sun_energy"].y, evening)
	_environment.ambient_light_energy = lerpf(look["ambient_energy"].x, look["ambient_energy"].y, evening)


## How high the camera flies so that VIEW_HEIGHT metres fill the screen.
static func camera_height() -> float:
	return VIEW_HEIGHT * 0.5 / tan(deg_to_rad(FIELD_OF_VIEW) * 0.5)


## The noise-map height at a point on the ground, 0 to 1: below the look's sea is water.
func height_at(x: float, z: float) -> float:
	var uv: Vector2 = Vector2(x, z) / RELIEF_METRES + _relief_offset
	var px: Vector2 = Vector2(fposmod(uv.x, 1.0), fposmod(uv.y, 1.0)) * RELIEF_SIZE - Vector2(0.5, 0.5)
	var x0: int = floori(px.x)
	var y0: int = floori(px.y)
	var fx: float = px.x - x0
	var fy: float = px.y - y0
	var top: float = lerpf(_relief_value(x0, y0), _relief_value(x0 + 1, y0), fx)
	var bottom: float = lerpf(_relief_value(x0, y0 + 1), _relief_value(x0 + 1, y0 + 1), fx)
	return lerpf(top, bottom, fy)


## What kind of ground a height is, in a given look.
static func ground_kind(height: float, zone_look: Dictionary) -> String:
	if height < zone_look["sea"] - 0.03:
		return "sea"
	if height < zone_look["sea"]:
		return "shallows"
	if height < zone_look["inland"]:
		return "beach"
	if height < zone_look["hills"]:
		return "land"
	return "hills"


func _relief_value(x: int, y: int) -> float:
	return _relief.get_pixel(posmod(x, RELIEF_SIZE), posmod(y, RELIEF_SIZE)).r


func _make_relief() -> void:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_octaves = 4
	noise.frequency = 0.008
	_relief = noise.get_seamless_image(RELIEF_SIZE, RELIEF_SIZE)
	_ground_material.set_shader_parameter("relief", ImageTexture.create_from_image(_relief))
	_ground_material.set_shader_parameter("relief_scale", 1.0 / RELIEF_METRES)


## Sets the ground, water, light and scenery layers for the current look.
func _apply_look() -> void:
	for setting: String in ["sea", "inland", "hills"]:
		_ground_material.set_shader_parameter(setting, look[setting])
	for part: String in ["shore", "wet", "land", "high"]:
		_ground_material.set_shader_parameter(part + "_texture", load(MODELS + "ground/%s.jpg" % look[part]))
	for tint: String in ["shore_tint", "land_tint", "high_tint"]:
		_ground_material.set_shader_parameter(tint, look[tint])
	_ground_material.set_shader_parameter("shallow_water", look["shallow"])
	_ground_material.set_shader_parameter("deep_water", look["deep"])
	_ground_material.set_shader_parameter("snow", look.get("snow", 0.0))
	_ground_material.set_shader_parameter("ice", look.get("ice", false))
	_environment.background_color = look["background"]
	_environment.ambient_light_color = look["ambient"]
	for layer: MultiMeshInstance3D in _built.values():
		layer.visible = false
	_layers.clear()
	_next_slot.clear()
	for kind: Dictionary in look["kinds"]:
		var layer: MultiMeshInstance3D = _layer_for(kind["model"], look.get("model_snow", 0.0))
		if layer.multimesh.instance_count < kind["count"]:
			layer.multimesh.instance_count = kind["count"]
		_hide_all(layer.multimesh)
		layer.visible = true
		_layers.append(layer)
		_next_slot.append(0)


## The scenery layer for a model, built the first time it is needed.
func _layer_for(model: String, snow: float) -> MultiMeshInstance3D:
	var key: String = model + ("+snow" if snow > 0.0 else "")
	if _built.has(key):
		return _built[key]
	var mesh: ArrayMesh = ModelBaker.bake(MODELS + "%s/%s.dae" % [model, model])
	if snow > 0.0:
		mesh = _snowy(mesh, snow)
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	var layer: MultiMeshInstance3D = MultiMeshInstance3D.new()
	layer.multimesh = multimesh
	# The scenery moves through the whole view; this saves recomputing its bounds.
	layer.custom_aabb = AABB(Vector3(-1e5, -50.0, -1e5), Vector3(2e5, 100.0, 2e5))
	add_child(layer)
	_built[key] = layer
	return layer


## A copy of a mesh whose surfaces have snow lying on them.
func _snowy(mesh: ArrayMesh, snow: float) -> ArrayMesh:
	var copy: ArrayMesh = mesh.duplicate()
	for surface: int in copy.get_surface_count():
		var original: StandardMaterial3D = mesh.surface_get_material(surface) as StandardMaterial3D
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = SNOWY_SHADER
		material.set_shader_parameter("snow", snow)
		if original != null:
			material.set_shader_parameter("albedo_texture", original.albedo_texture)
			material.set_shader_parameter("albedo_color", original.albedo_color)
			if original.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
				material.set_shader_parameter("cut_out", original.alpha_scissor_threshold)
		copy.surface_set_material(surface, material)
	return copy


func _hide_all(multimesh: MultiMesh) -> void:
	var hidden: Transform3D = Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0.0, -1000.0, 0.0))
	for i: int in multimesh.instance_count:
		multimesh.set_instance_transform(i, hidden)


func _follow_camera() -> void:
	_ground.position = Vector3(_camera.position.x, 0.0, _camera.position.z)


## Plants scenery row by row until the rows reach z (further up the screen is
## more negative z).
func _plant_up_to(z: float) -> void:
	var half_width: float = _half_view_width() + 8.0
	while _planted_to > z:
		_planted_to -= ROW_STEP
		for attempt: int in look["density"]:
			var x: float = _camera.position.x + _rng.randf_range(-half_width, half_width)
			_plant_at(x, _planted_to + _rng.randf_range(0.0, ROW_STEP))


func _plant_at(x: float, z: float) -> void:
	var where: String = ground_kind(height_at(x, z), look)
	if where == "sea":
		return
	var kinds: Array = look["kinds"]
	if where == "shallows" and _rng.randf() < JETTY_CHANCE:
		# The water's edge: now and then a jetty, built out toward the deep.
		for index: int in kinds.size():
			if "shore" in kinds[index]["where"]:
				var downhill: Vector2 = Vector2(height_at(x - 1.0, z) - height_at(x + 1.0, z), height_at(x, z - 1.0) - height_at(x, z + 1.0))
				_place(index, x, z, atan2(downhill.x, downhill.y))
	var total: float = 0.0
	for kind: Dictionary in kinds:
		if where in kind["where"]:
			total += kind["weight"]
	if total <= 0.0:
		return
	var roll: float = _rng.randf() * total
	for index: int in kinds.size():
		if not (where in kinds[index]["where"]):
			continue
		roll -= kinds[index]["weight"]
		if roll <= 0.0:
			_place(index, x, z, _rng.randf_range(0.0, TAU))
			return


func _place(index: int, x: float, z: float, yaw: float) -> void:
	var kind: Dictionary = look["kinds"][index]
	var size: Vector2 = kind["scale"]
	var basis: Basis = Basis(Vector3.UP, yaw).scaled(Vector3.ONE * _rng.randf_range(size.x, size.y))
	var multimesh: MultiMesh = _layers[index].multimesh
	multimesh.set_instance_transform(_next_slot[index], Transform3D(basis, Vector3(x, 0.0, z)))
	# The oldest one, long since passed under the bottom of the screen, makes way.
	_next_slot[index] = (_next_slot[index] + 1) % kind["count"]


func _half_view_width() -> float:
	var screen: Vector2 = get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(720.0, 1280.0)
	return VIEW_HEIGHT * 0.5 * screen.x / maxf(screen.y, 1.0)
