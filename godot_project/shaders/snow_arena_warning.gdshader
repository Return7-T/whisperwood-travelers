shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform float strength = 0.0;
void fragment() {
	vec2 p = UV - vec2(0.5);
	float r = length(p);
	float theta = atan(p.y,p.x);
	float segmented = smoothstep(-0.15,0.62,sin(theta*11.0 + TIME*2.45));
	float sweep = 1.0 - smoothstep(0.0,0.022,abs(r - 0.38 + 0.038*sin(TIME*2.5)));
	float outer = (1.0 - smoothstep(0.0,0.009,abs(r-0.44))) * segmented;
	float inside = smoothstep(0.084,0.40,r) * (1.0-smoothstep(0.41,0.47,r));
	ALBEDO = vec3(0.41,0.78,0.98);
	ALPHA = clamp((sweep*0.41 + outer*0.69 + inside*0.11) * strength,0.0,0.92);
}

