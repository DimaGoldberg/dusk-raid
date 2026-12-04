extends Control
## Title screen. The land keeps scrolling by behind it.

signal play_pressed
signal daily_pressed
signal shop_pressed
signal settings_pressed

var _stats: Label
var _daily: Button


func _ready() -> void:
	var content: VBoxContainer = UiKit.screen(self, 0.35)
	content.add_child(UiKit.label("Dusk Raid", 84))
	_stats = UiKit.label("", 30, true)
	content.add_child(_stats)
	var gap: Control = Control.new()
	gap.custom_minimum_size = Vector2(0.0, 40.0)
	content.add_child(gap)
	content.add_child(UiKit.button("Play", play_pressed.emit, true))
	_daily = UiKit.button("Daily challenge", daily_pressed.emit)
	content.add_child(_daily)
	content.add_child(UiKit.button("Shop", shop_pressed.emit))
	content.add_child(UiKit.button("Settings", settings_pressed.emit))
	SaveService.changed.connect(_refresh)
	visibility_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	_stats.text = "Best score %d    %d credits" % [roundi(SaveService.best_score), SaveService.credits]
	var today: String = Time.get_date_string_from_system(true)
	if SaveService.daily_date == today and SaveService.daily_best > 0.0:
		_daily.text = "Daily challenge    best %d" % roundi(SaveService.daily_best)
	else:
		_daily.text = "Daily challenge"
