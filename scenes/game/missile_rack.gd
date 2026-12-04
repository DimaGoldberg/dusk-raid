class_name MissileRack
extends Node2D
## The jet's homing missiles in flight.

signal exploded(at: Vector2)

const TRAIL_POINTS: int = 14
## Width of the missile's sprite on screen.
const MISSILE_WIDTH: float = 22.0


class Missile:
	extends RefCounted
	var position: Vector2
	var velocity: Vector2
	var target: Enemy
	var trail: PackedVector2Array = PackedVector2Array()


## Multiplier on damage and blast radius, from the warhead upgrade.
var blast_scale: float = 1.0

var _missiles: Array[Missile] = []


func clear() -> void:
	_missiles.clear()
	queue_redraw()


func count() -> int:
	return _missiles.size()


func launch(from: Vector2, target: Enemy, tuning: CombatTuning) -> void:
	var missile: Missile = Missile.new()
	missile.position = from
	missile.velocity = Vector2.UP * tuning.missile_launch_speed
	missile.target = target
	_missiles.append(missile)


## Flies every missile toward its target and sets it off on contact.
func advance(delta: float, bounds: Rect2, enemies: EnemyField, tuning: CombatTuning) -> void:
	var i: int = _missiles.size() - 1
	while i >= 0:
		var missile: Missile = _missiles[i]
		# A missile whose target is gone picks a new one, or flies on straight.
		if missile.target == null or not missile.target.is_alive():
			missile.target = enemies.pick_target(missile.position, bounds)
		var heading: Vector2 = missile.velocity.normalized()
		if missile.target != null:
			var wanted: Vector2 = (missile.target.position - missile.position).normalized()
			var turn: float = clampf(heading.angle_to(wanted), -tuning.missile_turn_rate * delta, tuning.missile_turn_rate * delta)
			heading = heading.rotated(turn)
		var speed: float = minf(missile.velocity.length() + tuning.missile_thrust * delta, tuning.missile_top_speed)
		missile.velocity = heading * speed
		missile.position += missile.velocity * delta
		missile.trail.append(missile.position)
		if missile.trail.size() > TRAIL_POINTS:
			missile.trail.remove_at(0)

		# A missile only goes off against what it was sent after, or anything in
		# the air that gets in its way; it does not dive into the ground by chance.
		var struck: Enemy = enemies.touching(missile.position, 8.0, true)
		if struck == null and missile.target != null and missile.target.is_alive() \
				and missile.position.distance_to(missile.target.position) <= missile.target.radius + 8.0:
			struck = missile.target
		if struck != null:
			_missiles.remove_at(i)
			var at: Vector2 = missile.position
			enemies.damage(struck, tuning.missile_damage * blast_scale)
			enemies.damage_area(at, tuning.blast_radius * blast_scale, tuning.blast_damage * blast_scale)
			exploded.emit(at)
		elif not bounds.grow(60.0).has_point(missile.position):
			_missiles.remove_at(i)
		i -= 1
	queue_redraw()


## Adds this frame's rocket flames.
func add_lights() -> void:
	for missile: Missile in _missiles:
		var tail: Vector2 = missile.position - missile.velocity.normalized() * 14.0
		GlowLayer.light(tail, 30.0, Color(1.0, 0.75, 0.35, 0.95))
		GlowLayer.light(tail, 70.0, Color(1.0, 0.5, 0.2, 0.3))


func _draw() -> void:
	for missile: Missile in _missiles:
		# Smoke puffs along the path: small and faint where old, fresh near the rocket.
		for j: int in range(0, missile.trail.size(), 2):
			var strength: float = float(j + 1) / missile.trail.size()
			Sprites.draw(self, Sprites.PUFFS[j % Sprites.PUFFS.size()], missile.trail[j],
					18.0 + 22.0 * (1.0 - strength), j * 1.7, Color(1.0, 1.0, 1.0, 0.55 * strength))
		# The sprite points up in its file; turn it to face where it is going.
		var angle: float = missile.velocity.angle() + PI * 0.5
		Sprites.draw_shadow(self, Sprites.MISSILE, missile.position, MISSILE_WIDTH, angle)
		Sprites.draw(self, Sprites.MISSILE, missile.position, MISSILE_WIDTH, angle)
