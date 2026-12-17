shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec4 tint : source_color = vec4(.41,.40,.41,1.0);
uniform vec4 grout : source_color = vec4(.225,.223,.253,1.0);
uniform vec2 block_size = vec2(1.44,.65);
uniform float contrast = .24;
uniform bool fade_for_lens = false;
varying vec3 world;
varying vec3 axis;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	axis = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float hash21(vec2 p) {
	vec3 v = fract(p.xyx * .1031);
	v += dot(v, v.yzx + 31.32);
	return fract((v.x + v.y) * v.z);
}

void fragment() {
	if (fade_for_lens) {
		float dist = distance(CAMERA_POSITION_WORLD, world);
		float opacity = smoothstep(2.35,4.65,dist);
		float dither = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715))));
		if (opacity < dither) discard;
	}
	vec3 n = normalize(abs(axis));
	vec2 p = (n.y > .78 ? world.xz : vec2(n.x > .66 ? world.z : world.x, world.y)) / block_size;
	p.x += mod(floor(p.y),2.0) * .5;
	vec2 ip = floor(p);
	vec2 uv = fract(p);
	uv.y += .0025*sin(p.x*97.0) + .003*sin(p.x*26.0+p.y*.12);
	vec2 edge = min(uv,1.0-uv);
	float mortar = smoothstep(.008,.021,min(edge.x,edge.y));
	float beveled = (smoothstep(.025,.064,uv.y)-smoothstep(.009,.027,uv.y))*.5;
	float chips = (hash21(floor(p*vec2(89.0,54.0)))-.5)*.063;
	float swath = (hash21(floor(p*vec2(5.0,7.0)))-.5)*.048;
	float cuts = hash21(floor(p*vec2(21.0,28.0)));
	float grain = (.54-hash21(ip))*contrast+chips+swath+beveled*.078
		+ (cuts>.91 ? -.043 : (cuts<.09 ? .040 : 0.0));
	vec3 slab = tint.rgb * (1.0+grain);
	ALBEDO = mix(grout.rgb,slab,mortar);
	ROUGHNESS = 1.0;
	SPECULAR = .06;
}
