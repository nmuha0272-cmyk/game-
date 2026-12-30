shader_type spatial;
// Concrete that has stood in the rain since the 1960s: dark runs down the walls, damp
// patches, green low down outside, and hairline cracks. World space, so it never stretches.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D grime : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float scale = 0.35;

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 wn = normalize(world_normal);
	vec3 w = pow(abs(wn), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec2 uv_x = world_pos.zy * scale;
	vec2 uv_y = world_pos.xz * scale;
	vec2 uv_z = world_pos.xy * scale;
	vec3 col = texture(albedo_tex, uv_x).rgb * w.x + texture(albedo_tex, uv_y).rgb * w.y + texture(albedo_tex, uv_z).rgb * w.z;
	float rough = texture(rough_tex, uv_x).r * w.x + texture(rough_tex, uv_y).r * w.y + texture(rough_tex, uv_z).r * w.z;

	vec2 at = w.y > 0.5 ? world_pos.xz : (w.x > w.z ? world_pos.zy : world_pos.xy);
	vec4 g = texture(grime, at * 0.15);
	vec4 g2 = texture(grime, at * 0.61 + 0.2);
	float wall = 1.0 - smoothstep(0.4, 0.7, w.y);
	col *= 0.62 + 0.36 * g.r + 0.10 * (g2.g - 0.5);
	float run = smoothstep(0.50, 0.95, texture(grime, at * vec2(0.27, 0.07)).b) * wall;
	col = mix(col, col * vec3(0.36, 0.34, 0.29), run * 0.85);
	float damp = smoothstep(0.62, 0.95, g.g * 0.5 + g.r * 0.5);
	col *= 1.0 - 0.40 * damp;
	float low = wall * (1.0 - smoothstep(0.0, 0.5 + 0.7 * g.r, world_pos.y)) * step(-0.5, world_pos.y);
	col = mix(col, vec3(0.060, 0.075, 0.040), low * 0.7);
	float crack = smoothstep(0.014, 0.0, abs(texture(grime, at * 0.21 + 0.63).g - 0.5)) * smoothstep(0.45, 0.7, g.b);
	col *= 1.0 - 0.6 * crack;
	ALBEDO = col;
	ROUGHNESS = mix(rough, 0.45, max(run, damp) * 0.6);

	vec3 tx = texture(normal_tex, uv_x).rgb * 2.0 - 1.0;
	vec3 ty = texture(normal_tex, uv_y).rgb * 2.0 - 1.0;
	vec3 tz = texture(normal_tex, uv_z).rgb * 2.0 - 1.0;
	// Ceilings are smoother: with a lamp close by, strong bumps up there look like TV static.
	tx.xy *= 0.7;
	tz.xy *= 0.7;
	ty.xy *= wn.y < 0.0 ? 0.12 : 0.7;
	vec3 nx = vec3(tx.xy + wn.zy, abs(tx.z) * wn.x);
	vec3 ny = vec3(ty.xy + wn.xz, abs(ty.z) * wn.y);
	vec3 nz = vec3(tz.xy + wn.xy, abs(tz.z) * wn.z);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(nx.zyx * w.x + ny.xzy * w.y + nz.xyz * w.z), 0.0)).xyz);
}
