shader_type canvas_item;
render_mode unshaded;

// Animate a diagonal aperture over the original 640 × 160 strip. The image
// itself always samples whole texels so the eyes remain sharp during travel.
uniform float elapsed : hint_range(0.0, 1.3);
uniform vec4 accent : source_color;

void fragment() {
	float axis = UV.x + (UV.y - 0.5) * 0.14;
	float front = mix(-0.1, 1.1, smoothstep(0.0, 0.2, elapsed));
	float rear = mix(-0.1, 1.1, smoothstep(1.1, 1.3, elapsed));
	float aperture = min(front - axis, axis - rear);
	float drift = 0.018 * (1.0 - elapsed * 1.5);
	vec2 source = vec2(mix(0.023, 0.977, UV.x) + drift, UV.y);
	vec3 art = texture(TEXTURE, source).rgb;

	// Keep the character's silhouette bright and darken only the text side.
	float shade = 1.0 - smoothstep(0.26, 0.51, axis);
	vec3 ink = mix(vec3(0.022, 0.031, 0.074), accent.rgb, 0.07);
	art = mix(art, ink, shade * 0.91);
	float edge = min(UV.y, 1.0 - UV.y);
	float streak = fract(floor(UV.y * 160.0) * 0.618) - 0.5;
	float spark = max(0.0, 1.0 - abs(fract(UV.x + streak + elapsed * 0.76) - 0.5) * 5.0);
	float sides = smoothstep(0.03, 0.18, abs(UV.x - 0.55));
	art += accent.rgb * (0.14 + sides * spark * step(0.16, abs(streak))) * exp(-edge * 14.0);
	vec3 gilt = mix(vec3(1.0, 0.79, 0.42), vec3(1.0), spark);
	if (edge < 0.007 || abs(edge - 0.018) < 0.0018) {
		art = gilt;
	}
	art += (vec3(0.53) + accent.rgb) * exp(-abs(aperture) * 32.0);
	COLOR = vec4(art, smoothstep(-0.004, 0.0, aperture));
}
