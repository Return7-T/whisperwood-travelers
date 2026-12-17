shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

// Mist moving behind a pair of gilded rings. Sample the magic field on the
// same 40 px/m grid as the surrounding sprites.
void fragment() {
	vec2 p = (floor(UV * vec2(176., 208.)) + 0.5) / vec2(88., 104.) - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float t = TIME * 0.75;
	float bend = sin(6.0 * p.x + 7.0 * p.y + t) + sin(13.0 * p.y - t);
	float mist = 0.5 + 0.5 * sin(16.0 * p.x + 3.0 * bend + 4.0 * p.y - t);
	float stream = 0.5 + 0.5 * cos(27.0 * r + 3.0 * a - 3.0 * t + bend);
	vec3 jade = vec3(0.04, 1.0, 0.69);
	vec3 sun = vec3(2.8, 1.65, 0.37);
	vec3 color = vec3(0.008, 0.047, 0.09) + jade * (0.05 + 0.13 * mist + 0.1 * stream);
	float edge = abs(r - 0.74 - 0.02 * sin(4.0 * a - t + bend));
	color += jade * (0.55 + stream * 1.4) * exp(-edge * 17.0);
	float orbit = a + t * 0.18;
	float ticks = smoothstep(0.8, 0.94, cos(32.0 * orbit));
	float ring = abs(r - 0.615);
	float gold = 1.0 - smoothstep(0.003, 0.012, min(ring, abs(r - 0.684)));
	gold += ticks * (1.0 - smoothstep(0.015, 0.03, abs(r - 0.65)));
	// Eight orbiting lozenges and a suspended star at the heart of the seal.
	vec2 q = vec2(cos(orbit), sin(orbit)) * r;
	q = abs(q);
	float mark = min(abs(q.x - 0.615) + q.y, abs(q.y - 0.615) + q.x);
	mark = min(mark, abs(q.x + q.y - 0.87) + abs(q.x - q.y));
	gold += 1.0 - smoothstep(0.039, 0.06, mark);
	p.y += 0.026 * sin(t * 2.5);
	float crystal = abs(p.x) * 1.8 + abs(p.y);
	gold += 1.0 - smoothstep(0.008, 0.025, abs(crystal - 0.29));
	color += sun * gold;
	color += jade * 2.5 * exp(-r * 8.0);
	color += vec3(2.0, 3.0, 2.5) * (1.0 - smoothstep(0.09, 0.14, crystal));
	ALBEDO = color;
	ALPHA = 1.0 - smoothstep(0.74, 1.0, r);
}
