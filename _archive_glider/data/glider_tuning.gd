class_name GliderTuning
extends Resource
## Every glider feel value in one place. Edit res://data/glider_tuning.tres in
## the inspector; no code changes needed. Units are metres and seconds.

@export_group("Speed")
## Velocity given by the launch tap (x = forward, y = up).
@export var launch_velocity: Vector2 = Vector2(14.0, 3.0)
## Forward speed never drops below this, so the glider cannot stall.
@export var min_forward_speed: float = 7.0
@export var max_forward_speed: float = 32.0

@export_group("Vertical")
@export var gravity: float = 12.0
## Damps vertical speed; sets the terminal climb and sink rates.
@export var vertical_drag: float = 2.0

@export_group("Dive (holding)")
## Extra downward acceleration while holding.
@export var dive_accel: float = 20.0
## Forward acceleration at a straight-down dive; scales with dive angle.
@export var dive_speed_gain: float = 18.0
## Share of normal lift that remains while holding.
@export_range(0.0, 1.0) var dive_lift_factor: float = 0.15

@export_group("Glide (released)")
## Upward acceleration per unit of forward speed. Lift equals gravity at
## gravity / lift_per_speed, the speed above which a released glider climbs.
@export var lift_per_speed: float = 1.0
## How quickly forward speed bleeds toward the minimum while released.
@export var glide_drag: float = 0.15
## Forward speed lost per unit of climb rate.
@export var climb_cost: float = 0.4

@export_group("Body")
@export var collision_radius: float = 0.5
## Higher is snappier; the nose follows the velocity direction.
@export var rotation_smoothing: float = 10.0

@export_group("Swoop")
## Diving this close to the ground (metres) arms the swoop.
@export var swoop_max_clearance: float = 6.0
@export var swoop_min_speed: float = 18.0
## How steeply downhill the ground must run (drop per metre) to count.
@export var swoop_min_slope: float = 0.2
## Seconds after leaving the armed zone in which a release still counts.
@export var swoop_window: float = 0.35
## Forward speed added by a swoop; may exceed the maximum for a while.
@export var swoop_boost: float = 8.0
## Upward speed a swoop leaves the glider with.
@export var swoop_lift: float = 4.0
## How fast speed above the maximum fades (m/s per second).
@export var swoop_overspeed_decay: float = 4.0
@export var swoop_cooldown: float = 1.0

@export_group("Light")
## Share of the full light bar lost per second at the start of a run.
@export var light_drain_per_second: float = 0.04
## Extra drain per second for every kilometre flown.
@export var light_drain_growth_per_km: float = 0.015
## Light restored by one orb.
@export var orb_light: float = 0.06
## Light the glider restarts with after a continue.
@export var continue_light: float = 0.6
