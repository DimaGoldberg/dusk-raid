class_name EnemyField
extends Node2D
## Moves, fires and draws every enemy on screen.

signal destroyed(enemy: Enemy)

## Hostile shot speed at wave level 0, growth per level, and the cap.
const SHOT_SPEED: float = 360.0
const SHOT_SPEED_GROWTH: float = 3.5
const SHOT_SPEED_MAX: float = 560.0
## Height from the top of the screen at which gunships hold.
const GUNSHIP_HOLD_Y: float = 260.0
## A striker hovers this long, lining up, before it dives.
const STRIKER_AIM_SECONDS: float = 0.9
const STRIKER_DIVE_SPEED: float = 950.0
## Seconds an ace stays before it breaks off and flies away.
const ACE_STAY_SECONDS: float = 8.0
## A carrier stops launching drones once this many enemies are on screen.
const CARRIER_CROWD_LIMIT: int = 22
## How far an armoured car swerves off straight down, in radians.
const CAR_SWERVE: float = 0.5

var enemies: Array[Enemy] = []
## The 3D-model enemies' renders; null when the field is not in a scene.
var models: EnemyModels = null
var _ship_x: float = 0.0


func _ready() -> void:
	models = EnemyModels.new()
	add_child(models)


func clear() -> void:
	enemies.clear()
	queue_redraw()


func spawn(kind: Enemy.Kind, at: Vector2, level: int) -> Enemy:
	var enemy: Enemy = Enemy.new()
	enemy.setup(kind, at, level, randf_range(0.0, TAU))
	enemies.append(enemy)
	return enemy


func has_boss() -> bool:
	for enemy: Enemy in enemies:
		if enemy.kind == Enemy.Kind.BOSS:
			return true
	return false


## Moves every enemy, lets it shoot at target, and drops those that left.
func advance(delta: float, bounds: Rect2, target: Vector2, shots: ShotPool) -> void:
	var i: int = enemies.size() - 1
	while i >= 0:
		var enemy: Enemy = enemies[i]
		enemy.age += delta
		enemy.flash = maxf(enemy.flash - delta, 0.0)
		if enemy.path != null:
			_follow_route(enemy, delta, bounds)
		else:
			_move(enemy, delta, bounds, target)
		if bounds.has_point(enemy.position):
			_fire(enemy, delta, target, shots)
		if _has_left(enemy, bounds):
			enemies.remove_at(i)
		elif models != null and enemy.kind == Enemy.Kind.BOSS and enemy.style == BossBrain.HIVE:
			# The starship banks into its sideways movement.
			var slide: float = (enemy.position.x - _ship_x) / maxf(delta, 0.0001)
			_ship_x = enemy.position.x
			models.sway(delta, clampf(slide / 700.0, -0.35, 0.35))
		i -= 1
	queue_redraw()


## An enemy on a route goes where the route says and points the way it flies.
func _follow_route(enemy: Enemy, delta: float, bounds: Rect2) -> void:
	var route: FlightPath = enemy.path
	if route.kind == FlightPath.Kind.ESCORT and (route.leader == null or not route.leader.is_alive()):
		# Its leader is gone: it breaks away and comes down like any other.
		enemy.path = null
		enemy.anchor_x = enemy.position.x
		return
	var before: Vector2 = enemy.position
	enemy.position = route.position(enemy.age, bounds)
	var travel: Vector2 = enemy.position - before
	if travel.length() > 0.01:
		enemy.aim = lerp_angle(enemy.aim, travel.angle() - PI * 0.5, 1.0 - exp(-10.0 * delta))


## True once an enemy is gone for good: its route is finished, or it has
## flown off the bottom, or a striker has dived off any edge.
func _has_left(enemy: Enemy, bounds: Rect2) -> bool:
	if enemy.path != null:
		return enemy.path.is_done(enemy.age, bounds)
	if enemy.dive != Vector2.ZERO and not bounds.grow(120.0).has_point(enemy.position):
		return true
	return enemy.position.y > bounds.end.y + enemy.radius + 20.0


## Damages one enemy; a destroyed enemy is removed and reported.
func damage(enemy: Enemy, amount: float) -> void:
	if enemy.take_damage(amount):
		enemies.erase(enemy)
		destroyed.emit(enemy)


## Damages every enemy within radius of center.
func damage_area(center: Vector2, radius: float, amount: float) -> void:
	for enemy: Enemy in enemies.duplicate():
		if enemy.position.distance_to(center) <= radius + enemy.radius:
			damage(enemy, amount)


## Adds this frame's engine glows.
func add_lights() -> void:
	for enemy: Enemy in enemies:
		EnemyArt.add_lights(enemy)


