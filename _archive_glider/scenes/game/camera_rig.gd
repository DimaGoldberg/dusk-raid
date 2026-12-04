class_name CameraRig
extends Node3D
## Side-on follow camera. The rig sits at the point the camera looks at; the
## camera hangs back along z and pulls further away as the glider speeds up.

## Camera distance at the slow end of zoom_speed_range.
@export var base_distance: float = 100.0
## Camera distance at the fast end of zoom_speed_range.
@export var max_distance: float = 180.0
## Forward speeds that map to base_distance and max_distance.
@export var zoom_speed_range: Vector2 = Vector2(10.0, 32.0)
## How far ahead of the glider the view is centred, as a share of view width.
## Portrait is narrow, so most of the screen goes to what is coming.
@export_range(0.0, 0.45) var lead: float = 0.28
## How far below the glider the view is centred, as a share of view height.
@export_range(0.0, 0.45) var drop: float = 0.1
## Camera height above the look-at point, as a share of distance.
@export var elevation: float = 0.07
@export var vertical_smoothing: float = 5.0
@export var zoom_smoothing: float = 1.5

var _distance: float = 0.0

@onready var _camera: Camera3D = $Camera3D


func _ready() -> void:
	_distance = base_distance
	_camera.rotation.x = -atan(elevation)


## Jumps straight to the glider with no smoothing, for run start.
func snap_to(glider: Glider) -> void:
	_distance = _target_distance(glider)
	position = _focus(glider)
	_apply_distance()


func follow(glider: Glider, delta: float) -> void:
	_distance = lerpf(_distance, _target_distance(glider), 1.0 - exp(-zoom_smoothing * delta))
	var focus: Vector3 = _focus(glider)
	# Forward tracking is exact so the glider holds its place on screen.
	position.x = focus.x
	position.y = lerpf(position.y, focus.y, 1.0 - exp(-vertical_smoothing * delta))
	_apply_distance()


func _target_distance(glider: Glider) -> float:
	var weight: float = inverse_lerp(zoom_speed_range.x, zoom_speed_range.y, glider.velocity.x)
	return lerpf(base_distance, max_distance, clampf(weight, 0.0, 1.0))


func _focus(glider: Glider) -> Vector3:
	var view_height: float = 2.0 * _distance * tan(deg_to_rad(_camera.fov) * 0.5)
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	var view_width: float = view_height * viewport_size.x / viewport_size.y
	return Vector3(
			glider.position.x + lead * view_width,
			glider.position.y - drop * view_height,
			0.0)


func _apply_distance() -> void:
	_camera.position = Vector3(0.0, elevation * _distance, _distance)
