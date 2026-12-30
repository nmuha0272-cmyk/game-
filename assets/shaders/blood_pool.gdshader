shader_type spatial;
// A pool of blood on a flat floor: uneven edges, thin and dried at the rim, wet in the middle.
render_mode blend_mix, depth_draw_never;

uniform sampler2D grime : filter_linear_mipmap, repeat_enable;
uniform float size = 1.0;
uniform float shift = 0.0;
uniform float dry = 0.0;  // how rough it is in the middle

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float n = texture(grime, p * 0.21 * size + shift).r * 0.6 + texture(grime, p * 0.55 * size + shift * 1.7).g * 0.4;
	float edge = 1.0 - length(p) + (n - 0.5) * 1.5 - 0.28;
	float in_it = smoothstep(0.0, 0.025, edge);
	float deep = smoothstep(0.02, 0.28, edge);
	ALBEDO = mix(vec3(0.085, 0.006, 0.004), vec3(0.030, 0.001, 0.001), deep);
	ROUGHNESS = min(1.0, mix(0.55 + 0.9 * dry, 0.05 + 2.1 * dry, deep));
	SPECULAR = 0.6 * (1.0 - min(1.0, dry * 2.0));
	ALPHA = in_it * mix(0.75, 0.98, deep) * smoothstep(1.0, 0.93, length(p));
}
