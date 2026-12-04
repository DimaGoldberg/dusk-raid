class_name Upgrades
extends RefCounted
## Weapon upgrades. Each track is bought one step at a time with credits
## earned in play, never with real money. Every track starts at level 1.

const BARRELS: String = "barrels"
const RATE: String = "rate"
const DAMAGE: String = "damage"
const PIERCE: String = "pierce"
const RACK: String = "rack"
const WARHEAD: String = "warhead"

## For each track: its name in the shop, what each level gives (level 1
## first), and the price of each step up.
const TRACKS: Dictionary = {
	BARRELS: {
		"title": "Gun barrels",
		"steps": ["Twin guns", "Third barrel", "Spread of five", "Wide spread of seven"],
		"prices": [80, 200, 450],
	},
	RATE: {
		"title": "Fire rate",
		"steps": ["Standard", "20% faster", "40% faster", "60% faster"],
		"prices": [60, 150, 350],
	},
	DAMAGE: {
		"title": "Bullet damage",
		"steps": ["Standard", "25% more", "50% more", "75% more"],
		"prices": [70, 170, 400],
	},
	PIERCE: {
		"title": "Piercing rounds",
		"steps": ["None", "Through one enemy", "Through two enemies"],
		"prices": [150, 400],
	},
	RACK: {
		"title": "Missile rack",
		"steps": ["Carry 8, start with 4", "Carry 10, start with 5", "Carry 12, start with 6"],
		"prices": [100, 250],
	},
	WARHEAD: {
		"title": "Missile warhead",
		"steps": ["Standard", "30% bigger blast", "60% bigger blast"],
		"prices": [120, 300],
	},
}
const RATE_STEP: float = 0.2
const DAMAGE_STEP: float = 0.25
const WARHEAD_STEP: float = 0.3
const RACK_CARRY_STEP: int = 2
## Angle between neighbouring spread barrels, in radians.
const SPREAD_ANGLE: float = 0.11


static func max_level(track: String) -> int:
	return TRACKS[track]["steps"].size()


static func clamp_level(track: String, level: int) -> int:
	return clampi(level, 1, max_level(track))


## Credits to go from this level to the next, or 0 at the top level.
static func price(track: String, level: int) -> int:
	var prices: Array = TRACKS[track]["prices"]
	return prices[level - 1] if level >= 1 and level <= prices.size() else 0


## What a level of a track gives, as shown in the shop.
static func step_name(track: String, level: int) -> String:
	return TRACKS[track]["steps"][clamp_level(track, level) - 1]


## One entry per barrel: x is how far out from the jet's centre it sits (in
## units of the tuning's barrel offset), y is the angle its shots leave at.
static func barrels(level: int) -> Array[Vector2]:
	var list: Array[Vector2] = [Vector2(-1.0, 0.0), Vector2(1.0, 0.0)]
	if level >= 2:
		list.append(Vector2(0.0, 0.0))
	if level >= 3:
		list.append(Vector2(-1.7, -SPREAD_ANGLE))
		list.append(Vector2(1.7, SPREAD_ANGLE))
	if level >= 4:
		list.append(Vector2(-2.3, -SPREAD_ANGLE * 2.2))
		list.append(Vector2(2.3, SPREAD_ANGLE * 2.2))
	return list


## Seconds between volleys.
static func fire_interval(level: int, tuning: CombatTuning) -> float:
	return tuning.fire_interval / (1.0 + RATE_STEP * (level - 1))


## Damage of one bullet.
static func bullet_damage(level: int, tuning: CombatTuning) -> float:
	return tuning.bullet_damage * (1.0 + DAMAGE_STEP * (level - 1))


## How many enemies a bullet passes through before it stops at the next one.
static func pierce(level: int) -> int:
	return level - 1


static func max_missiles(level: int, tuning: CombatTuning) -> int:
	return tuning.max_missiles + RACK_CARRY_STEP * (level - 1)


static func start_missiles(level: int, tuning: CombatTuning) -> int:
	return tuning.start_missiles + (level - 1)


## Multiplier on a missile's damage and blast radius.
static func blast_scale(level: int) -> float:
	return 1.0 + WARHEAD_STEP * (level - 1)
