class_name Orb
extends MeshInstance3D
## A collectable light orb. It bobs for show; pickup uses its home position.

const BOB_HEIGHT: float = 0.35
const BOB_SPEED: float = 2.5

var home: Vector2 = Vector2.ZERO


func place(at: Vector2) -> void:
	home = at
	position = Vector3(at.x, at.y, 0.0)


func _process(_delta: float) -> void:
	# The x offset keeps neighbouring orbs out of step with each other.
	var time: float = Time.get_ticks_msec() * 0.001
	position.y = home.y + sin(time * BOB_SPEED + home.x * 0.7) * BOB_HEIGHT
