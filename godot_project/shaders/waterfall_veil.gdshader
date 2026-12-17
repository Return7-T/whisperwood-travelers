shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;

// Translucent outer rushing whitewater veil layered over opaque cascade sheets
// at staggered speed for rich multi-depth HD-2D sky-high waterfalls.
uniform sampler2D base_texture : source_color, filter_nearest, repeat_enable;
uniform vec2 uv_scale = vec2(2.0, 2.4);
uniform float speed : hint_range(0.0, 4.0) = 1.32;
uniform vec3 foam_tint : source_color = vec3(0.76, 0.98, 1.0);
uniform float opacity : hint_range(0.0, 1.0) = 0.68;

void fragment() {
	vec2 uv = UV * uv_scale;
	vec2 flow_a = uv - vec2(0.0, TIME * speed);
	vec2 flow_b = uv * vec2(1.45, 0.85) - vec2(0.04 * sin(TIME * 1.4 + uv.y * 4.0), TIME * speed * 1.38);

	float s_a = texture(base_texture, flow_a).b;
	float s_b = texture(base_texture, flow_b).b;
	float streak = smoothstep(0.24, 0.82, s_a * 0.58 + s_b * 0.52);

	// Soft side feathering + bright crest/plunge whitewater surge.
	float edge_x = smoothstep(0.0, 0.14, UV.x) * (1.0 - smoothstep(0.86, 1.0, UV.x));
	float plunge = smoothstep(0.76, 0.98, UV.y) * 0.55 + (1.0 - smoothstep(0.0, 0.14, UV.y)) * 0.35;
	float foam = clamp(streak + plunge * (0.45 + 0.55 * s_b), 0.0, 1.0);

	vec3 col = mix(vec3(0.26, 0.74, 0.82), foam_tint, foam);
	ALBEDO = col;
	ROUGHNESS = 0.32;
	EMISSION = col * (0.34 * foam);
	ALPHA = clamp(foam * edge_x * opacity, 0.0, 0.92);
}
