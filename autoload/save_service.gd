extends Node
## Persistent player data, kept in a ConfigFile under user://.

signal changed

const SECTION: String = "player"
## Every saved property, by name.
const FIELDS: Array[String] = [
	"best_score", "credits", "owned", "purchases",
	"equipped_jet", "equipped_trail", "selected_biome", "zones_version",
	"music_volume", "sfx_volume", "haptics", "ad_free",
	"sessions", "runs_played", "runs_since_interstitial",
	"daily_date", "daily_best", "gun_level", "upgrades",
]

var path: String = "user://save.cfg"

var best_score: float = 0.0
## Credits banked across all runs; the shop currency.
var credits: int = 0
## Ids of the jets, exhausts and zones the player owns.
var owned: Array[String] = []
## Ids of the real-money products the player has bought.
var purchases: Array[String] = []
var equipped_jet: String = "ba2"
var equipped_trail: String = "sparks"
var selected_biome: String = "palm_coast"
var music_volume: float = 0.8
var sfx_volume: float = 1.0
var haptics: bool = true
var ad_free: bool = false
## Times the app has been opened.
var sessions: int = 0
var runs_played: int = 0
var runs_since_interstitial: int = 0
## Date (YYYY-MM-DD) of the last daily challenge played, and the best that day.
var daily_date: String = ""
var daily_best: float = 0.0
## Level of each weapon upgrade track, by track id; a track not listed is at level 1.
var upgrades: Dictionary = {}
## The single gun level of older saves; turned into upgrade tracks on load.
var gun_level: int = 1
## Version of the zone and jet lists this save was last loaded with.
var zones_version: int = 3

var _defaults: Dictionary = {}


func _init() -> void:
	for field: String in FIELDS:
		var value: Variant = get(field)
		_defaults[field] = value.duplicate() if value is Array or value is Dictionary else value


func _ready() -> void:
	load_data()


func load_data() -> void:
	var file: ConfigFile = ConfigFile.new()
	# A missing or unreadable file just means a fresh start.
	var loaded: bool = file.load(path) == OK
	for field: String in FIELDS:
		var value: Variant = _defaults[field]
		if loaded:
			value = file.get_value(SECTION, field, value)
		if value is Array:
			(get(field) as Array).assign(value)
		elif value is Dictionary:
			set(field, value.duplicate())
		else:
			set(field, value)
	_convert_old_gun_level()
	_move_to_new_first_zone()
	for id: String in Catalog.free_ids():
		if not owned.has(id):
			owned.append(id)
	changed.emit()


func save_data() -> void:
	var file: ConfigFile = ConfigFile.new()
	for field: String in FIELDS:
		file.set_value(SECTION, field, get(field))
	var error: Error = file.save(path)
	if error != OK:
		push_warning("Could not save progress to %s (error %d)" % [path, error])
	changed.emit()


## Banks a run's result and returns true if it set a new best score.
func record_run(score: float, credits_earned: int) -> bool:
	var is_best: bool = score > best_score
	if is_best:
		best_score = score
	credits += credits_earned
	save_data()
	return is_best


## Counts a finished run toward the ad pacing. Call once per run, not per continue.
func count_run() -> void:
	runs_played += 1
	runs_since_interstitial += 1
	save_data()


## Records a daily challenge result; returns true if it beat today's best.
func record_daily(date: String, score: float) -> bool:
	if date != daily_date:
		daily_date = date
		daily_best = 0.0
	var is_best: bool = score > daily_best
	if is_best:
		daily_best = score
	save_data()
	return is_best


func owns(id: String) -> bool:
	return owned.has(id)


func unlock(id: String) -> void:
	if not owned.has(id):
		owned.append(id)
		save_data()


## Takes credits for something bought on the spot. Returns false, changing
## nothing, if the player cannot afford it.
func spend(price: int) -> bool:
	if credits < price:
		return false
	credits -= price
	save_data()
	return true


func upgrade_level(track: String) -> int:
	return Upgrades.clamp_level(track, upgrades.get(track, 1))


## Pays for the next level of a weapon upgrade. Returns false, changing
## nothing, if the track is already at its top level or the player cannot
## afford it.
func buy_upgrade(track: String) -> bool:
	var level: int = upgrade_level(track)
	var price: int = Upgrades.price(track, level)
	if level >= Upgrades.max_level(track) or credits < price:
		return false
	credits -= price
	upgrades[track] = level + 1
	save_data()
	return true


## Older saves had one gun level from 1 to 5. Each of its steps becomes the
## matching track level, so nobody loses what they paid for.
## Saves made before Palm Coast existed start in Ember Hills, the old first
## zone; they move to Palm Coast, the new first zone, once. A zone chosen in
## the shop is left alone.
func _move_to_new_first_zone() -> void:
	if zones_version < 2 and selected_biome == "ember_hills":
		selected_biome = "palm_coast"
	# Version 3 brought the BA-2 as the new first craft.
	if zones_version < 3 and equipped_jet == "paper_dart":
		equipped_jet = "ba2"
	zones_version = 3


func _convert_old_gun_level() -> void:
	if gun_level <= 1:
		return
	var old: int = gun_level
	gun_level = 1
	if not upgrades.is_empty():
		return
	if old >= 2:
		upgrades[Upgrades.RATE] = 2
	if old >= 3:
		upgrades[Upgrades.BARRELS] = 2
	if old >= 4:
		upgrades[Upgrades.BARRELS] = 3
	if old >= 5:
		upgrades[Upgrades.DAMAGE] = 3


## Pays for and unlocks an item. Returns false, changing nothing, if the
## player cannot afford it.
func buy(id: String, price: int) -> bool:
	if owned.has(id):
		return true
	if credits < price:
		return false
	credits -= price
	owned.append(id)
	save_data()
	return true
