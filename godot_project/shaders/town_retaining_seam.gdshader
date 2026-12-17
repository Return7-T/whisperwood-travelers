shader_type spatial;
render_mode cull_disabled;

uniform sampler2D masonry : source_color, filter_nearest, repeat_enable;
uniform sampler2D shale : source_color, filter_nearest, repeat_enable;
uniform sampler2D verge : source_color, filter_nearest, repeat_enable;
uniform sampler2D moss : source_color, filter_nearest, repeat_enable;

varying vec3 seam_position;
varying vec3 seam_normal;

void vertex() {
	seam_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	seam_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float grain(vec2 p) {
	return fract(sin(dot(p, vec2(127.17, 311.83))) * 43758.5453);
}

vec3 tile_at(sampler2D atlas, vec3 p, vec3 w, float scale) {
	return texture(atlas, p.zy * scale).rgb * w.x
	     + texture(atlas, p.xz * scale).rgb * w.y
	     + texture(atlas, p.xy * scale).rgb * w.z;
}

void fragment() {
	float crest = COLOR.r;
	float end_mask = COLOR.g;
	float top_surface = COLOR.b;
	vec3 p = seam_position;
	vec3 w = pow(abs(normalize(seam_normal)), vec3(4.0));
	w /= max(dot(w, vec3(1.0)), 0.0001);
	// Irregular growth clusters, not a continuous green horizontal stripe.
	vec2 px = floor(p.xz * 42.0 + vec2(p.y * 13.0, p.y * 28.0));
	float pixel = grain(px);
	float shapes = 0.5 + 0.27 * sin(dot(p.xz, vec2(3.3, 3.0)) + p.y * 4.0)
	                   + 0.18 * sin(dot(p.xz, vec2(7.5, -6.1)) - p.y * 5.0);
	if (end_mask < pixel * 0.22 + 0.065) {
		discard;
	}
	vec3 cut_stone = tile_at(masonry, p, w, 0.355) * vec3(0.82, 0.86, 0.78);
	vec3 natural_stone = tile_at(shale, p, w, 0.56) * vec3(0.56, 0.61, 0.58);
	vec3 earth = tile_at(verge, p, w, 0.74) * vec3(0.76, 0.68, 0.54);
	vec3 green = tile_at(moss, p, w, 0.65) * vec3(0.55, 0.55, 0.43);
	float exposure = (1.0 - smoothstep(0.13, 0.42, crest + shapes * 0.17)) * 0.58;
	float chips = smoothstep(0.51, 0.78, shapes + pixel * 0.11);
	float damp_toe = 1.0 - smoothstep(0.025, 0.20 + 0.1 * shapes, crest);
	float moss_bed = smoothstep(0.48, 0.76, shapes + pixel * 0.13)
		* max(damp_toe * 0.82, smoothstep(0.74, 0.99, crest) * 0.95);
	vec3 albedo = mix(cut_stone, natural_stone, clamp(exposure + chips * 0.22, 0.0, 1.0));
	albedo = mix(albedo, earth, damp_toe * (0.24 + chips * 0.38));
	albedo = mix(albedo, green, moss_bed);
	albedo = mix(albedo, cut_stone * 1.07, top_surface * (1.0 - moss_bed) * 0.54);
	ALBEDO = albedo;
	ROUGHNESS = 0.97;
	SPECULAR = 0.045;
}
