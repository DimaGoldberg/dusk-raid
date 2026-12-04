class_name ModelStage
extends SubViewport
## A small 3D stage with a clear background that renders a model so 2D code
## can draw it like a sprite. A camera looks straight down on it; up the
## screen is -Z. Static models render once; set live to re-render every frame
## for models that move (rolling into turns, bobbing).

const RESOLUTION: int = 256

## The models hang off this, so pose() can tilt them all together.
var pivot: Node3D = Node3D.new()
## The rendered image's drawn width, as a multiple of the width the model's
## craft would have as a sprite; set by whoever builds the stage.
var image_scale: float = 1.0
## For a craft that flies (see fly()): how far it rolls into turns, and how
## much it bobs and nods. A hovering robot bobs; a ship barely does.
var max_roll: float = 0.6
var roll_per_bank: float = 1.8
var hover: float = 0.0
var _time: float = 0.0
var _camera: Camera3D = Camera3D.new()


## view_size is the metres across the image.
func _init(view_size: float, live: bool = false, resolution: int = RESOLUTION) -> void:
	size = Vector2i(resolution, resolution)
	transparent_bg = true
	own_world_3d = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_ALWAYS if live else SubViewport.UPDATE_ONCE
	add_child(pivot)
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = view_size
	_camera.position = Vector3(0.0, 50.0, 0.0)
	_camera.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	_camera.far = 100.0
	add_child(_camera)
	# Sun from the upper left, as for the 2D shadows, and a cool fill.
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation = Vector3(-1.0, -0.6, 0.0)
	sun.light_energy = 1.3
	add_child(sun)
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.55, 0.62, 0.75)
	environment.ambient_light_energy = 0.8
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = environment
	add_child(world)


## Adds a mesh to the stage. recolour maps a surface's material name to a
## colour (or a whole Material) that replaces it.
func add_mesh(mesh: Mesh, placed: Transform3D = Transform3D.IDENTITY, recolour: Dictionary = {}) -> MeshInstance3D:
	var body: MeshInstance3D = MeshInstance3D.new()
	body.mesh = mesh
	body.transform = placed
	for surface: int in mesh.get_surface_count():
		var original: Material = mesh.surface_get_material(surface)
		var key: String = original.resource_name if original != null else ""
		if recolour.has(key):
			var replacement: Variant = recolour[key]
			if replacement is Material:
				body.set_surface_override_material(surface, replacement)
			else:
				body.set_surface_override_material(surface, paint(replacement))
	pivot.add_child(body)
	return body


## Tilts the model: roll leans it into a turn, pitch noses it down, and bob
## lifts it up and down a little, all relative to its resting pose.
func pose(roll: float, pitch: float, bob: float) -> void:
	pivot.rotation = Vector3(pitch, 0.0, roll)
	pivot.position.y = bob


## Poses a flying craft for this frame. bank is the 2D craft's sideways lean
## in radians; flying noses it forward a little.
func fly(delta: float, bank: float, flying: bool) -> void:
	_time += delta
	var nod: float = (-0.18 if flying else 0.0) * hover + 0.04 * hover * sin(_time * 2.3)
	pose(clampf(-bank * roll_per_bank, -max_roll, max_roll), nod, 0.08 * hover * sin(_time * 3.1))


## A plain painted surface. A colour with glow above 0 also lights itself.
static func paint(color: Color, glow: float = 0.0, metallic: float = 0.3, roughness: float = 0.55) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = glow
	return material
