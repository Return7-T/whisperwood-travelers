shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, depth_test_disabled;

uniform vec4 tint : source_color;
uniform int spell = 0;
uniform vec2 grid = vec2(128.0);
uniform float phase = 0.0;
uniform float progress : hint_range(0, 1) = 0.0;

// White-hot core and a wider halo. Distances are relative to the cast plane.
vec3 filament(float d, float size) {
	float core = 1.0 - smoothstep(0.12, 0.65, d / size);
	return tint.rgb * 2.1 * exp(-d / size) + vec3(1.4, 1.15, 0.88) * core;
}

float spark(vec2 p) {
	p = abs(p);
	return p.x + p.y + 11.0 * min(p.x, p.y);
}

float noise(float x) {
	return fract(sin(floor(x) * 19.7 + 21.0) * 3254.08);
}

vec3 blade(vec2 p, float t) {
	float edge = p.y + 0.48 * p.x * p.x - 0.51 * t;
	float width = (1.0 - p.x * p.x) * (1.0 - 0.7 * t);
	float d = abs(edge);
	if (spell == 7) {
		// Triple rake for the wolf, mantis and stag.
		d = min(d, abs(abs(edge) - 0.31));
	} else {
		d = min(d, abs(edge + 0.22 * width) * 3.5);
	}
	vec3 c = filament(d, 0.002 + 0.1 * width);
	if (spell == 1) {
		// Join neighbouring samples into a jagged discharge.
		float x = p.x * 14.0 + floor(6.0 * t) * 32.0 + phase;
		float arc = mix(noise(x), noise(x + 1.0), fract(x)) - 0.5;
		c += filament(abs(edge - arc * 0.94 * width), 0.045) * 0.93;
		c += vec3(0.65, 0.1, 1.5) * exp(-abs(edge + arc * width) * 15.0);
	}
	return c * (1.0 - smoothstep(0.65, 0.99, abs(p.x + t * 0.28)));
}

vec3 starfall(vec2 p, float t) {
	// The beam lands 26% of the plane height below its centre.
	p.y = (p.y + 0.52) * 2.35;
	float w = 0.055 + 0.19 * sin(t * PI);
	float column = abs(p.x + 0.034 * sin(p.y * 2.6 + phase));
	vec3 c = filament(column, w) * 0.88;
	c += filament(abs(abs(p.x) - w * (1.45 + 0.33 * sin(p.y * 5.0 + t * 15.0))), 0.027) * 0.8;
	c *= smoothstep(-0.65, -0.05, p.y);
	c += filament(spark(p), 0.75);
	c += vec3(1.3, 0.91, 0.4) * exp(-25.0 * abs(abs(p.x) + abs(p.y) * 0.66 - t * 0.96));
	return c;
}

vec3 breaker(vec2 p, float t) {
	// Roll the upper lip of two wave fronts over their leading edges.
	vec3 water = vec3(0.0);
	for (int i = 0; i < 2; i++) {
		float layer = float(i);
		float y = p.y + 0.44 * layer;
		float x = p.x + 1.65 * t - 0.57 + layer * 0.49;
		float lip = x - 0.13 + 0.48 * smoothstep(-0.22, 0.47, y);
		float foam = y + 0.27 - 0.94 * exp(-lip * lip * 10.0);
		foam += 0.048 * sin(x * 26.0 + y * 4.0) + 0.023 * noise(x * 40.0);
		float body = smoothstep(-1.3, -0.1, foam) * step(foam, 0.0);
		water += tint.rgb * body * 0.61;
		water += filament(abs(foam), 0.085) * 0.77;
		water += vec3(0., 0.7, 0.9) * exp(-abs(foam + 0.19) * 31.0);
	}
	return water * (1.0 - smoothstep(0.37, 1.14, abs(p.x + t * 0.85 - 0.38)));
}

vec3 wildfire(vec2 p, float t) {
	float x = p.x + 0.075 * sin(p.y * 7.0 - t * 18.0);
	float height = 0.24 * sin(x * 13.0 + t * 5.0) + 0.19 * cos(x * 25.0 - t * 3.0);
	height += 0.13 * sin(p.y * 10.0 - t * 15.0 + x * 35.0);
	float flame = height + 0.86 - 1.2 * abs(x) - abs(p.y + 0.37 - t * 0.48);
	vec3 c = tint.rgb * smoothstep(-0.25, 0.07, flame);
	c += vec3(1.0, 0.52, 0.04) * smoothstep(0.13, 0.35, flame);
	c += vec3(1.5, 1.26, 0.57) * smoothstep(0.4, 0.64, flame);
	return c;
}

vec3 support(vec2 p, float t) {
	p.y -= 0.6 * t;
	p.x = abs(p.x);
	float d = abs(abs(p.y + p.x * 0.71) - 0.14);
	if (spell == 5) {
		d = min(abs(p.y), p.x);
	}
	return filament(d, 0.1) * (1.0 - smoothstep(0.31, 0.44, length(p)));
}

vec3 pulse(vec2 p, float t) {
	float radius = length(p);
	float a = atan(p.y, p.x);
	float r = 0.25 + 0.7 * t;
	if (spell == 8) {
		// Teeth of a crumbling, outward-moving shock front.
		r += 0.21 * abs(sin(9.0 * a + sin(19.0 * a)));
		return filament(abs(radius - r), 0.067) * 0.7 + tint.rgb * exp(-radius * 3.0) * 0.39;
	}
	float x = fract((a + t) * 8.0 / TAU) - 0.5;
	float spores = length(vec2(radius - r, x * 0.65));
	return filament(abs(spores - 0.082), 0.047) * 0.55 + tint.rgb * exp(-radius * 2.0) * 0.22;
}