## The best missile target: the toughest enemy on screen, nearest first on a tie.
func pick_target(from: Vector2, bounds: Rect2) -> Enemy:
	var best: Enemy = null
	for enemy: Enemy in enemies:
		# Missiles are for things that shoot back, not for rocks.
		if not bounds.has_point(enemy.position) or enemy.kind == Enemy.Kind.METEOR:
			continue
		if best == null or enemy.max_hp > best.max_hp or (enemy.max_hp == best.max_hp \
				and enemy.position.distance_squared_to(from) < best.position.distance_squared_to(from)):
			best = enemy
	return best


## The first enemy touching a circle, or null. airborne_only leaves out
## things on the ground, which an aircraft passes over.
func touching(center: Vector2, radius: float, airborne_only: bool = false) -> Enemy:
	for enemy: Enemy in enemies:
		if airborne_only and enemy.is_grounded():
			continue
		if enemy.position.distance_to(center) <= radius + enemy.radius:
			return enemy
	return null


func _move(enemy: Enemy, delta: float, bounds: Rect2, target: Vector2) -> void:
	match enemy.kind:
		Enemy.Kind.DRONE:
			enemy.position.y += enemy.speed * delta
			# Later drones lean toward the jet.
			var lean: float = minf(30.0 + enemy.level * 3.0, 120.0)
			enemy.position.x += clampf(target.x - enemy.position.x, -1.0, 1.0) * lean * delta
		Enemy.Kind.WEAVER:
			enemy.position.y += enemy.speed * delta
			enemy.position.x = enemy.anchor_x + sin(enemy.age * 2.2 + enemy.offset) * 130.0
		Enemy.Kind.GUNSHIP:
			var hold: float = bounds.position.y + GUNSHIP_HOLD_Y + sin(enemy.offset) * 70.0
			enemy.position.y = minf(enemy.position.y + enemy.speed * delta, hold)
			enemy.position.x = enemy.anchor_x + sin(enemy.age * 0.8 + enemy.offset) * 150.0
		Enemy.Kind.BOSS:
			BossBrain.move(enemy, delta, bounds)
		Enemy.Kind.STRIKER:
			_move_striker(enemy, delta, bounds, target)
		Enemy.Kind.UFO:
			enemy.position.y += enemy.speed * delta
			enemy.position.x = enemy.anchor_x + sin(enemy.age * 1.1 + enemy.offset) * 170.0
		Enemy.Kind.CARRIER:
			enemy.position.y = minf(enemy.position.y + enemy.speed * delta, bounds.position.y + BossBrain.HOLD_Y - 30.0)
			enemy.position.x = enemy.anchor_x + sin(enemy.age * 0.5 + enemy.offset) * 120.0
		Enemy.Kind.ACE:
			# Sweeps across the upper screen, then dives away once its time is up.
			var hold: float = bounds.position.y + 170.0 + sin(enemy.offset) * 80.0
			if enemy.age < ACE_STAY_SECONDS:
				enemy.position.y = minf(enemy.position.y + enemy.speed * delta, hold)
			else:
				enemy.position.y += enemy.speed * 2.0 * delta
			enemy.position.x = bounds.get_center().x + sin(enemy.age * 1.5 + enemy.offset) * bounds.size.x * 0.38
		Enemy.Kind.TANK, Enemy.Kind.HEAVY_TANK, Enemy.Kind.FIELD_TANK:
			# Carried down the screen by the land it stands on, turret tracking the jet.
			enemy.position.y += Backdrop.SCROLL_SPEED * bounds.size.y * delta
			var wanted: float = (target - enemy.position).angle() - PI * 0.5
			enemy.aim = lerp_angle(enemy.aim, wanted, 1.0 - exp(-4.0 * delta))
		Enemy.Kind.ARMOURED_CAR:
			# Drives down the land faster than it scrolls, swerving from side to side.
			enemy.heading = sin(enemy.age * 1.1 + enemy.offset * 4.0) * CAR_SWERVE
			var drive: Vector2 = Vector2.DOWN.rotated(enemy.heading) * enemy.speed
			enemy.position += (drive + Vector2(0.0, Backdrop.SCROLL_SPEED * bounds.size.y)) * delta
			enemy.position.x = clampf(enemy.position.x, bounds.position.x + enemy.radius, bounds.end.x - enemy.radius)
			enemy.aim = enemy.heading
		Enemy.Kind.METEOR:
			# Straight down with a slow sideways drift, each rock its own way.
			enemy.position += Vector2(sin(enemy.offset) * 45.0, enemy.speed) * delta
	if enemy.kind in [Enemy.Kind.WEAVER, Enemy.Kind.GUNSHIP, Enemy.Kind.BOSS, Enemy.Kind.UFO, Enemy.Kind.CARRIER, Enemy.Kind.ACE]:
		enemy.position.x = clampf(enemy.position.x, bounds.position.x + enemy.radius, bounds.end.x - enemy.radius)


