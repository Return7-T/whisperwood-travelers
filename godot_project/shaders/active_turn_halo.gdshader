shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform vec4 tint : source_color = vec4(1.0, 0.85, 0.42, 1.0);
uniform float opacity : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 p = (floor(UV * 96.0) - 47.5) / 48.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float pulse = 0.84 + 0.16 * sin(TIME * 4.2);

	float outer_ring = 1.0 - smoothstep(0.015, 0.048, abs(r - 0.78));
	float inner_ring = 1.0 - smoothstep(0.012, 0.036, abs(r - 0.56));
	float soft_pool = exp(-r * r * 3.8) * 0.48;

	// Subtle rotating 4-point compass ticks on the outer golden ring.
	float tick_ang = abs(fract((a + TIME * 0.45) * 4.0 / TAU) - 0.5);
	float ticks = (1.0 - smoothstep(0.02, 0.06, tick_ang)) * (1.0 - smoothstep(0.03, 0.12, abs(r - 0.80)));

	float mask = (outer_ring * 0.95 + inner_ring * 0.48 + soft_pool + ticks * 0.75);
	mask *= 1.0 - smoothstep(0.90, 1.0, r);
	vec3 col = mix(tint.rgb, vec3(1.0, 0.97, 0.82), outer_ring * 0.45 + ticks * 0.55);
	ALBEDO = col * 1.45 * pulse;
	ALPHA = clamp(mask * opacity * pulse, 0.0, 1.0);
}
