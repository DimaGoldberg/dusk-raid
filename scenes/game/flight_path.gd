class_name FlightPath
extends RefCounted
## A route an enemy flies instead of simply coming down from the top: in from
## a side, up from behind the jet, round in a ring, through a loop. Where the
## enemy is depends only on how long it has been flying, so a file of enemies
## launched one after another follows the same track nose to tail.

enum Kind { SWEEP, RISE, ORBIT, SNAKE, LOOP, PINCER, ESCORT }

## How far off the screen a route starts and ends.
const MARGIN: float = 80.0
const SWEEP_SECONDS: float = 4.6
const RISE_SECONDS: float = 6.5
const ORBIT_DESCENT: float = 150.0
const ORBIT_TURN: float = 1.5
const SNAKE_SPEED: float = 240.0
const LOOP_SPEED: float = 320.0
const LOOP_RADIUS: float = 110.0
const PINCER_CLOSE_SECONDS: float = 1.5
const PINCER_DIVE_SPEED: float = 430.0
const ESCORT_TURN: float = 2.0

var kind: Kind
## -1 for the left of the screen, 1 for the right: the side a route starts
## from or leans toward.
var side: float = -1.0
## A place across the screen, 0 (left edge) to 1 (right edge).
var across: float = 0.5
## A height on the screen, 0 (top) to 1 (bottom).
var height: float = 0.3
## Radius of a ring, or how far a snake swings from side to side.
var radius: float = 120.0
## Angle at which a ring member starts, or where in its swing a snake begins.
var phase: float = 0.0
## How far a sweep dips in the middle, as a share of screen height.
var dip: float = 0.1
## For an escort: the enemy it circles.
var leader: Enemy


## Across the screen from one side to the other, dipping in the middle.
static func sweep(from_side: float, at_height: float, with_dip: float) -> FlightPath:
	var path: FlightPath = FlightPath.new()
	path.kind = Kind.SWEEP
	path.side = from_side
	path.height = at_height
	path.dip = with_dip
	return path


## Up from the bottom edge, past the jet, then round and back down.
static func rise(at_across: float, lean: float) -> FlightPath:
	var path: FlightPath = FlightPath.new()
	path.kind = Kind.RISE
	path.across = at_across
	path.side = lean
	return path


## Round a ring whose centre drifts down the screen.
static func orbit(centre_across: float, ring_radius: float, start_angle: float) -> FlightPath:
	var path: FlightPath = FlightPath.new()
	path.kind = Kind.ORBIT
	path.across = centre_across
	path.radius = ring_radius
	path.phase = start_angle
	return path


## Down the screen in long swings from side to side.
static func snake(centre_across: float, swing: float, start: float) -> FlightPath:
	var path: FlightPath = FlightPath.new()
	path.kind = Kind.SNAKE
	path.across = centre_across
	path.radius = swing
	path.phase = start
	return path


## Down from a top corner, once round a loop, and on out of the bottom.
static func loop(from_side: float) -> FlightPath:
	var path: FlightPath = FlightPath.new()
	path.kind = Kind.LOOP
	path.side = from_side
	return path


## In from a side to a point over the middle, then straight down.
static func pincer(from_side: float, at_height: float, to_across: float) -> FlightPath:
	var path: FlightPath = FlightPath.new()
	path.kind = Kind.PINCER
	path.side = from_side
	path.height = at_height
	path.across = to_across
	return path


## Round and round another enemy, for as long as it lives.
static func escort(of: Enemy, ring_radius: float, start_angle: float) -> FlightPath:
	var path: FlightPath = FlightPath.new()
	path.kind = Kind.ESCORT
	path.leader = of
	path.radius = ring_radius
	path.phase = start_angle
	return path


## True for routes that come in over a side or the bottom edge, which the
## player is warned about.
func enters_off_top() -> bool:
	return kind == Kind.SWEEP or kind == Kind.RISE or kind == Kind.PINCER


