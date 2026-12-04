class_name Enemy
extends RefCounted
## One enemy aircraft: what it is and where it is. EnemyField moves, fires
## and draws them.

enum Kind { DRONE, WEAVER, GUNSHIP, BOSS, METEOR, TANK, STRIKER, UFO, CARRIER, ACE, HEAVY_TANK, FIELD_TANK, ARMOURED_CAR }

## Base values per kind. hp grows with the wave level; see setup().
const STATS: Dictionary = {
	Kind.DRONE: {"hp": 2.0, "radius": 28.0, "speed": 270.0, "score": 10, "credits": 1},
	Kind.WEAVER: {"hp": 4.0, "radius": 30.0, "speed": 190.0, "score": 25, "credits": 2},
	Kind.GUNSHIP: {"hp": 14.0, "radius": 46.0, "speed": 150.0, "score": 80, "credits": 5},
	Kind.BOSS: {"hp": 140.0, "radius": 84.0, "speed": 120.0, "score": 600, "credits": 15},
	Kind.METEOR: {"hp": 4.0, "radius": 40.0, "speed": 150.0, "score": 15, "credits": 1},
	# Tanks sit on the ground, so their speed is the land's, not their own.
	Kind.TANK: {"hp": 7.0, "radius": 36.0, "speed": 0.0, "score": 40, "credits": 3},
	# Lines up over the jet, then dives straight at where it was.
	Kind.STRIKER: {"hp": 3.0, "radius": 30.0, "speed": 240.0, "score": 30, "credits": 2},
	# Drifts down slowly, throwing out rings of shots.
	Kind.UFO: {"hp": 9.0, "radius": 38.0, "speed": 95.0, "score": 60, "credits": 4},
	# Holds at the top and keeps launching drones until it is destroyed.
	Kind.CARRIER: {"hp": 22.0, "radius": 52.0, "speed": 120.0, "score": 120, "credits": 8},
	# Sweeps from side to side, sniping with fast single shots, then leaves.
	Kind.ACE: {"hp": 6.0, "radius": 30.0, "speed": 230.0, "score": 50, "credits": 3},
	Kind.HEAVY_TANK: {"hp": 18.0, "radius": 44.0, "speed": 0.0, "score": 90, "credits": 6},
	# The T-12, a 3D model: a turret that tracks the jet and fires shells in pairs.
	Kind.FIELD_TANK: {"hp": 11.0, "radius": 40.0, "speed": 0.0, "score": 60, "credits": 4},
	# A six-wheeled armoured car that swerves along the ground under its own power.
	Kind.ARMOURED_CAR: {"hp": 5.0, "radius": 30.0, "speed": 130.0, "score": 35, "credits": 3},
}
## Share of extra hp per wave level.
const HP_GROWTH: float = 0.025

var kind: Kind = Kind.DRONE
var position: Vector2 = Vector2.ZERO
var hp: float = 1.0
var max_hp: float = 1.0
var radius: float = 20.0
var speed: float = 200.0
## Wave level this enemy belongs to; later waves shoot faster.
var level: int = 0
var age: float = 0.0
## The x the enemy weaves or strafes around.
var anchor_x: float = 0.0
## A per-enemy offset so formations do not move in perfect step.
var offset: float = 0.0
var fire_timer: float = 1.0
## Counts down after a hit, for the white flash.
var flash: float = 0.0
## Which way the enemy points, as an angle from straight down: a tank's
## turret, or a striker's nose.
var aim: float = 0.0
## Ground units drawn from 3D models: which way the hull points, as for aim.
var heading: float = 0.0
## Strikers only: the velocity of the dive, once it has begun.
var dive: Vector2 = Vector2.ZERO
## The route this enemy flies, or null if it comes down in its kind's own way.
var path: FlightPath
## Bosses only: which of the four bosses this is (see BossBrain).
var style: int = 0
## Bosses only: counters the boss's routine uses to pace what it does.
var counter: int = 0
var volley: int = 0


func setup(enemy_kind: Kind, at: Vector2, wave_level: int, random_offset: float) -> void:
	var stats: Dictionary = STATS[enemy_kind]
	kind = enemy_kind
	position = at
	anchor_x = at.x
	level = wave_level
	offset = random_offset
	max_hp = stats["hp"] * (1.0 + HP_GROWTH * wave_level)
	hp = max_hp
	radius = stats["radius"]
	speed = stats["speed"]
	fire_timer = 0.8 + random_offset * 0.2


func score() -> int:
	return STATS[kind]["score"]


func credits() -> int:
	return STATS[kind]["credits"]


## Applies damage and returns true if that destroyed the enemy.
func take_damage(amount: float) -> bool:
	if hp <= 0.0:
		return false
	hp -= amount
	flash = 0.08
	return hp <= 0.0


func is_alive() -> bool:
	return hp > 0.0


## True for things on the ground, which the jet flies over rather than into.
func is_grounded() -> bool:
	return kind in [Kind.TANK, Kind.HEAVY_TANK, Kind.FIELD_TANK, Kind.ARMOURED_CAR]
