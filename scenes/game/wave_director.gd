class_name WaveDirector
extends RefCounted
## Decides what each wave contains. A wave comes from the run seed and its
## number alone, so the same seed always gives the same run (which is what
## makes the daily challenge the same for everyone).
##
## Every level has a theme that sets which enemies come, in what formations
## and from which edges of the screen, so no two levels in a row fight alike:
##   PATROL  - classic formations from the top, with files sweeping in from the sides.
##   AMBUSH  - attacks from the sides and from behind the jet.
##   ARMOUR  - tank columns on the ground under gunships, carriers and walls of drones.
##   SWARM   - snakes, rings and loops of many small enemies.

enum LevelTheme { PATROL, AMBUSH, ARMOUR, SWARM }

const THEME_NAMES: Array[String] = ["Patrol", "Ambush", "Armoured column", "Swarm"]
## A boss arrives on every wave whose number is a multiple of this.
const BOSS_EVERY: int = 8
## Seconds between waves at the start, the least it shrinks to, and the
## shrink per wave.
const GAP_START: float = 4.2
const GAP_MIN: float = 3.0
const GAP_STEP: float = 0.04
## Waves of each level that always bring tanks, and the chance on any other wave.
const TANK_WAVES: Array[int] = [2, 5]
const TANK_CHANCE: float = 0.2
## Share of tanks that are T-12s, and how often armoured cars join the tanks.
const FIELD_TANK_SHARE: float = 0.4
const CAR_CHANCE: float = 0.45
## In an ARMOUR level every wave has tanks under it.
const ARMOUR_TANK_CHANCE: float = 1.0


## One enemy to bring in.
class Spawn:
	extends RefCounted
	var kind: Enemy.Kind
	## Where across the screen, 0 (left edge) to 1 (right edge).
	var across: float
	## Seconds after the wave starts.
	var delay: float
	## The route it flies, or null to come down from the top in its own way.
	var path: FlightPath
	## For a boss: which of the four bosses it is.
	var style: int = 0

	func _init(spawn_kind: Enemy.Kind, spawn_across: float, spawn_delay: float, route: FlightPath = null) -> void:
		kind = spawn_kind
		across = spawn_across
		delay = spawn_delay
		path = route


var _seed: int


func _init(run_seed: int) -> void:
	_seed = run_seed


## number counts from 1.
func is_boss_wave(number: int) -> bool:
	return number % BOSS_EVERY == 0


static func level_of(number: int) -> int:
	return (number - 1) / BOSS_EVERY + 1


static func theme_of_level(level: int) -> LevelTheme:
	return ((level - 1) % THEME_NAMES.size()) as LevelTheme


static func theme_name(level: int) -> String:
	return THEME_NAMES[theme_of_level(level)]


## Seconds to wait after this wave before the next one starts.
func gap_after(number: int) -> float:
	return maxf(GAP_START - GAP_STEP * number, GAP_MIN)


## Everything that arrives in a wave. number counts from 1.
func wave(number: int) -> Array[Spawn]:
	var spawns: Array[Spawn] = []
	var level: int = level_of(number)
	var theme: LevelTheme = theme_of_level(level)
	if is_boss_wave(number):
		var boss: Spawn = Spawn.new(Enemy.Kind.BOSS, 0.5, 0.0)
		boss.style = theme
		spawns.append(boss)
		return spawns
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(_seed, number))
	var in_level: int = (number - 1) % BOSS_EVERY + 1
	# How much bigger formations get: a little per wave, more per level.
	var extra: int = (level - 1) + in_level / 4

	var formations: Array[Callable] = _formations(theme, level, in_level)
	formations[rng.randi_range(0, formations.size() - 1)].call(spawns, rng, extra)
	_add_ground_escort(spawns, rng, theme, number, in_level)
	return spawns


