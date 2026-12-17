shader_type canvas_item;

uniform float level : hint_range(0.0, 3.0) = 0.0;
uniform float surge : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	if (level <= 0.001 && surge <= 0.001) {
		COLOR = vec4(0.0);
	} else {
		vec2 p = abs(UV - vec2(0.5)) * 2.0; // 0 at center, 1 at screen edge
		float edge_x = smoothstep(0.74 - 0.04 * level, 1.0, p.x);
		float edge_y = smoothstep(0.68 - 0.05 * level, 1.0, p.y);
		float frame = max(edge_x, edge_y);
		float corner = smoothstep(1.18, 1.88, p.x + p.y);
		float hairline = max(smoothstep(0.986, 0.996, p.x), smoothstep(0.978, 0.994, p.y));

		float speed = 3.5 + level * 2.4;
		float pulse = 0.78 + 0.22 * sin(TIME * speed);
		float shimmer = 0.85 + 0.15 * sin(TIME * (speed * 1.7) + (UV.x - UV.y) * 18.0);

		vec3 col_lv1 = vec3(0.45, 0.88, 1.0);
		vec3 col_lv2 = vec3(1.0, 0.80, 0.30);
		vec3 col_lv3 = vec3(1.0, 0.58, 0.18);
		vec3 tint = level <= 1.0 ? col_lv1 : (level <= 2.0 ? mix(col_lv1, col_lv2, level - 1.0) : mix(col_lv2, col_lv3, level - 2.0));
		tint = mix(tint, vec3(1.0, 0.96, 0.76), hairline * 0.65 + surge * 0.55);

		float base_alpha = (0.14 + 0.11 * level) * pulse * shimmer;
		float mask = frame * 0.78 + corner * (0.28 + 0.12 * level) + hairline * (0.35 + 0.15 * level);
		float alpha = clamp(mask * (base_alpha + surge * 0.42), 0.0, 0.82);
		COLOR = vec4(tint, alpha);
	}
}
