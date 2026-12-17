shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

// Crisp pixel-art translucent cyan/gold dash afterimage silhouette.
uniform sampler2D base_texture : source_color, filter_nearest, repeat_disable;
uniform vec4 tint : source_color = vec4(0.32, 0.94, 1.0, 1.0);
uniform float opacity : hint_range(0.0, 1.0) = 0.65;

void fragment() {
	vec4 sprite = texture(base_texture, UV);
	if (sprite.a < 0.1) { discard; }
	float lum = dot(sprite.rgb, vec3(0.3, 0.59, 0.11));
	vec3 glow = mix(tint.rgb * (0.65 + 0.55 * lum), tint.rgb * 1.45, 0.52);
	ALBEDO = mix(sprite.rgb, glow, 0.78);
	ALPHA = sprite.a * opacity;
}
