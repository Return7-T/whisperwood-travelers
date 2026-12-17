shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D coat : source_color, filter_nearest, repeat_disable;
uniform vec2 sheet_px=vec2(160.0,128.0);
uniform vec4 leg_bounds[4];
uniform vec4 leg_toes[4];
uniform vec4 leg_pose[4];
uniform bool snow_coat=false;
uniform bool walking=false;

vec4 texel_at(vec2 px) {
	vec2 q = (floor(px) + vec2(0.5)) / sheet_px;
	if (any(lessThan(q,vec2(0.0))) || any(greaterThanEqual(q,vec2(1.0)))) {
		return vec4(0.0);
	}
	return texture(coat,q);
}

bool within_leg(vec2 p, vec4 hip, vec4 toe) {
	float u = (p.y-hip.z) / (hip.w-hip.z);
	if (u < 0.0 || u >= 1.0) {
		return false;
	}
	vec2 edges=mix(hip.xy,toe.xy,smoothstep(0.01,0.91,u));
	return p.x >= edges.x && p.x < edges.y;
}

vec4 moving_leg(vec2 p, vec4 hip, vec4 toes, vec2 offset) {
	// Inverse skeletal warp: nothing moves above the hip, and only a swing
	// shortens the leg vertically. A planted toe remains on its authored Y.
	float length_px=hip.w-hip.z;
	float u=(p.y-hip.z)/max(2.0,length_px-offset.y);
	if (u < 0.0 || u >= 1.0) {
		return vec4(0.0);
	}
	vec2 source=vec2(p.x-offset.x*smoothstep(0.02,0.89,u), hip.z+u*length_px);
	return within_leg(source,hip,toes) ? texel_at(source) : vec4(0.0);
}

vec4 overlay(vec4 under, vec4 over) {
	float a=over.a+under.a*(1.0-over.a);
	vec3 color=(over.rgb*over.a+under.rgb*under.a*(1.0-over.a))/max(a,0.001);
	return vec4(color,a);
}

void fragment() {
	vec2 px=floor(UV*sheet_px)+vec2(0.5);
	vec4 base=texel_at(px);
	vec4 face=base;
	if (walking) {
		for (int i = 0; i < 4; i++) {
			// Each painted paw belongs to a single limb. Do not synthesize an
			// extra rear leg from the near leg or leave the old paw behind.
			if (within_leg(px,leg_bounds[i],leg_toes[i])) {
				base=vec4(0.0);
			}
		}
		vec4 feet=vec4(0.0);
		for (int i = 0; i < 4; i++) {
			vec4 foot=moving_leg(px,leg_bounds[i],leg_toes[i],leg_pose[i].xy);
			if (i <= 1) {
				foot.rgb*=snow_coat ? vec3(0.76,0.81,0.86) : vec3(0.87,0.90,0.92);
			}
			feet=overlay(feet,foot);
		}
		face=overlay(feet,base);
	}
	ALBEDO=face.rgb;
	ALPHA=face.a;
	ALPHA_SCISSOR_THRESHOLD=0.46;
}