## The formations a wave may pick from. Each level opens with its theme's
## simpler ones and brings in the rest from its third wave.
func _formations(theme: LevelTheme, level: int, in_level: int) -> Array[Callable]:
	var list: Array[Callable] = []
	var early: bool = in_level <= 2
	match theme:
		LevelTheme.PATROL:
			# The very first wave of a run is the gentlest thing there is.
			if level == 1 and in_level == 1:
				list = [_line]
				return list
			list = [_line, _stream, _arrowhead]
			if not early:
				list.append_array([_side_file, _snake, _weavers, _strikers, _loop])
		LevelTheme.AMBUSH:
			list = [_side_file, _crossfire, _arrowhead]
			if not early:
				list.append_array([_from_behind, _pincer, _aces, _strikers, _meteors, _weaver_sweep])
		LevelTheme.ARMOUR:
			list = [_tank_column, _wall, _line]
			if not early:
				list.append_array([_gunships, _carrier, _tank_column, _ufos, _pincer])
		LevelTheme.SWARM:
			list = [_snake, _stream, _ring]
			if not early:
				list.append_array([_double_snake, _loop, _ring_with_core, _ufos, _crossfire, _from_behind])
	return list


## Tanks rolling in under whatever else the wave brings.
func _add_ground_escort(spawns: Array[Spawn], rng: RandomNumberGenerator, theme: LevelTheme, number: int, in_level: int) -> void:
	var chance: float = ARMOUR_TANK_CHANCE if theme == LevelTheme.ARMOUR else TANK_CHANCE
	if not (in_level in TANK_WAVES or (number > 2 and rng.randf() < chance)):
		return
	var lane: float = rng.randf_range(0.1, 0.9)
	for i: int in mini(1 + number / 10, 3):
		spawns.append(Spawn.new(_tank_kind(rng), lane + rng.randf_range(-0.06, 0.06), 0.8 + i * 0.6))
	# Armoured cars race along the ground on the other side.
	if number > 2 and rng.randf() < CAR_CHANCE:
		for i: int in 2:
			spawns.append(Spawn.new(Enemy.Kind.ARMOURED_CAR, 1.0 - lane + (i - 0.5) * 0.12, 1.2 + i * 0.4))
	# From the second level on, a heavy tank sometimes leads the column.
	if number > BOSS_EVERY and rng.randf() < 0.5:
		spawns.append(Spawn.new(Enemy.Kind.HEAVY_TANK, lane, 0.2))


# ---- formations that come down from the top ----

## Drones side by side across the screen.
func _line(spawns: Array[Spawn], _rng: RandomNumberGenerator, extra: int) -> void:
	var count: int = mini(4 + extra / 2, 7)
	for i: int in count:
		spawns.append(Spawn.new(Enemy.Kind.DRONE, (i + 0.5) / count, 0.0))


## Drones one after another down a single lane.
func _stream(spawns: Array[Spawn], rng: RandomNumberGenerator, extra: int) -> void:
	var lane: float = rng.randf_range(0.15, 0.85)
	for i: int in mini(5 + extra / 2, 10):
		spawns.append(Spawn.new(Enemy.Kind.DRONE, lane, i * 0.28))


## Five drones in a V, point first.
func _arrowhead(spawns: Array[Spawn], rng: RandomNumberGenerator, _extra: int) -> void:
	var centre: float = rng.randf_range(0.3, 0.7)
	for i: int in range(-2, 3):
		spawns.append(Spawn.new(Enemy.Kind.DRONE, centre + i * 0.11, absi(i) * 0.3))


## A row of drones right across the screen with one gap to slip through.
func _wall(spawns: Array[Spawn], rng: RandomNumberGenerator, _extra: int) -> void:
	var slots: int = 7
	var gap: int = rng.randi_range(1, slots - 3)
	for i: int in slots:
		if i != gap and i != gap + 1:
			spawns.append(Spawn.new(Enemy.Kind.DRONE, (i + 0.5) / slots, 0.0))


## Weavers in two lanes, alternating.
func _weavers(spawns: Array[Spawn], rng: RandomNumberGenerator, extra: int) -> void:
	var lanes: Array[float] = [rng.randf_range(0.2, 0.4), rng.randf_range(0.6, 0.8)]
	for i: int in mini(2 + extra / 2, 6):
		spawns.append(Spawn.new(Enemy.Kind.WEAVER, lanes[i % 2], i * 0.55))


func _strikers(spawns: Array[Spawn], rng: RandomNumberGenerator, extra: int) -> void:
	_spread(spawns, rng, Enemy.Kind.STRIKER, mini(3 + extra / 2, 6), 0.45)


func _ufos(spawns: Array[Spawn], rng: RandomNumberGenerator, extra: int) -> void:
	_spread(spawns, rng, Enemy.Kind.UFO, mini(1 + extra / 2, 3), 1.2)


