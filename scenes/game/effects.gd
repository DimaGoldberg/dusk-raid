class_name Effects
extends Node2D
## Explosions, sparks, smoke and screen shake. Fire is drawn as light on the
## glow layer; this node itself draws the smoke, shock rings and sparks.

const SHAKE_FADE: float = 6.0
const MAX_SPARKS: int = 260
const MAX_SMOKE: int = 120
## Smoke drifts down the screen with the land.
const SMOKE_DRIFT: Vector2 = Vector2(0.0, 90.0)
const SPARK_DRAG: float = 2.6
const HIT_SECONDS: float = 0.12
const MAX_HITS: int = 40


class Burst:
	extends RefCounted
	var at: Vector2
	var size: float
	var age: float = 0.0
	var life: float
	var color: Color
	## Offsets of the fireball's lobes, in units of size.
	var lobes: PackedVector2Array = PackedVector2Array()


## How hard the screen is shaking right now, in screen units.
var shake: float = 0.0

var _bursts: Array[Burst] = []
var _spark_positions: PackedVector2Array = PackedVector2Array()
var _spark_velocities: PackedVector2Array = PackedVector2Array()
var _spark_ages: PackedFloat32Array = PackedFloat32Array()
var _spark_colors: PackedColorArray = PackedColorArray()
var _smoke_positions: PackedVector2Array = PackedVector2Array()
var _smoke_sizes: PackedFloat32Array = PackedFloat32Array()
var _smoke_ages: PackedFloat32Array = PackedFloat32Array()
var _flashes: PackedVector2Array = PackedVector2Array()
## Edge points to mark this frame, where enemies are about to come in.
var _warnings: PackedVector2Array = PackedVector2Array()
var _time: float = 0.0
var _warning_centre: Vector2 = Vector2.ZERO
var _hit_positions: PackedVector2Array = PackedVector2Array()
var _hit_ages: PackedFloat32Array = PackedFloat32Array()


func clear() -> void:
	_bursts.clear()
	_spark_positions.clear()
	_spark_velocities.clear()
	_spark_ages.clear()
	_spark_colors.clear()
	_smoke_positions.clear()
	_smoke_sizes.clear()
	_smoke_ages.clear()
	_flashes.clear()
	_hit_positions.clear()
	_hit_ages.clear()
	_warnings.clear()
	shake = 0.0
	queue_redraw()


## A fireball with a shock ring, sparks and smoke. size is its radius.
func explode(at: Vector2, size: float, color: Color) -> void:
	var burst: Burst = Burst.new()
	burst.at = at
	burst.size = size
	burst.life = 0.35 + size / 320.0
	burst.color = color
	for lobe: int in 5:
		burst.lobes.append(Vector2.RIGHT.rotated(randf_range(0.0, TAU)) * randf_range(0.1, 0.45))
	_bursts.append(burst)
	for spark: int in clampi(int(size / 7.0), 6, 30):
		if _spark_ages.size() >= MAX_SPARKS:
			break
		_spark_positions.append(at)
		_spark_velocities.append(Vector2.RIGHT.rotated(randf_range(0.0, TAU)) * randf_range(0.6, 2.4) * size * 2.2)
		_spark_ages.append(randf_range(0.0, 0.15))
		_spark_colors.append(color.lightened(randf_range(0.2, 0.6)))
	for puff: int in clampi(int(size / 30.0), 2, 7):
		smoke(at + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * size * 0.35, size * randf_range(0.3, 0.55))


## One puff of smoke; it swells and fades as it drifts away.
func smoke(at: Vector2, size: float) -> void:
	if _smoke_ages.size() >= MAX_SMOKE:
		return
	_smoke_positions.append(at)
	_smoke_sizes.append(size)
	_smoke_ages.append(0.0)


## A small burst where a bullet strikes.
func hit(at: Vector2) -> void:
	if _hit_ages.size() < MAX_HITS:
		_hit_positions.append(at)
		_hit_ages.append(0.0)


## Marks this frame's incoming enemies; bounds tells which edge each is at.
func warn(points: PackedVector2Array, bounds: Rect2) -> void:
	_warnings = points
	_warning_centre = bounds.get_center()


## A brief flare at a gun barrel.
func muzzle_flash(at: Vector2) -> void:
	_flashes.append(at)


func add_shake(amount: float) -> void:
	shake = maxf(shake, amount)


func advance(delta: float) -> void:
	_time += delta
	shake = lerpf(shake, 0.0, 1.0 - exp(-SHAKE_FADE * delta))
	var i: int = _bursts.size() - 1
	while i >= 0:
		_bursts[i].age += delta
		if _bursts[i].age >= _bursts[i].life:
			_bursts.remove_at(i)
		i -= 1
	i = _spark_ages.size() - 1
	while i >= 0:
		_spark_ages[i] += delta
		_spark_velocities[i] *= maxf(1.0 - SPARK_DRAG * delta, 0.0)
		_spark_positions[i] += _spark_velocities[i] * delta
		if _spark_ages[i] >= 0.7:
			_spark_positions.remove_at(i)
			_spark_velocities.remove_at(i)
			_spark_ages.remove_at(i)
			_spark_colors.remove_at(i)
		i -= 1
	i = _hit_ages.size() - 1
	while i >= 0:
		_hit_ages[i] += delta
		if _hit_ages[i] >= HIT_SECONDS:
			_hit_positions.remove_at(i)
			_hit_ages.remove_at(i)
		i -= 1
	i = _smoke_ages.size() - 1
	while i >= 0:
		_smoke_ages[i] += delta
		_smoke_positions[i] += SMOKE_DRIFT * delta
		if _smoke_ages[i] >= 1.4:
			_smoke_positions.remove_at(i)
			_smoke_sizes.remove_at(i)
			_smoke_ages.remove_at(i)
		i -= 1
	queue_redraw()


