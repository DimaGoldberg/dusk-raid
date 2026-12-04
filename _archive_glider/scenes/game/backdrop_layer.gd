class_name BackdropLayer
extends Node3D
## One background ridge line, set back along z so the perspective camera gives
## it parallax for free. Built in pooled chunks like the terrain.

const SHADER: Shader = preload("res://shaders/backdrop.gdshader")
const CHUNKS_BEHIND: int = 1
const CHUNKS_AHEAD: int = 2
const SKIRT_DEPTH: float = 700.0

## How much of the fog colour is mixed into the ridge; further layers get more.
var haze: float = 0.5

var _profile: TerrainProfile
var _noise: FastNoiseLite = FastNoiseLite.new()
var _amplitude: float = 0.0
var _offset: float = 0.0
var _chunk_length: float = 500.0
var _sample_step: float = 10.0
var _active: Dictionary[int, MeshInstance3D] = {}
var _pool: Array[MeshInstance3D] = []
var _material: ShaderMaterial = ShaderMaterial.new()


## depth is how far behind the play plane the ridge sits (negative z); offset
## raises it above the terrain's mean line.
func setup(depth: float, amplitude: float, frequency: float, offset: float, layer_haze: float) -> void:
	position.z = -depth
	_amplitude = amplitude
	_offset = offset
	haze = layer_haze
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.fractal_octaves = 3
	_noise.frequency = frequency
	_material.shader = SHADER
	_material.set_shader_parameter("mist_depth", maxf(amplitude * 1.6, 30.0))


func reset(profile: TerrainProfile, noise_seed: int, focus_x: float) -> void:
	_profile = profile
	_noise.seed = noise_seed
	for index: int in _active.keys():
		_release(index)
	update_focus(focus_x)


func update_focus(focus_x: float) -> void:
	var center: int = floori(focus_x / _chunk_length)
	var first: int = center - CHUNKS_BEHIND
	var last: int = center + CHUNKS_AHEAD
	for index: int in _active.keys():
		if index < first or index > last:
			_release(index)
	for index: int in range(first, last + 1):
		if not _active.has(index):
			_spawn(index)


func set_colors(silhouette: Color, fog: Color) -> void:
	_material.set_shader_parameter("ridge_color", silhouette.lerp(fog, haze))
	_material.set_shader_parameter("mist_color", fog)


func ridge_height(x: float) -> float:
	return _profile.mean_height(x) + _offset + _amplitude * _noise.get_noise_1d(x)


func _spawn(index: int) -> void:
	var chunk: MeshInstance3D = _pool.pop_back() if not _pool.is_empty() else _create_chunk()
	chunk.mesh = _build_mesh(index)
	chunk.position.x = index * _chunk_length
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


func _build_mesh(index: int) -> ArrayMesh:
	var origin_x: float = index * _chunk_length
	var steps: int = roundi(_chunk_length / _sample_step)
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for step: int in range(0, steps + 1):
		var x: float = step * _sample_step
		var y: float = ridge_height(origin_x + x)
		surface.set_uv(Vector2(0.0, 0.0))
		surface.add_vertex(Vector3(x, y, 0.0))
		surface.set_uv(Vector2(0.0, SKIRT_DEPTH))
		surface.add_vertex(Vector3(x, y - SKIRT_DEPTH, 0.0))
	return surface.commit()
