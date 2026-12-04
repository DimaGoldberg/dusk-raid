class_name BiomeDef
extends Resource
## One biome: ground shape, the colours of its day-to-night cycle, particles
## and hazards. Gradients run left to right from the start of a run (0) to
## cycle_length metres (1).

enum Weather { NONE, RAIN, SNOW }
enum Ground { GRASS, DIRT, SAND }

## Stable name used in save data; never change it once shipped.
@export var id: String = ""
@export var display_name: String = ""
## Orbs needed to unlock this biome in the shop; 0 means owned from the start.
@export var price: int = 0
## Floods the low ground with water.
@export var has_water: bool = false
## Flies over a 3D scene (TerrainWorld, styled by ZoneLooks) instead of the flat scrolling ground.
@export var scene_3d: bool = false

@export_group("Ground")
## The texture over most of the land, in the low ground, and on the rises.
@export var ground_base: Ground = Ground.GRASS
@export var ground_low: Ground = Ground.SAND
@export var ground_high: Ground = Ground.DIRT
## How much snow lies on the ground, 0 to 1.
@export_range(0.0, 1.0) var snow: float = 0.0
## How much scenery stands on the ground (1 is the usual amount), and what
## share of it is trees rather than sandbags, barrels and oil stains.
@export var scenery: float = 1.0
@export_range(0.0, 1.0) var tree_share: float = 0.8

@export_group("Terrain")
## Peak hill height above and below the mean line.
@export var amplitude: float = 14.0
@export var frequency: float = 0.006
@export_range(1, 4) var octaves: int = 3
## Average downhill gradient; gives the glider height to trade for speed.
@export var mean_slope: float = 0.14

@export_group("Time of day")
## Metres flown to get from the first colour stop to the last.
@export var cycle_length: float = 3500.0
@export var sky_top: Gradient
@export var sky_horizon: Gradient
@export var fog: Gradient
@export var ground_top: Gradient
@export var ground_face: Gradient
## Glowing edge along the ground line.
@export var rim: Gradient
## Colour of the background ridges before haze is mixed in.
@export var silhouette: Gradient
## Where in the cycle (0 to 1) stars start to show and are fully out.
@export var stars_range: Vector2 = Vector2(0.45, 0.75)
@export var aurora_range: Vector2 = Vector2(0.8, 1.0)
@export var aurora_color: Color = Color(0.3, 1.0, 0.6)

@export_group("Particles")
@export var firefly_color: Color = Color(1.0, 0.85, 0.4)
@export var dust_color: Color = Color(1.0, 0.9, 0.8, 0.35)
@export var weather: Weather = Weather.NONE

@export_group("Hazards")
## How often each hazard appears, 0 (never) to 1 (every slot).
@export_range(0.0, 1.0) var spire_chance: float = 0.0
@export_range(0.0, 1.0) var gust_chance: float = 0.0
@export_range(0.0, 1.0) var dark_cloud_chance: float = 0.0


## Position in the day-to-night cycle for a distance flown, 0 to 1.
func cycle_position(distance: float) -> float:
	return clampf(distance / cycle_length, 0.0, 1.0)
