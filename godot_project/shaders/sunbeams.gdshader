shader_type spatial;
render_mode blend_add, unshaded, shadows_disabled, depth_draw_never, cull_disabled;

uniform float strength : hint_range(0.0, 1.0) = 1.0;

// Soft bands of sunlight project through gaps in the canopy. They are
// depth-tested against the roofs, with a slow breeze across the narrow gaps.
void fragment() {
	float u = UV.x + 0.008 * sin(TIME * 0.64 + UV.y);
	float rays = 0.52 + 0.25 * cos(u * 29.0) + 0.14 * sin(u * 58.0) + 0.08 * cos(u * 96.0);
	float falloff = smoothstep(0.0, 0.22, UV.y) * (1.0 - smoothstep(0.42, 1.0, UV.y));
	ALBEDO = vec3(1.0, 0.78, 0.36);
	ALPHA = strength * 0.095 * rays * falloff * (1.0 - smoothstep(0.05, 0.48, abs(u - 0.5)));
}
