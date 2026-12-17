shader_type spatial;
render_mode cull_disabled;
uniform sampler2D moss : source_color, repeat_enable, filter_nearest;
uniform sampler2D earthen : source_color, repeat_enable, filter_nearest;
uniform sampler2D stone : source_color, repeat_enable, filter_nearest;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float seg(vec2 p, vec2 a, vec2 b) {
	vec2 d=b-a;
	return length(p-a-d*clamp(dot(p-a,d)/dot(d,d),0.0,1.0));
}

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float grains(vec2 p) {
	vec2 c=floor(p);
	vec2 f=fract(p);
	vec2 q=f*f*(3.0-2.0*f);
	return mix(mix(hash2(c),hash2(c+vec2(1.0,0.0)),q.x),
	           mix(hash2(c+vec2(0.0,1.0)),hash2(c+vec2(1.0,1.0)),q.x),q.y);
}

void fragment() {
	vec2 p = floor(world.xz * 34.0) / 34.0;
	vec2 a=vec2(-2.25,14.35), b=vec2(-2.8,8.0), c=vec2(2.75,1.6), d=vec2(3.2,-5.1);
	vec2 e=vec2(-1.2,-11.5), f=vec2(-2.1,-17.65);
	float route=min(seg(p,a,b),seg(p,b,c));
	route=min(route,min(seg(p,c,d),seg(p,d,e)));
	route=min(route,min(seg(p,e,f),min(seg(p,f,vec2(7.8,-28.1)),seg(p,f,vec2(-9.35,-25.65)))));
	float macro=grains(p*0.47+vec2(6.0,4.0));
	float clusters=grains(p*2.15);
	float texel=hash2(floor(p*34.0));
	float cold=1.0-smoothstep(-17.5,9.0,p.y);
	float edge=1.0-smoothstep(0.82,1.75,route+(macro-0.5)*0.55);
	vec3 dirt=texture(earthen,p*0.43).rgb*vec3(0.81,0.72,0.60);
	vec3 peat=texture(moss,p*0.40).rgb*vec3(0.60,0.69,0.56);
	vec3 shale=texture(stone,p*0.37).rgb*vec3(0.71,0.77,0.78);
	vec3 terrain=mix(peat,dirt,edge*0.87);
	float snowpatch=smoothstep(0.43,0.65, cold * 0.85 + (macro-0.5)*0.43 + (clusters-0.5)*0.15 - edge*0.43);
	// Compact piles in sheltered cells, thinner wind-scoured patches on
	// their sides. Keep luminance contrast inside snow rather than applying
	// one almost-white sheet from roadside to distant woods.
	float billow=grains(p*vec2(0.68,0.28)+vec2(p.y*.14,11.2));
	float drift=0.42*macro+0.23*clusters+0.16*texel+0.19*billow;
	vec3 powder=mix(vec3(0.33,0.46,0.54),vec3(0.71,0.77,0.81),smoothstep(0.21,0.84,drift));
	terrain=mix(terrain,powder,snowpatch);
	vec3 trail=mix(dirt,shale,0.18+0.28*clusters);
	trail=mix(trail,vec3(0.37,0.43,0.45),smoothstep(0.35,1.0,cold)*0.57);
	// The paired, shallow worn lines taper around the actual track, so the
	// bend reads past the bridge and to both forks without a painted stripe.
	float ruts=(1.0-smoothstep(0.08,0.24,abs(route-(0.53+(macro-0.5)*0.19))))*edge;
	trail=mix(trail,trail*vec3(0.77,0.83,0.89),ruts*cold*(0.25+0.34*clusters));
	terrain=mix(terrain,trail,edge*(0.84+0.14*cold));
	float ice_width=abs(p.y+7.1+0.57*sin(p.x*0.40));
	float ice=(1.0-smoothstep(0.60,1.26,ice_width+(macro-0.5)*0.28)) * (1.0-edge);
	float fissure=smoothstep(0.86,0.95,grains(vec2(p.x*5.6,p.y*1.9+(texel-.5)*.07)));
	vec3 creek=mix(vec3(0.073,0.18,0.25),vec3(0.27,0.47,0.55),fissure*0.56+0.29*clusters);
	terrain=mix(terrain,creek,ice);
	ALBEDO=terrain;
	ROUGHNESS=mix(0.982,0.63,ice);
	SPECULAR=mix(0.033,0.18,ice);
}
