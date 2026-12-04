extends Control
## In-run display: armour, score, credits, level and the missile button.

const FLASH_ALPHA: float = 0.35
const FLASH_SECONDS: float = 0.4
## Taps this far outside the missile button still count as hitting it.
const BUTTON_SLOP: float = 24.0
## How long a level's banner stays up before it fades.
const BANNER_SECONDS: float = 2.2

@onready var _lives: HBoxContainer = $Safe/Top/Lives
@onready var _score: Label = $Safe/Top/Row/Score
@onready var _wave: Label = $Safe/Top/Row/Wave
@onready var _credits: Label = $Safe/Top/Row/Credits
@onready var _flash: ColorRect = $Flash
@onready var _missile: Control = $Missile
@onready var _banner: Label = $Banner
@onready var _banner_sub: Label = $Banner/Sub


func _ready() -> void:
	GameState.jet_hit.connect(_on_jet_hit)
	for label: Label in [_score, _wave, _banner]:
		label.add_theme_font_override("font", Sprites.TITLE_FONT)


func _process(_delta: float) -> void:
	_show_lives(GameState.armor, GameState.max_armor)
	_score.text = str(GameState.score)
	_wave.text = "Level %d   %d/%d" % [GameState.level, GameState.wave_in_level(), WaveDirector.BOSS_EVERY] \
			if GameState.wave > 0 else "Level %d" % GameState.level
	_credits.text = "%d credits" % GameState.credits


## One small jet per point of armour; the ones lost are dimmed.
func _show_lives(armor: int, max_armor: int) -> void:
	while _lives.get_child_count() < max_armor:
		var icon: TextureRect = TextureRect.new()
		icon.texture = Sprites.LIFE
		icon.custom_minimum_size = Vector2(54.0, 42.0)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lives.add_child(icon)
	for i: int in _lives.get_child_count():
		var icon: TextureRect = _lives.get_child(i)
		icon.visible = i < max_armor
		icon.modulate = Color.WHITE if i < armor else Color(1.0, 1.0, 1.0, 0.22)


## Names the level that is starting, then fades away.
func announce(title: String, detail: String) -> void:
	_banner.text = title
	_banner_sub.text = detail
	_banner.modulate.a = 1.0
	_banner.visible = true
	var fade: Tween = create_tween()
	fade.tween_interval(BANNER_SECONDS)
	fade.tween_property(_banner, "modulate:a", 0.0, 0.6)
	fade.tween_callback(_banner.hide)


func show_missiles(count: int, ready_share: float) -> void:
	_missile.show_state(count, ready_share)


## True if a tap at this point is meant for the missile button.
func is_over_missile(point: Vector2) -> bool:
	return visible and _missile.get_global_rect().grow(BUTTON_SLOP).has_point(point)


func _on_jet_hit() -> void:
	_flash.color.a = FLASH_ALPHA
	create_tween().tween_property(_flash, "color:a", 0.0, FLASH_SECONDS)
