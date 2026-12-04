class_name Glider
extends Node3D
## Custom glider kinematics (no RigidBody). Gameplay lives in the x/y plane:
## velocity.x is forward speed and velocity.y is vertical speed, up positive.

signal crashed
signal light_ran_out
signal swooped

## Long frames are split into steps no longer than this, so a frame hitch
## cannot tunnel through terrain or change how the glider handles.
const MAX_STEP: float = 1.0 / 60.0

@export var tuning: GliderTuning

var velocity: Vector2 = Vector2.ZERO
## Energy from 0 to 1. Drains in flight, refilled by orbs.
var light: float = 1.0
var holding: bool = false
var flying: bool = false
var terrain: TerrainProfile
## Extra acceleration from a wind gust the glider is inside.
var wind: Vector2 = Vector2.ZERO
## How much faster light drains right now; dark clouds raise it above 1.
var drain_multiplier: float = 1.0

var _was_holding: bool = false
var _swoop_timer: float = 0.0
var _swoop_cooldown: float = 0.0
## Speed above the normal maximum granted by a swoop; fades over time.
var _overspeed: float = 0.0


## Puts the glider at rest with full light, ready to launch.
func place(at: Vector2) -> void:
	position = Vector3(at.x, at.y, 0.0)
	rotation.z = 0.0
	velocity = Vector2.ZERO
	light = 1.0
	flying = false
	wind = Vector2.ZERO
	drain_multiplier = 1.0
	_reset_swoop()


func launch() -> void:
	velocity = tuning.launch_velocity
	flying = true


## Puts a finished run back in the air at the given height.
func revive(height: float) -> void:
	position.y = height
	rotation.z = 0.0
	light = tuning.continue_light
	_reset_swoop()
	launch()


func add_light(amount: float) -> void:
	light = minf(light + amount, 1.0)


## Ends the flight as a crash, for collisions other than the ground.
func hit_obstacle() -> void:
	if flying:
		flying = false
		crashed.emit()


func advance(delta: float) -> void:
	var remaining: float = delta
	while flying and remaining > 0.0:
		var step: float = minf(remaining, MAX_STEP)
		remaining -= step
		_step(step)
	if flying:
		var blend: float = 1.0 - exp(-tuning.rotation_smoothing * delta)
		rotation.z = lerp_angle(rotation.z, velocity.angle(), blend)


func _step(delta: float) -> void:
	_update_swoop(delta)

	var accel: Vector2 = Vector2(0.0, -tuning.gravity) + wind
	if holding:
		accel.y -= tuning.dive_accel
		accel.y += tuning.lift_per_speed * tuning.dive_lift_factor * velocity.x
		# Forward gain follows the sine of the dive angle.
		var speed: float = velocity.length()
		if speed > 0.0:
			accel.x += tuning.dive_speed_gain * maxf(-velocity.y, 0.0) / speed
	else:
		accel.y += tuning.lift_per_speed * velocity.x
		accel.x -= tuning.glide_drag * (velocity.x - tuning.min_forward_speed)
		accel.x -= tuning.climb_cost * maxf(velocity.y, 0.0)
	accel.y -= tuning.vertical_drag * velocity.y

	velocity += accel * delta
	velocity.x = clampf(velocity.x, tuning.min_forward_speed, tuning.max_forward_speed + _overspeed)
	position.x += velocity.x * delta
	position.y += velocity.y * delta

	if terrain != null:
		var floor_y: float = terrain.height(position.x) + tuning.collision_radius
		if position.y <= floor_y:
			position.y = floor_y
			flying = false
			crashed.emit()
			return

	var drain: float = tuning.light_drain_per_second \
			+ tuning.light_drain_growth_per_km * maxf(position.x, 0.0) / 1000.0
	light -= drain * drain_multiplier * delta
	if light <= 0.0:
		light = 0.0
		flying = false
		light_ran_out.emit()


## A swoop is armed by diving fast and low over downhill ground, and fires if
## the player lets go while it is armed or just after.
func _update_swoop(delta: float) -> void:
	_overspeed = maxf(_overspeed - tuning.swoop_overspeed_decay * delta, 0.0)
	_swoop_cooldown = maxf(_swoop_cooldown - delta, 0.0)
	if holding and _in_swoop_zone():
		_swoop_timer = tuning.swoop_window
	else:
		_swoop_timer = maxf(_swoop_timer - delta, 0.0)

	if _was_holding and not holding and _swoop_timer > 0.0 and _swoop_cooldown <= 0.0:
		_swoop_timer = 0.0
		_swoop_cooldown = tuning.swoop_cooldown
		velocity.x += tuning.swoop_boost
		velocity.y = maxf(velocity.y, 0.0) + tuning.swoop_lift
		_overspeed = maxf(velocity.x - tuning.max_forward_speed, 0.0)
		swooped.emit()
	_was_holding = holding


func _in_swoop_zone() -> bool:
	if terrain == null or velocity.x < tuning.swoop_min_speed:
		return false
	var clearance: float = position.y - tuning.collision_radius - terrain.height(position.x)
	return clearance <= tuning.swoop_max_clearance \
			and terrain.gradient(position.x) <= -tuning.swoop_min_slope


func _reset_swoop() -> void:
	_was_holding = false
	_swoop_timer = 0.0
	_swoop_cooldown = 0.0
	_overspeed = 0.0
