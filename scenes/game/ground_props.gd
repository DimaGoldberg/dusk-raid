class_name GroundProps
extends Node2D
## Scenery standing on the ground: trees, sandbags, barrels and oil stains.
## It scrolls with the land and is only there to be looked at.

## Seconds of full-speed flight between one prop and the next, shortest and longest.
const SPAWN_GAP: Vector2 = Vector2(0.12, 0.45)
const SHADOW_OFFSET: Vector2 = Vector2(10.0, 14.0)
## Each kind: sprite, width on screen, how often it is picked, and whether it
## stands tall enough to cast a shadow.
var _table: Array[Dictionary] = [
	{"sprite": Sprites.TREE_LARGE, "width": 118.0, "weight": 5, "tall": true},
	{"sprite": Sprites.TREE_SMALL, "width": 88.0, "weight": 5, "tall": true},
	{"sprite": Sprites.SANDBAG, "width": 56.0, "weight": 1, "tall": false},
	{"sprite": Sprites.BARREL, "width": 40.0, "weight": 1, "tall": false},
	{"sprite": Sprites.OIL, "width": 84.0, "weight": 1, "tall": false},
]

var _positions: PackedVector2Array = PackedVector2Array()
var _kinds: PackedInt32Array = PackedInt32Array()
var _angles: PackedFloat32Array = PackedFloat32Array()
var _next_in: float = 0.0
var _tint: Color = Color.WHITE
## From the zone: how much scenery there is, and what share of it is trees.
var _amount: float = 1.0
var _tree_share: float = 0.8


func clear() -> void:
	_positions.clear()
	_kinds.clear()
	_angles.clear()
	queue_redraw()


func count() -> int:
	return _kinds.size()


## Fills the screen with a zone's scenery, as if it had been scrolling for a while.
func scatter(bounds: Rect2, zone: BiomeDef) -> void:
	clear()
	_amount = maxf(zone.scenery, 0.05)
	_tree_share = zone.tree_share
	var y: float = bounds.position.y
	while y < bounds.end.y:
		_add(Vector2(randf_range(bounds.position.x, bounds.end.x), y))
		y += randf_range(SPAWN_GAP.x, SPAWN_GAP.y) / _amount * Backdrop.SCROLL_SPEED * bounds.size.y


## Moves everything down with the land and brings new scenery in at the top.
## speed is the same factor the backdrop is scrolling at; tint is its light.
func advance(delta: float, bounds: Rect2, speed: float, tint: Color) -> void:
	_tint = tint
	var step: float = Backdrop.SCROLL_SPEED * bounds.size.y * speed * delta
	var i: int = _kinds.size() - 1
	while i >= 0:
		_positions[i].y += step
		if _positions[i].y > bounds.end.y + 90.0:
			_positions.remove_at(i)
			_kinds.remove_at(i)
			_angles.remove_at(i)
		i -= 1
	_next_in -= delta * speed
	if _next_in <= 0.0:
		_next_in = randf_range(SPAWN_GAP.x, SPAWN_GAP.y) / _amount
		_add(Vector2(randf_range(bounds.position.x, bounds.end.x), bounds.position.y - 80.0))
	queue_redraw()


func _add(at: Vector2) -> void:
	# First trees or not, by the zone's share; then one of that group by weight.
	var want_tree: bool = randf() < _tree_share
	var total: int = 0
	for kind: Dictionary in _table:
		if kind["tall"] == want_tree:
			total += kind["weight"]
	var roll: int = randi_range(0, total - 1)
	for index: int in _table.size():
		if _table[index]["tall"] != want_tree:
			continue
		roll -= _table[index]["weight"]
		if roll < 0:
			_positions.append(at)
			_kinds.append(index)
			_angles.append(randf_range(0.0, TAU))
			return


func _draw() -> void:
	for i: int in _kinds.size():
		var kind: Dictionary = _table[_kinds[i]]
		if kind["tall"]:
			Sprites.draw(self, kind["sprite"], _positions[i] + SHADOW_OFFSET, kind["width"], _angles[i], Sprites.SHADOW_COLOR)
		Sprites.draw(self, kind["sprite"], _positions[i], kind["width"], _angles[i], _tint)
