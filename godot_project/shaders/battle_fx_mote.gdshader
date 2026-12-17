shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform vec4 tint : source_color;
uniform int spell = -1;
varying float life;

void vertex() {
	life = clamp(1.0 - INSTANCE_CUSTOM.y, 0.0, 1.0);
}

void fragment() {
	vec2 p = abs(floor(UV * 10.0) / 5.0 - 0.9);
	float r = p.x + p.y;
	float shape = r;
	if (spell == 2 || spell == 5 || spell == 6) {
		shape += 2.5 * min(p.x, p.y);
	}
	if (spell == 9 || spell == 3) {
		shape = length(p);
	}
	vec3 color = mix(tint.rgb * 1.65, vec3(2.5), 1.0 - step(0.41, r));
	if (spell == 8) {
		color = mix(vec3(0.22,0.1,0.03), tint.rgb * 2.0, step(0.55, r));
	}
	ALBEDO = color;
	ALPHA = min(1.0, life * 3.0) * (1.0 - step(0.35 + life, shape));
}
