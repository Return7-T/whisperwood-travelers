shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled;

void fragment() {
	ALBEDO = vec3(0.85, 0.77, 0.66);
	ALPHA = COLOR.a * (1.0 - smoothstep(0.0, 0.5, distance(UV, vec2(0.5))));
}
