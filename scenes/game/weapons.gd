class_name Weapons
extends RefCounted
## The jet's machine gun and missile launcher: their timers, and the weapon
## upgrades fitted for the level being flown.

## Level of each weapon upgrade track.
var loadout: Dictionary = {}

var _tuning: CombatTuning
var _gun_timer: float = 0.0
var _missile_timer: float = 0.0


func _init(tuning: CombatTuning) -> void:
	_tuning = tuning
	refit()


## Takes the upgrades the player owns right now. Called when a run or a level
## starts, so something bought in the shop is fitted for the next fight.
func refit() -> void:
	for track: String in Upgrades.TRACKS:
		loadout[track] = SaveService.upgrade_level(track)


func reset_timers() -> void:
	_gun_timer = 0.0
	_missile_timer = 0.0


## Counts the timers down and, while the trigger is held, fires a volley from
## every barrel each time the gun is ready.
func advance(delta: float, trigger_held: bool, jet: PlayerJet, shots: ShotPool, effects: Effects) -> void:
	_missile_timer = maxf(_missile_timer - delta, 0.0)
	_gun_timer -= delta
	if _gun_timer > 0.0 or not trigger_held:
		return
	_gun_timer = Upgrades.fire_interval(loadout[Upgrades.RATE], _tuning)
	var pierce: int = Upgrades.pierce(loadout[Upgrades.PIERCE])
	for barrel: Vector2 in Upgrades.barrels(loadout[Upgrades.BARRELS]):
		shots.fire(jet.barrel(barrel.x), Vector2.UP.rotated(barrel.y) * _tuning.bullet_speed, pierce)
		effects.muzzle_flash(jet.barrel(barrel.x))
	AudioService.play_gun()


## True if the launcher has reloaded since the last missile.
func missile_ready() -> bool:
	return _missile_timer <= 0.0


## Starts the reload after a launch.
func missile_launched() -> void:
	_missile_timer = _tuning.missile_cooldown


## How far the launcher has reloaded, 0 to 1.
func reload_share() -> float:
	return clampf(1.0 - _missile_timer / _tuning.missile_cooldown, 0.0, 1.0)


func bullet_damage() -> float:
	return Upgrades.bullet_damage(loadout[Upgrades.DAMAGE], _tuning)


func blast_scale() -> float:
	return Upgrades.blast_scale(loadout[Upgrades.WARHEAD])


func max_missiles() -> int:
	return Upgrades.max_missiles(loadout[Upgrades.RACK], _tuning)


func start_missiles() -> int:
	return Upgrades.start_missiles(loadout[Upgrades.RACK], _tuning)
