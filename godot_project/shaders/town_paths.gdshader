shader_type spatial;

uniform sampler2D grass : source_color, filter_nearest, repeat_enable;
uniform sampler2D grass_normal : hint_normal, filter_nearest, repeat_enable;
uniform sampler2D leaf_floor : source_color, filter_nearest, repeat_enable;
uniform sampler2D leaf_normal : hint_normal, filter_nearest, repeat_enable;
uniform sampler2D plaza : source_color, filter_nearest, repeat_enable;
uniform sampler2D plaza_normal : hint_normal, filter_nearest, repeat_enable;
uniform sampler2D cobble : source_color, filter_nearest, repeat_enable;
uniform sampler2D cobble_normal : hint_normal, filter_nearest, repeat_enable;
uniform sampler2D soil : source_color, filter_nearest, repeat_enable;
uniform sampler2D soil_normal : hint_normal, filter_nearest, repeat_enable;
uniform float wetness : hint_range(0.0, 1.0) = 0.0;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float sd_rect(vec2 p, vec2 bmin, vec2 bmax) {
	vec2 c = (bmin + bmax) * 0.5;
	vec2 h = (bmax - bmin) * 0.5;
	vec2 d = abs(p - c) - h;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

// World-space swept segments, not another square paving decal. At the arch
// the lane has its original width; the bend loses its cobbles under the pines.
float trail_edge(vec2 p, vec2 a, vec2 b, float wa, float wb) {
	vec2 ab = b - a;
	float t = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
	return length(p - (a + t * ab)) - mix(wa, wb, t);
}

void fragment() {
	// Crisp pixel-quantized Octopath II world ground — 100% DEAD MATTE, zero plastic floor shine!
	vec2 p = floor(world.xz * 42.0) / 42.0;
	vec2 uv_tile = p / 3.3;

	vec3 c_grass = texture(grass, uv_tile).rgb;
	vec3 n_grass = texture(grass_normal, uv_tile).rgb;
	vec3 c_leaf = texture(leaf_floor, uv_tile * 0.85 + vec2(0.31, 0.17)).rgb;
	vec3 n_leaf = texture(leaf_normal, uv_tile * 0.85 + vec2(0.31, 0.17)).rgb;
	vec3 c_plaza = texture(plaza, uv_tile).rgb;
	vec3 n_plaza = texture(plaza_normal, uv_tile).rgb;
	vec3 c_cobble = texture(cobble, uv_tile).rgb;
	vec3 n_cobble = texture(cobble_normal, uv_tile).rgb;
	vec3 c_soil = texture(soil, uv_tile).rgb;
	vec3 n_soil = texture(soil_normal, uv_tile).rgb;

	float organic = 0.24 * sin(p.x * 1.15 + p.y * 0.85) + 0.15 * cos(p.x * 2.2 - p.y * 1.85);
	float meadow_dapple = smoothstep(0.18, 0.82, 0.5 + 0.42 * sin(p.x * 0.28 + 1.1) * cos(p.y * 0.34 - 0.5) + organic * 0.45);
	// Earthy muted Octopath II forest turf
	vec3 wild_col = mix(c_grass * vec3(0.92, 0.95, 0.88), c_leaf * vec3(0.98, 0.95, 0.82), meadow_dapple * 0.52);
	vec3 wild_nrm = mix(n_grass, n_leaf, meadow_dapple * 0.45);

	float d_plaza = 99.0;
	float d_cobble = 99.0;
	float east_apron = 0.0;
	float earth_lane = 0.0;

	if (world.y > 4.4) {
		d_cobble = min(sd_rect(p, vec2(-12.5, -24.2), vec2(14.5, -22.75)),
			min(sd_rect(p, vec2(-11.0, -23.5), vec2(-9.0, -18.6)),
			    sd_rect(p, vec2(9.1, -23.5), vec2(11.4, -18.6))));
		d_cobble += organic;
	} else if (world.y > 2.3) {
		d_plaza = sd_rect(p, vec2(-5.8, -18.5), vec2(9.4, -7.2));
		d_cobble = sd_rect(p, vec2(-7.05, -15.0), vec2(11.45, -7.2));
		d_cobble = min(d_cobble, sd_rect(p, vec2(-15.1, -14.45), vec2(-6.4, -12.6)) + organic);
		d_cobble = min(d_cobble, sd_rect(p, vec2(-11.0, -15.0), vec2(-9.0, -14.0)));
	} else if (world.y > 0.8) {
		d_plaza = min(
			sd_rect(p, vec2(-6.2, -7.2), vec2(4.2, -1.5)),
			sd_rect(p, vec2(-14.6, -5.6), vec2(-6.0, -1.8))
		);
		d_cobble = sd_rect(p, vec2(-15.8, -6.4), vec2(4.3, -1.5));
	} else {
		d_plaza = sd_rect(p, vec2(-12.2, 1.0), vec2(3.8, 5.9));
		// A short, worn flagstone apron carries the courtyard pattern into the right lane.
		float d_apron = sd_rect(p, vec2(2.6, 1.1), vec2(5.05, 4.45));
		d_plaza = min(d_plaza, d_apron + organic * 0.56);
		east_apron = 1.0 - smoothstep(0.0, 1.05, sd_rect(p, vec2(3.35, 0.30), vec2(7.25, 5.65)));
		float d_main = sd_rect(p, vec2(-22.5, 0.2), vec2(6.2, 6.2));
		float d_smithy = sd_rect(p, vec2(-23.2, -2.5), vec2(-15.5, 4.5));
		float d_mill = sd_rect(p, vec2(3.8, -1.6), vec2(9.8, 2.7));
		float d_east = sd_rect(p, vec2(15.0, 2.4), vec2(22.55, 6.8));
		if (p.x > 20.30 && p.y > -13.0 && p.y < 9.0) {
			// East gate walk limit is x=22.5. Turn into the frame here so
			// the bend also reads at the camera's x=17 follow limit.
			float d = trail_edge(p, vec2(22.55, 4.60), vec2(23.60, 4.48), 2.20, 1.98);
			d = min(d, trail_edge(p, vec2(23.60, 4.48), vec2(24.25, 4.10), 1.98, 1.72));
			d = min(d, trail_edge(p, vec2(24.25, 4.10), vec2(24.85, 3.47), 1.72, 1.53));
			d = min(d, trail_edge(p, vec2(24.85, 3.47), vec2(25.17, 2.60), 1.53, 1.41));
			d = min(d, trail_edge(p, vec2(25.17, 2.60), vec2(25.62, -0.25), 1.41, 1.17));
			d = min(d, trail_edge(p, vec2(25.62, -0.25), vec2(26.00, -1.40), 1.17, 1.16));
			d = min(d, trail_edge(p, vec2(26.00, -1.40), vec2(26.53, -2.60), 1.16, 1.08));
			d = min(d, trail_edge(p, vec2(26.53, -2.60), vec2(27.36, -3.40), 1.08, 1.05));
			d = min(d, trail_edge(p, vec2(27.36, -3.40), vec2(30.60, -4.30), 1.05, 0.96));
			d = min(d, trail_edge(p, vec2(30.60, -4.30), vec2(32.00, -5.50), 0.96, 0.82));
			d = min(d, trail_edge(p, vec2(32.00, -5.50), vec2(32.65, -7.80), 0.82, 0.63));
			d = min(d, trail_edge(p, vec2(32.65, -7.80), vec2(32.40, -10.2), 0.63, 0.15));
			float travel = length(p - vec2(22.55, 4.6));
			float shoulder = smoothstep(22.55, 24.35, p.x);
			d_east = min(d_east, d + organic * shoulder * 0.40);
			// Worn stones give way to earth in uneven clusters. Keep the
			// texture and normal transition together under wet night light.
			vec2 sett = floor(uv_tile * vec2(7.0, 9.0));
			float chip = fract(0.75487766 * sett.x + 0.56984029 * sett.y);
			float wear = (chip - 0.5) * 1.25 + organic + 0.40 * max(0.0, d + 1.1);
			earth_lane = shoulder * smoothstep(0.35, 3.8, travel + wear);
			float fade = smoothstep(6.0, 13.5, -p.y);
			d_east += fade * 1.95;
		}
		d_cobble = min(min(d_main, d_smithy), min(d_mill, d_east));
	}

	// The sett atlas packs 7 by 9 stones, vs. 5 by 5 for flagstone. Bring only the
	// adjoining pavement into the same world-scale family; don't scale the rest of town.
	if (east_apron > 0.0) {
		vec2 pivot = vec2(3.8, 3.1);
		vec2 apron_uv = (p - pivot) / vec2(4.18, 5.06) + pivot / 3.3;
		c_cobble = mix(c_cobble, texture(cobble, apron_uv).rgb, east_apron);
		n_cobble = mix(n_cobble, texture(cobble_normal, apron_uv).rgb, east_apron);
	}

	float dirt_mask = 1.0 - smoothstep(0.0, 1.35, min(d_plaza, d_cobble) + organic * 0.48);
	float cobble_mask = 1.0 - smoothstep(-0.20, 0.30, d_cobble + organic * 0.24);
	// The verge shares the trail's soil, but the compact centre keeps
	// more of the fine grit instead of inheriting the green lawn noise.
	float trail_core = earth_lane * (1.0 - smoothstep(-0.70, 0.38, d_cobble + organic * 0.28));
	cobble_mask *= 1.0 - earth_lane;
	float worn_edge = d_plaza + organic * 0.22 * east_apron;
	float plaza_mask = 1.0 - smoothstep(mix(-0.14, -0.28, east_apron), mix(0.18, 0.48, east_apron), worn_edge);
	float curb = smoothstep(-0.34, -0.14, d_plaza) * (1.0 - smoothstep(-0.14, 0.08, d_plaza));
	curb *= 1.0 - 0.74 * east_apron;

	vec3 col = mix(wild_col, c_soil * vec3(0.92, 0.88, 0.82), dirt_mask * 0.70);
	vec3 nrm = mix(wild_nrm, n_soil, dirt_mask * 0.65);
	col = mix(col, c_soil * vec3(1.10, 1.03, 0.92), trail_core);
	nrm = mix(nrm, n_soil, trail_core);

	// Antique weathered Octopath II stone slabs — zero sterile brightness!
	col = mix(col, c_cobble * vec3(0.88, 0.87, 0.84), cobble_mask);
	nrm = mix(nrm, n_cobble, cobble_mask);

	col = mix(col, c_plaza * vec3(0.90, 0.88, 0.84), plaza_mask);
	nrm = mix(nrm, n_plaza, plaza_mask);

	col = mix(col, col * 0.78, curb * 0.60);

	// Subtle macro stone weathering variation across the plaza so it feels lived-in & centuries old
	float weather = 0.90 + 0.10 * sin(p.x * 0.23 + 0.7) * cos(p.y * 0.29 - 1.2);
	col *= weather;

	// Rainy night softly darkens wet stone while keeping Octopath matte stone texture (NO mirror shine!)
	float stone_m = max(plaza_mask, cobble_mask);
	col *= mix(1.0, 0.74, wetness * stone_m);

	ALBEDO = col;
	NORMAL_MAP = nrm;
	NORMAL_MAP_DEPTH = 0.76;
	ROUGHNESS = mix(0.985, mix(0.95, 0.86, stone_m), wetness);
	SPECULAR = mix(0.03, mix(0.04, 0.12, stone_m), wetness);
}
