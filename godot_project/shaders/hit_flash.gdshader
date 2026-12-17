shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;

// Sprite3D material_override. For an AtlasTexture, bind its full atlas here.
uniform sampler2D base_texture : source_color, filter_nearest, repeat_disable;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0);

void fragment() {
	vec4 sprite = texture(base_texture, UV) * COLOR;
	ALBEDO = mix(sprite.rgb, flash_color.rgb, flash_amount);
	ALPHA = sprite.a;
}
