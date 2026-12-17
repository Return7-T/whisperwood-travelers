shader_type spatial;

uniform sampler2D leaf_floor : source_color, filter_nearest, repeat_enable;
uniform sampler2D leaf_normal : hint_normal, filter_nearest, repeat_enable;
uniform sampler2D grass : source_color, filter_nearest, repeat_enable;
uniform sampler2D grass_normal : hint_normal, filter_nearest, repeat_enable;
uniform sampler2D dirt : source_color, filter_nearest, repeat_enable;
uniform sampler2D dirt_normal : hint_normal, filter_nearest, repeat_enable;
uniform sampler2D cobble : source_color, filter_nearest, repeat_enable;
uniform sampler2D cobble_normal : hint_normal, filter_nearest, repeat_enable;
uniform sampler2D ruin_floor : source_color, filter_nearest, repeat_enable;
uniform sampler2D ruin_normal : hint_normal, filter_nearest, repeat_enable;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float sd_seg(vec2 p, vec2 a, vec2 b) {
	vec2 d = b - a;
	return length(p - a - d * clamp(dot(p - a, d) / max(dot(d, d), 0.0001), 0.0, 1.0));
}

float sd_rect(vec2 p, vec2 bmin, vec2 bmax) {
	vec2 c = (bmin + bmax) * 0.5;
	vec2 h = (bmax - bmin) * 0.5;
	vec2 d = abs(p - c) - h;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

void fragment() {
	// Crisp pixel-quantized world sampling preserving HD-2D texel density.
	vec2 p = floor(world.xz * 36.0) / 36.0;
	vec2 uv_tile = p / 3.2;

	vec3 c_leaf = texture(leaf_floor, uv_tile).rgb;
	vec3 n_leaf = texture(leaf_normal, uv_tile).rgb;
	vec3 c_grass = texture(grass, uv_tile).rgb;
	vec3 n_grass = texture(grass_normal, uv_tile).rgb;
	vec3 c_dirt = texture(dirt, uv_tile).rgb;
	vec3 n_dirt = texture(dirt_normal, uv_tile).rgb;
	vec3 c_cobble = texture(cobble, uv_tile).rgb;
	vec3 n_cobble = texture(cobble_normal, uv_tile).rgb;
	vec3 c_ruin = texture(ruin_floor, uv_tile).rgb;
	vec3 n_ruin = texture(ruin_normal, uv_tile).rgb;

	float organic = 0.24 * sin(p.x * 0.95 + p.y * 0.72) + 0.14 * cos(p.x * 2.05 - p.y * 1.65);

	// Rich twilight deep-forest floor: damp fallen leaves blended with cool emerald moss patches.
	float moss_patch = smoothstep(0.12, 0.82, 0.5 + 0.44 * sin(p.x * 0.24 + 0.8) * cos(p.y * 0.28 - 0.6) + organic * 0.55);
	vec3 wild_col = mix(c_leaf * vec3(0.76, 0.82, 0.78), c_grass * vec3(0.46, 0.64, 0.58), moss_patch * 0.46);
	vec3 wild_nrm = mix(n_leaf, n_grass, moss_patch * 0.46);

	float d_dirt = 99.0;
	float d_cobble = 99.0;
	float d_ruin = 99.0;

	if (p.x < -5.0) {
		// South ridge station, winding descent and mill apron.
		d_cobble = min(sd_rect(p, vec2(-37.0, 16.5), vec2(-31.8, 20.2)),
				sd_rect(p, vec2(-29.7, 12.5), vec2(-23.6, 16.6)));
		d_dirt = min(sd_seg(p, vec2(-34.2,18.4), vec2(-21.0,18.3)) - 1.72,
				sd_seg(p, vec2(-21.0,18.3), vec2(-9.0,16.2)) - 1.64);
		d_dirt = min(d_dirt, length(p - vec2(-22.2,16.7)) - 3.42);
		d_dirt = min(d_dirt, sd_seg(p, vec2(-9.0,16.2), vec2(-9.0,8.3)) - 1.48);
		d_dirt = min(d_dirt, sd_seg(p, vec2(-9.0,8.3), vec2(-14.6,8.3)) - 1.52);
		d_dirt = min(d_dirt, sd_seg(p, vec2(-14.6,8.3), vec2(-14.6,0.75)) - 1.50);
		d_dirt = min(d_dirt, sd_seg(p, vec2(-14.6,0.75), vec2(-5.0,0.75)) - 1.60);
		d_cobble = min(d_cobble, sd_rect(p, vec2(-9.6,-2.9), vec2(-5.2,2.1)));
	} else if (world.y > 6.0) {
		d_ruin = min(sd_rect(p, vec2(28.0, -19.2), vec2(35.0, -15.4)),
				length(p - vec2(35.0, -20.8)) - 4.3);
		d_cobble = d_ruin - 0.72;
	} else if (world.y > 4.0) {
		d_cobble = sd_rect(p, vec2(12.6,-18.7), vec2(24.8,-14.3));
		d_cobble = min(d_cobble, sd_seg(p, vec2(14.0,-13.6), vec2(14.0,-16.0)) - 1.65);
		d_ruin = sd_rect(p, vec2(22.0,-18.0), vec2(24.5,-15.6));
		d_dirt = d_cobble - 0.55;
	} else if (world.y > 2.3 && p.y < -4.0) {
		d_dirt = sd_seg(p, vec2(23.0,-4.2), vec2(23.0,-7.2)) - 1.56;
		d_dirt = min(d_dirt, sd_seg(p, vec2(23.0,-7.2), vec2(14.0,-7.2)) - 1.52);
		d_dirt = min(d_dirt, sd_seg(p, vec2(14.0,-7.2), vec2(14.0,-10.4)) - 1.62);
		d_cobble = sd_seg(p, vec2(14.0,-8.2), vec2(15.0,-7.6)) - 1.40;
	} else {
		d_cobble = sd_seg(p, vec2(5.0,0.75), vec2(13.8,0.75)) - 1.46;
		d_dirt = sd_seg(p, vec2(11.4,0.75), vec2(23.0,0.75)) - 1.55;
		d_dirt = min(d_dirt, sd_seg(p, vec2(23.0,0.75), vec2(23.0,-0.65)) - 1.50);
		// Narrower trail to a carved stone platform nested beneath old roots.
		d_dirt = min(d_dirt, sd_seg(p, vec2(20.0,0.75), vec2(20.0,10.0)) - 1.05);
		d_dirt = min(d_dirt, sd_seg(p, vec2(20.0,10.0), vec2(32.0,10.0)) - 1.15);
		d_ruin = length((p - vec2(32.0,8.6)) * vec2(0.76,1.0)) - 2.5;
	}

	float dirt_mask = 1.0 - smoothstep(-0.15, 1.05, d_dirt + organic * 0.65);
	float cobble_mask = 1.0 - smoothstep(-0.22, 0.55, d_cobble + organic * 0.42);
	float ruin_mask = 1.0 - smoothstep(-0.25, 0.62, d_ruin + organic * 0.48);

	vec3 col = mix(wild_col, c_dirt * vec3(0.74, 0.72, 0.68), dirt_mask * 0.82);
	vec3 nrm = mix(wild_nrm, n_dirt, dirt_mask * 0.82);

	col = mix(col, c_cobble * vec3(0.72, 0.80, 0.78), cobble_mask * 0.90);
	nrm = mix(nrm, n_cobble, cobble_mask * 0.90);

	col = mix(col, c_ruin * vec3(0.76, 0.84, 0.80), ruin_mask * 0.92);
	nrm = mix(nrm, n_ruin, ruin_mask * 0.92);

	ALBEDO = col;
	NORMAL_MAP = nrm;
	NORMAL_MAP_DEPTH = 0.96;
	ROUGHNESS = mix(0.985, 0.94, max(cobble_mask, ruin_mask));
	SPECULAR = 0.03;
}
