shader_type spatial;
// The station's checkered lino: every tile is worn differently, some have cracked or
// come off, dirt sits in the corners and joints, and water stands in the low spots.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D under_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grime : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float scale = 0.45;
uniform float missing : hint_range(0.0, 1.0) = 0.09;
uniform float wetness : hint_range(0.0, 1.0) = 0.30;

varying vec3 world_pos;

float rand(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 45758.5453);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = world_pos.xz;
	vec2 uv = at * scale;
	vec2 tile = floor(uv * 4.0);
	vec2 in_tile = fract(uv * 4.0);
	float edge = min(min(in_tile.x, 1.0 - in_tile.x), min(in_tile.y, 1.0 - in_tile.y));
	float luck = rand(tile);
	vec4 g = texture(grime, at * 0.11);
	vec4 g2 = texture(grime, at * 0.47);
	vec3 col = texture(albedo_tex, uv).rgb;
	col *= 0.72 + 0.42 * rand(tile + 7.0);
	col = mix(col, col * vec3(1.0, 0.86, 0.62), 0.6 * rand(tile + 3.0) * g.r);
	float rough = texture(rough_tex, uv).r * 0.7;

	// Tiles that are gone (more of them where it's damp): old glue on concrete.
	float gone = step(1.0 - missing * (0.4 + 1.6 * g.r), luck);
	// Broken ones have lost a corner.
	float broken = step(0.80, rand(tile + 11.0)) * smoothstep(0.02, -0.02, dot(in_tile - 0.5, normalize(vec2(rand(tile + 1.0) - 0.5, rand(tile + 2.0) - 0.5))) + 0.28 + 0.10 * (g2.g - 0.5));
	gone = max(gone, broken);
	vec3 under = texture(under_tex, at * 0.5).rgb * (0.62 + 0.4 * g2.g);
	under = mix(under, vec3(0.055, 0.042, 0.030), smoothstep(0.5, 0.85, texture(grime, at * 0.9).g) * 0.7);
	col = mix(col, under, gone);
	rough = mix(rough, 0.92, gone);
	// Hairline cracks and black joints.
	float crack = smoothstep(0.018, 0.0, abs(texture(grime, at * 0.29 + 0.5).g - 0.5)) * step(0.62, rand(tile + 5.0));
	float joint = smoothstep(0.022, 0.006, edge);
	col *= 1.0 - 0.6 * joint * (1.0 - gone) - 0.55 * crack * (1.0 - gone);
	// Years of dirt, thicker along the joints.
	float dirt = clamp(smoothstep(0.35, 0.95, g2.g * 0.55 + g.g * 0.45) + 0.35 * smoothstep(0.12, 0.0, edge), 0.0, 1.0);
	col = mix(col, vec3(0.075, 0.064, 0.048), dirt * 0.62);
	rough = mix(rough, 0.9, dirt * 0.7);
	// Damp, then standing water.
	float level = g.r * 0.8 + g2.r * 0.2;
	float damp = smoothstep(0.86 - wetness, 1.02 - wetness, level);
	float pool = smoothstep(1.0 - wetness * 0.62, 1.03 - wetness * 0.62, level);
	col *= 1.0 - 0.40 * damp - 0.25 * pool;
	rough = mix(mix(rough, 0.30, damp * 0.8), 0.035, pool);

	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = 0.5;
	vec3 bump = texture(normal_tex, uv).rgb * 2.0 - 1.0;
	bump.xy += vec2(rand(tile + 20.0) - 0.5, rand(tile + 21.0) - 0.5) * 0.05;  // no tile lies perfectly flat
	bump.xy *= 1.0 - 0.95 * pool;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(bump.x, 1.0, bump.y)), 0.0)).xyz);
}
