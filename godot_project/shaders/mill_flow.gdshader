shader_type spatial;
render_mode cull_disabled, unshaded;

uniform sampler2D foam : source_color, filter_nearest, repeat_enable;

void fragment() {
	vec2 uv = UV * vec2(0.54, 0.76);
	float current = texture(foam, uv - vec2(0.0, TIME * 1.12)).b;
	float froth = texture(foam, uv * vec2(1.67, 0.62) - vec2(0.0, TIME * 0.94)).g;
	vec3 water = mix(vec3(0.055, 0.32, 0.32), vec3(0.31, 0.73, 0.78), current);
	ALBEDO = mix(water, vec3(0.81, 1.0, 1.0), smoothstep(0.41, 0.79, current * 0.7 + froth * 0.58));
}
