shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;

uniform float opacity : hint_range(0.0, 1.0) = 0.62;

void fragment() {
	ALBEDO = vec3(0.016, 0.008, 0.006);
	ALPHA = opacity * (1.0 - smoothstep(0.18, 0.5, distance(UV, vec2(0.5))));
}
