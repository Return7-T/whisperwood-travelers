shader_type fog;

uniform vec3 mist_tint : source_color = vec3(0.73,0.82,0.92);
uniform float mist_density = 0.028;
uniform float upper_cutoff : hint_range(0.1,1.0) = 0.90;
uniform bool lamp_pool = false;

void fog() {
	vec3 rel = UVW*2.0-1.0;
	// The volume is diffuse, feathered and partly broken by slow wind. Never
	// present a textured rectangle against the town or fog straight through faces.
	float fringe = 1.0-smoothstep(0.20, 0.98, length(rel));
	float wind = 0.81 + 0.12*sin(WORLD_POSITION.x*0.55 + WORLD_POSITION.z*0.68 - TIME*0.86)
		+ 0.07*cos(WORLD_POSITION.z*1.12 + WORLD_POSITION.x*0.27 + TIME*0.57);
	float roof = 1.0-smoothstep(0.54,upper_cutoff,UVW.y);
	float cone = lamp_pool ? (0.42 + 0.58 * smoothstep(0.07,0.62,UVW.y)) : 1.0;
	DENSITY = mist_density * fringe * wind * roof * cone;
	ALBEDO = mist_tint;
}

