class_name ParticleFactory
extends RefCounted
## Builds the small glowing-dot particle systems used for fireflies, dust,
## weather and trails, so none of them need image assets.

static var _dot_texture: GradientTexture2D
static var _streak_texture: GradientTexture2D


## Soft dots that drift inside a box. Each dot fades in and out over its life.
static func make_drift(amount: int, lifetime: float, color: Color, size: float,
		box: Vector3, velocity: Vector3, wander: float) -> GPUParticles3D:
	var process: ParticleProcessMaterial = _make_process(color)
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = box
	process.direction = velocity.normalized() if velocity.length() > 0.0 else Vector3.UP
	process.spread = 180.0 if velocity.length() == 0.0 else 12.0
	process.initial_velocity_min = maxf(velocity.length() * 0.7, wander * 0.3)
	process.initial_velocity_max = maxf(velocity.length(), wander)
	process.turbulence_enabled = wander > 0.0
	process.turbulence_noise_strength = wander
	process.turbulence_noise_scale = 6.0
	return _make_particles(amount, lifetime, process, size, false, box)


## Dots shed from a moving emitter, left behind in the world as a trail.
static func make_trail(amount: int, lifetime: float, color: Color, size: float) -> GPUParticles3D:
	var process: ParticleProcessMaterial = _make_process(color)
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 0.25
	process.spread = 180.0
	process.initial_velocity_min = 0.2
	process.initial_velocity_max = 1.0
	process.scale_curve = _fade_curve()
	return _make_particles(amount, lifetime, process, size, false, Vector3.ONE * 60.0)


## Fast streaks falling through a box, for rain and snow.
static func make_fall(amount: int, lifetime: float, color: Color, size: float,
		box: Vector3, velocity: Vector3, streak: bool) -> GPUParticles3D:
	var process: ParticleProcessMaterial = _make_process(color)
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = box
	process.direction = velocity.normalized()
	process.spread = 4.0
	process.initial_velocity_min = velocity.length() * 0.85
	process.initial_velocity_max = velocity.length()
	return _make_particles(amount, lifetime, process, size, streak, box)


static func _make_process(color: Color) -> ParticleProcessMaterial:
	var process: ParticleProcessMaterial = ParticleProcessMaterial.new()
	process.gravity = Vector3.ZERO
	process.color = color
	process.scale_min = 0.6
	process.scale_max = 1.2
	var ramp: Gradient = Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.2, 0.75, 1.0])
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	var ramp_texture: GradientTexture1D = GradientTexture1D.new()
	ramp_texture.gradient = ramp
	process.color_ramp = ramp_texture
	return process


static func _make_particles(amount: int, lifetime: float, process: ParticleProcessMaterial,
		size: float, streak: bool, reach: Vector3) -> GPUParticles3D:
	var particles: GPUParticles3D = GPUParticles3D.new()
	particles.amount = amount
	particles.lifetime = lifetime
	particles.preprocess = lifetime
	particles.local_coords = false
	particles.process_material = process
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Particles stay in the world while the emitter moves on, so the bounds
	# must cover everything a particle can reach in its lifetime.
	particles.visibility_aabb = AABB(-reach * 3.0 - Vector3.ONE * 80.0, reach * 6.0 + Vector3.ONE * 160.0)

	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(size * 0.25, size * 3.0) if streak else Vector2(size, size)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.vertex_color_use_as_albedo = true
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	material.albedo_texture = _streak() if streak else _dot()
	quad.material = material
	particles.draw_pass_1 = quad
	return particles


static func _dot() -> GradientTexture2D:
	if _dot_texture == null:
		_dot_texture = _radial_texture(32, 32)
	return _dot_texture


static func _streak() -> GradientTexture2D:
	if _streak_texture == null:
		_streak_texture = _radial_texture(8, 32)
	return _streak_texture


static func _radial_texture(width: int, height: int) -> GradientTexture2D:
	var gradient: Gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = width
	texture.height = height
	return texture


static func _fade_curve() -> CurveTexture:
	var curve: Curve = Curve.new()
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	var texture: CurveTexture = CurveTexture.new()
	texture.curve = curve
	return texture
