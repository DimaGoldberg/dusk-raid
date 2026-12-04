shader_type spatial;
render_mode cull_disabled;

// A model's own texture with snow lying on whatever faces up. Stands in for a
// model's usual material in snowy zones (see TerrainWorld).

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap;
uniform vec4 albedo_color : source_color = vec4(1.0);
// Leaves are cut out of their texture at this alpha; 0 for solid surfaces.
uniform float cut_out = 0.0;
uniform float snow = 0.8;

void fragment() {
	vec4 base = texture(albedo_texture, UV) * albedo_color;
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	float cover = snow * smoothstep(0.15, 0.6, up);
	ALBEDO = mix(base.rgb * vec3(0.85, 0.9, 1.0), vec3(0.92, 0.95, 1.0), cover);
	ROUGHNESS = 0.85;
	if (cut_out > 0.0) {
		ALPHA = base.a;
		ALPHA_SCISSOR_THRESHOLD = cut_out;
	}
}
