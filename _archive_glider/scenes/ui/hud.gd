extends Control
## In-run display: light bar, distance and orb count.

const FLASH_ALPHA: float = 0.3
const FLASH_SECONDS: float = 0.35

@onready var _light_bar: ProgressBar = $Safe/Top/LightBar
@onready var _distance: Label = $Safe/Top/Row/Distance
@onready var _orbs: Label = $Safe/Top/Row/Orbs
@onready var _flash: ColorRect = $Flash


func _ready() -> void:
	GameState.orbs_changed.connect(_on_orbs_changed)
	GameState.swooped.connect(_on_swooped)
	_on_orbs_changed(GameState.orbs)


func _process(_delta: float) -> void:
	_light_bar.value = GameState.light
	_distance.text = "%d m" % roundi(GameState.distance)


func _on_orbs_changed(count: int) -> void:
	_orbs.text = "%d orbs" % count


func _on_swooped() -> void:
	_flash.color.a = FLASH_ALPHA
	create_tween().tween_property(_flash, "color:a", 0.0, FLASH_SECONDS)
