shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled;
uniform vec4 light_color : source_color = vec4(1.0,.64,.24,.18);
uniform float phase = .0;
uniform float falloff = 5.0;
void fragment() {
	vec2 a = UV*2.0-1.0;
	float edge = max(0.0,1.0-length(a));
	float blink = .93 + .046*sin(TIME*8.2+phase) + .027*sin(TIME*13.0+phase*2.1);
	ALBEDO = light_color.rgb;
	ALPHA = pow(edge,falloff)*light_color.a*blink;
}
