class_name WaveRunner
extends RefCounted
## Plays a run's waves out over time: starts each wave when it is due and
## brings its enemies in at their moments.

## Enemies enter this far above the top edge.
const SPAWN_ABOVE: float = 70.0
## Seconds of quiet before the first wave of a level.
const FIRST_WAVE_DELAY: float = 1.2
## The next wave comes this soon once the sky is clear.
const CLEAR_SKY_DELAY: float = 0.8
## Enemies coming over a side or the bottom edge are announced this long ahead.
const WARNING_SECONDS: float = 1.2
## Nothing climbs up from behind closer to the jet than this.
const REAR_CLEARANCE: float = 150.0

## True once a level's boss is down: nothing new starts until the next level.
var held: bool = false

var _director: WaveDirector
## Spawns of the current waves still to come, as [time, Spawn], soonest first.
var _pending: Array[Array] = []
var _next_wave_at: float = 0.0


func _init(run_seed: int) -> void:
	_director = WaveDirector.new(run_seed)


## Begins a level: a short quiet, then its first wave. now is the run clock.
func begin_level(now: float) -> void:
	_pending.clear()
	_next_wave_at = now + FIRST_WAVE_DELAY
	held = false


## Brings in enemies whose time has come, and starts the next wave when due.
## jet is where the player is, so nothing rises from directly underneath.
func advance(now: float, bounds: Rect2, enemies: EnemyField, jet: Vector2) -> void:
	while not _pending.is_empty() and _pending[0][0] <= now:
		_bring_in(_pending.pop_front()[1], bounds, enemies, jet)
	if held:
		return
	# A cleared sky brings the next wave early; a boss holds it back.
	if _pending.is_empty() and enemies.enemies.is_empty():
		_next_wave_at = minf(_next_wave_at, now + CLEAR_SKY_DELAY)
	if now < _next_wave_at or enemies.has_boss():
		return
	GameState.wave += 1
	for spawn: WaveDirector.Spawn in _director.wave(GameState.wave):
		_pending.append([now + spawn.delay, spawn])
	_pending.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	_next_wave_at = now + _director.gap_after(GameState.wave)


## Where enemies are about to come in over a side or the bottom edge, so the
## player can be warned. Each entry is a point just inside that edge.
func incoming(now: float, bounds: Rect2) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for entry: Array in _pending:
		var spawn: WaveDirector.Spawn = entry[1]
		if entry[0] - now <= WARNING_SECONDS and spawn.path != null and spawn.path.enters_off_top():
			var edge: Rect2 = bounds.grow(-34.0)
			points.append(spawn.path.position(0.0, bounds).clamp(edge.position, edge.end))
	return points


## Where a climb from behind may start: its own lane, unless that is under
## the jet, in which case it is pushed out to the side with more room.
static func clear_lane(across: float, bounds: Rect2, jet_x: float) -> float:
	var x: float = bounds.position.x + across * bounds.size.x
	if absf(x - jet_x) >= REAR_CLEARANCE:
		return across
	var away: float = 1.0 if jet_x < bounds.get_center().x else -1.0
	return (jet_x + away * REAR_CLEARANCE * 1.4 - bounds.position.x) / bounds.size.x


func _bring_in(spawn: WaveDirector.Spawn, bounds: Rect2, enemies: EnemyField, jet: Vector2) -> void:
	var x: float = lerpf(bounds.position.x + 50.0, bounds.end.x - 50.0, clampf(spawn.across, 0.0, 1.0))
	var at: Vector2 = Vector2(x, bounds.position.y - SPAWN_ABOVE)
	if spawn.path != null:
		if spawn.path.kind == FlightPath.Kind.RISE:
			spawn.path.across = clear_lane(spawn.path.across, bounds, jet.x)
		at = spawn.path.position(0.0, bounds)
	var enemy: Enemy = enemies.spawn(spawn.kind, at, GameState.wave - 1)
	enemy.path = spawn.path
	enemy.style = spawn.style
	if spawn.kind == Enemy.Kind.BOSS:
		BossBrain.prepare(enemy)
