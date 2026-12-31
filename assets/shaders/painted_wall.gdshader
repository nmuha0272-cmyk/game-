// Old 1950s government paint: dark green below, cream above, a thin dark
// stripe between. It has blistered and flaked off in places, water has run down
// it, and dirt has settled low. Works in world space, so every wall lines up.
shader_type spatial;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D grime : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float scale = 0.4;
uniform float worn : hint_range(0.0, 1.0) = 0.40;  // how much paint has come off
uniform float split_height = 1.1;
uniform vec3 lower_color : source_color = vec3(0.22, 0.30, 0.24);
uniform vec3 upper_color : source_color = vec3(0.48, 0.45, 0.36);
uniform vec3 stripe_color : source_color = vec3(0.10, 0.12, 0.10);
uniform float stripe_width = 0.06;
// The bottom of the wall gets grimy.
uniform float grime_height = 0.35;
uniform float floor_y = 0.0;  // how high the floor is in the level

#include "res://assets/shaders/old_brick.gdshaderinc"
varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 wn = normalize(world_normal);
	vec3 w = pow(abs(wn), vec3(4.0));
	w /= (w.x + w.y + w.z);
	vec2 uv_x = world_pos.zy * scale;
	vec2 uv_y = world_pos.xz * scale;
	vec2 uv_z = world_pos.xy * scale;
	vec3 base = texture(albedo_tex, uv_x).rgb * w.x + texture(albedo_tex, uv_y).rgb * w.y
			+ texture(albedo_tex, uv_z).rgb * w.z;
	float rough = texture(rough_tex, uv_x).r * w.x + texture(rough_tex, uv_y).r * w.y
			+ texture(rough_tex, uv_z).r * w.z;

	float h = world_pos.y - floor_y;
	vec2 at = w.x > w.z ? world_pos.zy + 3.7 : world_pos.xy;
	vec4 g = texture(grime, at * 0.17);
	vec4 g2 = texture(grime, at * 0.53 + 0.31);
	float line = h + (g2.a - 0.5) * 0.015;
	vec3 paint = line < split_height ? lower_color : upper_color;
	if (abs(line - split_height) < stripe_width * 0.5) {
		paint = stripe_color;
	}
	paint *= 0.80 + 0.32 * g.r;                                   // faded in big patches
	paint = mix(paint, paint * vec3(1.02, 0.90, 0.66), 0.5 * g.b);  // and yellowed by smoke
	// Where the paint let go: bare gray plaster, with a raised dark edge around it.
	float low_down = 1.0 - smoothstep(0.0, 1.5, h);
	float flake = g.g * 0.60 + g2.g * 0.40;
	float limit = 1.0 - worn * (0.62 + 0.38 * low_down);
	float bare = smoothstep(limit - 0.012, limit + 0.012, flake);
	float lip = smoothstep(limit - 0.045, limit, flake) - bare;
	float blister = smoothstep(limit - 0.16, limit - 0.04, flake) * (1.0 - bare);
	vec3 plaster = mix(vec3(0.30, 0.285, 0.255), vec3(0.42, 0.40, 0.36), g2.r) * (0.75 + 0.5 * g2.a);
	vec3 col = base * mix(paint * 1.6, plaster, bare);
	col *= 1.0 - 0.55 * lip;
	col *= 1.0 + 0.10 * blister;
	// Rusty water ran down from the ceiling.
	float drip = smoothstep(0.60, 0.92, texture(grime, at * vec2(0.31, 0.10)).b * (0.45 + 0.24 * clamp(h, 0.0, 3.0)));
	col = mix(col, col * vec3(0.52, 0.40, 0.27), 0.8 * drip);
	// Dirt along the floor and mold up under the ceiling.
	float dirt = 1.0 - smoothstep(0.0, grime_height + 0.45 * g.r, h);
	float mold = smoothstep(3.2 - 0.9 * g.b * g.r, 3.25, h);
	col = mix(col, col * vec3(0.34, 0.31, 0.26), dirt * 0.85);
	col = mix(col, vec3(0.035, 0.045, 0.030), mold * 0.7);
	ALBEDO = col;
	ROUGHNESS = mix(mix(h < split_height ? rough * 0.62 : rough * 0.85, 0.95, bare), 0.42, 0.6 * drip);

	vec3 tn_x = texture(normal_tex, uv_x).rgb * 2.0 - 1.0;
	vec3 tn_y = texture(normal_tex, uv_y).rgb * 2.0 - 1.0;
	vec3 tn_z = texture(normal_tex, uv_z).rgb * 2.0 - 1.0;
	vec3 nx = vec3(tn_x.xy + wn.zy, abs(tn_x.z) * wn.x);
	vec3 ny = vec3(tn_y.xy + wn.xz, abs(tn_y.z) * wn.y);
	vec3 nz = vec3(tn_z.xy + wn.xy, abs(tn_z.z) * wn.z);
	vec3 n = normalize(nx.zyx * w.x + ny.xzy * w.y + nz.xyz * w.z);
	// The flakes stand out from the wall.
	vec2 across = vec2(dFdx(flake), dFdy(flake)) * smoothstep(limit - 0.06, limit, flake) * (1.0 - smoothstep(limit, limit + 0.05, flake));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz + vec3(-across.x, across.y, 0.0) * 6.0);
	if (weather_side(world_pos, wn)) {
		vec2 slope;
		float wet = smoothstep(0.42, 0.85, texture(grime, at * vec2(0.37, 0.045)).b);
		old_brick(at, texture(grime, at * 0.10), g2, wet, 1.0 - smoothstep(0.015, 0.05, fwidth(at.x) + fwidth(at.y)), ALBEDO, ROUGHNESS, slope);
		NORMAL = normalize((VIEW_MATRIX * vec4(wn + (w.x > w.z ? vec3(0.0, slope.y, slope.x) : vec3(slope, 0.0)), 0.0)).xyz);
	}
}