## A striker flies in, hovers while it turns its nose onto the jet, then
## dives in a straight line at where the jet was when it committed.
func _move_striker(enemy: Enemy, delta: float, bounds: Rect2, target: Vector2) -> void:
	if enemy.dive != Vector2.ZERO:
		enemy.position += enemy.dive * delta
		return
	var hold: float = bounds.position.y + 150.0 + sin(enemy.offset) * 60.0
	if enemy.position.y < hold:
		enemy.position.y += enemy.speed * delta
		enemy.age = 0.0
		return
	var wanted: float = (target - enemy.position).angle() - PI * 0.5
	enemy.aim = lerp_angle(enemy.aim, wanted, 1.0 - exp(-6.0 * delta))
	if enemy.age >= STRIKER_AIM_SECONDS:
		enemy.dive = Vector2.DOWN.rotated(enemy.aim) * STRIKER_DIVE_SPEED


func _fire(enemy: Enemy, delta: float, target: Vector2, shots: ShotPool) -> void:
	if enemy.kind in [Enemy.Kind.DRONE, Enemy.Kind.METEOR, Enemy.Kind.STRIKER]:
		return
	enemy.fire_timer -= delta
	if enemy.fire_timer > 0.0:
		return
	var speed: float = minf(SHOT_SPEED + SHOT_SPEED_GROWTH * enemy.level, SHOT_SPEED_MAX)
	var aim: Vector2 = (target - enemy.position).normalized()
	# Everything shoots a little faster on later waves, down to 65% of the gap.
	var haste: float = maxf(1.0 - enemy.level * 0.008, 0.65)
	match enemy.kind:
		Enemy.Kind.WEAVER:
			shots.fire(enemy.position, aim * speed)
			enemy.fire_timer = 2.3 * haste
		Enemy.Kind.TANK:
			# The shell leaves from the end of the barrel, the way the turret points.
			var muzzle: Vector2 = Vector2.DOWN.rotated(enemy.aim)
			shots.fire(enemy.position + muzzle * enemy.radius * 1.3, muzzle * speed)
			enemy.fire_timer = 2.0 * haste
		Enemy.Kind.GUNSHIP:
			for angle: float in [-0.22, 0.0, 0.22]:
				shots.fire(enemy.position, aim.rotated(angle) * speed)
			enemy.fire_timer = 1.7 * haste
		Enemy.Kind.FIELD_TANK:
			# Two shells side by side from the T-12's gun.
			var gun: Vector2 = Vector2.DOWN.rotated(enemy.aim)
			for side: float in [-1.0, 1.0]:
				shots.fire(enemy.position + gun * enemy.radius * 1.2 + gun.orthogonal() * side * 8.0, gun * speed)
			enemy.fire_timer = 2.3 * haste
		Enemy.Kind.ARMOURED_CAR:
			# A quick aimed pair from the roof gun.
			shots.fire(enemy.position, aim * speed)
			shots.fire(enemy.position, aim.rotated(0.12) * speed)
			enemy.fire_timer = 1.8 * haste
		Enemy.Kind.HEAVY_TANK:
			var barrel: Vector2 = Vector2.DOWN.rotated(enemy.aim)
			for angle: float in [-0.2, 0.0, 0.2]:
				shots.fire(enemy.position + barrel * enemy.radius * 1.3, barrel.rotated(angle) * speed)
			enemy.fire_timer = 2.6 * haste
		Enemy.Kind.UFO:
			# A slow ring, turned a little each time so the gaps move.
			for step: int in 8:
				shots.fire(enemy.position, Vector2.DOWN.rotated(TAU * step / 8.0 + enemy.age * 0.7) * speed * 0.6)
			enemy.fire_timer = 2.8 * haste
		Enemy.Kind.ACE:
			shots.fire(enemy.position, aim * speed * 1.35)
			enemy.fire_timer = 1.3 * haste
		Enemy.Kind.CARRIER:
			if enemies.size() < CARRIER_CROWD_LIMIT:
				for side: float in [-1.0, 1.0]:
					spawn(Enemy.Kind.DRONE, enemy.position + Vector2(side * enemy.radius, enemy.radius * 0.4), enemy.level)
			enemy.fire_timer = 3.6 * haste
		Enemy.Kind.BOSS:
			BossBrain.fire(enemy, target, shots, self, speed, haste)


func _draw() -> void:
	# Ground units first, so everything in the air passes over them.
	for enemy: Enemy in enemies:
		if enemy.is_grounded():
			EnemyArt.draw(self, enemy)
	for enemy: Enemy in enemies:
		if not enemy.is_grounded():
			EnemyArt.draw(self, enemy)
