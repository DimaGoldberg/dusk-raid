class_name TerrainStreamer
extends Node3D
## Builds the ground mesh in chunks around a focus point. Chunks that fall out
## of range go back to a pool and are reused, so the node count stays fixed.

const SHADER: Shader = preload("res://shaders/terrain.gdshader")
const CHUNK_LENGTH: float = 200.0
const SAMPLE_STEP: float = 2.0
const CHUNKS_BEHIND: int = 1
const CHUNKS_AHEAD: int = 2
## The ground is extruded along z for depth; gameplay sits at z = 0.
const FRONT_Z: float = 2.0
const BACK_Z: float = -60.0
## How far the front face extends below the ground line.
const FACE_DEPTH: float = 160.0
## Slope (rise per metre) that counts as fully steep for shading.
const STEEP_SLOPE: float = 0.8

var _profile: TerrainProfile
var _active: Dictionary[int, MeshInstance3D] = {}
var _pool: Array[MeshInstance3D] = []
var _material: ShaderMaterial = ShaderMaterial.new()


func _init() -> void:
	_material.shader = SHADER


## Swaps in a new ground line and rebuilds the chunks around focus_x.
func reset(profile: TerrainProfile, focus_x: float) -> void:
	_profile = profile
	for index: int in _active.keys():
		_release(index)
	update_focus(focus_x)


func update_focus(focus_x: float) -> void:
	var center: int = floori(focus_x / CHUNK_LENGTH)
	var first: int = center - CHUNKS_BEHIND
	var last: int = center + CHUNKS_AHEAD
	for index: int in _active.keys():
		if index < first or index > last:
			_release(index)
	for index: int in range(first, last + 1):
		if not _active.has(index):
			_spawn(index)


func set_colors(top: Color, face: Color, rim: Color) -> void:
	_material.set_shader_parameter("top_color", top)
	_material.set_shader_parameter("face_color", face)
	_material.set_shader_parameter("rim_color", rim)


func active_chunk_count() -> int:
	return _active.size()


func _spawn(index: int) -> void:
	var chunk: MeshInstance3D = _pool.pop_back() if not _pool.is_empty() else _create_chunk()
	chunk.mesh = _build_mesh(index)
	chunk.position = Vector3(index * CHUNK_LENGTH, 0.0, 0.0)
	chunk.visible = true
	_active[index] = chunk


func _release(index: int) -> void:
	var chunk: MeshInstance3D = _active[index]
	chunk.visible = false
	_active.erase(index)
	_pool.append(chunk)


func _create_chunk() -> MeshInstance3D:
	var chunk: MeshInstance3D = MeshInstance3D.new()
	chunk.material_override = _material
	chunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(chunk)
	return chunk


## Vertex data read by terrain.gdshader: COLOR.r marks the front face, COLOR.g
## is steepness, UV.x is hill height and UV.y is depth below the ground line.
func _build_mesh(index: int) -> ArrayMesh:
	var origin_x: float = index * CHUNK_LENGTH
	var steps: int = roundi(CHUNK_LENGTH / SAMPLE_STEP)
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x0: float = 0.0
	var y0: float = _profile.ground_height(origin_x)
	var hill0: float = _profile.hills(origin_x) * 0.5 + 0.5
	for step: int in range(1, steps + 1):
		var x1: float = step * SAMPLE_STEP
		var y1: float = _profile.ground_height(origin_x + x1)
		var hill1: float = _profile.hills(origin_x + x1) * 0.5 + 0.5
		var steep: float = clampf(absf(y1 - y0) / SAMPLE_STEP / STEEP_SLOPE, 0.0, 1.0)

		surface.set_color(Color(0.0, steep, 0.0))
		surface.set_normal(Vector3(y0 - y1, SAMPLE_STEP, 0.0).normalized())
		_add_quad(surface,
				Vector3(x0, y0, FRONT_Z), Vector3(x1, y1, FRONT_Z),
				Vector3(x1, y1, BACK_Z), Vector3(x0, y0, BACK_Z),
				Vector2(hill0, 0.0), Vector2(hill1, 0.0), Vector2(hill1, 0.0), Vector2(hill0, 0.0))

		surface.set_color(Color(1.0, 0.0, 0.0))
		surface.set_normal(Vector3.BACK)
		_add_quad(surface,
				Vector3(x0, y0 - FACE_DEPTH, FRONT_Z), Vector3(x1, y1 - FACE_DEPTH, FRONT_Z),
				Vector3(x1, y1, FRONT_Z), Vector3(x0, y0, FRONT_Z),
				Vector2(hill0, FACE_DEPTH), Vector2(hill1, FACE_DEPTH), Vector2(hill1, 0.0), Vector2(hill0, 0.0))
		x0 = x1
		y0 = y1
		hill0 = hill1
	return surface.commit()


func _add_quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3,
		uv_a: Vector2, uv_b: Vector2, uv_c: Vector2, uv_d: Vector2) -> void:
	var corners: Array[Vector3] = [a, b, c, a, c, d]
	var uvs: Array[Vector2] = [uv_a, uv_b, uv_c, uv_a, uv_c, uv_d]
	for i: int in 6:
		surface.set_uv(uvs[i])
		surface.add_vertex(corners[i])
