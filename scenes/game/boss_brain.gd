class_name BossBrain
extends RefCounted
## How each level's boss moves and attacks. There is one boss per level
## theme, and each fights differently:
##   0 Gunship   - sways across the top, alternating a ring of shots with an aimed fan.
##   1 Raider    - strafes fast, then charges down the screen and back.
##   2 Fortress  - barely moves, sweeps two spiral arms of fire and launches drones.
##   3 Hive      - weaves a figure of eight inside a ring of escorts it keeps replacing.

const STYLES: int = 4
## Height from the top of the screen at which a boss holds.
const HOLD_Y: float = 230.0
## The Raider's cycle: strafe, pause as a warning, charge down, climb back.
const RAID_STRAFE: float = 4.5
const RAID_PAUSE: float = 0.7
const RAID_CHARGE: float = 0.6
const RAID_RETURN: float = 0.9
## How far down the screen the Raider's charge reaches.
const RAID_DEPTH: float = 0.74
const FORTRESS_HP_SCALE: float = 1.3
const FORTRESS_DRONE_SECONDS: float = 5.0
## The Hive is the last boss of each round of levels, flown by the starship model.
const HIVE: int = 3
const HIVE_RADIUS_SCALE: float = 1.35
const HIVE_ESCORTS: int = 6
const HIVE_ESCORT_SECONDS: float = 1.3
const HIVE_ESCORT_RADIUS: float = 150.0
const HIVE_RING_SECONDS: float = 2.4


## Gives a newly spawned boss its style's extras.
static func prepare(boss: Enemy) -> void:
	if boss.style == 2:
		boss.max_hp *= FORTRESS_HP_SCALE
		boss.hp = boss.max_hp
	if boss.style == HIVE:
		# The Hive is the starship, far longer than the other bosses.
		boss.radius *= HIVE_RADIUS_SCALE


static func move(boss: Enemy, delta: float, bounds: Rect2) -> void:
	var hold: float = bounds.position.y + HOLD_Y
	var centre: float = bounds.get_center().x
	var reach: float = bounds.size.x
	# Every boss first flies in to its holding height.
	if boss.position.y < hold - 1.0 and boss.counter == 0:
		boss.position.y = minf(boss.position.y + boss.speed * delta, hold)
		boss.position.x = centre
		boss.age = 0.0
		return
	boss.counter = maxi(boss.counter, 1)
	match boss.style:
		1:
			_move_raider(boss, bounds, hold)
		2:
			boss.position = Vector2(centre + sin(boss.age * 0.25) * reach * 0.12, hold - 20.0)
		3:
			boss.position = Vector2(centre + sin(boss.age * 0.7) * reach * 0.28, hold + sin(boss.age * 1.4) * 60.0)
		_:
			boss.position = Vector2(centre + sin(boss.age * 0.6) * reach * 0.3, hold)


## Fires whatever the boss's style calls for and sets when it fires next.
## speed is the shot speed for this wave; haste shortens the gaps on later waves.
static func fire(boss: Enemy, target: Vector2, shots: ShotPool, field: EnemyField, speed: float, haste: float) -> void:
	var aim: Vector2 = (target - boss.position).normalized()
	match boss.style:
		1:
			# Only while strafing; the charge itself is the attack.
			if fmod(boss.age, _raid_cycle()) < RAID_STRAFE:
				for angle: float in [-0.16, 0.0, 0.16]:
					shots.fire(boss.position, aim.rotated(angle) * speed * 1.2)
			boss.fire_timer = 0.9 * haste
		2:
			for arm: float in [0.0, PI]:
				shots.fire(boss.position, Vector2.DOWN.rotated(boss.age * 1.3 + arm) * speed * 0.55)
			var due: int = 1 + int(boss.age / FORTRESS_DRONE_SECONDS)
			if due > boss.counter:
				boss.counter = due
				for side: float in [-1.0, 1.0]:
					field.spawn(Enemy.Kind.DRONE, boss.position + Vector2(side * boss.radius, boss.radius * 0.5), boss.level)
			boss.fire_timer = 0.14
		3:
			var due: int = 1 + int(boss.age / HIVE_ESCORT_SECONDS)
			if due > boss.counter:
				boss.counter = due
				if _escorts(boss, field) < HIVE_ESCORTS:
					var escort: Enemy = field.spawn(Enemy.Kind.DRONE, boss.position, boss.level)
					escort.path = FlightPath.escort(boss, HIVE_ESCORT_RADIUS, boss.age * 2.4)
			var volley: int = int(boss.age / HIVE_RING_SECONDS)
			if volley > boss.volley:
				boss.volley = volley
				for step: int in 10:
					shots.fire(boss.position, Vector2.DOWN.rotated(TAU * step / 10.0 + boss.age) * speed * 0.6)
			boss.fire_timer = 0.3
		_:
			# Alternates a ring of shots with an aimed fan.
			if int(boss.age / 1.3) % 2 == 0:
				for step: int in 14:
					shots.fire(boss.position, Vector2.DOWN.rotated(TAU * step / 14.0 + boss.age) * speed * 0.7)
			else:
				for angle: float in [-0.3, -0.15, 0.0, 0.15, 0.3]:
					shots.fire(boss.position, aim.rotated(angle) * speed)
			boss.fire_timer = 1.3 * haste


## True while the Raider is pausing before a charge, so it can be shown.
static func is_winding_up(boss: Enemy) -> bool:
	if boss.style != 1 or boss.counter == 0:
		return false
	var step: float = fmod(boss.age, _raid_cycle())
	return step >= RAID_STRAFE and step < RAID_STRAFE + RAID_PAUSE


static func _raid_cycle() -> float:
	return RAID_STRAFE + RAID_PAUSE + RAID_CHARGE + RAID_RETURN


static func _move_raider(boss: Enemy, bounds: Rect2, hold: float) -> void:
	var step: float = fmod(boss.age, _raid_cycle())
	var deep: float = bounds.position.y + bounds.size.y * RAID_DEPTH
	if step < RAID_STRAFE:
		boss.anchor_x = bounds.get_center().x + sin(boss.age * 1.2) * bounds.size.x * 0.33
		boss.position = Vector2(boss.anchor_x, hold)
	elif step < RAID_STRAFE + RAID_PAUSE:
		# Shudders on the spot: the warning that a charge is coming.
		boss.position = Vector2(boss.anchor_x + sin(boss.age * 60.0) * 5.0, hold)
	elif step < RAID_STRAFE + RAID_PAUSE + RAID_CHARGE:
		var down: float = (step - RAID_STRAFE - RAID_PAUSE) / RAID_CHARGE
		boss.position = Vector2(boss.anchor_x, lerpf(hold, deep, down * down))
	else:
		var up: float = (step - RAID_STRAFE - RAID_PAUSE - RAID_CHARGE) / RAID_RETURN
		boss.position = Vector2(boss.anchor_x, lerpf(deep, hold, smoothstep(0.0, 1.0, up)))


static func _escorts(boss: Enemy, field: EnemyField) -> int:
	var count: int = 0
	for enemy: Enemy in field.enemies:
		if enemy.path != null and enemy.path.kind == FlightPath.Kind.ESCORT and enemy.path.leader == boss:
			count += 1
	return count