func _aces(spawns: Array[Spawn], rng: RandomNumberGenerator, extra: int) -> void:
	_spread(spawns, rng, Enemy.Kind.ACE, mini(2 + extra / 3, 4), 0.9)


## Gunships spread across the screen, each with a pair of drone escorts.
func _gunships(spawns: Array[Spawn], rng: RandomNumberGenerator, extra: int) -> void:
	var count: int = mini(1 + extra / 3, 3)
	for i: int in count:
		var across: float = (i + 0.5) / count + rng.randf_range(-0.06, 0.06)
		spawns.append(Spawn.new(Enemy.Kind.GUNSHIP, across, i * 0.6))
		spawns.append(Spawn.new(Enemy.Kind.DRONE, across - 0.1, i * 0.6 + 0.8))
		spawns.append(Spawn.new(Enemy.Kind.DRONE, across + 0.1, i * 0.6 + 0.8))


## One carrier with a pair of weavers flying cover.
func _carrier(spawns: Array[Spawn], rng: RandomNumberGenerator, _extra: int) -> void:
	var across: float = rng.randf_range(0.3, 0.7)
	spawns.append(Spawn.new(Enemy.Kind.CARRIER, across, 0.0))
	spawns.append(Spawn.new(Enemy.Kind.WEAVER, across - 0.25, 1.0))
	spawns.append(Spawn.new(Enemy.Kind.WEAVER, across + 0.25, 1.4))


## Rocks tumbling down at random places over a couple of seconds.
func _meteors(spawns: Array[Spawn], rng: RandomNumberGenerator, extra: int) -> void:
	for i: int in mini(3 + extra / 2, 8):
		spawns.append(Spawn.new(Enemy.Kind.METEOR, rng.randf_range(0.05, 0.95), rng.randf_range(0.0, 2.5)))


## A long column of tanks along one side, with drones overhead on the other.
func _tank_column(spawns: Array[Spawn], rng: RandomNumberGenerator, extra: int) -> void:
	var lane: float = rng.randf_range(0.12, 0.88)
	for i: int in mini(3 + extra / 2, 6):
		spawns.append(Spawn.new(_tank_kind(rng), lane + rng.randf_range(-0.07, 0.07), i * 0.55))
	for i: int in 3:
		spawns.append(Spawn.new(Enemy.Kind.DRONE, 1.0 - lane + (i - 1) * 0.1, 0.6 + i * 0.25))


## A light tank, or now and then a T-12.
func _tank_kind(rng: RandomNumberGenerator) -> Enemy.Kind:
	return Enemy.Kind.FIELD_TANK if rng.randf() < FIELD_TANK_SHARE else Enemy.Kind.TANK


