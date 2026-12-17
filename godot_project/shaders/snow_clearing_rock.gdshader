shader_type spatial;

uniform sampler2D stone : source_color, filter_nearest, repeat_enable;
varying vec3 world;
varying vec3 world_normal;

void vertex() {
	world = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
	vec3 n=normalize(world_normal);
	vec3 weights=pow(abs(n),vec3(4.0));
	weights/=max(weights.x+weights.y+weights.z,0.001);
	vec3 slate=texture(stone,world.zy*0.41).rgb*weights.x
		+texture(stone,world.xz*0.41).rgb*weights.y
		+texture(stone,world.xy*0.41).rgb*weights.z;
	float seams=0.55*sin(world.x*7.0 + world.z*5.2+world.y)
		+0.30*cos(world.x*9.0 + world.z*3.4 - world.y*2.3);
	float snow = smoothstep(0.34,0.71,n.y + 0.16*seams + slate.r*0.11);
	vec3 dry = slate*vec3(0.58,0.68,0.74);
	vec3 powder=mix(vec3(0.58,0.65,0.68),vec3(0.75,0.79,0.80),clamp(slate.r + 0.11*seams,0.0,1.0));
	ALBEDO=mix(dry,powder,snow);
	ROUGHNESS=mix(0.86,0.98,snow);
	SPECULAR=0.06;
}

