extends Node
## Ad wrapper. Only the mock exists so far: ads are "shown" instantly and
## rewarded ads are always granted, which keeps every ad flow playable on
## desktop and in test builds. A real AdMob plugin goes behind these same
## calls; nothing else in the game talks to an ad SDK.

const RUNS_BETWEEN_INTERSTITIALS: int = 3

## Counts mock ads, so tests and debugging can see what would have been shown.
var interstitials_shown: int = 0
var rewarded_shown: int = 0


func is_rewarded_ready() -> bool:
	return true


## Shows a rewarded ad, then calls on_done(granted: bool).
func show_rewarded(on_done: Callable) -> void:
	rewarded_shown += 1
	on_done.call_deferred(true)


## Shows an interstitial if the pacing rules allow one, then calls on_done().
func show_interstitial_if_due(on_done: Callable) -> void:
	if interstitial_due(SaveService.ad_free, SaveService.sessions, SaveService.runs_since_interstitial):
		SaveService.runs_since_interstitial = 0
		SaveService.save_data()
		interstitials_shown += 1
	on_done.call_deferred()


## The pacing rules: never for players who removed ads, never in the first
## session, and at most one every RUNS_BETWEEN_INTERSTITIALS runs.
static func interstitial_due(ad_free: bool, sessions: int, runs_since_last: int) -> bool:
	return not ad_free and sessions > 1 and runs_since_last >= RUNS_BETWEEN_INTERSTITIALS
