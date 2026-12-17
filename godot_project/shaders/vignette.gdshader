shader_type canvas_item;
render_mode unshaded;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	COLOR = vec4(0.032, 0.043, 0.04, 0.58 * smoothstep(0.37, 1.92, dot(p, p)));
}
