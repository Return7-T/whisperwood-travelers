shader_type spatial;

// A 40 px/m mosaic with concentric courses of stone. The lit engravings
// rotate independently during the summoning, then settle into the masonry.
// In Phase 2, the rune clock reverses direction and surges with aurora light.
uniform sampler2D blocks : source_color, filter_nearest, repeat_enable;
uniform float radius = 7.4;
uniform float progress : hint_range(0., 1.) = 0.;
uniform float p2_intensity : hint_range(0., 1.) = 0.;
uniform float spin_angle = 0.;

float stroke(float d, float width) {
	return 1. - smoothstep(width, width + 0.023, abs(d));
}

vec2 sector(float angle, float r, float count) {
	float step_angle = TAU / count;
	float a = mod(angle + step_angle * 0.5, step_angle) - step_angle * 0.5;
	return vec2(sin(a), cos(a)) * r;
}

void fragment() {
	vec2 p = (floor((UV - 0.5) * 80. * radius) + 0.5) / 40.;
	float r = length(p);
	if (r > radius) { discard; }
	float a = atan(p.y, p.x);
	float course = floor((r - 1.24) / 0.94);
	float count = 12. + course * 6.;
	// An integral repeat count around each band hides the polar UV seam.
	vec2 radial = vec2(a / TAU * count / 3. + course * 0.17, r / 3.);
	vec3 stone = texture(blocks, r < 1.24 ? p / 2.95 : radial).rgb;
	float seam = mod(r - 1.24, 0.94);
	float edge = (r < 1.24 ? 1.24 - r : min(seam, 0.94 - seam));
	float bevel = 1. - 0.73 * stroke(edge, 0.016) + 0.45 * stroke(edge - 0.05, 0.009);
	// Patches of dappled light in the open space between the roots.
	float canopy = sin(2.2 * p.x + p.y) + sin(2.8 * p.y + p.x) + sin(4.1 * p.x - 3.5 * p.y);
	float shade = 1. - smoothstep(radius * 0.65, radius * 1.08, r + 0.4 * canopy);
	vec3 base_tint = mix(vec3(0.32, 0.51, 0.66), vec3(0.96, 1.01, 1.06), shade);
	vec3 p2_tint = mix(vec3(0.24, 0.26, 0.58), vec3(0.66, 0.84, 1.08), shade);
	vec3 tint = mix(base_tint, p2_tint, p2_intensity * 0.72);
	stone = mix(stone, vec3(dot(stone, vec3(0.3, 0.59, 0.11))), 0.38);
	stone *= tint * bevel * (0.94 + 0.13 * canopy);

	float arrival = smoothstep(0., 0.22, progress) * (1. - smoothstep(0.57, 1., progress));
	float p2_pulse = p2_intensity * (0.76 + 0.24 * sin(TIME * 4.6 - r * 1.1));
	float glow_drive = max(arrival, p2_pulse);
	float t = progress * PI * 0.5 + spin_angle;
	float rim = stroke(abs(r - 4.52) - 0.31, 0.009) + stroke(abs(r - 4.52) - 0.39, 0.021);
	vec2 q = sector(a - t, r, 12.);
	// Twelve pointed seals, each surrounded by stepped glyphs.
	float seal = abs(q.x) + abs(q.y - 4.52) * 0.61;
	float mark = stroke(seal - 0.25, 0.024) + stroke(seal, 0.113);
	vec2 g = sector(a - t, r, 72.);
	float glyph = min(abs(g.x + (g.y - 4.52) * 0.36), abs(abs(g.x) + abs(g.y - 4.52) - 0.14));
	float runes = stroke(glyph, 0.018) * step(abs(g.y - 4.52), 0.20) * step(0.27, abs(q.x));
	float outer = stroke(abs(r - 6.4) - 0.08, 0.02) + stroke(abs(r - (radius - 0.95)) - 0.09, 0.024);
	vec2 flower = sector(a + t * 2., r, 8.);
	float petal = stroke(abs(flower.x) + 0.53 * abs(flower.y - 1.19) - 0.52, 0.024);
	float inner = stroke(abs(r - 2.19) - 0.10, 0.026) + stroke(r - 0.43, 0.022);
	float engraving = max(inner + petal, max(rim, outer));
	stone *= 1. - 0.73 * engraving;
	stone += vec3(0.16, 0.103, 0.045) * engraving;

	vec2 mins = sector(a - t, r, 60.);
	float ticks = stroke(mins.x, 0.022) * stroke(r - 3.98, 0.11);
	vec2 long_hand = sector(a - t * 5., r, 1.);
	vec2 short_hand = sector(a - t * 2. - 1.3, r, 1.);
	float hands = stroke(long_hand.x, 0.042) * stroke(long_hand.y - 1.8, 2.22)
		+ stroke(short_hand.x, 0.074) * stroke(short_hand.y - 1.2, 1.56);
	float pulse = 0.29 + 0.1 * cos(a * 4. - TIME * (1.4 + 3.2 * p2_intensity));
	vec3 gold = mix(vec3(2.8, 1.5, 0.5), vec3(2.9, 1.8, 0.72), p2_intensity);
	vec3 jade = mix(vec3(0.18, 1.4, 1.15), vec3(0.26, 2.0, 1.85), p2_intensity);
	vec3 violet = vec3(1.25, 0.44, 2.45);
	float aurora_wave = exp(-abs(r - 2.19) * 2.4) * (0.45 + 0.35 * sin(a * 6. + TIME * 5.2));
	ALBEDO = stone;
	ROUGHNESS = 0.96;
	SPECULAR = 0.04;
	EMISSION = jade * (mark + runes) * (pulse + 1.75 * glow_drive)
		+ jade * exp(-abs(r - 4.52) * 3.0) * (0.06 + 0.42 * glow_drive)
		+ violet * (aurora_wave + petal * 0.95) * p2_pulse
		+ gold * (hands + ticks + engraving * 0.43) * glow_drive;
}
