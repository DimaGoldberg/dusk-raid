shader_type canvas_item;

// The land below, scrolling toward the bottom of the screen. Three ground
// textures are blended by a noise map: one over most of the land, one in the
// low ground and one on the rises. Which textures those are, whether the low
// ground is flooded and how much snow lies on it all come from the zone, so
// each level's terrain looks different. Clouds drift past above and cast
// shadows on the ground.

uniform sampler2D relief : repeat_enable, filter_linear_mipmap;
uniform sampler2D base_ground : repeat_enable, filter_linear_mipmap;
uniform sampler2D low_ground : repeat_enable, filter_linear_mipmap;
uniform sampler2D high_ground : repeat_enable, filter_linear_mipmap;
// 1 turns the low ground into water.
uniform float water = 0.0;
// 0 for bare ground, 1 for deep snow.
uniform float snow = 0.0;
// Colour cast of the zone and time of day; white leaves the textures as drawn.
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 haze_color : source_color = vec3(0.95, 0.6, 0.45);
// Distance flown, in screen heights.
uniform float travel = 0.0;
// Screen width divided by height, so the land keeps its shape on any screen.
uniform float aspect = 0.5625;

// Texture tiles per screen height.
const float TILES = 8.0;
const float LOW_LINE = 0.38;
const float HIGH_LINE = 0.62;

float ground_height(vec2 at) {
	return texture(relief, at * 0.55).r * 0.72 + texture(relief, at * 1.7 + vec2(0.37, 0.11)).r * 0.28;
}

float cloud_cover(vec2 at) {
	float shape = texture(relief, at).r * 0.7 + texture(relief, at * 2.6 + vec2(0.2, 0.6)).r * 0.3;
	return smoothstep(0.56, 0.74, shape);
}

void fragment() {
	vec2 ground = vec2(UV.x * aspect, UV.y - travel);
	vec2 tile = ground * TILES;
	float height = ground_height(ground);

	float low = 1.0 - smoothstep(LOW_LINE - 0.02, LOW_LINE + 0.02, height);
	float high = smoothstep(HIGH_LINE - 0.02, HIGH_LINE + 0.02, height);
	vec3 color = texture(base_ground, tile).rgb;
	// Broad light and dark patches, so the ground is not one flat colour.
	color *= 0.82 + 0.3 * texture(relief, ground * 3.1 + vec2(0.5, 0.2)).r;
	color = mix(color, texture(low_ground, tile).rgb, low);
	color = mix(color, texture(high_ground, tile).rgb, high);
	// A darker rim where one kind of ground meets another gives it some depth.
	float edge = (1.0 - smoothstep(0.0, 0.02, abs(height - LOW_LINE))) + (1.0 - smoothstep(0.0, 0.02, abs(height - HIGH_LINE)));
	color *= 1.0 - 0.22 * clamp(edge, 0.0, 1.0);

	// Snow whitens everything but keeps the shading; the rises show more rock.
	float brightness = dot(color, vec3(0.3, 0.59, 0.11));
	color = mix(color, vec3(0.84, 0.9, 0.97) * (0.72 + 0.5 * brightness), snow * (1.0 - high * 0.55));

	// Water in the low ground: darker with depth, glinting, with surf at the shore.
	float depth = clamp((LOW_LINE - height) / LOW_LINE, 0.0, 1.0);
	vec3 sea = mix(vec3(0.16, 0.5, 0.62), vec3(0.05, 0.22, 0.4), smoothstep(0.0, 0.25, depth));
	float glint = texture(relief, ground * 9.0 + vec2(TIME * 0.02, -TIME * 0.015)).r;
	sea += vec3(1.0) * smoothstep(0.7, 0.78, glint) * 0.16;
	sea = mix(sea, vec3(0.9, 0.97, 1.0), smoothstep(0.03, 0.0, depth) * 0.55);
	color = mix(color, sea, low * water);
	color *= tint;

	// Clouds slide past faster than the ground; their shadows fall down-right.
	vec2 sky = vec2(UV.x * aspect * 0.8 + 0.5, UV.y * 0.8 - travel * 2.2);
	color *= 1.0 - cloud_cover(sky - vec2(0.045, 0.06)) * 0.32;
	color = mix(color, mix(haze_color, vec3(1.0), 0.6), cloud_cover(sky) * 0.45);

	// Haze toward the top where the view reaches the horizon, and a vignette.
	color = mix(color, haze_color, (1.0 - UV.y) * (1.0 - UV.y) * 0.22);
	vec2 from_centre = UV - vec2(0.5);
	color *= 1.0 - dot(from_centre, from_centre) * 0.6;
	COLOR = vec4(color, 1.0);
}
