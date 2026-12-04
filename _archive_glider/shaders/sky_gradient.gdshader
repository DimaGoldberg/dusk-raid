shader_type sky;

// Vertical gradient with optional stars and aurora ribbons. The camera looks
// almost level, so the whole gradient is packed into a narrow band around the
// horizon.

uniform vec3 top_color : source_color = vec3(0.36, 0.25, 0.45);
uniform vec3 horizon_color : source_color = vec3(1.0, 0.55, 0.3);
uniform vec3 aurora_color : source_color = vec3(0.3, 1.0, 0.6);
uniform float stars = 0.0;
uniform float aurora = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void sky() {
	float height = smoothstep(-0.2, 0.2, EYEDIR.y);
	vec3 color = mix(horizon_color, top_color, height);
	float around = atan(EYEDIR.x, -EYEDIR.z);

	vec2 grid = vec2(around, EYEDIR.y) * 110.0;
	vec2 in_cell = fract(grid) - 0.5;
	float seed = hash(floor(grid));
	float twinkle = 0.65 + 0.35 * sin(TIME * 2.0 + seed * 40.0);
	float star = step(0.9, seed) * smoothstep(0.16, 0.0, length(in_cell)) * twinkle;
	color += vec3(star) * stars * height;

	float wave = sin(around * 6.0 + TIME * 0.15) * 0.035 + sin(around * 14.0 - TIME * 0.1) * 0.015;
	float band = smoothstep(0.08, 0.0, abs(EYEDIR.y - 0.1 - wave));
	float curtains = 0.6 + 0.4 * sin(around * 70.0 + TIME * 0.5);
	color += aurora_color * band * curtains * aurora;

	COLOR = color;
}
