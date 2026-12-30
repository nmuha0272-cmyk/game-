shader_type spatial;
render_mode cull_disabled;
// Short, wet, greasy fur: hairs along the body, darker on the back, clumped together.
uniform vec3 color : source_color = vec3(0.09, 0.07, 0.055);
varying vec3 spot;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	spot = VERTEX;
}

void fragment() {
	float around = atan(spot.x, spot.y - 0.02) * 9.0;
	float hair = noise(vec2(around * 6.0 + noise(vec2(around, spot.z * 60.0)) * 3.0, spot.z * 110.0));
	float clump = noise(vec2(around * 1.3, spot.z * 45.0));
	vec3 fur = color * (0.45 + 1.1 * hair * hair + 0.5 * clump);
	fur = mix(fur, fur * 1.5 + 0.012, smoothstep(0.035, 0.012, spot.y));  // paler belly
	ALBEDO = fur;
	ROUGHNESS = 0.55 + 0.35 * hair;
	SPECULAR = 0.35;
	NORMAL = normalize(NORMAL + vec3(dFdx(hair), dFdy(hair), 0.0) * 1.6 + vec3(hair - 0.5, clump - 0.5, 0.0) * 0.35);
}
