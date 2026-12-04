class_name FlightControls
extends Node
## Turns touches, the mouse and the keyboard into what the game cares about:
## a press, a steering movement, a held trigger and a missile launch.
##
## Touch: the first finger down steers and fires; any tap on the missile
## button launches. Mouse: hold left to steer and fire, right-click for a
## missile. Keys: arrows steer (read by the game), Space fires, X/M/Shift
## launch a missile.

## A press anywhere but the missile button; at is Vector2.INF for the keyboard.
signal pressed(at: Vector2)
signal steered(by: Vector2)
signal missile_pressed

const NO_POINTER: int = -1
const MOUSE_POINTER: int = -2
const MISSILE_KEYS: Array[Key] = [KEY_X, KEY_M, KEY_SHIFT]

## False while a menu covers the game; input then belongs to the menu.
var enabled: bool = false
## Called with a point to ask whether a tap there is on the missile button.
var is_missile_tap: Callable

## The finger (or mouse) that is steering, or NO_POINTER.
var _steer_pointer: int = NO_POINTER
var _key_fire: bool = false


## True while the player is holding the trigger.
func is_firing() -> bool:
	return _steer_pointer != NO_POINTER or _key_fire


## Lets go of everything, as if every finger and key had been lifted.
func release() -> void:
	_steer_pointer = NO_POINTER
	_key_fire = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_pointer_down(event.index, event.position)
		elif event.index == _steer_pointer:
			_steer_pointer = NO_POINTER
	elif event is InputEventScreenDrag:
		if event.index == _steer_pointer and enabled:
			steered.emit(event.relative)
	elif event is InputEventMouseButton:
		# Touches also arrive as emulated mouse events; those are already handled.
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_pointer_down(MOUSE_POINTER, event.position)
			elif _steer_pointer == MOUSE_POINTER:
				_steer_pointer = NO_POINTER
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed and enabled:
			missile_pressed.emit()
	elif event is InputEventMouseMotion:
		if _steer_pointer == MOUSE_POINTER and enabled and event.device != InputEvent.DEVICE_ID_EMULATION:
			steered.emit(event.relative)
	elif event is InputEventKey and not event.is_echo():
		if event.is_action("ui_accept"):
			_key_fire = event.is_pressed()
			if _key_fire and enabled:
				pressed.emit(Vector2.INF)
		elif event.is_pressed() and event.keycode in MISSILE_KEYS and enabled:
			missile_pressed.emit()


func _notification(what: int) -> void:
	# A release that happens while the app is in the background never arrives.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		release()


func _pointer_down(pointer: int, at: Vector2) -> void:
	if not enabled:
		return
	if is_missile_tap.is_valid() and is_missile_tap.call(at):
		missile_pressed.emit()
		return
	if _steer_pointer == NO_POINTER:
		_steer_pointer = pointer
	pressed.emit(at)
