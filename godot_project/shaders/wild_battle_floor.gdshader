shader_type spatial;

// Twilight Forest Glade Diorama floor for Wild & Training battles.
// Blends V3 PBR normal-mapped fallen leaves, trampled dirt clearing, and weathered temple flagstones.
uniform sampler2D leaf_floor : source_color, filter_nearest, repeat_enable;
uniform sampler2D leaf_normal : hint_normal, filter_nearest, repeat_enable;
uniform sampler2D dirt : source_color, filter_nearest, repeat_enable;
uniform sampler2D dirt_normal : hint_normal, filter_nearest, repeat_enable;
uniform sampler2D ruin_floor : source_color, filter_nearest, repeat_enable;
uniform sampler2D ruin_normal : hint_normal, filter_nearest, repeat_enable;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

void fragment() {
	vec2 p = floor(world.xz * 38.0) / 38.0;
	vec2 uv_tile = p / 3.0;

	vec3 c_leaf = texture(leaf_floor, uv_tile).rgb;
	vec3 n_leaf = texture(leaf_normal, uv_tile).rgb;
	vec3 c_dirt = texture(dirt, uv_tile).rgb;
	vec3 n_dirt = texture(dirt_normal, uv_tile).rgb;
	vec3 c_ruin = texture(ruin_floor, uv_tile).rgb;
	vec3 n_ruin = texture(ruin_normal, uv_tile).rgb;

	// Irregular organic forest clearing centered around the battle formation (-0.2, 0.2).
	vec2 rel = p - vec2(-0.2, 0.25);
	float n1 = vnoise(p * 0.42 + vec2(2.3, -1.7));
	float n2 = vnoise(p * 1.15 - vec2(0.8, 3.1));
	float warp = (n1 - 0.5) * 2.1 + (n2 - 0.5) * 0.85;

	float clearing_r = length(rel * vec2(0.76, 1.14)) + warp * 0.68;
	float clearing_mask = 1.0 - smoothstep(4.2, 7.6, clearing_r);

	// Scattered weathered ancient temple flagstones embedded inside the inner clearing ring.
	float stone_ring = 1.0 - smoothstep(1.8, 5.4, length(rel * vec2(0.82, 1.12)) + warp * 0.42);
	float stone_patch = smoothstep(0.46, 0.68, n1 * 0.65 + n2 * 0.35) * stone_ring;
	// Subtle stepped ruins apron toward rear arches.
	float rear_ruin = (1.0 - smoothstep(0.0, 2.2, abs(p.y + 5.2) + abs(abs(p.x) - 5.2) * 0.45 + warp * 0.4)) * 0.65;
	float ruin_mask = clamp(max(stone_patch * 0.82, rear_ruin), 0.0, 0.88);

	vec3 col = mix(c_leaf * vec3(0.56, 0.66, 0.68), c_dirt * vec3(0.76, 0.72, 0.66), clearing_mask * 0.86);
	vec3 nrm = mix(n_leaf, n_dirt, clearing_mask * 0.86);

	col = mix(col, c_ruin * vec3(0.74, 0.80, 0.82), ruin_mask);
	nrm = mix(nrm, n_ruin, ruin_mask);

	// Gentle diorama edge darkening so the glade melts naturally into the twilight misty village backdrop.
	float rim = smoothstep(7.8, 15.5, length(rel * vec2(0.72, 1.0)));
	col *= mix(1.0, 0.42, rim);

	ALBEDO = col;
	NORMAL_MAP = nrm;
	NORMAL_MAP_DEPTH = 0.96;
	ROUGHNESS = mix(0.985, 0.93, ruin_mask);
	SPECULAR = 0.03;
}
