class_name ModelBaker
extends RefCounted
## Turns one of the tropical pack's models into a single mesh that can be
## drawn many times at once with a MultiMesh.
##
## The pack's models were made for Torque 3D: each holds several copies of
## itself at different levels of detail (named with a size, such as
## "PalmOne256" and "PalmOne128") plus an invisible "Collision" mesh. Only the
## most detailed copy is kept, and its parts are merged so that everything
## sharing a texture is drawn in one go.


## The merged mesh for a model file, or null if it has nothing to draw.
static func bake(scene_path: String) -> ArrayMesh:
	var scene: PackedScene = load(scene_path)
	if scene == null:
		push_warning("Could not load model %s" % scene_path)
		return null
	var root: Node3D = scene.instantiate()
	var parts: Array[MeshInstance3D] = []
	_collect(root, parts)
	var kept: Array[MeshInstance3D] = _most_detailed(parts)
	# One SurfaceTool per texture, so parts that share a texture become one surface.
	var tools: Dictionary = {}
	var materials: Dictionary = {}
	for part: MeshInstance3D in kept:
		var to_root: Transform3D = _transform_to(part, root)
		for surface: int in part.mesh.get_surface_count():
			var material: Material = part.get_active_material(surface)
			var key: String = _texture_key(material)
			if not tools.has(key):
				var tool: SurfaceTool = SurfaceTool.new()
				tools[key] = tool
				materials[key] = _clean_material(material)
			(tools[key] as SurfaceTool).append_from(part.mesh, surface, to_root)
	root.free()
	if tools.is_empty():
		return null
	var mesh: ArrayMesh = ArrayMesh.new()
	for key: String in tools:
		var tool: SurfaceTool = tools[key]
		tool.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, materials[key])
	return mesh


## Name of a part as the modeller gave it: the mesh node's own name, or that
## of its parent when the mesh node itself is unnamed.
static func part_name(part: Node) -> String:
	var name: String = String(part.name)
	if name.begins_with("@") or name.is_valid_int() or name.begins_with("Node"):
		name = String(part.get_parent().name)
	return name


## Keeps one copy of each part: the one with the biggest detail number, and
## never a collision mesh.
static func _most_detailed(parts: Array[MeshInstance3D]) -> Array[MeshInstance3D]:
	var best: Dictionary = {}
	var best_detail: Dictionary = {}
	for part: MeshInstance3D in parts:
		var name: String = part_name(part)
		var lowered: String = name.to_lower()
		if lowered.contains("collision") or lowered.begins_with("col") or lowered.begins_with("los"):
			continue
		var digits: RegExMatch = RegEx.create_from_string("^(.*?)(\\d+)(-base)?$").search(name)
		var family: String = name if digits == null else digits.get_string(1)
		var detail: int = 0 if digits == null else digits.get_string(2).to_int()
		if not best.has(family) or detail > best_detail[family]:
			best[family] = part
			best_detail[family] = detail
	var kept: Array[MeshInstance3D] = []
	for family: String in best:
		kept.append(best[family])
	return kept


static func _collect(node: Node, into: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		into.append(node)
	for child: Node in node.get_children():
		_collect(child, into)


static func _transform_to(node: Node3D, root: Node3D) -> Transform3D:
	var result: Transform3D = Transform3D.IDENTITY
	var current: Node = node
	while current != root and current is Node3D:
		result = (current as Node3D).transform * result
		current = current.get_parent()
	return result


static func _texture_key(material: Material) -> String:
	if material is BaseMaterial3D and (material as BaseMaterial3D).albedo_texture != null:
		return (material as BaseMaterial3D).albedo_texture.resource_path
	return "plain"


## A fresh material for a part. Leaves and fronds are drawn from PNG textures
## with see-through edges, so those are cut out cleanly and lit from both sides.
static func _clean_material(source: Material) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.roughness = 0.95
	material.metallic_specular = 0.2
	if source is BaseMaterial3D:
		var texture: Texture2D = (source as BaseMaterial3D).albedo_texture
		material.albedo_texture = texture
		if texture == null:
			material.albedo_color = (source as BaseMaterial3D).albedo_color
		elif texture.resource_path.get_extension().to_lower() == "png":
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			material.alpha_scissor_threshold = 0.45
			material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return material
