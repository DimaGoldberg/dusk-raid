extends Node
## Boots into the main menu and moves between the menu screens and the game.

@onready var _game: Node2D = $Game
@onready var _menu: Control = $Ui/MainMenu
@onready var _shop: Control = $Ui/Shop
@onready var _settings: Control = $Ui/Settings


func _ready() -> void:
	SaveService.sessions += 1
	SaveService.save_data()
	AudioService.set_bus_volume(AudioService.MUSIC_BUS, SaveService.music_volume)
	AudioService.set_bus_volume(AudioService.SFX_BUS, SaveService.sfx_volume)
	_menu.play_pressed.connect(_play.bind(GameState.Mode.ENDLESS))
	_menu.daily_pressed.connect(_play.bind(GameState.Mode.DAILY))
	_menu.shop_pressed.connect(_show.bind(_shop))
	_menu.settings_pressed.connect(_show.bind(_settings))
	_shop.back_pressed.connect(_on_shop_closed)
	_game.level_cleared.connect(_on_level_cleared)
	_settings.back_pressed.connect(_show.bind(_menu))
	_game.menu_requested.connect(_on_menu_requested)
	_show(_menu)


## Shows one menu screen, or none (null) to hand the screen to the game.
func _show(screen: Control) -> void:
	for candidate: Control in [_menu, _shop, _settings]:
		candidate.visible = candidate == screen


func _play(mode: GameState.Mode) -> void:
	_show(null)
	_game.open(mode)


## Between levels the game stops at the shop, then flies on.
func _on_level_cleared(level: int, next_zone: String) -> void:
	_show(_shop)
	_shop.open_for_level(level, next_zone)


func _on_shop_closed() -> void:
	if _shop.level_break > 0:
		_shop.close_level_break()
		_show(null)
		_game.start_next_level()
	else:
		_show(_menu)


func _on_menu_requested() -> void:
	_game.close()
	_show(_menu)
