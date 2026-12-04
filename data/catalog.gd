class_name Catalog
extends RefCounted
## Everything the player can own or select: jets, exhaust colours and zones.
## The first entry of each list is free and is the default.

const JETS: Array = [
	preload("res://data/cosmetics/ba2.tres"),
	preload("res://data/cosmetics/paper_dart.tres"),
	preload("res://data/cosmetics/ember_kite.tres"),
	preload("res://data/cosmetics/moon_moth.tres"),
	preload("res://data/cosmetics/aurora_wing.tres"),
	preload("res://data/cosmetics/spitfire.tres"),
	preload("res://data/cosmetics/challenger.tres"),
	preload("res://data/cosmetics/zenith.tres"),
]
const TRAILS: Array = [
	preload("res://data/cosmetics/sparks.tres"),
	preload("res://data/cosmetics/comet.tres"),
	preload("res://data/cosmetics/petals.tres"),
	preload("res://data/cosmetics/starlight.tres"),
]
const BIOMES: Array = [
	preload("res://data/biomes/palm_coast.tres"),
	preload("res://data/biomes/ember_hills.tres"),
	preload("res://data/biomes/aurora_tundra.tres"),
	preload("res://data/biomes/night_desert.tres"),
	preload("res://data/biomes/sunken_valley.tres"),
]


static func jet(id: String) -> CosmeticDef:
	return _find(JETS, id)


static func trail(id: String) -> CosmeticDef:
	return _find(TRAILS, id)


static func biome(id: String) -> BiomeDef:
	return _find(BIOMES, id)


## Ids of everything that is free, which every player owns from the start.
static func free_ids() -> Array[String]:
	var ids: Array[String] = []
	for item: Resource in JETS + TRAILS + BIOMES:
		if item.price == 0:
			ids.append(item.id)
	return ids


## The zone for a daily challenge: the same for everyone on a given date.
static func daily_biome(date: String) -> BiomeDef:
	return BIOMES[absi(hash(date)) % BIOMES.size()]


static func daily_seed(date: String) -> int:
	return hash("dusk-raid-daily-" + date)


## Falls back to the first (free) entry if the id is unknown, so an old or
## damaged save can never leave the game without a jet, exhaust or zone.
static func _find(items: Array, id: String) -> Resource:
	for item: Resource in items:
		if item.id == id:
			return item
	return items[0]
