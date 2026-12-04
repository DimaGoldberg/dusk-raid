class_name EnemyArt
extends RefCounted
## How each kind of enemy looks: its sprite, its size on screen and its lights.

## Colour of each kind's explosion.
const COLORS: Dictionary = {
	Enemy.Kind.DRONE: Color(1.0, 0.45, 0.3),
	Enemy.Kind.WEAVER: Color(1.0, 0.6, 0.3),
	Enemy.Kind.GUNSHIP: Color(1.0, 0.5, 0.45),
	Enemy.Kind.BOSS: Color(1.0, 0.4, 0.5),
	Enemy.Kind.METEOR: Color(0.85, 0.6, 0.4),
	Enemy.Kind.TANK: Color(1.0, 0.6, 0.25),
	Enemy.Kind.STRIKER: Color(1.0, 0.55, 0.25),
	Enemy.Kind.UFO: Color(1.0, 0.4, 0.4),
	Enemy.Kind.CARRIER: Color(0.8, 0.6, 1.0),
	Enemy.Kind.ACE: Color(0.8, 0.7, 1.0),
	Enemy.Kind.HEAVY_TANK: Color(1.0, 0.7, 0.3),
	Enemy.Kind.FIELD_TANK: Color(1.0, 0.65, 0.3),
	Enemy.Kind.ARMOURED_CAR: Color(1.0, 0.6, 0.3),
}
## Sprite width as a multiple of the enemy's hit radius.
const WIDTHS: Dictionary = {
	Enemy.Kind.DRONE: 2.3,
	Enemy.Kind.WEAVER: 3.2,
	Enemy.Kind.GUNSHIP: 2.9,
	Enemy.Kind.BOSS: 3.6,
	Enemy.Kind.METEOR: 2.4,
	Enemy.Kind.TANK: 2.3,
	Enemy.Kind.STRIKER: 2.9,
	Enemy.Kind.UFO: 2.3,
	Enemy.Kind.CARRIER: 2.6,
	Enemy.Kind.ACE: 2.9,
	Enemy.Kind.HEAVY_TANK: 2.3,
	Enemy.Kind.FIELD_TANK: 2.3,
	Enemy.Kind.ARMOURED_CAR: 2.3,
}
## Where a 3D ground unit's shadow falls: short, as it sits on the ground.
const GROUND_SHADOW: Vector2 = Vector2(7.0, 10.0)
const ENGINE_GLOW: Color = Color(0.5, 0.8, 1.0, 0.7)


static func draw(canvas: CanvasItem, enemy: Enemy) -> void:
	var width: float = enemy.radius * WIDTHS[enemy.kind]
	if enemy.kind == Enemy.Kind.METEOR:
		# Each rock keeps its own shape and tumbles at its own pace.
		var rock: Texture2D = Sprites.METEORS[int(enemy.offset * 10.0) % Sprites.METEORS.size()]
		var spin: float = enemy.age * (0.6 + sin(enemy.offset * 3.0)) + enemy.offset
		Sprites.draw_shadow(canvas, rock, enemy.position, width, spin)
		Sprites.draw(canvas, rock, enemy.position, width, spin)
		return
	var models: EnemyModels = canvas.get("models")
	if models != null and _draw_model(canvas, enemy, models):
		return
	if enemy.is_grounded():
		# On the ground: no drop shadow, and a turret that turns to follow the jet.
		var heavy: bool = enemy.kind == Enemy.Kind.HEAVY_TANK
		Sprites.draw(canvas, Sprites.HEAVY_TANK_BODY if heavy else Sprites.TANK_BODY, enemy.position, width)
		var barrel: Vector2 = enemy.position + Vector2.DOWN.rotated(enemy.aim) * width * 0.32
		Sprites.draw(canvas, Sprites.HEAVY_TANK_BARREL if heavy else Sprites.TANK_BARREL, barrel, width * 0.3, enemy.aim)
		if heavy:
			_draw_health(canvas, enemy)
		return
	var texture: Texture2D = Sprites.ENEMIES[enemy.kind]
	if enemy.kind == Enemy.Kind.BOSS:
		texture = Sprites.BOSSES[enemy.style % Sprites.BOSSES.size()]
	var ship: ModelStage = models.ship_for(enemy) if models != null else null
	if ship != null:
		texture = ship.get_texture()
		width *= ship.image_scale
	# A UFO spins; a striker, or anything flying a route, points the way it is going.
	var angle: float = 0.0
	if enemy.kind == Enemy.Kind.UFO:
		angle = enemy.age * 2.0
	elif enemy.kind == Enemy.Kind.STRIKER or enemy.path != null:
		angle = enemy.aim
	Sprites.draw_shadow(canvas, texture, enemy.position, width, angle)
	Sprites.draw(canvas, texture, enemy.position, width, angle)
	if enemy.kind in [Enemy.Kind.GUNSHIP, Enemy.Kind.BOSS, Enemy.Kind.CARRIER]:
		_draw_health(canvas, enemy)


