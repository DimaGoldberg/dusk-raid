shader_type spatial;
render_mode unshaded, cull_disabled;

// A river surface: reflects the sky at its far edge, darkens toward the
// viewer, with bright ripples drifting across. UV.y runs from 0 at the far
// bank to 1 at the near edge, and above 1 on the cut face below it.

uniform vec3 sky_color : source_color = vec3(0.7, 0.85, 0.8);
uniform vec3 deep_color : source_color = vec3(0.08, 0.16, 0.16);
uniform vec3 glint_color : source_color = vec3(0.8, 1.0, 0.9);

varying float along;

void vertex() {
	along = (MODEL_MATRIX * vec4(VERTEX, 1.0)).x;
}

void fragment() {
	float across = clamp(UV.y, 0.0, 1.0);
	float ripple = sin(along * 0.35 + TIME * 1.2 + sin(across * 18.0) * 1.5) * 0.5 + 0.5;
	float bands = smoothstep(0.75, 1.0, sin(across * 40.0 + along * 0.08 - TIME * 0.6) * 0.5 + 0.5);
	vec3 color = mix(sky_color, deep_color, across * 0.8);
	color += glint_color * bands * ripple * 0.35 * (1.0 - across);
	// The cut face shows the depth of the water rather than its surface.
	ALBEDO = mix(color, mix(deep_color, sky_color, 0.25), step(1.01, UV.y));
}
