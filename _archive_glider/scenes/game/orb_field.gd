class_name OrbField
extends Node3D
## Shows the orbs around the glider and reports pickups. Orb nodes are pooled
## and reused as cells come into and fall out of range.

signal orb_collected

const ORB_SCENE: PackedScene = preload("res://scenes/game/orb.tscn")
const CELLS_BEHIND: int = 1
const CELLS_AHEAD: int = 4
## Generous on purpose: this is a one-thumb game.
const COLLECT_RADIUS: float = 2.2

var _layout: OrbLayout
## Orbs still waiting to be collected, by cell.
var _cells: Dictionary[int, Array] = {}
var _pool: Array[Orb] = []


func reset(layout: OrbLayout, focus_x: float) -> void:
	_layout = layout
	for cell: int in _cells.keys():
		_release_cell(cell)
	_update_cells(focus_x)


## Call every frame of flight with the glider's position.
func update(glider_position: Vector2) -> void:
	_update_cells(glider_position.x)
	var reach: float = COLLECT_RADIUS * COLLECT_RADIUS
	for cell: int in _cells:
		var orbs: Array = _cells[cell]
		for i: int in range(orbs.size() - 1, -1, -1):
			var orb: Orb = orbs[i]
			if orb.home.distance_squared_to(glider_position) <= reach:
				orbs.remove_at(i)
				_release_orb(orb)
				orb_collected.emit()


func active_orb_count() -> int:
	var count: int = 0
	for cell: int in _cells:
		count += _cells[cell].size()
	return count


func _update_cells(focus_x: float) -> void:
	var center: int = _layout.cell_of(focus_x)
	var first: int = center - CELLS_BEHIND
	var last: int = center + CELLS_AHEAD
	for cell: int in _cells.keys():
		if cell < first or cell > last:
			_release_cell(cell)
	for cell: int in range(first, last + 1):
		if not _cells.has(cell):
			_spawn_cell(cell)


func _spawn_cell(cell: int) -> void:
	var orbs: Array = []
	for at: Vector2 in _layout.orbs_in_cell(cell):
		var orb: Orb = _pool.pop_back() if not _pool.is_empty() else _create_orb()
		orb.place(at)
		orb.visible = true
		orb.set_process(true)
		orbs.append(orb)
	_cells[cell] = orbs


func _release_cell(cell: int) -> void:
	for orb: Orb in _cells[cell]:
		_release_orb(orb)
	_cells.erase(cell)


func _release_orb(orb: Orb) -> void:
	orb.visible = false
	orb.set_process(false)
	_pool.append(orb)


func _create_orb() -> Orb:
	var orb: Orb = ORB_SCENE.instantiate()
	add_child(orb)
	return orb
