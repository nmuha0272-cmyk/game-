shader_type spatial;
// Thick gray paint on an iron door, chipped down to the rust, with rust water that ran down.
// World space, so doors never look the same.
uniform sampler2D grime : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 paint : source_color = vec3(0.40, 0.42, 0.42);
uniform float floor_y = 0.0;
varying vec3 place;
varying vec3 facing;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float chipped(vec2 at, float low) {
	float n = texture(grime, at * 0.55).r * 0.55 + texture(grime, at * 2.3 + 0.4).g * 0.30 + texture(grime, at * 6.1).b * 0.15;
	return smoothstep(0.655, 0.685, n + 0.17 * low);
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 right = abs(n.x) > abs(n.z) ? vec3(0.0, 0.0, -sign(n.x)) : vec3(n.z < 0.0 ? -1.0 : 1.0, 0.0, 0.0);
	vec3 up = abs(n.y) > 0.7 ? vec3(0.0, 0.0, -1.0) : vec3(0.0, 1.0, 0.0);
	vec2 at = vec2(dot(place, right), dot(place, up));
	float h = place.y - floor_y;
	float low = 1.0 - smoothstep(0.0, 0.55, h);
	vec4 g = texture(grime, at * 0.31);
	vec4 g2 = texture(grime, at * 1.9 + 0.17);
	float bare = chipped(at, low);
	float step_ = 0.004;
	vec2 slope = vec2(chipped(at + vec2(step_, 0.0), low) - bare, chipped(at + vec2(0.0, step_), low) - bare);
	float run = smoothstep(0.50, 0.85, texture(grime, at * vec2(1.1, 0.09) + 0.6).b);
	vec3 skin = paint * (0.55 + 0.6 * g.g) * (0.85 + 0.3 * g2.a);
	skin = mix(skin, vec3(0.105, 0.055, 0.030), 0.50 * run);
	skin = mix(skin, vec3(0.045, 0.038, 0.030), 0.60 * low * (0.4 + 0.8 * g2.r));
	vec3 rust = mix(vec3(0.100, 0.042, 0.021), vec3(0.036, 0.022, 0.017), g2.g);
	ALBEDO = mix(skin, rust, bare);
	ROUGHNESS = mix(0.42 + 0.25 * g2.r, 0.92, bare);
	METALLIC = 0.15 * bare;
	NORMAL = normalize((VIEW_MATRIX * vec4(n - (right * slope.x + up * slope.y) * 0.45 + (right * (g.r - 0.5) + up * (g.b - 0.5)) * 0.05, 0.0)).xyz);
}
