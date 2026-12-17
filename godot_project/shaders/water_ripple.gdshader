shader_type spatial;
render_mode specular_schlick_ggx;

uniform sampler2D base_texture : source_color, filter_nearest, repeat_enable;
uniform sampler2D normal_texture : hint_normal, filter_nearest, repeat_enable;
uniform vec2 uv_scale = vec2(1.0);
uniform float speed : hint_range(0.0, 4.0) = 1.0;
uniform float ripple_pixels : hint_range(0.0, 4.0) = 1.0;
uniform bool pond_bank = false;
uniform float roughness : hint_range(0.0, 1.0) = 0.44;
uniform vec3 water_tint : source_color = vec3(0.56, 0.90, 0.90);
uniform vec3 shallow_tint : source_color = vec3(0.32, 0.72, 0.70);
uniform vec3 foam_color : source_color = vec3(0.86, 0.96, 0.95);
uniform vec3 warm_reflect_color : source_color = vec3(1.0, 0.76, 0.42);
uniform float warm_reflect_strength : hint_range(0.0, 1.5) = 0.22;
uniform bool town_shore_foam = false;
uniform bool field_gorge_foam = false;
uniform float pixel_density : hint_range(8.0, 64.0) = 36.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float town_bank_dist(vec2 p) {
	float d_east = abs(p.x - 15.2);
	float d_south = abs(p.y - 19.0);
	float d_west_stream = (p.y < 2.8) ? abs(p.x - 10.2) : 99.0;
	float d_north_channel = (p.x >= 6.2 && p.x <= 10.2) ? abs(p.y - 2.8) : 99.0;
	float d_west_bridge = (p.y >= 2.8 && p.y < 6.8) ? abs(p.x - 6.2) : 99.0;
	float d_north_pond = (p.x >= -4.0 && p.x <= 6.2) ? abs(p.y - 6.8) : 99.0;
	float d_west_pond = (p.y >= 6.8) ? abs(p.x + 4.0) : 99.0;
	return min(min(d_east, d_south), min(min(d_west_stream, d_north_channel), min(d_west_bridge, min(d_north_pond, d_west_pond))));
}

