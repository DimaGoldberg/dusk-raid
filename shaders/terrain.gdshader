shader_type spatial;
render_mode specular_schlick_ggx;

// The 3D land seen from above (see terrain_world.gd and zone_looks.gd): water
// in the low ground, a shore with a wet strip and surf at the waterline, open
// land inland and rock on the rises. Each zone sets the heights, textures,
// colours, snow and whether the water is frozen. The same noise map decides
// where the scenery stands, so nothing grows in the water.

uniform sampler2D relief : repeat_enable, filter_linear;
// World metres to noise-map coordinates, and where in the map this run starts.
uniform float relief_scale = 0.0055;
uniform vec2 relief_offset = vec2(0.0);
uniform sampler2D shore_texture : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D wet_texture : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D land_texture : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D high_texture : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 shore_tint : source_color = vec3(1.0);
uniform vec3 land_tint : source_color = vec3(1.0);
uniform vec3 high_tint : source_color = vec3(1.0);
// Metres covered by one repeat of a ground texture.
uniform float tile = 7.0;
uniform vec3 shallow_water : source_color = vec3(0.18, 0.58, 0.6);
uniform vec3 deep_water : source_color = vec3(0.04, 0.2, 0.36);
uniform float sea = 0.40;
uniform float inland = 0.47;
uniform float hills = 0.63;
// 0 for none; toward 1 the land is buried in snow, leaving rock showing through.
uniform float snow = 0.0;
// Frozen water: pale and still, with no surf.
uniform bool ice = false;

varying vec3 world;

float height_at(vec2 at) {
	return texture(relief, at * relief_scale + relief_offset).r;
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = world.xz;
	float h = height_at(at);
	vec2 uv = at / tile;
	float wet_line = sea + 0.015;

	// Light and shade from the slope of the land, as if the noise were real height.
	float step_m = 1.5;
	float slope = (height_at(at + vec2(step_m, 0.0)) - h) + (height_at(at + vec2(0.0, step_m)) - h);
	float shade = clamp(1.0 - slope * 22.0, 0.65, 1.15);

	vec3 land = mix(texture(wet_texture, uv).rgb, texture(shore_texture, uv).rgb * shore_tint, smoothstep(sea, wet_line + 0.01, h));
	land = mix(land, texture(land_texture, uv * 0.8).rgb * land_tint, smoothstep(inland - 0.015, inland + 0.015, h));
	land = mix(land, texture(high_texture, uv * 0.7).rgb * high_tint, smoothstep(hills - 0.02, hills + 0.02, h));
	// Snow lies thickest on flat ground; a finer noise breaks it into drifts.
	float drift = texture(relief, at * 0.04 + relief_offset).r;
	float cover = snow * smoothstep(0.2, 0.45, drift + 0.45 - abs(slope) * 30.0);
	land = mix(land, vec3(0.93, 0.95, 1.0), clamp(cover, 0.0, 1.0));
	land *= shade;

	// Water: clear over the shallows, deep further out, with a slow swell and
	// surf where it meets the shore.
	float depth = clamp((sea - h) / 0.12, 0.0, 1.0);
	vec3 water = mix(shallow_water, deep_water, smoothstep(0.0, 1.0, depth));
	// The swell comes from the land's own noise map, two layers drifting
	// different ways. Crossing sine waves were tried and always formed a grid.
	float swell_a = texture(relief, at * 0.05 + TIME * vec2(0.006, 0.004)).r;
	float swell_b = texture(relief, at * 0.07 - TIME * vec2(0.003, 0.007)).r;
	float ripple = ice ? 0.0 : clamp((swell_a + swell_b - 1.0) * 4.0, -1.0, 1.0);
	water += vec3(0.03) * ripple;
	// The bed shows through near the shore.
	water = mix(texture(shore_texture, uv).rgb * vec3(0.55, 0.8, 0.85), water, smoothstep(0.0, 0.35, depth));
	if (ice) {
		// Cracks and frost across the ice, from the ground texture's detail.
		water = mix(water, vec3(0.9, 0.95, 1.0), 0.25 * texture(high_texture, uv * 0.5).r);
	}
	float surf = ice ? 0.0 : smoothstep(0.012, 0.0, sea - h) * (0.6 + 0.4 * sin(TIME * 2.0 + at.x * 0.3));

	float wet = step(h, sea);
	ALBEDO = mix(land, mix(water, vec3(0.95), surf * 0.7), wet);
	// The swell shows as calmer and choppier patches catching the light.
	ROUGHNESS = mix(0.95 - cover * 0.25, 0.22 + 0.03 * ripple, wet * (1.0 - surf));
	SPECULAR = mix(0.2, 0.6, wet);
}
