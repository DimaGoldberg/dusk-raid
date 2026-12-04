class_name ZoneLooks
extends RefCounted
## How each zone's 3D land looks (see TerrainWorld): where water lies, the
## ground textures, snow, light and the scenery that grows there. Models are
## from the 3TD Tropical pack (assets/tropical/); ground textures are in
## assets/tropical/ground/.
##
## Heights: the land is a noise map from 0 to 1. Below sea is water; from sea
## to inland is the shore; from inland to hills is open land; above is hills.
## Each scenery kind names where it grows: sea, shallows, beach, land, hills,
## or shore (a jetty built out from the water's edge).

const PALM_COAST: Dictionary = {
	"sea": 0.40, "inland": 0.47, "hills": 0.63,
	"shore": "sand", "wet": "wet_sand", "land": "grass", "high": "rock_grass",
	"shore_tint": Color(1, 1, 1), "land_tint": Color(0.78, 1.0, 0.6), "high_tint": Color(0.85, 0.95, 0.8),
	"shallow": Color(0.18, 0.58, 0.6), "deep": Color(0.04, 0.2, 0.36), "background": Color(0.05, 0.25, 0.4),
	"sun": [Color(1.0, 0.97, 0.9), Color(1.0, 0.62, 0.38)], "sun_energy": Vector2(0.95, 0.6),
	"ambient": Color(0.62, 0.72, 0.82), "ambient_energy": Vector2(0.4, 0.28), "density": 5,
	"kinds": [
		{"model": "palm_1", "where": ["beach"], "weight": 4.0, "scale": Vector2(0.8, 1.2), "count": 48},
		{"model": "palm_2", "where": ["beach", "land"], "weight": 3.0, "scale": Vector2(0.8, 1.15), "count": 48},
		{"model": "palm_3", "where": ["beach"], "weight": 3.0, "scale": Vector2(0.8, 1.2), "count": 48},
		{"model": "beach_palm", "where": ["beach"], "weight": 2.0, "scale": Vector2(0.9, 1.3), "count": 32},
		{"model": "queens_palm", "where": ["land"], "weight": 3.0, "scale": Vector2(0.9, 1.4), "count": 48},
		{"model": "banana", "where": ["land"], "weight": 4.0, "scale": Vector2(0.8, 1.3), "count": 64},
		{"model": "fern", "where": ["land", "hills"], "weight": 6.0, "scale": Vector2(1.2, 2.2), "count": 96},
		{"model": "elephant_ear", "where": ["land"], "weight": 5.0, "scale": Vector2(1.0, 1.8), "count": 80},
		{"model": "bush", "where": ["land", "hills"], "weight": 3.0, "scale": Vector2(0.5, 0.8), "count": 48},
		{"model": "beach_rock", "where": ["beach", "shallows"], "weight": 1.2, "scale": Vector2(0.6, 1.2), "count": 32},
		{"model": "stone", "where": ["land", "hills"], "weight": 1.0, "scale": Vector2(0.5, 1.0), "count": 24},
		{"model": "rock_group", "where": ["hills"], "weight": 0.7, "scale": Vector2(0.3, 0.5), "count": 12},
		{"model": "hut", "where": ["land"], "weight": 0.25, "scale": Vector2(0.55, 0.7), "count": 8},
		{"model": "crate", "where": ["beach", "land"], "weight": 0.4, "scale": Vector2(1.0, 1.4), "count": 16},
		{"model": "jetty", "where": ["shore"], "weight": 1.0, "scale": Vector2(0.6, 0.75), "count": 6},
	],
}

