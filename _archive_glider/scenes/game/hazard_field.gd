class_name HazardField
extends Node3D
## Shows the hazards around the glider and applies their effects: spires
## crash it, gusts push it, dark clouds drain its light faster.

const CELLS_BEHIND: int = 1
const CELLS_AHEAD: int = 3
const CLOUD_DRAIN_MULTIPLIER: float = 4.0
## How far spires are sunk into the ground, so no gap shows on a slope.
const SPIRE_ROOT: float = 6.0
const CLOUD_PUFFS: int = 6

var _layout: HazardLayout
## Active hazards and the node drawing each one, by cell.
var _hazards: Dictionary[int, HazardLayout.Hazard] = {}
var _visuals: Dictionary[int, Node3D] = {}
var _spire_material: StandardMaterial3D = StandardMaterial3D.new()
var _cloud_material: StandardMaterial3D = StandardMaterial3D.new()


func _init() -> void:
	_spire_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cloud_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cloud_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cloud_material.albedo_color = Color(0.03, 0.02, 0.06, 0.55)


func reset(layout: HazardLayout, focus_x: float) -> void:
	_layout = layout
	for cell: int in _hazards.keys():
		_release(cell)
	_update_cells(focus_x)


## Call every frame of flight. Applies wind and drain, and crashes the glider
## if it has flown into a spire.
func update(glider: Glider) -> void:
	_update_cells(glider.position.x)
	var at: Vector2 = Vector2(glider.position.x, glider.position.y)
	var radius: float = glider.tuning.collision_radius
	glider.wind = Vector2.ZERO
	glider.drain_multiplier = 1.0
	for cell: int in _hazards:
		var hazard: HazardLayout.Hazard = _hazards[cell]
		if not hazard.contains(at, radius):
			continue
		match hazard.kind:
			HazardLayout.Kind.SPIRE:
				glider.hit_obstacle()
				return
			HazardLayout.Kind.GUST:
				glider.wind = hazard.push
			HazardLayout.Kind.DARK_CLOUD:
				glider.drain_multiplier = CLOUD_DRAIN_MULTIPLIER


func set_spire_color(color: Color) -> void:
	_spire_material.albedo_color = color


## Top of the tallest spire standing between two x positions, or -INF if
## there is none. A continue uses it to put the glider back above everything.
func highest_spire_between(from_x: float, to_x: float) -> float:
	var top: float = -INF
	for cell: int in _hazards:
		var hazard: HazardLayout.Hazard = _hazards[cell]
		if hazard.kind == HazardLayout.Kind.SPIRE 				and hazard.position.x + hazard.half_width >= from_x 				and hazard.position.x - hazard.half_width <= to_x:
			top = maxf(top, hazard.position.y + hazard.height)
	return top


func active_hazard_count() -> int:
	return _hazards.size()


func _update_cells(focus_x: float) -> void:
	var center: int = _layout.cell_of(focus_x)
	var first: int = center - CELLS_BEHIND
	var last: int = center + CELLS_AHEAD
	for cell: int in _hazards.keys():
		if cell < first or cell > last:
			_release(cell)
	for cell: int in range(first, last + 1):
		if _hazards.has(cell):
			continue
		var hazard: HazardLayout.Hazard = _layout.hazard_in_cell(cell)
		if hazard != null:
			_hazards[cell] = hazard
			_visuals[cell] = _build_visual(hazard)


## Hazards are rare (at most a handful on screen), so their nodes are built
## and freed as cells come and go rather than pooled.
func _release(cell: int) -> void:
	_visuals[cell].queue_free()
	_visuals.erase(cell)
	_hazards.erase(cell)


func _build_visual(hazard: HazardLayout.Hazard) -> Node3D:
	var visual: Node3D
	match hazard.kind:
		HazardLayout.Kind.SPIRE:
			visual = _build_spire(hazard)
		HazardLayout.Kind.GUST:
			visual = _build_gust(hazard)
		_:
			visual = _build_cloud(hazard)
	add_child(visual)
	return visual


func _build_spire(hazard: HazardLayout.Hazard) -> Node3D:
	var mesh: PrismMesh = PrismMesh.new()
	mesh.size = Vector3(hazard.half_width * 2.0, hazard.height + SPIRE_ROOT, 5.0)
	var spire: MeshInstance3D = MeshInstance3D.new()
	spire.mesh = mesh
	spire.material_override = _spire_material
	# The mesh is centred on its node; place it so the tip is at full height.
	spire.position = Vector3(hazard.position.x, hazard.position.y + hazard.height - mesh.size.y * 0.5, 0.0)
	return spire


func _build_gust(hazard: HazardLayout.Hazard) -> Node3D:
	var rising: bool = hazard.push.y > 0.0
	var color: Color = Color(0.85, 0.95, 1.0, 0.5) if rising else Color(1.0, 0.75, 0.7, 0.5)
	var speed: float = 22.0 if rising else -22.0
	var gust: GPUParticles3D = ParticleFactory.make_fall(36, 1.6, color, 0.8,
			Vector3(hazard.half_width, hazard.height * 0.5, 1.0), Vector3(0.0, speed, 0.0), true)
	gust.position = Vector3(hazard.position.x, hazard.position.y + hazard.height * 0.5, 0.0)
	return gust


func _build_cloud(hazard: HazardLayout.Hazard) -> Node3D:
	var cloud: Node3D = Node3D.new()
	cloud.position = Vector3(hazard.position.x, hazard.position.y + hazard.height * 0.5, 1.0)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(hazard.position)
	for i: int in CLOUD_PUFFS:
		var sphere: SphereMesh = SphereMesh.new()
		var radius: float = hazard.height * rng.randf_range(0.35, 0.55)
		sphere.radius = radius
		sphere.height = radius * 2.0
		sphere.radial_segments = 16
		sphere.rings = 8
		var puff: MeshInstance3D = MeshInstance3D.new()
		puff.mesh = sphere
		puff.material_override = _cloud_material
		var along: float = lerpf(-0.75, 0.75, float(i) / (CLOUD_PUFFS - 1))
		puff.position = Vector3(along * hazard.half_width, rng.randf_range(-0.15, 0.15) * hazard.height, 0.0)
		cloud.add_child(puff)
	return cloud