## Several of one kind, spread evenly across the screen and arriving in turn.
func _spread(spawns: Array[Spawn], rng: RandomNumberGenerator, kind: Enemy.Kind, count: int, gap: float) -> void:
	var order: Array = range(count)
	# Shuffled with the wave's own generator, so the wave stays the same for a seed.
	for i: int in range(count - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var held: int = order[i]
		order[i] = order[j]
		order[j] = held
	for i: int in count:
		spawns.append(Spawn.new(kind, (order[i] + 0.5) / count + rng.randf_range(-0.04, 0.04), i * gap))


# ---- formations that fly a route ----

## A file of drones in from one side, dipping across the screen and out the other.
func _side_file(spawns: Array[Spawn], rng: RandomNumberGenerator, extra: int) -> void:
	var side: float = -1.0 if rng.randf() < 0.5 else 1.0
	var height: float = rng.randf_range(0.14, 0.3)
	for i: int in mini(5 + extra / 2, 9):
		spawns.append(Spawn.new(Enemy.Kind.DRONE, 0.5, i * 0.3, FlightPath.sweep(side, height, 0.14)))


## Two files crossing from opposite sides at different heights.
func _crossfire(spawns: Array[Spawn], rng: RandomNumberGenerator, extra: int) -> void:
	var high: float = rng.randf_range(0.12, 0.2)
	for i: int in mini(4 + extra / 2, 7):
		spawns.append(Spawn.new(Enemy.Kind.DRONE, 0.5, i * 0.32, FlightPath.sweep(-1.0, high, 0.08)))
		spawns.append(Spawn.new(Enemy.Kind.DRONE, 0.5, i * 0.32, FlightPath.sweep(1.0, high + 0.18, 0.08)))


## Weavers sweeping across, shooting as they go.
func _weaver_sweep(spawns: Array[Spawn], rng: RandomNumberGenerator, extra: int) -> void:
	var side: float = -1.0 if rng.randf() < 0.5 else 1.0
	for i: int in mini(3 + extra / 3, 5):
		spawns.append(Spawn.new(Enemy.Kind.WEAVER, 0.5, i * 0.6, FlightPath.sweep(side, 0.16, 0.1)))


## Drones climbing up from behind the jet, then turning to come back down.
func _from_behind(spawns: Array[Spawn], rng: RandomNumberGenerator, extra: int) -> void:
	var count: int = mini(3 + extra / 3, 5)
	for i: int in count:
		var across: float = (i + 0.5) / count + rng.randf_range(-0.05, 0.05)
		var lean: float = 1.0 if across < 0.5 else -1.0
		spawns.append(Spawn.new(Enemy.Kind.DRONE, across, i * 0.35, FlightPath.rise(across, lean)))


## Two groups closing in from both sides, then diving together.
func _pincer(spawns: Array[Spawn], rng: RandomNumberGenerator, extra: int) -> void:
	var height: float = rng.randf_range(0.14, 0.24)
	var each_side: int = mini(2 + extra / 3, 4)
	for i: int in each_side:
		var reach: float = 0.12 + i * 0.11
		spawns.append(Spawn.new(Enemy.Kind.DRONE, 0.5 - reach, i * 0.25, FlightPath.pincer(-1.0, height, 0.5 - reach)))
		spawns.append(Spawn.new(Enemy.Kind.DRONE, 0.5 + reach, i * 0.25, FlightPath.pincer(1.0, height, 0.5 + reach)))


## A long file of drones swinging from side to side down the screen.
func _snake(spawns: Array[Spawn], rng: RandomNumberGenerator, extra: int) -> void:
	_add_snake(spawns, rng.randf_range(0.35, 0.65), rng.randf_range(0.0, TAU), mini(6 + extra, 11))


## Two snakes side by side, swinging in opposite directions.
func _double_snake(spawns: Array[Spawn], rng: RandomNumberGenerator, extra: int) -> void:
	var start: float = rng.randf_range(0.0, TAU)
	_add_snake(spawns, 0.3, start, mini(5 + extra / 2, 8))
	_add_snake(spawns, 0.7, start + PI, mini(5 + extra / 2, 8))


func _add_snake(spawns: Array[Spawn], across: float, start: float, count: int) -> void:
	for i: int in count:
		spawns.append(Spawn.new(Enemy.Kind.DRONE, across, i * 0.26, FlightPath.snake(across, 150.0, start)))


## A ring of drones wheeling round as it drifts down the screen.
func _ring(spawns: Array[Spawn], rng: RandomNumberGenerator, extra: int) -> void:
	_add_ring(spawns, rng.randf_range(0.3, 0.7), mini(6 + extra / 2, 9))


## A ring of drones with a UFO riding in the middle of it.
func _ring_with_core(spawns: Array[Spawn], rng: RandomNumberGenerator, extra: int) -> void:
	var across: float = rng.randf_range(0.35, 0.65)
	_add_ring(spawns, across, mini(6 + extra / 2, 9))
	spawns.append(Spawn.new(Enemy.Kind.UFO, across, 0.0, FlightPath.orbit(across, 0.0, 0.0)))


func _add_ring(spawns: Array[Spawn], across: float, count: int) -> void:
	for i: int in count:
		spawns.append(Spawn.new(Enemy.Kind.DRONE, across, 0.0, FlightPath.orbit(across, 130.0, TAU * i / count)))


## A file of drones down from a top corner and once round a loop.
func _loop(spawns: Array[Spawn], rng: RandomNumberGenerator, extra: int) -> void:
	var side: float = -1.0 if rng.randf() < 0.5 else 1.0
	for i: int in mini(5 + extra / 2, 8):
		spawns.append(Spawn.new(Enemy.Kind.DRONE, 0.2 if side < 0.0 else 0.8, i * 0.3, FlightPath.loop(side)))