## Rolling grassland and woods by small lakes, in warm late-afternoon light.
const EMBER_HILLS: Dictionary = {
	"sea": 0.30, "inland": 0.34, "hills": 0.62,
	"shore": "pebbles", "wet": "wet_sand", "land": "meadow", "high": "layered_rock",
	"shore_tint": Color(0.95, 0.9, 0.85), "land_tint": Color(1.0, 0.92, 0.62), "high_tint": Color(1.0, 0.85, 0.7),
	"shallow": Color(0.2, 0.42, 0.36), "deep": Color(0.06, 0.18, 0.2), "background": Color(0.2, 0.25, 0.15),
	"sun": [Color(1.0, 0.88, 0.7), Color(1.0, 0.45, 0.25)], "sun_energy": Vector2(0.95, 0.65),
	"ambient": Color(0.8, 0.7, 0.6), "ambient_energy": Vector2(0.38, 0.26), "density": 4,
	"kinds": [
		{"model": "copal", "where": ["land"], "weight": 3.0, "scale": Vector2(0.5, 0.8), "count": 40},
		{"model": "ciaba", "where": ["land"], "weight": 1.5, "scale": Vector2(0.7, 1.0), "count": 20},
		{"model": "cecropia", "where": ["land", "beach"], "weight": 2.0, "scale": Vector2(0.6, 0.9), "count": 32},
		{"model": "bush", "where": ["land", "hills"], "weight": 5.0, "scale": Vector2(0.6, 1.0), "count": 72},
		{"model": "fern", "where": ["land"], "weight": 2.0, "scale": Vector2(1.0, 1.6), "count": 40},
		{"model": "beach_grass", "where": ["beach", "land"], "weight": 4.0, "scale": Vector2(6.0, 9.6), "count": 64},
		{"model": "small_stone", "where": ["beach", "land"], "weight": 1.5, "scale": Vector2(1.76, 3.3), "count": 32},
		{"model": "stone", "where": ["hills"], "weight": 2.0, "scale": Vector2(0.6, 1.1), "count": 32},
		{"model": "rock_group", "where": ["hills"], "weight": 1.0, "scale": Vector2(0.3, 0.5), "count": 16},
		{"model": "square_rock", "where": ["hills"], "weight": 1.0, "scale": Vector2(0.5, 0.9), "count": 16},
		{"model": "hut_2", "where": ["land"], "weight": 0.2, "scale": Vector2(0.55, 0.7), "count": 6},
		{"model": "crate_2", "where": ["land"], "weight": 0.3, "scale": Vector2(1.0, 1.4), "count": 10},
	],
}

## Snowfields over frozen lakes, with snow-laden trees and a few rocks.
## model_snow is how much snow lies on the scenery; snow is on the ground.
const AURORA_TUNDRA: Dictionary = {
	"sea": 0.36, "inland": 0.40, "hills": 0.60, "snow": 1.0, "ice": true,
	"shore": "pebbles", "wet": "pebbles", "land": "lawn", "high": "layered_rock",
	"shore_tint": Color(0.85, 0.9, 1.0), "land_tint": Color(0.8, 0.9, 0.85), "high_tint": Color(0.8, 0.85, 0.95),
	"shallow": Color(0.62, 0.78, 0.86), "deep": Color(0.4, 0.58, 0.72), "background": Color(0.7, 0.78, 0.86),
	"sun": [Color(0.92, 0.95, 1.0), Color(0.75, 0.6, 1.0)], "sun_energy": Vector2(0.85, 0.55),
	"ambient": Color(0.6, 0.7, 0.9), "ambient_energy": Vector2(0.45, 0.32), "density": 3, "model_snow": 0.55,
	"kinds": [
		{"model": "cecropia", "where": ["land", "hills"], "weight": 4.0, "scale": Vector2(0.5, 0.8), "count": 48},
		{"model": "copal", "where": ["land"], "weight": 2.0, "scale": Vector2(0.4, 0.6), "count": 24},
		{"model": "bush", "where": ["land", "beach"], "weight": 2.0, "scale": Vector2(0.5, 0.9), "count": 32},
		{"model": "stone", "where": ["hills", "beach"], "weight": 1.0, "scale": Vector2(0.3, 0.6), "count": 16},
		{"model": "small_stone", "where": ["beach", "land"], "weight": 2.0, "scale": Vector2(2.2, 3.96), "count": 32},
		{"model": "rock_group", "where": ["hills"], "weight": 0.5, "scale": Vector2(0.25, 0.4), "count": 8},
		{"model": "square_rock", "where": ["hills"], "weight": 0.8, "scale": Vector2(0.3, 0.6), "count": 12},
		{"model": "hut_2", "where": ["land"], "weight": 0.15, "scale": Vector2(0.55, 0.7), "count": 4},
	],
}

