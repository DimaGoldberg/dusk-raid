extends Node
## Current run state, shared by gameplay and UI.

signal run_started
signal run_ended
signal jet_hit

## INTERMISSION is the shop stop between levels.
enum Phase { READY, FLYING, ENDED, INTERMISSION }
## ENDLESS is a random run in the chosen zone; DAILY is the same run for
## everyone on a given date.
enum Mode { ENDLESS, DAILY }

var mode: Mode = Mode.ENDLESS
## Date (YYYY-MM-DD, UTC) of the daily challenge being played.
var daily_date: String = ""
var phase: Phase = Phase.READY
var score: int = 0
## Credits picked up this run.
var credits: int = 0
var armor: int = 3
var max_armor: int = 3
var missiles: int = 0
## Number of the wave now on screen, counting from 1 across the whole run.
var wave: int = 0
## Level being played, counting from 1. A level ends when its boss is destroyed.
var level: int = 1
## The rewarded continue is offered once per run.
var can_continue: bool = true


func reset_run(start_armor: int, start_missiles: int) -> void:
	phase = Phase.READY
	score = 0
	credits = 0
	armor = start_armor
	max_armor = start_armor
	missiles = start_missiles
	wave = 0
	level = 1
	can_continue = true


func start_run() -> void:
	phase = Phase.FLYING
	run_started.emit()


func end_run() -> void:
	phase = Phase.ENDED
	run_ended.emit()


## Which wave of the current level is on screen, counting from 1.
func wave_in_level() -> int:
	return (wave - 1) % WaveDirector.BOSS_EVERY + 1 if wave > 0 else 0


## Picks the run back up after a continue.
func resume_run() -> void:
	can_continue = false
	armor = max_armor
	phase = Phase.FLYING
	run_started.emit()
