shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

// Pixel-quantized 3D celestial astrolabe ring layers for Boss ultimate & counter aegis.
uniform vec4 tint_a : source_color = vec4(0.24, 1.0, 0.78, 1.0);
uniform vec4 tint_b : source_color = vec4(1.0, 0.84, 0.42, 1.0);
uniform int layer_type = 0;
uniform float spin = 0.0;
uniform float alpha_scale : hint_range(0.0, 1.5) = 1.0;
uniform float grid = 192.0;

float line_glow(float d, float w) {
	return exp(-abs(d) / max(w, 0.002));
}

void fragment() {
	vec2 p = (floor(UV * grid) + 0.5) / grid * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) { discard; }
	float a = atan(p.y, p.x) + spin;
	vec3 col = vec3(0.0);

	if (layer_type == 0) {
		// Outer zodiac astrolabe: twin rings, 60 degree ticks, 12 rune diamonds.
		float outer = line_glow(r - 0.92, 0.010) + line_glow(r - 0.80, 0.008) + line_glow(r - 0.64, 0.007);
		float sec12 = abs(fract(a * 12.0 / TAU) - 0.5);
		float spoke = line_glow(sec12 * r, 0.009) * step(0.64, r) * step(r, 0.92);
		float diamond = abs(r - 0.86) + sec12 * 0.24;
		float rune = (1.0 - smoothstep(0.015, 0.032, abs(diamond - 0.055))) * 1.15;
		float ticks60 = abs(fract(a * 60.0 / TAU) - 0.5);
		float ticks = (1.0 - smoothstep(0.06, 0.14, ticks60)) * step(0.75, r) * step(r, 0.80);
		float ecc = line_glow(length(p - vec2(cos(spin * 0.6), sin(spin * 0.6)) * 0.16) - 0.56, 0.008);
		col += tint_a.rgb * (outer * 0.95 + spoke * 0.72 + ecc * 0.88);
		col += tint_b.rgb * (rune * 1.15 + ticks * 0.85);
		col += vec3(0.52, 0.25, 1.05) * exp(-abs(r - 0.78) * 18.0) * 0.34;
	} else if (layer_type == 1) {
		// Middle celestial compass: 8-point geometric star & intersecting orbits.
		float ring = line_glow(r - 0.86, 0.011) + line_glow(r - 0.52, 0.009);
		float star8 = abs(r - (0.64 + 0.21 * cos(8.0 * a)));
		float star4 = abs(r - (0.48 + 0.34 * cos(4.0 * a + PI * 0.25)));
		float rays = line_glow(abs(sin(4.0 * a)) * r, 0.010) * step(0.14, r) * step(r, 0.86);
		float orbital = line_glow(length(vec2(p.x * 1.45, p.y)) - 0.72, 0.008)
			+ line_glow(length(vec2(p.x, p.y * 1.45)) - 0.72, 0.008);
		col += tint_a.rgb * (line_glow(star8, 0.011) * 1.05 + orbital * 0.68 + ring * 0.82);
		col += tint_b.rgb * (line_glow(star4, 0.010) * 1.15 + rays * 0.72);
		col += vec3(0.95, 0.92, 0.78) * exp(-star4 * 52.0) * 0.55;
	} else {
		// Inner blazing aperture core & radial aurora corona.
		float pulse = 0.82 + 0.18 * sin(TIME * 9.0 + a * 6.0);
		float core = exp(-r * 4.4) * 1.25;
		float ring = line_glow(r - 0.48, 0.012) + line_glow(r - 0.74, 0.009);
		float petals = line_glow(abs(r - (0.58 + 0.16 * cos(6.0 * a))), 0.012);
		col += tint_a.rgb * (ring * 1.05 + petals * 0.95) * pulse;
		col += tint_b.rgb * exp(-abs(r - 0.32) * 20.0) * 1.05;
		col += vec3(0.85, 1.15, 1.05) * core;
	}

	float edge_fade = 1.0 - smoothstep(0.92, 1.0, r);
	ALBEDO = col * alpha_scale;
	ALPHA = clamp(length(col) * 0.55, 0.0, 1.0) * edge_fade * alpha_scale;
}