## Dunes and bare rock under a moon, with palms only at the rare oasis.
const NIGHT_DESERT: Dictionary = {
	"sea": 0.24, "inland": 0.29, "hills": 0.68,
	"shore": "wet_sand", "wet": "wet_sand", "land": "sand", "high": "layered_rock",
	"shore_tint": Color(0.85, 0.85, 0.75), "land_tint": Color(1.15, 0.95, 0.68), "high_tint": Color(1.0, 0.75, 0.55),
	"shallow": Color(0.15, 0.45, 0.45), "deep": Color(0.03, 0.15, 0.25), "background": Color(0.1, 0.1, 0.2),
	"sun": [Color(1.0, 0.85, 0.65), Color(0.7, 0.72, 1.0)], "sun_energy": Vector2(0.75, 0.5),
	"ambient": Color(0.6, 0.58, 0.7), "ambient_energy": Vector2(0.38, 0.3), "density": 2,
	"kinds": [
		{"model": "palm_1", "where": ["beach"], "weight": 4.0, "scale": Vector2(0.8, 1.2), "count": 24},
		{"model": "beach_palm", "where": ["beach"], "weight": 3.0, "scale": Vector2(0.9, 1.3), "count": 24},
		{"model": "beach_grass", "where": ["beach", "land"], "weight": 2.0, "scale": Vector2(4.8, 7.8), "count": 40},
		{"model": "small_stone", "where": ["land"], "weight": 0.8, "scale": Vector2(2.2, 3.96), "count": 32},
		{"model": "beach_rock", "where": ["land", "hills"], "weight": 1.5, "scale": Vector2(0.6, 1.2), "count": 24},
		{"model": "square_rock", "where": ["hills"], "weight": 2.0, "scale": Vector2(0.7, 1.3), "count": 24},
		{"model": "rock_group", "where": ["hills"], "weight": 1.0, "scale": Vector2(0.35, 0.6), "count": 16},
		{"model": "crate_2", "where": ["land"], "weight": 0.3, "scale": Vector2(1.0, 1.4), "count": 10},
		{"model": "hut", "where": ["beach"], "weight": 0.3, "scale": Vector2(0.55, 0.7), "count": 4},
	],
}

## A drowned jungle: more water than land, bamboo and palms on the islands.
const SUNKEN_VALLEY: Dictionary = {
	"sea": 0.50, "inland": 0.54, "hills": 0.68,
	"shore": "wet_sand", "wet": "wet_sand", "land": "lawn", "high": "rock_grass",
	"shore_tint": Color(0.85, 0.85, 0.75), "land_tint": Color(0.85, 1.05, 0.65), "high_tint": Color(0.75, 0.9, 0.7),
	"shallow": Color(0.32, 0.55, 0.45), "deep": Color(0.08, 0.28, 0.32), "background": Color(0.1, 0.2, 0.18),
	"sun": [Color(0.9, 1.0, 0.9), Color(1.0, 0.75, 0.55)], "sun_energy": Vector2(0.8, 0.55),
	"ambient": Color(0.6, 0.75, 0.7), "ambient_energy": Vector2(0.55, 0.36), "density": 5,
	"kinds": [
		{"model": "bamboo", "where": ["land"], "weight": 4.0, "scale": Vector2(0.4, 0.6), "count": 56},
		{"model": "banana", "where": ["land"], "weight": 3.0, "scale": Vector2(0.8, 1.3), "count": 48},
		{"model": "elephant_ear", "where": ["land", "beach"], "weight": 3.0, "scale": Vector2(1.0, 1.8), "count": 48},
		{"model": "fern", "where": ["land", "hills"], "weight": 3.0, "scale": Vector2(1.2, 2.0), "count": 48},
		{"model": "cecropia", "where": ["land", "hills"], "weight": 2.0, "scale": Vector2(0.6, 1.0), "count": 32},
		{"model": "queens_palm", "where": ["beach", "land"], "weight": 2.0, "scale": Vector2(0.9, 1.3), "count": 32},
		{"model": "beach_grass", "where": ["beach"], "weight": 3.0, "scale": Vector2(6.0, 9.6), "count": 40},
		{"model": "beach_rock", "where": ["beach", "shallows"], "weight": 1.5, "scale": Vector2(0.6, 1.2), "count": 32},
		{"model": "hut_2", "where": ["beach"], "weight": 0.3, "scale": Vector2(0.55, 0.7), "count": 8},
		{"model": "jetty", "where": ["shore"], "weight": 1.0, "scale": Vector2(0.6, 0.75), "count": 10},
	],
}

const BY_ZONE: Dictionary = {
	"palm_coast": PALM_COAST,
	"ember_hills": EMBER_HILLS,
	"aurora_tundra": AURORA_TUNDRA,
	"night_desert": NIGHT_DESERT,
	"sunken_valley": SUNKEN_VALLEY,
}


## A zone's look; an unknown zone gets the palm coast.
static func for_zone(id: String) -> Dictionary:
	return BY_ZONE.get(id, PALM_COAST)
