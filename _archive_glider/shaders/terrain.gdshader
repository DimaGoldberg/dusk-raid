shader_type spatial;
render_mode cull_disabled, specular_disabled;

// Ground colour by height and slope, a glowing rim along the ground line, and
// a face that darkens with depth. Vertex data from terrain_streamer.gd:
// COLOR.r = 1 on the front face, COLOR.g = steepness, UV.x = hill height
// (0 valley, 1 crest), UV.y = metres below the ground line.

uniform vec3 top_color : source_color = vec3(0.36, 0.42, 0.3);
uniform vec3 face_color : source_color = vec3(0.13, 0.14, 0.17);
uniform vec3 rim_color : source_color = vec3(1.0, 0.7, 0.4);
uniform float rim_width = 1.4;
// Share of the colour that shows without any light on it.
uniform float ambient = 0.6;

void fragment() {
	float is_face = COLOR.r;
	float steep = COLOR.g;
	float depth = UV.y;
	vec3 top = top_color * mix(0.75, 1.15, UV.x) * mix(1.0, 0.7, steep);
	vec3 face = mix(face_color, face_color * 0.4, smoothstep(0.0, 70.0, depth));
	vec3 base = mix(top, face, is_face);
	float rim = (1.0 - smoothstep(0.0, rim_width, depth)) * is_face;
	ALBEDO = base;
	EMISSION = base * ambient + rim_color * rim * 0.9;
}
