shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, blend_mix;
// Draws a subtle Octopath-style luminous hero rim silhouette ONLY when the character
// is occluded behind 3D roofs, walls, or trees (reverse-Z depth comparison).

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D sprite_tex : source_color, filter_nearest;
uniform vec4 region_uv = vec4(0.0, 0.0, 1.0, 1.0); // (u0, v0, du, dv)
uniform bool flip_x = false;
uniform vec4 fill_color : source_color = vec4(0.14, 0.21, 0.29, 0.48);
uniform vec4 rim_color : source_color = vec4(1.0, 0.93, 0.74, 0.96);

void vertex() {
	// Fixed-Y billboard matching PartyController's AnimatedSprite3D orientation!
	vec3 cam_right = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	vec3 world_pos = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	world_pos += cam_right * VERTEX.x + vec3(0.0, 1.0, 0.0) * VERTEX.y;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world_pos, 1.0);
}

void fragment() {
	// Reverse-Z in Godot 4 Forward+: closer fragments have LARGER FRAGCOORD.z!
	// If scene_depth is closer than this character, the character IS occluded behind a wall/tree!
	float scene_depth = texture(depth_tex, SCREEN_UV).r;
	if (scene_depth <= FRAGCOORD.z + 0.00025) {
		discard;
	}
	vec2 cell_uv = vec2(flip_x ? (1.0 - UV.x) : UV.x, UV.y);
	vec2 uv = region_uv.xy + cell_uv * region_uv.zw;
	float a = texture(sprite_tex, uv).a;
	if (a < 0.45) {
		discard;
	}
	// Detect 2-pixel sprite outline via 4-neighbor alpha sampling for crisp glowing rim!
	vec2 px = region_uv.zw / 32.0;
	float n1 = texture(sprite_tex, uv + vec2(px.x, 0.0)).a;
	float n2 = texture(sprite_tex, uv - vec2(px.x, 0.0)).a;
	float n3 = texture(sprite_tex, uv + vec2(0.0, px.y)).a;
	float n4 = texture(sprite_tex, uv - vec2(0.0, px.y)).a;
	float is_edge = step(min(min(n1, n2), min(n3, n4)), 0.45);
	vec4 out_col = mix(fill_color, rim_color, is_edge);
	ALBEDO = out_col.rgb;
	ALPHA = out_col.a;
}
