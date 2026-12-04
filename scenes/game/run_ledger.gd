class_name RunLedger
extends RefCounted
## Keeps a run's takings straight: what has already been paid into the
## player's wallet, so that shop stops, continues and the double-credits
## reward never pay the same credits twice.

## Credits from this run already added to the save.
var _banked: int = 0
var _run_counted: bool = false
var _doubled: bool = false


## Pays in whatever the run has earned since the last time. Called at a shop
## stop, so the credits can be spent there.
func bank() -> void:
	SaveService.credits += GameState.credits - _banked
	_banked = GameState.credits
	SaveService.save_data()


## Closes the books when the jet is shot down. Returns the best score to show
## ("best") and whether this run beat it ("is_new_best"); in a daily
## challenge both are about today's challenge.
func settle() -> Dictionary:
	# A run that is continued ends twice but counts once toward ad pacing.
	if not _run_counted:
		_run_counted = true
		SaveService.count_run()
	var is_new_best: bool = SaveService.record_run(GameState.score, GameState.credits - _banked)
	var best: float = SaveService.best_score
	if GameState.mode == GameState.Mode.DAILY:
		is_new_best = SaveService.record_daily(GameState.daily_date, GameState.score)
		best = SaveService.daily_best
	_banked = GameState.credits
	return {"best": roundi(best), "is_new_best": is_new_best}


func can_double() -> bool:
	return not _doubled and GameState.credits > 0


## Pays the run's credits a second time, once. Returns the doubled total.
func double() -> int:
	_doubled = true
	SaveService.credits += GameState.credits
	SaveService.save_data()
	return GameState.credits * 2