void fragment() {
	vec2 uv = UV * uv_scale;
	if (pond_bank) {
		vec2 p = UV * 2.0 - 1.0;
		float shore = dot(p, p) + 0.045 * sin(uv.x * 9.0) + 0.03 * cos(uv.y * 11.0);
		if (shore > 1.0) {
			discard;
		}
	}

	// Crisp HD-2D pixel-quantized world sampling.
	vec2 wp = floor(world_pos.xz * pixel_density) / pixel_density;
	float t = TIME * speed;

	// Layered flow noise for crystal-clear non-repeating water body + fine micro-ripples.
	float n_slow = vnoise(wp * vec2(0.55, 0.85) + vec2(0.05 * t, -0.14 * t));
	float n_mid = vnoise(wp * vec2(1.85, 3.60) + vec2(-0.16 * t, 0.24 * t) + n_slow * 0.9);
	float n_micro = vnoise(wp * vec2(6.40, 17.50) + vec2(0.32 * t, 0.58 * t) - n_mid * 0.5);
	float n_spark = vnoise(wp * vec2(10.50, 26.00) + vec2(-0.42 * t, 0.72 * t));

	// Dual domain-warped sampling of tex_water_clear_deep.png.
	vec2 drift_a = vec2(0.011 * t, 0.038 * t) + vec2(n_mid - 0.5, n_slow - 0.5) * 0.06;
	vec2 drift_b = vec2(-0.015 * t, 0.028 * t) + vec2(n_micro - 0.5, n_mid - 0.5) * 0.04;
	vec2 uv_a = floor((wp / 4.2 + drift_a) * 128.0) / 128.0;
	vec2 uv_b = floor((wp / 5.9 + drift_b) * 128.0) / 128.0;

	vec3 col_a = texture(base_texture, uv_a).rgb;
	vec3 col_b = texture(base_texture, uv_b).rgb;
	vec3 deep_col = mix(col_a, col_b, 0.45) * water_tint;

	// Subtle high-frequency pixel normal perturbation (zero broad specular blobs).
	vec3 nrm_a = texture(normal_texture, uv_a).rgb * 2.0 - 1.0;
	vec3 nrm_b = texture(normal_texture, uv_b).rgb * 2.0 - 1.0;
	float rx = sin(wp.x * 7.5 + wp.y * 14.0 - t * 2.4 + n_mid * 2.2) * 0.5
		+ cos(wp.x * 13.0 - wp.y * 19.0 + t * 3.1) * 0.5;
	float ry = cos(wp.x * 6.2 - wp.y * 16.5 - t * 2.7 + n_slow * 2.1) * 0.5
		+ sin(wp.x * 11.5 + wp.y * 22.0 + t * 2.6) * 0.5;
	vec2 slope = (vec2(rx, ry) * 0.026 + (nrm_a.xy + nrm_b.xy) * 0.055) * ripple_pixels;

	// Delicate crisp 2-3px horizontal pixel glints (classic Octopath HD-2D water sparkle).
	float glint_wave = n_micro * 0.55 + n_spark * 0.45 + 0.10 * sin(wp.y * 21.0 - t * 3.0 + n_mid * 3.2);
	float sparkle = smoothstep(0.84, 0.90, glint_wave) * step(0.66, n_spark);
	float soft_caustic = smoothstep(0.42, 0.84, n_slow * 0.6 + n_mid * 0.4);

	// Soft pixel shoreline foam & translucent emerald-teal shallows.
	float foam = 0.0;
	float shallow = 0.0;
	if (town_shore_foam) {
		float dist = town_bank_dist(wp);
		float edge_warp = (n_mid - 0.5) * 0.28 + 0.07 * sin(t * 1.8 + wp.x * 2.1 + wp.y * 1.7);
		float d = max(0.0, dist + edge_warp);
		shallow = 1.0 - smoothstep(0.0, 2.5, d);
		float band1 = 1.0 - smoothstep(0.03, 0.24, d);
		float band2 = smoothstep(0.42, 0.48, d) * (1.0 - smoothstep(0.48, 0.60, d)) * smoothstep(0.45, 0.72, n_micro);
		foam = clamp(band1 * 0.62 + band2 * 0.32, 0.0, 0.74);
		// Fine churning foam beneath the rotating watermill wheel.
		float mill_d = length((wp - vec2(12.6, -1.05)) * vec2(0.92, 0.72));
		float mill_foam = (1.0 - smoothstep(0.35, 2.1, mill_d)) * smoothstep(0.38, 0.76, n_micro + 0.18 * sin(t * 4.8 - mill_d * 4.5));
		foam = clamp(foam + mill_foam * 0.85, 0.0, 0.88);
	}
	if (field_gorge_foam) {
		// Natural canyon bank edge foam (X near +/-5.2) + waterfall plunge churn bands.
		float bank_d = max(0.0, 5.15 - abs(wp.x) + (n_mid - 0.5) * 0.35);
		shallow = 1.0 - smoothstep(0.0, 1.8, bank_d);
		float edge_f = (1.0 - smoothstep(0.02, 0.28, bank_d)) * 0.65;
		// Plunge churn beneath upper cascade (Z ~ -4.5), sky basin (Z ~ -8.4), lower cascade (Z ~ +4.9), and mill wheel (-4.8, -3.4).
		float f_upper = (1.0 - smoothstep(0.1, 1.55, abs(wp.y + 4.45))) * smoothstep(0.32, 0.74, n_micro + 0.22 * sin(t * 5.2 - wp.y * 4.0));
		float f_high = (1.0 - smoothstep(0.1, 1.35, abs(wp.y + 8.35))) * smoothstep(0.30, 0.72, n_micro + 0.20 * sin(t * 5.6 - wp.y * 4.5));
		float f_lower = (1.0 - smoothstep(0.1, 1.55, abs(wp.y - 4.95))) * smoothstep(0.34, 0.76, n_micro + 0.20 * sin(t * 4.8 - wp.y * 4.0));
		float f_mill = (1.0 - smoothstep(0.25, 1.85, length((wp - vec2(-4.75, -3.3)) * vec2(0.9, 0.8)))) * smoothstep(0.36, 0.74, n_micro);
		foam = clamp(edge_f + max(max(f_upper, f_high), max(f_lower, f_mill)) * 0.86, 0.0, 0.90);
	}

	// Silky fine horizontal warm lantern reflections on the clear water surface.
	float warm_shimmer = 0.0;
	if (town_shore_foam) {
		float l1 = exp(-length((wp - vec2(6.3, 7.2)) * vec2(0.85, 0.32)));
		float l2 = exp(-length((wp - vec2(14.8, 7.2)) * vec2(0.85, 0.32)));
		float l3 = exp(-length((wp - vec2(10.6, 7.9)) * vec2(0.60, 0.36))) * 0.45;
		float l4 = exp(-length((wp - vec2(10.8, -1.2)) * vec2(0.60, 0.38))) * 0.65;
		// Modulate by delicate high-frequency horizontal scanline ripples (never chunky ovals!).
		float fine_lines = 0.28 + 0.72 * smoothstep(0.50, 0.84, n_micro * 0.65 + n_spark * 0.35 + 0.14 * ry);
		warm_shimmer = (l1 + l2 + l3 + l4) * fine_lines * warm_reflect_strength;
	}
	if (field_gorge_foam) {
		// Warm orange suspension-bridge lantern & garland reflections dancing on the canyon pool.
		float b1 = exp(-length((wp - vec2(-3.2, 0.8)) * vec2(0.62, 0.30)));
		float b2 = exp(-length((wp - vec2(0.0, 0.9)) * vec2(0.58, 0.32))) * 0.95;
		float b3 = exp(-length((wp - vec2(3.2, 0.8)) * vec2(0.62, 0.30)));
		float fine_lines = 0.26 + 0.74 * smoothstep(0.48, 0.84, n_micro * 0.65 + n_spark * 0.35 + 0.16 * ry);
		warm_shimmer = (b1 + b2 + b3) * fine_lines * warm_reflect_strength;
	}

	vec3 base = mix(deep_col, shallow_tint, shallow * 0.48);
	base += vec3(0.05, 0.13, 0.14) * soft_caustic;
	base = mix(base, foam_color, foam);
	base += warm_reflect_color * warm_shimmer * 0.42;

	ALBEDO = base;
	NORMAL_MAP = vec3(clamp(0.5 + slope, 0.30, 0.70), 1.0);
	NORMAL_MAP_DEPTH = 0.42;
	ROUGHNESS = mix(roughness, 0.78, foam);
	SPECULAR = mix(0.28, 0.15, foam);
	EMISSION = vec3(0.46, 0.84, 0.84) * sparkle * 0.38
		+ foam_color * foam * 0.07
		+ warm_reflect_color * warm_shimmer * 0.34;
}
