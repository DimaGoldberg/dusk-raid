shader_type canvas_item;

// Repaints the red parts of a sprite in another colour, keeping their
// shading. The ship sprites all come painted red; this is how the player's
// jet gets its own colour and stays easy to tell from the enemies.

uniform vec3 paint : source_color = vec3(1.0, 0.8, 0.42);

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 pixel = texture(TEXTURE, UV);
	// How red the pixel is: 1 for the pack's red panels, 0 for whites and greys.
	float redness = clamp((pixel.r - max(pixel.g, pixel.b) - 0.2) * 4.0, 0.0, 1.0);
	pixel.rgb = mix(pixel.rgb, paint * pixel.r * 1.15, redness);
	COLOR = pixel * tint;
}
