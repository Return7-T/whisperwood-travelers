shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;

uniform int shape = 0;
uniform float opacity = 0.0;
uniform float progress = 0.0;
uniform vec3 tint : source_color = vec3(0.34,0.78,0.95);

void fragment() {
	vec2 p = UV - vec2(0.5);
	float stroke = 0.0;
	if (shape == 0) {
		float cap = smoothstep(0.0,0.14,UV.y) * (1.0 - smoothstep(0.87,1.0,UV.y));
		// Angular cracks remain narrow; the projection never covers a hero.
		float jog = 0.15 * sin(UV.y*31.0) + 0.07*sin(UV.y*57.0+5.2);
		float line = 1.0-smoothstep(0.018,0.062,abs(p.x-jog));
		float edges = 1.0-smoothstep(0.025,0.070,abs(abs(p.x)-0.407));
		float gathered = smoothstep(progress-0.25,progress,UV.y);
		stroke = cap*(edges*0.28 + line*(0.42+0.34*gathered));
	} else {
		float radius = length(p);
		float ring_at = mix(0.09,0.455,progress);
		float outer = 1.0-smoothstep(0.014,0.040,abs(radius-ring_at));
		float inner = 1.0-smoothstep(0.009,0.025,abs(radius-ring_at+0.071));
		float dashes = smoothstep(-0.52,0.47,sin(atan(p.y,p.x)*12.0 + TIME*1.65));
		stroke = outer*0.80 + inner*0.34*dashes;
	}
	ALBEDO = tint;
	ALPHA = opacity*stroke;
}