vec3 aurora(vec2 p, float t) {
	// Sleek multi-layered jade, electric-cyan and violet torrent ribbons without whiteout.
	float x = 0.5 + p.x * 0.5;
	float wave = sin(x * 16.5 - t * 18.0 + phase * 1.7);
	float wave2 = cos(x * 23.0 - t * 22.0 - phase);
	float w = 0.042 + 0.095 * x * (0.45 + 0.55 * sin(PI * clamp(t, 0.0, 1.0)));
	vec3 c = tint.rgb * 1.35 * exp(-abs(p.y) / max(w, 0.01)) + vec3(0.75, 0.95, 0.88) * (1.0 - smoothstep(0.08, 0.45, abs(p.y) / max(w, 0.01)));
	c += vec3(0.14, 0.82, 1.45) * exp(-abs(p.y - wave * x * 0.48) * 15.0);
	c += vec3(0.82, 0.24, 1.45) * exp(-abs(p.y + wave * x * 0.40) * 16.0);
	c += vec3(1.1, 0.85, 0.32) * exp(-abs(p.y - wave2 * x * 0.22) * 20.0) * 0.55;
	c += tint.rgb * 0.72 * smoothstep(0.32, 1.0, cos(x * 42.0 - t * 34.0)) * exp(-abs(p.y) * 6.0);
	return c * smoothstep(0.0, 0.025, x) * (1.0 - smoothstep(0.94, 1.0, x));
}

vec3 aurora_thunder(vec2 p, float t) {
	// Razor-sharp sky-to-ground aurora lightning bolt from the 3D astrolabe.
	float y = (p.y + 1.0) * 0.5;
	float seg = y * 13.0 + floor(t * 10.0) * 17.0 + phase * 7.3;
	float jag = (mix(noise(seg), noise(seg + 1.0), fract(seg)) - 0.5) * 0.42;
	float jag2 = (mix(noise(seg * 1.8 + 9.0), noise(seg * 1.8 + 10.0), fract(seg * 1.8)) - 0.5) * 0.56;
	float w = 0.024 + 0.058 * sin(clamp(t, 0.0, 1.0) * PI);
	vec3 c = tint.rgb * 1.45 * exp(-abs(p.x - jag) / max(w, 0.008)) + vec3(1.15, 1.15, 1.05) * (1.0 - smoothstep(0.1, 0.45, abs(p.x - jag) / max(w, 0.008)));
	c += vec3(0.85, 0.28, 1.55) * exp(-abs(p.x - jag2) * 19.0) * 0.92;
	c += vec3(1.15, 0.92, 0.38) * exp(-abs(p.x + jag * 0.6) * 22.0) * 0.65;
	vec2 g = vec2(p.x, (p.y + 0.86) * 3.1);
	c += tint.rgb * 1.1 * exp(-length(g) / (0.18 * (0.45 + 0.55 * t)));
	return c * smoothstep(0.0, 0.08, 1.0 - abs(p.x));
}

vec3 counter_blade(vec2 p, float t) {
	// Crisp emerald-gold antler crescent slash for Thorn Counter.
	float arc = p.y + 0.62 * p.x * p.x - 0.56 * t + 0.14;
	float width = (1.0 - p.x * p.x) * (1.0 - 0.55 * t);
	float d = min(abs(arc), abs(arc + 0.22 * width) * 1.8);
	vec3 c = tint.rgb * 1.25 * exp(-d / (0.012 + 0.065 * width)) + vec3(1.1, 1.0, 0.82) * (1.0 - smoothstep(0.12, 0.55, d / (0.012 + 0.065 * width)));
	c += vec3(1.25, 0.92, 0.28) * exp(-abs(arc - 0.08 * width) * 22.0) * 0.95;
	c += vec3(0.18, 1.25, 1.05) * exp(-abs(arc + 0.16 * width) * 16.0) * 0.72;
	return c * (1.0 - smoothstep(0.68, 0.99, abs(p.x + t * 0.22)));
}

void fragment() {
	vec2 p = (floor(UV * grid) + 0.5) / grid * 2.0 - 1.0;
	p.y *= -1.0;
	float t = progress;
	vec3 color;
	if (spell <= 1 || spell == 7) {
		color = blade(p, t);
	} else if (spell == 2) {
		color = starfall(p, t);
	} else if (spell == 3) {
		color = breaker(p, t);
	} else if (spell == 4) {
		color = wildfire(p, t);
	} else if (spell <= 6) {
		color = support(p, t);
	} else if (spell <= 9) {
		color = pulse(p, t);
	} else if (spell == 10) {
		color = aurora(p, t);
	} else if (spell == 11) {
		color = aurora_thunder(p, t);
	} else {
		color = counter_blade(p, t);
	}
	float border = spell == 10 ? abs(p.y) : (spell == 11 ? abs(p.x) : max(abs(p.x), abs(p.y)));
	ALBEDO = color;
	ALPHA = (1.0 - smoothstep(0.23, 1.0, t)) * (1.0 - smoothstep(0.77, 1.0, border));
}
