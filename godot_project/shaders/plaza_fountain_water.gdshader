shader_type spatial;
render_mode specular_schlick_ggx, cull_disabled;

// Local material for the carved plaza fountain; never used on the pond or pavers.
varying vec3 fountain_position;
void vertex() {
	fountain_position = VERTEX;
}

void fragment() {
	vec3 base = COLOR.rgb;
	vec2 p = floor(fountain_position.xz * 66.0) / 66.0;
	float t = TIME * 2.35;
	float r = length(p * vec2(1.0, 1.10));
	float basin = clamp(step(fountain_position.y, 0.588) + step(1.458, fountain_position.y), 0.0, 1.0);
	float arc = atan(p.y, p.x);
	float ripples = 0.65 * sin(r * 37.0 - t + 0.27 * sin(arc * 5.0))
		+ 0.35 * sin(r * 54.0 - t * 1.3 + arc * 1.7);
	float clear_patch = smoothstep(0.15, 0.38, r) * (1.0 - smoothstep(0.95, 1.12, r));
	float arc_mask = smoothstep(0.06, 0.72, sin(arc * 5.0 + r * 11.6 + t * 0.56));
	float fine = smoothstep(0.53, 0.88, ripples) * arc_mask * clear_patch;
	float low = sin(p.x * 11.0 - p.y * 7.2 + t * 0.48) * sin(p.x * 5.6 + p.y * 11.2 - t * 0.34);
	vec3 ripple_color = vec3(0.16, 0.25, 0.21);

	// Restrained glints on the falling trickles, with no emission.
	float broken = smoothstep(0.24, 0.92, sin(fountain_position.y * 55.0 + t * 5.0));
	vec3 quiet = base * (0.91 + 0.13 * low * basin) + ripple_color * fine * basin * 0.42;
	ALBEDO = mix(quiet, base * (0.62 + 0.37 * broken), 1.0 - basin);
	ROUGHNESS = 0.71;
	SPECULAR = 0.15;
	METALLIC = 0.0;
}

