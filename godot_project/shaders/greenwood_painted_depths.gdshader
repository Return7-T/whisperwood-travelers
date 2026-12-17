shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha, fog_disabled, shadows_disabled;

uniform sampler2D painting : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 grade : source_color = vec3(1.0);
uniform float brightness : hint_range(0.0, 2.0) = 0.84;
uniform float feather_start : hint_range(0.0, 1.0) = 0.69;
uniform float feather_end : hint_range(0.0, 1.0) = 0.99;

void fragment() {
	// Hand-painted distance on a bent mesh. Feather only the bottom overlap:
	// keep any non-zero edge inside real fog/understory, not a hard horizon.
	// Crop the scenic window at natural scale instead of compressing the
	// whole portrait of the forest under the strongly tilted battle camera.
	vec2 uv = clamp(vec2((UV.x-.5)*1.22+.5,.385+UV.y*.354),vec2(.002),vec2(.998));
	vec3 paint = texture(painting,uv).rgb;
	float leaf_edge = cos(UV.x*83.0)*.012 + sin(UV.x*57.0)*.013 + sin(UV.x*26.0)*.016;
	float footprint = 1.0-smoothstep(feather_start,feather_end,UV.y+leaf_edge);
	ALBEDO = paint*grade*brightness;
	ALPHA = footprint;
}