## Draws an enemy that has a 3D model; false if it has none.
static func _draw_model(canvas: CanvasItem, enemy: Enemy, models: EnemyModels) -> bool:
	match enemy.kind:
		Enemy.Kind.FIELD_TANK:
			var hull: Texture2D = models.tank_hull.get_texture()
			var width: float = EnemyModels.image_width(EnemyModels.TANK_VIEW)
			Sprites.draw_shadow(canvas, hull, enemy.position, width, enemy.heading, GROUND_SHADOW)
			Sprites.draw(canvas, hull, enemy.position, width, enemy.heading)
			var pivot: Vector2 = enemy.position + Vector2.DOWN.rotated(enemy.heading) * EnemyModels.TURRET_AHEAD * EnemyModels.METRE
			Sprites.draw(canvas, models.tank_turret.get_texture(), pivot, width, enemy.aim)
			_draw_health(canvas, enemy)
		Enemy.Kind.ARMOURED_CAR:
			var car: Texture2D = models.car.get_texture()
			var width: float = EnemyModels.image_width(EnemyModels.CAR_VIEW)
			Sprites.draw_shadow(canvas, car, enemy.position, width, enemy.heading, GROUND_SHADOW)
			Sprites.draw(canvas, car, enemy.position, width, enemy.heading)
		Enemy.Kind.BOSS:
			if enemy.style != BossBrain.HIVE:
				return false
			var ship: Texture2D = models.starship.get_texture()
			# Drawn larger than true scale: a capital ship among fighters.
			var width: float = enemy.radius * 4.0
			Sprites.draw_shadow(canvas, ship, enemy.position, width)
			Sprites.draw(canvas, ship, enemy.position, width)
			_draw_health(canvas, enemy)
		_:
			return false
	return true


static func add_lights(enemy: Enemy) -> void:
	var r: float = enemy.radius
	if enemy.flash > 0.0:
		# A hit lights the whole thing up for an instant.
		GlowLayer.light(enemy.position, r * 1.9, Color(1.0, 1.0, 1.0, 0.85))
	if enemy.kind == Enemy.Kind.METEOR or enemy.is_grounded():
		return
	if enemy.kind == Enemy.Kind.UFO:
		GlowLayer.light(enemy.position, r * 1.3, Color(1.0, 0.35, 0.35, 0.35 + 0.25 * sin(enemy.age * 6.0)))
		return
	var flicker: float = 0.75 + 0.25 * sin(enemy.age * 40.0 + enemy.offset)
	# Engines are at the back, which is up the screen for a diving enemy.
	GlowLayer.light(enemy.position + Vector2(0.0, -r * 1.05).rotated(enemy.aim), r * 0.8 * flicker, ENGINE_GLOW)
	if enemy.kind == Enemy.Kind.BOSS:
		# A Raider about to charge flares red as a warning.
		if BossBrain.is_winding_up(enemy):
			GlowLayer.light(enemy.position, r * 2.6, Color(1.0, 0.15, 0.1, 0.9))
		var pulse: float = 0.6 + 0.4 * sin(enemy.age * 4.0)
		GlowLayer.light(enemy.position, r * 0.9, Color(1.0, 0.3, 0.55, 0.5 * pulse))


static func _draw_health(canvas: CanvasItem, enemy: Enemy) -> void:
	var width: float = enemy.radius * 2.0
	var bar: Rect2 = Rect2(enemy.position.x - enemy.radius, enemy.position.y - enemy.radius * 1.5 - 18.0, width, 7.0)
	canvas.draw_rect(bar.grow(2.0), Color(0.0, 0.0, 0.0, 0.55))
	canvas.draw_rect(Rect2(bar.position, Vector2(width * enemy.hp / enemy.max_hp, 7.0)), Color(1.0, 0.82, 0.35))
