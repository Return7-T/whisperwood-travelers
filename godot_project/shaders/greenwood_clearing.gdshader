shader_type spatial;

// One footprint plane, with a modeled shoulder at each side. All surface
// breakup is sampled in world metres (it cannot slide or repeat with camera).
uniform sampler2D leaf_litter : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D litter_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D trail_soil : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D trail_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slate : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 ground_at;

void vertex() {
	ground_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 hash21(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031,0.1030,0.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.xx+q.yz)*q.zy);
}

float noise2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f*f*(3.0-2.0*f);
	return mix(mix(hash21(i).x,hash21(i+vec2(1,0)).x,u.x),
		mix(hash21(i+vec2(0,1)).x,hash21(i+vec2(1,1)).x,u.x),u.y);
}

float floor_wear(vec2 p) {
	float broad = noise2(p * 0.61 + vec2(4.7,2.1));
	float edges = noise2(p * 2.95 + vec2(6.0,2.8));
	// Opens naturally into the fight rather than drawing a bright ring.
	float z = p.y;
	float centre = -0.68 + 1.8*sin(-0.23*(z + 1.6)) + (1.0-smoothstep(-11.3,-4.0,z))*0.52;
	float width = mix(mix(2.28,1.24,smoothstep(2.4,10.8,-z)),2.40,smoothstep(-1.4,6.6,z)*0.9);
	float path = abs(p.x-centre)-width+(broad-0.5)*1.07+(edges-0.48)*0.43;
	float scuff = max(0.0, 1.0-length((p-vec2(-.25,0.32))*vec2(.128,.288)));
	float track = 1.0-smoothstep(-.79,.61,path);
	float worn = smoothstep(.27,.79,scuff*(.65+.47*broad)+edges*.23);
	return clamp(max(track*.87,worn*.72)-noise2(p*5.0)*0.110,0.0,0.95);
}

// Faint compacted ridges and seeds in the dirt, dithered out beyond a
// few metres by analytical filtering instead of glittering when the lens moves.
float soil_grit(vec2 p, float grid) {
	vec2 at = p * grid;
	vec2 id = floor(at);
	vec2 rng = hash21(id+vec2(74.0,17.0));
	vec2 l = fract(at) - vec2(.23,.26) - rng * vec2(.56,.54);
	vec2 q = vec2(.83*l.x+.56*l.y,-.56*l.x+.83*l.y);
	float d = length(q*vec2(.81,1.32));
	float fw = clamp(length(fwidth(at))*.51,.02,.17);
	return (1.-smoothstep(.145-fw,.145+fw,d)) * smoothstep(.44,.92,rng.x);
}

void fragment() {
	vec2 p = ground_at.xz;
	float wear = floor_wear(p);
	float broad = noise2(p * 0.62 + vec2(4.7,2.1));
	float carpet = noise2(p * 1.57 + vec2(-1.0,8.4)) * 0.75 + noise2(p * 4.6)*0.25;
	float twigs = noise2(p * 6.14 + vec2(17.0,4.4));
	// De-tile the native painted soil and leaf normal maps by differing scale
	// and orientation; a third rock map only appears in small gritty patches.
	mat2 turn = mat2(vec2(.75,.661),vec2(-.661,.75));
	vec2 uv0 = p * .294 + vec2(.82,.19);
	vec2 uv1 = turn*p*.569+vec2(.33,.11);
	vec2 uv2 = vec2(-p.y,p.x)*.482 + vec2(.06,.81);
	vec3 e0 = texture(trail_soil,uv0).rgb;
	vec3 e1 = texture(trail_soil,uv1).rgb;
	vec3 e = mix(e0,e1,smoothstep(.26,.77,carpet)*.75);
	vec3 leaves = mix(texture(leaf_litter,uv1).rgb, texture(leaf_litter,uv2).rgb,.38);
	float leaf_value = dot(leaves,vec3(.299,.587,.114));
	leaves = mix(leaves,vec3(leaf_value)*vec3(1.05,.90,.76),.72);
	vec3 moss = texture(moss_texture,uv0*.9).rgb;
	vec3 rock = texture(slate,uv1*1.9).rgb;
	// Gray-sage moss over decaying warm leaves at the sheltered edges;
	// trail is more amber ochre, with compacted umber ruts alongside it.
	vec3 margin = mix(leaves*vec3(1.14,1.04,.89), moss*vec3(.87,.92,.80), smoothstep(.40,.73,carpet)*.78);
	vec3 scuffed = mix(e*vec3(1.03,.94,.80),e*vec3(.77,.75,.70),smoothstep(.24,.82,broad)*.93);
	float worn_ridge = noise2(p*vec2(1.87,.84))*.63 + noise2(p*vec2(3.4,1.5))*.37;
	scuffed *= mix(.81,1.17,smoothstep(.19,.82,worn_ridge));
	float fractured = soil_grit(p+vec2(.253,.108),5.79)*.65 +
		soil_grit(p*vec2(.81,1.03),13.4)*.42;
	scuffed *= mix(.94,1.12,noise2(p*11.7));
	scuffed = mix(scuffed,scuffed*.57+vec3(.08,.07,.058),fractured*.42);
	scuffed *= mix(.92,1.09,twigs);
	float granules = smoothstep(.65,.89,twigs*.7+carpet*.3)*(.16+.35*wear);
	vec3 earth = mix(mix(margin,scuffed,wear),rock*vec3(.95,.92,.75),granules);

	// Dark side pockets and localized window of diffuse sun. No lifted/flat
	// green fill; overlapping diagonal leaf dapples break up the brush.
	vec2 q = vec2(p.x+.53*p.y,p.y);
	float canopy = noise2(q*vec2(.64,1.11)+vec2(2.1,3.8))*.76 + noise2(q*2.05)*.24;
	float gap = exp(-dot((p-vec2(1.8,-2.9))*vec2(.132,.157),(p-vec2(1.8,-2.9))*vec2(.132,.157)));
	float dapple = smoothstep(.37,.78,canopy)*gap;
	float edge_damp = smoothstep(.49,.82,carpet);
	ALBEDO = earth * mix(vec3(.76,.77,.70),vec3(1.22,1.13,.95),.19+dapple*.66) * (1.0 - edge_damp*(1.-wear)*.17);

	vec3 n0 = texture(trail_n,uv0).rgb;
	vec3 n1 = texture(litter_n,uv1).rgb;
	// The rotated leaf layer is softer than the primary worn-soil ridges.
	n1.xy = turn*(n1.xy-.5)+.5;
	NORMAL_MAP = mix(n1,n0,wear);
	NORMAL_MAP_DEPTH = mix(.65,.93,wear);
	ROUGHNESS = mix(.95,.83,edge_damp*(1.-wear));
	SPECULAR = .055;
}
