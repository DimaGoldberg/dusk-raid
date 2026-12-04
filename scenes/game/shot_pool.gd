class_name ShotPool
extends Node2D
## Every bullet of one side, kept as plain arrays and drawn in one pass, so a
## screen full of shots costs no nodes. The whole pool is drawn as light.

## Hostile shots are drawn as glowing orbs; the jet's as fast tracers.
@export var hostile: bool = false
## Colour of the glow around each shot.
@export var color: Color = Color(0.3, 0.75, 1.0)
@export var shot_radius: float = 5.0

var _positions: PackedVector2Array = PackedVector2Array()
var _velocities: PackedVector2Array = PackedVector2Array()
## How many more enemies each shot may pass through, and the last enemy it
## went through (so it does not hit the same one twice on its way across).
var _pierce: PackedInt32Array = PackedInt32Array()
var _last_hit: PackedInt64Array = PackedInt64Array()
var _time: float = 0.0


func _init() -> void:
	material = GlowLayer.additive_material()


func clear() -> void:
	_positions.clear()
	_velocities.clear()
	_pierce.clear()
	_last_hit.clear()
	queue_redraw()


func count() -> int:
	return _positions.size()


## pierce is how many enemies the shot passes through before stopping at the next.
func fire(from: Vector2, velocity: Vector2, pierce: int = 0) -> void:
	_positions.append(from)
	_velocities.append(velocity)
	_pierce.append(pierce)
	_last_hit.append(0)


## Moves every shot and drops the ones that have left the screen.
func advance(delta: float, bounds: Rect2) -> void:
	_time += delta
	var area: Rect2 = bounds.grow(40.0)
	var i: int = _positions.size() - 1
	while i >= 0:
		_positions[i] += _velocities[i] * delta
		if not area.has_point(_positions[i]):
			_remove(i)
		i -= 1
	queue_redraw()


## Counts the shots striking a circle. A shot is used up by the hit unless it
## can still pierce, in which case it flies on. target identifies what is being
## hit, so a piercing shot counts only once against the same thing.
func take_hits(center: Vector2, radius: float, target: int = 0) -> int:
	var reach: float = (radius + shot_radius) * (radius + shot_radius)
	var hits: int = 0
	var i: int = _positions.size() - 1
	while i >= 0:
		if _positions[i].distance_squared_to(center) <= reach and (target == 0 or _last_hit[i] != target):
			hits += 1
			if _pierce[i] > 0:
				_pierce[i] -= 1
				_last_hit[i] = target
			else:
				_remove(i)
		i -= 1
	return hits


func _remove(index: int) -> void:
	var last: int = _positions.size() - 1
	_positions[index] = _positions[last]
	_velocities[index] = _velocities[last]
	_pierce[index] = _pierce[last]
	_last_hit[index] = _last_hit[last]
	_positions.resize(last)
	_velocities.resize(last)
	_pierce.resize(last)
	_last_hit.resize(last)


func _draw() -> void:
	for i: int in _positions.size():
		var at: Vector2 = _positions[i]
		if hostile:
			# A spinning orb of energy.
			GlowLayer.draw_spot(self, at, shot_radius * 4.0, Color(color, 0.7))
			Sprites.draw(self, Sprites.SHOT_ENEMY, at, shot_radius * 4.2, _time * 5.0 + at.x * 0.02)
		else:
			# A laser bolt, pointing the way it flies.
			GlowLayer.draw_spot(self, at, shot_radius * 3.2, Color(color, 0.45))
			Sprites.draw(self, Sprites.LASER_PLAYER, at, shot_radius * 2.6, _velocities[i].angle() + PI * 0.5)
