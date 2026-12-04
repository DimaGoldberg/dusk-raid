shader_type spatial;
render_mode unshaded, cull_disabled;

// A background ridge: solid at the crest, melting into mist below it.
// UV.y is metres below the ridge line.

uniform vec3 ridge_color : source_color = vec3(0.3, 0.14, 0.22);
uniform vec3 mist_color : source_color = vec3(0.95, 0.6, 0.45);
uniform float mist_depth = 80.0;

void fragment() {
	ALBEDO = mix(ridge_color, mist_color, smoothstep(0.0, mist_depth, UV.y) * 0.85);
}
