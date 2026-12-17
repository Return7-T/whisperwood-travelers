shader_type spatial;
render_mode cull_disabled;
uniform sampler2D needles : source_color, filter_nearest, repeat_enable;
uniform float frost : hint_range(0.0, 1.0) = 0.0;
varying vec3 world;
varying vec3 world_normal;

void vertex() {
	world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	world_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

void fragment() {
	vec4 leaves=texture(needles, UV);
	float cluster = 0.52 + 0.23 * sin(world.x*2.6 + world.z*1.45 + world.y*4.6)
					 + 0.17 * cos(world.x*4.4 - world.z*3.3 + world.y*2.7);
	float fleck = (floor(leaves.g * 17.0) / 17.0) * 0.29;
	float facing = 0.1 * abs(world_normal.y);
	float deposits=smoothstep(0.58,0.78, cluster + fleck + facing + frost*0.28 - 0.17);
	vec3 pine=leaves.rgb*mix(vec3(0.61,0.77,0.70),vec3(0.48,0.63,0.69),frost);
	vec3 snow=mix(vec3(0.27,0.42,0.52),vec3(0.68,0.78,0.83),0.41 + 0.45*cluster);
	ALBEDO=mix(pine, snow, deposits * frost);
	ALPHA=leaves.a;
	ALPHA_SCISSOR_THRESHOLD=0.48;
	ROUGHNESS=0.98;
	SPECULAR=0.035;
}
