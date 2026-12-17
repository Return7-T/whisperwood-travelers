shader_type canvas_item;
render_mode unshaded;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec4 curtain_color : source_color = vec4(0.016, 0.028, 0.05, 1.0);
uniform vec4 edge_color : source_color = vec4(0.98, 0.76, 0.36, 1.0);

void fragment() {
	// Overscan keeps the blade and its trailing hairline offscreen at both ends.
	float cut = mix(-0.08, 1.08, progress) - dot(UV, vec2(0.41, 0.59));
	float distance_to_edge = abs(cut);
	float cover = smoothstep(-0.002, 0.002, cut);
	float blade = 1.0 - smoothstep(0.0008, 0.0024, distance_to_edge);
	float glow = 1.0 - smoothstep(0.0, 0.045, distance_to_edge);
	float trail = 1.0 - smoothstep(0.0, 0.0015, abs(cut - 0.019));
	vec3 ink = mix(curtain_color.rgb, edge_color.rgb, 0.68 * glow * glow + 0.4 * trail);
	COLOR = vec4(mix(ink, vec3(1.0), blade), max(cover, glow));
}
