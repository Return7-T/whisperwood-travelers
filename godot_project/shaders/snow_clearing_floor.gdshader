shader_type spatial;
render_mode cull_disabled;

uniform sampler2D earth : source_color, filter_nearest, repeat_enable;
uniform sampler2D shale : source_color, filter_nearest, repeat_enable;
varying vec3 world;

float hash2(vec2 p) {
	p = fract(p * vec2(0.1997, 0.173));
	p += dot(p, p + 31.39);
	return fract(p.x * p.y * 29.17);
}
float noise2(vec2 p) {
	vec2 cell = floor(p), f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash2(cell),hash2(cell+vec2(1,0)),f.x),
		mix(hash2(cell+vec2(0,1)),hash2(cell+vec2(1,1)),f.x),f.y);
}
float segment(vec2 p, vec2 a, vec2 b) {
	vec2 d = b-a;
	return length(p-a-d*clamp(dot(p-a,d)/dot(d,d),0.0,1.0));
}
void vertex() {
	world = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment() {
	vec2 p = floor(world.xz*32.0)/32.0;
	float m = noise2(p*0.34 + 7.1);
	float flow = noise2(p*vec2(0.57,1.26) + m*1.7);
	float fine = noise2(p*2.5);
	float pebbles = hash2(floor(p*32.0));
	// One compacted trail crosses the clearing and slips beside the right bank.
	float track = min(segment(p,vec2(-12.0,7.0),vec2(-5.2,2.4)),segment(p,vec2(-5.2,2.4),vec2(0.1,-1.2)));
	track = min(track,segment(p,vec2(0.1,-1.2),vec2(4.10,-6.7)));
	track = min(track,segment(p,vec2(4.10,-6.7),vec2(2.15,-12.1)));
	track = min(track,segment(p,vec2(2.15,-12.1),vec2(3.75,-19.4)));
	float packed = 1.0-smoothstep(0.66,1.82,track+(m-0.5)*0.50+(fine-0.5)*0.28);
	float fleck = smoothstep(0.23,0.78,0.50*m+0.35*flow+0.15*fine);
	float pack_in_snow = smoothstep(0.24,0.61,0.54*m+0.36*flow+0.10*fine+0.24*packed);
	vec3 soil=texture(earth,p*0.48).rgb*vec3(0.78,0.74,0.68);
	vec3 pebbled=texture(shale,p*0.40).rgb*vec3(0.67,0.77,0.85);
	vec3 snow=mix(vec3(0.39,0.51,0.59),vec3(0.74,0.80,0.81),0.47+fleck*0.49);
	float grit = noise2(p*vec2(18.2, 7.1));
	snow *= 0.91 + pebbles*0.073 + grit*0.085;
	vec3 wet = mix(soil,pebbled,0.64 + 0.17*flow);
	float dirt_edge = packed * (0.44 + 0.35*pack_in_snow);
	float scuffs = smoothstep(0.66,0.85,m*0.38+fine*0.54+flow*0.20) * (1.0-packed) * 0.3;
	ALBEDO=mix(snow,wet,dirt_edge+scuffs);
	ROUGHNESS=mix(0.97,0.76,dirt_edge);
	SPECULAR=mix(0.06,0.13,dirt_edge);
}

