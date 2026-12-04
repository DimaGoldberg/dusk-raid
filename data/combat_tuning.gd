class_name CombatTuning
extends Resource
## Every combat feel value in one place. Edit res://data/combat_tuning.tres in
## the inspector; no code changes needed. Distances are in screen units (the
## screen is 720 wide), times in seconds.

@export_group("Jet")
## How quickly the jet closes on where the finger has steered it.
@export var follow_rate: float = 18.0
## How far the jet moves per unit of finger travel.
@export var steer_sensitivity: float = 1.3
## Keyboard steering speed.
@export var key_speed: float = 620.0
@export var max_armor: int = 3
## Seconds of safety after taking a hit.
@export var invulnerable_seconds: float = 1.6
## Smaller than the jet looks, so near misses stay misses.
@export var hit_radius: float = 18.0

@export_group("Machine gun")
## Seconds between volleys; both barrels fire each time.
@export var fire_interval: float = 0.1
@export var bullet_speed: float = 1500.0
@export var bullet_damage: float = 0.6
## Sideways distance of each barrel from the jet's centre.
@export var barrel_offset: float = 20.0

@export_group("Missiles")
@export var start_missiles: int = 4
@export var max_missiles: int = 8
@export var missile_cooldown: float = 0.35
@export var missile_launch_speed: float = 320.0
@export var missile_top_speed: float = 1000.0
@export var missile_thrust: float = 1400.0
## Turning speed in radians per second.
@export var missile_turn_rate: float = 6.0
@export var missile_damage: float = 10.0
## Enemies this close to the blast take splash damage.
@export var blast_radius: float = 120.0
@export var blast_damage: float = 5.0

@export_group("Pickups")
## Chance that a destroyed enemy drops missiles, or a repair kit.
@export_range(0.0, 1.0) var missile_drop_chance: float = 0.07
@export_range(0.0, 1.0) var repair_drop_chance: float = 0.035
@export var missiles_per_pickup: int = 2
## Pickups this close fly to the jet.
@export var magnet_radius: float = 150.0
