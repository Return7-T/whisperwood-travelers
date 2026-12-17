shader_type spatial;

uniform sampler2D grass : source_color, filter_nearest, repeat_enable;
uniform sampler2D trail : source_color, filter_nearest, repeat_enable;
varying vec2 ground;

void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	// Quantize the verge at the same 40 pixels per metre as the actors.
	vec2 p = floor(ground * 40.0) / 40.0;
	vec3 moss = texture(grass, p / 3.2).rgb;
	vec3 path = texture(trail, p / 3.2).rgb;
	float center = -0.85 * sin(0.34 * p.x) + 0.14 * sin(p.x * 1.4);
	float edge = abs(p.y - center) + moss.g * 1.35 + 0.12 * sin(p.x * 3.2 + p.y);
	float coverage = 1.0 - smoothstep(1.85, 2.85, edge);
	ALBEDO = mix(moss * vec3(1.1, 0.74, 0.56), path * 0.8, coverage);
	ROUGHNESS = 0.95;
}
