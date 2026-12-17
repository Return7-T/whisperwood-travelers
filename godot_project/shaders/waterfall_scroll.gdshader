shader_type spatial;
render_mode cull_disabled;

uniform sampler2D base_texture : source_color, filter_nearest, repeat_enable;
uniform vec2 uv_scale = vec2(1.0);
uniform float speed : hint_range(0.0, 3.0) = 0.62;

void fragment() {
	vec2 uv = UV * uv_scale;
	vec3 bed = texture(base_texture, uv).rgb;
	// Keep the mossy rocks in tex_waterfall_foam fixed. Scroll only the whitewater.
	float water = smoothstep(0.0, 0.07, bed.b * 1.25 - bed.r);
	vec2 flow_uv = uv - vec2(0.0, TIME * speed);
	float foam = smoothstep(0.025, 0.75, texture(base_texture, flow_uv).b);
	vec3 current = mix(vec3(0.015, 0.15, 0.15), vec3(0.83, 1.0, 1.0), foam);
	ALBEDO = mix(bed, current, water * 0.48);
	ROUGHNESS = mix(0.95, 0.36, water);
	EMISSION = current * (0.16 * water * foam);
}
