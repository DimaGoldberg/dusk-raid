class_name OrbLayout
extends RefCounted
## Decides where orbs sit. The run is cut into cells along x and each cell's
## orbs come from the run seed alone, so a cell always yields the same orbs.

const CELL_LENGTH: float = 70.0
## Cells before this one stay empty, keeping the launch clear.
const FIRST_CELL: int = 1
const SPACING: float = 5.0
const EMPTY_CELL_CHANCE: float = 0.15
## Lowest an orb may sit above the ground line.
const MIN_CLEARANCE: float = 2.0
## Orbs keep this far from a rock spire, so none is ever a trap.
const SPIRE_CLEARANCE: float = 7.0

var _terrain: TerrainProfile
var _seed: int
var _hazards: HazardLayout


func _init(terrain: TerrainProfile, layout_seed: int, hazards: HazardLayout = null) -> void:
	_terrain = terrain
	_seed = layout_seed
	_hazards = hazards


func cell_of(x: float) -> int:
	return floori(x / CELL_LENGTH)


## Orb positions (x, y) for one cell: a short line, usually arched.
func orbs_in_cell(cell: int) -> PackedVector2Array:
	var orbs: PackedVector2Array = PackedVector2Array()
	if cell < FIRST_CELL:
		return orbs
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(_seed, cell))
	if rng.randf() < EMPTY_CELL_CHANCE:
		return orbs
	var count: int = rng.randi_range(4, 6)
	var run_length: float = (count - 1) * SPACING
	var start_x: float = cell * CELL_LENGTH + rng.randf_range(0.0, CELL_LENGTH - run_length)
	var base: float = rng.randf_range(5.0, 14.0)
	var arch: float = rng.randf_range(-3.0, 5.0)
	for i: int in count:
		var x: float = start_x + i * SPACING
		if _hazards != null and _hazards.spire_near(x, SPIRE_CLEARANCE):
			continue
		var lift: float = base + arch * sin(PI * i / (count - 1))
		orbs.append(Vector2(x, _terrain.height(x) + maxf(lift, MIN_CLEARANCE)))
	return orbs
