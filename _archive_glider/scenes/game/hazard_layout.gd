class_name HazardLayout
extends RefCounted
## Decides where hazards sit. Like orbs, each cell's hazard comes from the run
## seed alone, so a cell always yields the same thing.

enum Kind { SPIRE, GUST, DARK_CLOUD }

const CELL_LENGTH: float = 160.0
## Cells before this one stay clear, so every run opens with open sky.
const FIRST_CELL: int = 4
## Keeps a hazard away from the edges of its cell, and so from its neighbours.
const EDGE_MARGIN: float = 35.0


## One hazard. Which fields matter depends on the kind.
class Hazard:
	extends RefCounted
	var kind: Kind
	## Centre along x, and the bottom of the hazard along y.
	var position: Vector2
	## Half-width along x, and full height along y.
	var half_width: float
	var height: float
	## Gusts only: acceleration applied to a glider inside.
	var push: Vector2

	## True if a body of the given radius at this point touches the hazard.
	func contains(point: Vector2, radius: float) -> bool:
		var dx: float = absf(point.x - position.x)
		var up: float = point.y - position.y
		match kind:
			Kind.SPIRE:
				# A spike: full width at the base, tapering to a point.
				var reach: float = half_width + radius
				return dx < reach and up - radius < height * (1.0 - dx / reach)
			Kind.DARK_CLOUD:
				var nx: float = dx / half_width
				var ny: float = (up - height * 0.5) / (height * 0.5)
				return nx * nx + ny * ny <= 1.0
			_:
				return dx <= half_width and up >= 0.0 and up <= height


var _terrain: TerrainProfile
var _biome: BiomeDef
var _seed: int


func _init(terrain: TerrainProfile, biome: BiomeDef, layout_seed: int) -> void:
	_terrain = terrain
	_biome = biome
	_seed = layout_seed


func cell_of(x: float) -> int:
	return floori(x / CELL_LENGTH)


## The hazard in a cell, or null if the cell is clear.
func hazard_in_cell(cell: int) -> Hazard:
	if cell < FIRST_CELL:
		return null
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(_seed, cell, 7))
	var roll: float = rng.randf()
	var hazard: Hazard = Hazard.new()
	var x: float = cell * CELL_LENGTH + rng.randf_range(EDGE_MARGIN, CELL_LENGTH - EDGE_MARGIN)
	var ground: float = _terrain.height(x)
	if roll < _biome.spire_chance:
		hazard.kind = Kind.SPIRE
		hazard.half_width = rng.randf_range(2.0, 3.2)
		hazard.height = rng.randf_range(12.0, 24.0)
		hazard.position = Vector2(x, ground)
	elif roll < _biome.spire_chance + _biome.gust_chance:
		hazard.kind = Kind.GUST
		hazard.half_width = rng.randf_range(18.0, 28.0)
		hazard.height = 45.0
		hazard.position = Vector2(x, ground + 3.0)
		# Two in three gusts lift; the rest press down.
		hazard.push = Vector2(0.0, 16.0) if rng.randf() < 0.66 else Vector2(0.0, -12.0)
	elif roll < _biome.spire_chance + _biome.gust_chance + _biome.dark_cloud_chance:
		hazard.kind = Kind.DARK_CLOUD
		hazard.half_width = rng.randf_range(20.0, 30.0)
		hazard.height = rng.randf_range(14.0, 20.0)
		hazard.position = Vector2(x, ground + rng.randf_range(8.0, 20.0))
	else:
		return null
	return hazard


## True if a spire stands within clearance metres of x. Orbs avoid these spots.
func spire_near(x: float, clearance: float) -> bool:
	for cell: int in [cell_of(x - clearance), cell_of(x + clearance)]:
		var hazard: Hazard = hazard_in_cell(cell)
		if hazard != null and hazard.kind == Kind.SPIRE \
				and absf(hazard.position.x - x) <= hazard.half_width + clearance:
			return true
	return false
