shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

// Evaluate practical light in the vertex pass, not for each translucent pixel.
uniform vec3 rim_tint : source_color = vec3(0.73, 0.84, 0.96);
uniform float density_alpha = 0.52;
uniform float fleck_softness = 0.26;
uniform int practical_count = 0;
uniform vec4 practical_positions[8];
uniform vec4 practical_tints[8];
varying vec3 lit_snow;
varying float pool;


void vertex() {
	vec4 center = MODEL_MATRIX[3];
	vec3 right = INV_VIEW_MATRIX[0].xyz * length(MODEL_MATRIX[0].xyz);
	vec3 up = INV_VIEW_MATRIX[1].xyz * length(MODEL_MATRIX[1].xyz);
	vec3 forward = INV_VIEW_MATRIX[2].xyz * length(MODEL_MATRIX[2].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right,0.0),vec4(up,0.0),vec4(forward,0.0),center);
	float sum = 0.0;
	vec3 amber = vec3(0.0);
	for (int i = 0; i < practical_count; ++i) {
		vec3 ray = center.xyz - practical_positions[i].xyz;
		float radius = practical_positions[i].w;
		float f = length(ray*vec3(1.0, 0.82, 1.0)) / radius;
		float shade = 1.0-smoothstep(0.40,0.95, f);
		float under_eaves = 1.0-smoothstep(0.65, 3.8, ray.y);
		float weight = shade*shade * under_eaves * practical_tints[i].a;
		sum += weight;
		amber += practical_tints[i].rgb * weight;
	}
	pool = clamp(sum,0.0,0.86);
	lit_snow = mix(rim_tint, amber / max(sum,0.0001), pool);
}


void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	float tilt = 0.52*q.x + 0.85*q.y;
	q.x = 0.85*q.x - 0.52*q.y;
	q.y = tilt;
	float r = length(q*vec2(1.16,0.84));
	float edge = 1.0-smoothstep(fleck_softness, 0.99, r);
	float sheen = (1.0-smoothstep(0.0,0.72,r))*0.12;
	ALBEDO = lit_snow*(1.0 + sheen + pool*0.22);
	ALPHA = edge * COLOR.a * (density_alpha + pool*0.22);
}

