extends Control
## End-of-run screen: score, credits, best score, and the rewarded-ad offers.

signal continue_pressed
signal double_pressed
signal menu_pressed

@onready var _title: Label = $Safe/Column/Title
@onready var _distance: Label = $Safe/Column/Distance
@onready var _orbs: Label = $Safe/Column/Orbs
@onready var _best: Label = $Safe/Column/Best
@onready var _continue: Button = $Safe/Column/Continue
@onready var _double: Button = $Safe/Column/Double
@onready var _menu: Button = $Safe/Column/Menu


func _ready() -> void:
	_continue.pressed.connect(continue_pressed.emit)
	_double.pressed.connect(double_pressed.emit)
	_menu.pressed.connect(menu_pressed.emit)
	for button: Button in [_continue, _double, _menu]:
		button.pressed.connect(AudioService.play_click)
		UiKit.style_button(button, button == _continue)


func show_run(score: int, level: int, credits: int, best: int,
		is_new_best: bool, daily: bool, can_continue: bool, can_double: bool) -> void:
	_title.text = "Shot down on level %d" % level
	_distance.text = str(score)
	_orbs.text = "%d credits collected" % credits
	var best_name: String = "Today's best" if daily else "Best score"
	_best.text = "New %s!" % best_name.to_lower() if is_new_best else "%s: %d" % [best_name, best]
	_continue.visible = can_continue
	_double.visible = can_double
	visible = true


## Confirms a double-credits reward and withdraws the offer.
func show_doubled(credits: int) -> void:
	_orbs.text = "%d credits collected (doubled)" % credits
	_double.visible = false


## True if a tap at this point belongs to one of the buttons, not to restart.
func is_over_button(point: Vector2) -> bool:
	for button: Button in [_continue, _double, _menu]:
		if button.visible and button.get_global_rect().has_point(point):
			return true
	return false