## Adds this frame's firelight, then forgets the muzzle flashes.
func add_lights() -> void:
	for burst: Burst in _bursts:
		var t: float = burst.age / burst.life
		var fade: float = (1.0 - t) * (1.0 - t)
		# A white flash first, then the fireball's lobes swelling and cooling.
		GlowLayer.light(burst.at, burst.size * 2.4, Color(1.0, 0.9, 0.7, maxf(1.0 - t * 5.0, 0.0)))
		GlowLayer.light(burst.at, burst.size * 1.5, Color(burst.color, 0.5 * fade))
		for lobe: Vector2 in burst.lobes:
			var at: Vector2 = burst.at + lobe * burst.size * (0.6 + t)
			GlowLayer.light(at, burst.size * (0.45 + 0.5 * t), Color(1.0, 0.75 - 0.4 * t, 0.3 - 0.2 * t, 0.9 * fade))
	var blink: float = 0.55 + 0.45 * sin(_time * 16.0)
	for warning: Vector2 in _warnings:
		GlowLayer.light(warning, 60.0, Color(1.0, 0.25, 0.15, 0.7 * blink))
	for flash: Vector2 in _flashes:
		GlowLayer.light(flash, 26.0, Color(1.0, 0.9, 0.6, 0.9))
	_flashes.clear()
	for i: int in _spark_ages.size():
		var fade: float = 1.0 - _spark_ages[i] / 0.7
		GlowLayer.light(_spark_positions[i], 9.0, Color(_spark_colors[i], fade))


## A random offset for whatever should shake this frame.
func shake_offset() -> Vector2:
	return Vector2(randf_range(-shake, shake), randf_range(-shake, shake))


func _draw() -> void:
	# A red arrowhead at the edge, pointing the way the enemies will come in.
	var blink: float = 0.55 + 0.45 * sin(_time * 16.0)
	for warning: Vector2 in _warnings:
		var inward: Vector2 = (_warning_centre - warning)
		inward = Vector2(signf(inward.x), 0.0) if absf(inward.x) / maxf(_warning_centre.x, 1.0) > absf(inward.y) / maxf(_warning_centre.y, 1.0) else Vector2(0.0, signf(inward.y))
		var across: Vector2 = inward.orthogonal()
		draw_colored_polygon(PackedVector2Array([
			warning + inward * 26.0, warning - inward * 14.0 + across * 22.0, warning - inward * 14.0 - across * 22.0,
		]), Color(1.0, 0.3, 0.2, blink))
	for i: int in _smoke_ages.size():
		var t: float = _smoke_ages[i] / 1.4
		# Each puff keeps its own sprite and slow spin; it darkens as it cools.
		var shade: float = lerpf(0.75, 0.3, t)
		Sprites.draw(self, Sprites.PUFFS[i % Sprites.PUFFS.size()], _smoke_positions[i],
				_smoke_sizes[i] * (1.3 + 2.0 * t), _smoke_sizes[i] + t * 0.8,
				Color(shade, shade, shade, 0.7 * (1.0 - t)))
	for i: int in _hit_ages.size():
		var t: float = _hit_ages[i] / HIT_SECONDS
		Sprites.draw(self, Sprites.HIT_SPARK, _hit_positions[i], 22.0 + 26.0 * t, i * 0.9, Color(1.0, 1.0, 1.0, 1.0 - t))
	for burst: Burst in _bursts:
		var grow: float = burst.age / burst.life
		# Fire clouds swell out from the centre and thin away.
		for lobe: int in burst.lobes.size():
			Sprites.draw(self, Sprites.FIRE[lobe % Sprites.FIRE.size()], burst.at + burst.lobes[lobe] * burst.size * (0.5 + grow),
					burst.size * (0.7 + 0.9 * grow), lobe * 1.3 + grow, Color(1.0, 1.0, 1.0, (1.0 - grow) * (1.0 - grow)))
	for burst: Burst in _bursts:
		var t: float = burst.age / burst.life
		var ring: float = burst.size * (0.4 + 1.5 * sqrt(t))
		draw_arc(burst.at, ring, 0.0, TAU, 40, Color(1.0, 0.95, 0.85, 0.7 * (1.0 - t)), 6.0 * (1.0 - t) + 1.0, true)
	for i: int in _spark_ages.size():
		var fade: float = 1.0 - _spark_ages[i] / 0.7
		var tail: Vector2 = _spark_positions[i] - _spark_velocities[i] * 0.04
		draw_line(tail, _spark_positions[i], Color(_spark_colors[i], fade), 2.5, true)
