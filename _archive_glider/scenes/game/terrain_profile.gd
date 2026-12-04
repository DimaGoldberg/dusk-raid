class_name TerrainProfile
extends RefCounted
## The playable ground line as a pure height function. Collision and meshes
## both sample this directly, so they always agree and no physics bodies are
## needed.

## The run starts on a flat plateau (x <= 0) that drops away as a cliff.
const CLIFF_DROP: float = 26.0
const CLIFF_WIDTH: float = 10.0
## Hills fade in over this distance so the launch area is always clear.
const HILL_RAMP_LENGTH: float = 80.0
## In biomes with a river, how far below the mean line its surface lies, as a
## share of the hill amplitude. Valleys deeper than this are flooded.
const WATER_DEPTH_SHARE: float = 0.35
## The river only reaches its full level this far into the run.
const WATER_RISE_END: float = 220.0

## Peak hill height above and below the mean line.
var amplitude: float = 14.0
## Average downhill gradient; gives the glider height to trade for speed.
var mean_slope: float = 0.14

var has_water: bool = false

var _noise: FastNoiseLite = FastNoiseLite.new()


## Without a biome the ground uses the Ember Hills shape.
func _init(noise_seed: int = 0, biome: BiomeDef = null) -> void:
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_noise.fractal_octaves = 3
	_noise.frequency = 0.006
	_noise.seed = noise_seed
	if biome != null:
		amplitude = biome.amplitude
		mean_slope = biome.mean_slope
		has_water = biome.has_water
		_noise.fractal_octaves = biome.octaves
		_noise.frequency = biome.frequency


## The surface the glider can hit: the ground, or the river where it floods
## a valley.
func height(x: float) -> float:
	var ground: float = ground_height(x)
	return maxf(ground, water_height(x)) if has_water else ground


## The solid ground alone, which is what the terrain mesh shows.
func ground_height(x: float) -> float:
	if x <= 0.0:
		return 0.0
	var cliff: float = CLIFF_DROP * smoothstep(0.0, CLIFF_WIDTH, x)
	return amplitude * hills(x) - cliff - mean_slope * x


## The river surface. It starts far below the cliff and rises to its level
## over the first stretch, so the launch area is never under water.
func water_height(x: float) -> float:
	var settled: float = smoothstep(HILL_RAMP_LENGTH, WATER_RISE_END, x)
	return mean_height(x) - amplitude * WATER_DEPTH_SHARE - (1.0 - settled) * 60.0


## The hill shape alone, from -1 (valley) to 1 (crest), before the slope.
func hills(x: float) -> float:
	return _noise.get_noise_1d(x) * smoothstep(0.0, HILL_RAMP_LENGTH, x)


## The line the hills rise and fall around; background layers follow it.
func mean_height(x: float) -> float:
	return -CLIFF_DROP - mean_slope * maxf(x, 0.0)


## Rise per metre travelled; negative where the ground runs downhill.
func gradient(x: float) -> float:
	return height(x + 0.5) - height(x - 0.5)
