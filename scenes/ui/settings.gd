extends Control
## Settings: volumes, haptics, restoring purchases and the privacy policy.

signal back_pressed

const PRIVACY_SUMMARY: String = "Driftlight keeps your progress on this device only. " \
		+ "The ad and store services used in release builds may collect device identifiers; " \
		+ "the full policy is in docs/privacy_policy.md and will be linked here before release."

var _notice: Label
var _haptics: Button


func _ready() -> void:
	var content: VBoxContainer = UiKit.screen(self, 0.9)
	content.add_child(UiKit.label("Settings", 56))
	_add_slider(content, "Music", SaveService.music_volume, _on_music_changed)
	_add_slider(content, "Sound effects", SaveService.sfx_volume, _on_sfx_changed)
	_haptics = UiKit.button("", _toggle_haptics)
	content.add_child(_haptics)
	content.add_child(UiKit.button("Restore purchases", _restore))
	content.add_child(UiKit.button("Privacy", _show_privacy))
	_notice = UiKit.label(" ", 26, true)
	_notice.custom_minimum_size = Vector2(0.0, 150.0)
	content.add_child(_notice)
	content.add_child(UiKit.button("Back", back_pressed.emit, true))
	visibility_changed.connect(_refresh)
	_refresh()


func _add_slider(content: VBoxContainer, title: String, value: float, on_changed: Callable) -> void:
	var caption: Label = UiKit.label(title, 30)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	content.add_child(caption)
	var slider: HSlider = HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = value
	slider.custom_minimum_size = Vector2(0.0, 64.0)
	slider.value_changed.connect(on_changed)
	# Save once the finger lifts, not on every step of the drag.
	slider.drag_ended.connect(func(_changed: bool) -> void: SaveService.save_data())
	content.add_child(slider)


func _refresh() -> void:
	_haptics.text = "Vibration: on" if SaveService.haptics else "Vibration: off"
	_notice.text = " "


func _on_music_changed(value: float) -> void:
	SaveService.music_volume = value
	AudioService.set_bus_volume(AudioService.MUSIC_BUS, value)


func _on_sfx_changed(value: float) -> void:
	SaveService.sfx_volume = value
	AudioService.set_bus_volume(AudioService.SFX_BUS, value)


func _toggle_haptics() -> void:
	SaveService.haptics = not SaveService.haptics
	SaveService.save_data()
	_refresh()
	if SaveService.haptics:
		Input.vibrate_handheld(40)


func _restore() -> void:
	StoreService.restore(_on_restore_done)


func _on_restore_done(success: bool) -> void:
	_notice.text = "Purchases restored." if success else "Could not reach the store. Try again later."


func _show_privacy() -> void:
	_notice.text = PRIVACY_SUMMARY
