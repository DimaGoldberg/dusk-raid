shader_type spatial;
render_mode unshaded;

// Glowing orb: brighter at the edge, pulsing out of step with its neighbours.

uniform vec3 core_color : source_color = vec3(0.62, 0.95, 1.0);
uniform float energy = 2.2;

void fragment() {
	float pulse = 0.75 + 0.25 * sin(TIME * 4.0 + NODE_POSITION_WORLD.x * 0.7);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = core_color * energy * pulse * (0.7 + edge);
}
