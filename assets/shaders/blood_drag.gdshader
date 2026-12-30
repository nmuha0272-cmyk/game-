shader_type spatial;
// Where somebody was dragged along the floor: two smears that wander, thin out and dry up.
render_mode blend_mix, depth_draw_never;

uniform sampler2D grime : filter_linear_mipmap, repeat_enable;
uniform vec2 size = vec2(1.1, 10.4);
uniform float wander = 0.22;
uniform float shift = 0.0;

void fragment() {
	vec2 at = (UV - 0.5) * size;
	float along = UV.y;
	float n = texture(grime, vec2(at.x * 0.9, at.y * 0.12) + shift).g;   // streaks, the way it was pulled
	float n2 = texture(grime, at * 0.45 + shift * 2.0).r;
	float mid = wander * sin(along * 9.0 + shift * 5.0) + (n2 - 0.5) * 0.05;
	float left = abs(at.x - mid + 0.12) - 0.035 - 0.05 * n2;
	float right = abs(at.x - mid - 0.12) - 0.030 - 0.045 * n;
	float d = min(left, right);
	float smear = smoothstep(0.045, -0.02, d + (n - 0.5) * 0.12);
	float gaps = smoothstep(0.30, 0.52, n * 0.55 + n2 * 0.45);
	float a = smear * mix(0.35, 1.0, gaps) * smoothstep(0.0, 0.03, along) * smoothstep(1.0, 0.94, along);
	ALBEDO = mix(vec3(0.090, 0.008, 0.005), vec3(0.030, 0.001, 0.001), a * gaps);
	ROUGHNESS = mix(0.65, 0.16, a * gaps);
	ALPHA = a * 0.95;
}