## Seconds the route takes from start to finish.
func duration(bounds: Rect2) -> float:
	var h: float = bounds.size.y
	match kind:
		Kind.SWEEP:
			return SWEEP_SECONDS
		Kind.RISE:
			return RISE_SECONDS
		Kind.ORBIT:
			return (h + 2.0 * radius + 2.0 * MARGIN) / ORBIT_DESCENT
		Kind.SNAKE:
			return (h + 2.0 * MARGIN) / SNAKE_SPEED
		Kind.LOOP:
			return (h + 2.0 * MARGIN) / LOOP_SPEED + TAU * LOOP_RADIUS / LOOP_SPEED
		Kind.PINCER:
			return PINCER_CLOSE_SECONDS + (h * (1.0 - height) + MARGIN) / PINCER_DIVE_SPEED
	return INF


func is_done(age: float, bounds: Rect2) -> bool:
	return age >= duration(bounds)


## Where an enemy is after flying the route for age seconds.
func position(age: float, bounds: Rect2) -> Vector2:
	var w: float = bounds.size.x
	var h: float = bounds.size.y
	var at: Vector2 = Vector2.ZERO
	match kind:
		Kind.SWEEP:
			var s: float = age / SWEEP_SECONDS
			var from_x: float = -MARGIN if side < 0.0 else w + MARGIN
			var to_x: float = w + MARGIN if side < 0.0 else -MARGIN
			at = Vector2(lerpf(from_x, to_x, s), h * (height + dip * sin(PI * clampf(s, 0.0, 1.0))))
		Kind.RISE:
			# A fast climb over the first third, then a slower run back down,
			# shifted sideways so it does not come back along the same line.
			var s: float = clampf(age / RISE_SECONDS, 0.0, 1.0)
			if s < 0.3:
				var up: float = s / 0.3
				at = Vector2(across * w, lerpf(h + MARGIN, h * 0.14, 1.0 - (1.0 - up) * (1.0 - up)))
			else:
				var down: float = (s - 0.3) / 0.7
				at = Vector2(across * w + side * 150.0 * smoothstep(0.0, 0.35, down),
						lerpf(h * 0.14, h + MARGIN, pow(down, 1.3)))
		Kind.ORBIT:
			var centre: Vector2 = Vector2(across * w, -radius - MARGIN + ORBIT_DESCENT * age)
			at = centre + Vector2.RIGHT.rotated(phase + ORBIT_TURN * age) * radius
		Kind.SNAKE:
			at = Vector2(across * w + radius * sin(age * 1.7 + phase), -MARGIN + SNAKE_SPEED * age)
		Kind.LOOP:
			at = _loop_position(age, w, h)
		Kind.PINCER:
			var from_x: float = -MARGIN if side < 0.0 else w + MARGIN
			if age < PINCER_CLOSE_SECONDS:
				at = Vector2(lerpf(from_x, across * w, smoothstep(0.0, 1.0, age / PINCER_CLOSE_SECONDS)), h * height)
			else:
				at = Vector2(across * w, h * height + PINCER_DIVE_SPEED * (age - PINCER_CLOSE_SECONDS))
		Kind.ESCORT:
			var centre: Vector2 = leader.position if leader != null else Vector2.ZERO
			return centre + Vector2.RIGHT.rotated(phase + ESCORT_TURN * age) * radius
	return bounds.position + at


## Straight down to mid-screen, once round a circle toward the middle of the
## screen, then on down and out.
func _loop_position(age: float, w: float, h: float) -> Vector2:
	var x: float = w * (0.2 if side < 0.0 else 0.8)
	var loop_y: float = h * 0.42
	var before: float = (loop_y + MARGIN) / LOOP_SPEED
	var around: float = TAU * LOOP_RADIUS / LOOP_SPEED
	if age < before:
		return Vector2(x, -MARGIN + LOOP_SPEED * age)
	if age < before + around:
		var angle: float = (age - before) / around * TAU
		var inward: float = -side
		var centre: Vector2 = Vector2(x + inward * LOOP_RADIUS, loop_y)
		return centre + Vector2(-inward * cos(angle), sin(angle)) * LOOP_RADIUS
	return Vector2(x, loop_y + LOOP_SPEED * (age - before - around))
