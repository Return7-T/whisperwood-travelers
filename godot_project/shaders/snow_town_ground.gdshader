shader_type spatial;
render_mode specular_schlick_ggx;

uniform sampler2D cobble : source_color, filter_nearest, repeat_enable;
uniform sampler2D stone_normal : hint_normal, filter_nearest, repeat_enable;
uniform sampler2D verge_earth : source_color, filter_nearest, repeat_enable;
uniform sampler2D packed_frost : source_color, filter_nearest, repeat_enable;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash21(vec2 p) {
	p = fract(p * vec2(121.9, 348.2));
	return fract(dot(p, p + 19.8) * (p.x + p.y));
}

void fragment() {
	vec2 p = floor(world.xz * 43.0) / 43.0;
	float loose_edge = sin(p.y * 1.87) * 0.18 + cos(p.y * 4.14) * 0.07;
	float stair_band = smoothstep(-8.3, -7.76, p.y) * (1.0 - smoothstep(-3.63, -3.29, p.y));
	float width = mix(world.y > 1.8 ? 3.8 : 2.33, 2.89, stair_band);
	float alley = min(length(vec2(p.x * 0.38, (p.y - 1.2) * 1.12)) - 1.72,
		length(vec2(p.x * 0.43, (p.y - 7.0) * 1.35)) - 1.46);
	float west = max(abs(p.x + 10.3 + sin(p.y * 0.42) * 0.45) - 1.73, max(-3.44-p.y,p.y-11.7));
	float west_join = min(max(abs(p.y + 2.92) - 0.98, max(-10.73-p.x,p.x+1.35)),
		max(abs(p.y - 10.95) - 1.17,max(-10.6-p.x,p.x+1.47)));
	float market_lane = max(abs(p.x-10.82 + sin(p.y*0.30)*0.36) - 1.94, max(-1.13-p.y,p.y-11.5));
	float market_apron = length((p-vec2(10.82,3.95))*vec2(0.28,0.36))-1.08;
	float market_join = min(max(abs(p.y + 0.42)-1.04, max(1.60-p.x,p.x-11.3)),
		max(abs(p.y - 10.97)-1.18,max(1.58-p.x,p.x-11.23)));
	float square = length((p-vec2(0.0,-12.70))*vec2(0.127,0.215))-1.0;
	float west_stair = max(abs(p.x+10.55)-1.61,max(-7.82-p.y,p.y+3.55));
	float cross_street = max(abs(p.y+9.42)-1.08,max(-15.7-p.x,p.x-12.6));
	float low_walk_left = max(abs(p.y-11.18-.23*sin(p.x*.52))-1.05,max(-6.44-p.x,p.x-.98));
	float low_walk_east = max(abs(p.x-11.80-.28*sin(p.y*.49))-1.42,max(-3.50-p.y,p.y-9.16));
	float folded_join = max(abs(p.y+3.18)-.62,max(.12-p.x,p.x-11.85));
	float d_edge = min(abs(p.x - sin(p.y * 0.27) * 0.28) - width, alley);
	d_edge = min(d_edge,min(low_walk_left,min(low_walk_east,folded_join)));
	d_edge = min(d_edge,min(west,min(west_join,west_stair)));
	d_edge = min(d_edge,min(market_lane,min(market_apron,market_join)));
	if (world.y > 1.8) {
		d_edge = min(d_edge, min(square,cross_street));
	}
	float powder = hash21(floor(p * 11.0)) * 0.069 - 0.0345;
	float path = 1.0 - smoothstep(-0.19, 0.28, d_edge + loose_edge + powder);
	float grain = hash21(floor(p * 24.0));
	float drift = 0.06 * cos(p.x * 0.93 + p.y * 0.45) + 0.055 * sin(p.y * 2.07 - p.x * 0.6);
	vec3 snow = mix(vec3(0.54, 0.67, 0.82), vec3(0.81, 0.87, 0.92),
		clamp(0.63 + drift + (grain - 0.5) * 0.18, 0.0, 1.0));
	vec2 uv = p / 3.0;
	vec3 slab = texture(cobble, uv).rgb * vec3(0.73, 0.76, 0.83);
	vec3 pale_grain = texture(packed_frost, uv * 1.15 + vec2(.15,.27)).rgb;
	vec3 gravel = texture(verge_earth, uv * 1.09).rgb * vec3(.75,.83,.90);
	float banks = smoothstep(.10,.84,.53 + .34*sin(p.x*.79 + .34*cos(2.0*p.y))*cos(p.y*.73));
	snow *= mix(vec3(.66,.76,.85),vec3(.96,.98,1.0),banks);
	snow *= mix(vec3(.86),pale_grain * 1.1,.37);
	float thaw = smoothstep(-.54,.16,d_edge) * (1.0 - smoothstep(.15,1.32,d_edge)) * (0.32 + 0.22*sin(p.y*1.57+p.x*2.13));
	snow = mix(snow,gravel,clamp(thaw,0.0,.48));
	float snowbank = smoothstep(-0.86,-0.14,d_edge) * (1.0 - smoothstep(0.04,0.34,d_edge));
	float crust = smoothstep(0.40,0.88,grain * 0.52 + 0.28 + 0.21*sin(p.x*2.51 - p.y*3.43));
	float rime = crust * (0.08 + snowbank * 0.32) * (1.0 - stair_band * 0.57);
	float path_warm = 0.92 + 0.073 * cos(p.x * 1.17 + p.y * 2.6);
	ALBEDO = mix(snow, mix(slab * path_warm, snow * 0.89, rime), path);
	NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), texture(stone_normal, uv).rgb, path * 0.58);
	NORMAL_MAP_DEPTH = 0.61;
	ROUGHNESS = 0.977;
	SPECULAR = 0.055;
}

