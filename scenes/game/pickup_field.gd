class_name PickupField
extends Node2D
## Things destroyed enemies leave behind: credits, missiles and repair kits.

signal collected(kind: Kind)

enum Kind { CREDIT, MISSILES, REPAIR }

const FALL_SPEED: float = 170.0
const MAGNET_SPEED: float = 900.0
const COLLECT_RADIUS: float = 36.0
const COLORS: Dictionary = {
	Kind.CREDIT: Color(1.0, 0.85, 0.35),
	Kind.MISSILES: Color(1.0, 0.55, 0.3),
	Kind.REPAIR: Color(0.45, 1.0, 0.6),
}

var _kinds: Array[Kind] = []
var _positions: PackedVector2Array = PackedVector2Array()
var _time: float = 0.0


func clear() -> void:
	_kinds.clear()
	_positions.clear()
	queue_redraw()


func count() -> int:
	return _kinds.size()


func drop(kind: Kind, at: Vector2) -> void:
	_kinds.append(kind)
	_positions.append(at)


## Everything a destroyed enemy leaves behind: its credits, and with luck
## missiles or (if the jet is damaged) a repair kit. A boss always leaves both.
func drop_loot(enemy: Enemy, tuning: CombatTuning, jet_damaged: bool) -> void:
	var boss: bool = enemy.kind == Enemy.Kind.BOSS
	for i: int in enemy.credits():
		drop(Kind.CREDIT, enemy.position + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * enemy.radius)
	if boss or randf() < tuning.missile_drop_chance:
		drop(Kind.MISSILES, enemy.position)
	if boss or (jet_damaged and randf() < tuning.repair_drop_chance):
		drop(Kind.REPAIR, enemy.position + Vector2(0.0, -30.0))


## Pickups drift down the screen, fly to the jet once close, and are
## collected on contact.
func advance(delta: float, bounds: Rect2, jet: Vector2, magnet_radius: float) -> void:
	_time += delta
	var i: int = _kinds.size() - 1
	while i >= 0:
		var to_jet: Vector2 = jet - _positions[i]
		var distance: float = to_jet.length()
		if distance <= COLLECT_RADIUS:
			var kind: Kind = _kinds[i]
			_remove(i)
			collected.emit(kind)
		elif distance <= magnet_radius:
			_positions[i] += to_jet / distance * MAGNET_SPEED * delta
		else:
			_positions[i].y += FALL_SPEED * delta
			if _positions[i].y > bounds.end.y + 40.0:
				_remove(i)
		i -= 1
	queue_redraw()


func _remove(index: int) -> void:
	_kinds.remove_at(index)
	_positions.remove_at(index)


## Adds this frame's glow around each pickup.
func add_lights() -> void:
	for i: int in _kinds.size():
		var pulse: float = 0.75 + 0.25 * sin(_time * 6.0 + _positions[i].x * 0.03)
		var special: bool = _kinds[i] != Kind.CREDIT
		GlowLayer.light(_positions[i], (46.0 if special else 26.0) * pulse, Color(COLORS[_kinds[i]], 0.7))


func _draw() -> void:
	for i: int in _kinds.size():
		var at: Vector2 = _positions[i]
		match _kinds[i]:
			Kind.CREDIT:
				# A gold star turning on its axis: its width swings as it spins.
				var turn: float = cos(_time * 5.0 + at.x * 0.02)
				draw_set_transform(at, 0.0, Vector2(turn, 1.0))
				draw_texture_rect(Sprites.PICKUP_CREDIT, Rect2(-15.0, -15.0, 30.0, 30.0), false)
				draw_set_transform(Vector2.ZERO)
			Kind.MISSILES:
				Sprites.draw(self, Sprites.PICKUP_MISSILES, at, 46.0)
				Sprites.draw(self, Sprites.MISSILE, at, 15.0)
			Kind.REPAIR:
				Sprites.draw(self, Sprites.PICKUP_REPAIR, at, 46.0)
