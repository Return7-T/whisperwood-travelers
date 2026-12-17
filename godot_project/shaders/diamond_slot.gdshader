shader_type canvas_item;

uniform sampler2D shield_tex : filter_nearest;
uniform vec4 bg_top : source_color = vec4(0.08, 0.17, 0.27, 0.96);
uniform vec4 bg_bot : source_color = vec4(0.03, 0.08, 0.14, 0.98);
uniform vec4 rim_outer : source_color = vec4(0.94, 0.80, 0.44, 1.0);
uniform vec4 rim_inner : source_color = vec4(0.42, 0.78, 1.0, 1.0);
uniform float is_active = 0.0;
uniform float is_broken = 0.0;
uniform float is_hero = 1.0;
uniform float guard_pulse = 0.0;
uniform float dim_factor = 1.0;

void fragment() {
	vec2 p = UV - vec2(0.5);
	float d = abs(p.x) + abs(p.y);
	float outer = mix(0.465, 0.442, is_active);
	float rim_w = mix(0.052, 0.056, is_active);
	float inner_edge = outer - rim_w;
	float accent_edge = inner_edge - 0.024;
	float well_edge = accent_edge - 0.012;

	vec4 out_col = vec4(0.0);

	// Soft golden outer halo for the active diamond or guard-boosted preview diamond.
	float halo_strength = max(is_active, guard_pulse * 0.85);
	if (halo_strength > 0.01 && d >= outer - 0.01) {
		float pulse = 0.78 + 0.22 * sin(TIME * (is_active > 0.5 ? 4.4 : 6.2));
		float halo = exp(-max(0.0, d - outer) * 34.0) * (1.0 - smoothstep(0.46, 0.505, d));
		vec3 halo_col = mix(vec3(0.52, 0.92, 1.0), vec3(1.0, 0.86, 0.42), is_active);
		out_col = vec4(halo_col * 1.18, halo * 0.82 * pulse * halo_strength);
	}

	if (d <= outer) {
		// Inside diamond body
		if (d > inner_edge) {
			// Metallic antique-gold / crimson / slate outer bevel rim.
			float bevel = clamp(0.5 - p.y * 1.55 + p.x * 0.45, 0.0, 1.0);
			vec3 rim = mix(rim_outer.rgb * 0.68, rim_outer.rgb * 1.24, bevel);
			if (is_active > 0.5) {
				float shimmer = 0.88 + 0.18 * sin(TIME * 4.5 - (p.x + p.y) * 9.0);
				rim *= shimmer;
			}
			// Crisp dark outer edge pixel
			float edge_dark = smoothstep(outer - 0.015, outer - 0.002, d);
			rim = mix(rim, vec3(0.05, 0.04, 0.03), edge_dark * 0.88);
			// Tiny diamond corner gems at the 4 cardinal tips
			float corner = max(abs(p.x), abs(p.y));
			float gem = smoothstep(outer - 0.055, outer - 0.018, corner) * (1.0 - edge_dark);
			rim = mix(rim, vec3(1.0, 0.97, 0.84), gem * (0.45 + 0.35 * is_active) * (1.0 - is_broken));
			out_col = vec4(rim, 1.0);
		} else if (d > accent_edge) {
			// Inner faction accent band (blue-gold for hero, deep red for enemy, bright gold for active)
			float glow = 0.85 + 0.15 * sin(TIME * 5.0);
			vec3 acc = rim_inner.rgb * mix(1.0, glow * 1.2, max(is_active, guard_pulse));
			out_col = vec4(acc, 1.0);
		} else if (d > well_edge) {
			// Fine dark inset recess line
			out_col = vec4(0.04, 0.05, 0.07, 1.0);
		} else {
			// Portrait or shattered broken-shield interior
			float grad_t = clamp(UV.y * 1.15 - 0.05, 0.0, 1.0);
			vec3 bg = mix(bg_top.rgb, bg_bot.rgb, grad_t);
			// Subtle radial vignette inside the diamond well
			bg *= mix(1.12, 0.72, clamp(d / well_edge, 0.0, 1.0));

			if (is_broken > 0.5) {
				// Silver-gray shattered shield emblem split along a jagged diagonal crack.
				float crack_line = p.x * 0.90 - p.y * 0.58 + 0.018 * sin(p.y * 36.0);
				float side = step(0.0, crack_line);
				vec2 split_off = (side * 2.0 - 1.0) * vec2(0.036, -0.024);
				vec2 suv = (UV - vec2(0.5) - split_off) / 0.56 + vec2(0.5);
				vec3 col = bg;
				if (suv.x >= 0.0 && suv.x <= 1.0 && suv.y >= 0.0 && suv.y <= 1.0) {
					vec4 sh = texture(shield_tex, suv);
					float lum = dot(sh.rgb, vec3(0.299, 0.587, 0.114));
					vec3 silver = mix(vec3(0.46, 0.52, 0.58), vec3(0.90, 0.95, 1.0), clamp(lum * 1.15, 0.0, 1.0));
					col = mix(col, silver, sh.a * 0.96);
				}
				// Main diagonal fracture + branch crack
				float crack_dist = abs(crack_line);
				float branch_line = abs((p.x + 0.04) * 0.52 + (p.y - 0.02) * 0.85);
				float in_shield = 1.0 - smoothstep(0.18, 0.25, d);
				float dark_crack = (1.0 - smoothstep(0.008, 0.024, crack_dist)) * in_shield;
				float bright_glint = (1.0 - smoothstep(0.002, 0.010, abs(crack_dist - 0.014))) * in_shield;
				float branch = (1.0 - smoothstep(0.005, 0.016, branch_line)) * step(0.0, p.x + 0.02) * in_shield * 0.85;
				col = mix(col, vec3(0.06, 0.08, 0.10), clamp(dark_crack + branch, 0.0, 1.0));
				col = mix(col, vec3(0.94, 0.98, 1.0), bright_glint * 0.82);
				out_col = vec4(col, 1.0);
			} else {
				float zoom = mix(0.76, 0.70, is_hero);
				vec2 y_bias = vec2(0.0, mix(-0.02, -0.04, is_hero));
				vec2 tuv = (UV - vec2(0.5)) / zoom + vec2(0.5) + y_bias;
				vec3 col = bg;
				if (tuv.x >= 0.0 && tuv.x <= 1.0 && tuv.y >= 0.0 && tuv.y <= 1.0) {
					vec4 pic = texture(TEXTURE, tuv);
					vec3 spr = mix(pic.rgb * 1.24 + vec3(0.04, 0.05, 0.04), pic.rgb, is_hero);
					col = mix(col, spr, pic.a);
				}
				// Subtle warm inner top-sheen on active portrait
				if (is_active > 0.5) {
					float sheen = (1.0 - smoothstep(0.0, well_edge, d)) * max(0.0, -p.y * 1.4);
					col += vec3(0.18, 0.14, 0.05) * sheen;
				}
				out_col = vec4(col, 1.0);
			}
		}
		out_col.rgb *= dim_factor;
	}

	COLOR = out_col;
}
