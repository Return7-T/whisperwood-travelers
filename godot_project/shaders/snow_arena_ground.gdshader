shader_type spatial;
render_mode blend_mix, diffuse_burley;

uniform vec3 snow_color : source_color = vec3(0.69,0.79,0.84);
uniform vec3 ice_color : source_color = vec3(0.31,0.49,0.59);
varying vec3 world;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1173));
	p += dot(p, p + 23.17);
	return fract(p.x * p.y * 19.19);
}
float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)), f.x),
		mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x), f.y);
}
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 t = world.xz;
	float gust = noise2(t * vec2(0.28,0.66));
	float wind = noise2((t + vec2(4.0 * gust,0)) * vec2(0.45,1.8));
	float bed = smoothstep(0.24,0.78,0.56*gust+0.44*wind);
	float center = 1.0-smoothstep(3.8,7.5,abs(t.x)) * 0.75;
	float compact = 0.32 + center * 0.37;
	float powder = smoothstep(compact-0.15,compact+0.30,bed);
	float grain = hash(floor(t * 41.0));
	float packed = noise2(t*vec2(3.8,0.65));
	ALBEDO = mix(ice_color, snow_color, powder) * (0.92+grain*0.075+packed*0.11);
	ROUGHNESS = mix(0.58,0.96,powder);
	SPECULAR = mix(0.22,0.08,powder);
}

