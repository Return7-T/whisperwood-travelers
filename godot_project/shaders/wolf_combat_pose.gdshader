shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;

// Nearest-neighbor, deforming the original pixel painting instead of replacing
// it. Combat-facing X points towards the party; the patrol source is untouched.
uniform sampler2D base_texture : source_color, filter_nearest, repeat_disable;
uniform vec2 sprite_pixels = vec2(160.0, 128.0);
uniform bool mirror_source = false;
uniform vec4 head_torso = vec4(0.0);
uniform vec4 tail_paw = vec4(0.0);
uniform float crown = 0.0;
uniform float head_joint = 0.69;
uniform float foot_line = 0.95;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0);

void fragment() {
	vec2 uv = (floor(UV * sprite_pixels) + vec2(0.5)) / sprite_pixels;
	float y = uv.y;
	float x = uv.x;
	// Keep the contact band on the same pixel row for all grounded poses.
	float ground = 1.0 - smoothstep(foot_line - 0.135, foot_line + 0.011, y);
	float head_mask = smoothstep(head_joint - 0.155, head_joint + 0.105, x)
		* (1.0 - smoothstep(foot_line - 0.28, foot_line - 0.105, y));
	float tail_mask = (1.0 - smoothstep(0.09, 0.326, x)) * ground;
	float body_mask = max(0.0, 1.0 - tail_mask - head_mask) * ground;
	float shoulder_dist = (x - head_joint + 0.135) * 5.25;
	float shoulder = exp(-shoulder_dist * shoulder_dist) * ground;
	float forepaw = smoothstep(0.52, 0.72, x) * smoothstep(foot_line - 0.36, foot_line - 0.21, y);
	vec2 shift = head_torso.xy * head_mask + head_torso.zw * body_mask
		+ tail_paw.xy * tail_mask + tail_paw.zw * forepaw;
	shift.y += crown * shoulder * clamp((y - 0.64) * 3.6, -0.88, 0.49);
	vec2 sample_uv = uv - shift / sprite_pixels;
	if (mirror_source) {
		sample_uv.x = 1.0 - sample_uv.x;
	}
	vec4 sprite = texture(base_texture, sample_uv) * COLOR;
	sprite.a *= step(0.0,sample_uv.x) * step(sample_uv.x,1.0)
		* step(0.0,sample_uv.y) * step(sample_uv.y,1.0);
	ALBEDO = mix(sprite.rgb, flash_color.rgb, flash_amount);
	ALPHA = sprite.a;
}

