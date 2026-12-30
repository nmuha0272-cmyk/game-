shader_type spatial;
render_mode cull_disabled;
// Moss, needles and dirt creeping out over the edge of an old road.
// UV.x: how far onto the road (0 at its edge, 1 as far as it ever gets). UV.y: along the road.
uniform sampler2D dirt : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float side = 0.0;
varying vec2 spot;

void vertex() {
	spot = UV2;
}

void fragment() {
	float slow = texture(noise, vec2(side, UV.y)).r;
	float fast = texture(noise, vec2(UV.x * 0.35 + side, UV.y * 5.0)).r;
	float tiny = texture(noise, vec2(UV.x * 1.7 - side, UV.y * 21.0)).r;
	float reach = 0.18 + slow * 0.75 + (fast - 0.5) * 0.65 + (tiny - 0.5) * 0.8;
	vec3 ground = texture(dirt, spot).rgb;
	ALBEDO = mix(ground * vec3(0.24, 0.28, 0.18), vec3(0.012, 0.019, 0.007), 0.35 + 0.35 * tiny);
	// always lit from above, whichever way round the strip was built
	vec3 bumps = texture(dirt_n, spot).rgb * 2.0 - 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(bumps.x * 0.6, 1.0, bumps.y * 0.6, 0.0)).xyz);
	ROUGHNESS = 0.9;
	SPECULAR = 0.12;
	ALPHA = step(UV.x, reach);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
