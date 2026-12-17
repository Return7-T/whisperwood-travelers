shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform vec4 tint : source_color;
uniform float progress : hint_range(0, 1) = 0.0;
uniform int level = 0;

void fragment() {
	// One-shot seals expand on impact. Boost seals orbit while selecting BP.
	bool boost = level > 0;
	float t = boost ? TIME * 0.9 : progress;
	vec2 p = (floor(UV * 128.0) - 63.5) / 64.0;
	float r = length(p) / (boost ? 0.94 : 0.5 + 0.5 * smoothstep(0.0, 0.65, t));
	float a = atan(p.y, p.x);
	float pulse = 0.75 + 0.25 * sin(t * 6.0);
	float turns = boost ? 3.0 + 3.0 * float(level) : 8.0;
	float mark = abs(fract((a + t) * turns / TAU) - 0.5);
	float diamond = abs(r - 0.8) + mark * 0.37;
	float edges = min(abs(r - 0.68), abs(r - 0.92));
	float line = min(edges, abs(diamond - 0.104));
	float glyph = 1.0 - smoothstep(0.009, 0.026, line);
	glyph += (1.0 - smoothstep(0.0, 0.04, diamond)) * 1.5;
	float star = abs(r - 0.53 + 0.16 * cos(6.0 * a - t * 5.0));
	glyph += 0.66 * (1.0 - smoothstep(0.008, 0.026, star));
	vec3 color = (tint.rgb * 1.5 + vec3(0.56, 0.45, 0.26)) * glyph;
	color += tint.rgb * (0.4 * exp(-12.0 * line) + 0.9 * exp(-r * 2.8));
	ALBEDO = color;
	ALPHA = (1.0 - smoothstep(0.93, 1.0, r)) * (boost ? pulse : 1.0 - smoothstep(0.44, 1.0, t));
}
