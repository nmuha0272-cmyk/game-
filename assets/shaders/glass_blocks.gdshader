shader_type spatial;
// Old glass blocks with a light behind them, for a flat quad (scripts/environment/old_doors.gd).
// Every block bends what's behind it a little. Somebody can walk past back there: `who` is where
// (meters from the middle), `there` how much you see of them.
uniform sampler2D grime : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 size = vec2(2.6, 0.9);
uniform float seed = 0.0;
uniform float glow = 1.0;
uniform float who = 0.0;
uniform float there = 0.0;
uniform float bob = 0.0;
const float BLOCK = 0.15;

float luck(vec2 p) {
	return fract(sin(dot(p + seed, vec2(127.1, 311.7))) * 43758.5453);
}

float person(vec2 p) {
	p -= vec2(who, 0.50 + bob);
	float head = length(p / vec2(0.105, 0.150)) - 1.0;
	vec2 q = p + vec2(0.0, 0.47);
	float shoulders = length(max(abs(q) - vec2(0.17, 0.12), 0.0)) / 0.13 - 1.0;
	float neck = max(abs(p.x) / 0.050, abs(p.y + 0.19) / 0.12) - 1.0;
	float d = min(min(head * 0.12, shoulders * 0.13), neck * 0.05);
	return 1.0 - smoothstep(-0.015, 0.030, d);
}

void fragment() {
	vec2 at = vec2(UV.x, 1.0 - UV.y) * size;
	vec2 cell = at / BLOCK;
	vec2 id = floor(cell);
	vec2 q = fract(cell) - 0.5;
	vec2 r = abs(q) - 0.31;
	float edge = length(max(r, 0.0)) + min(max(r.x, r.y), 0.0) - 0.11;  // a square with round corners
	float soft = fwidth(cell.x) + 0.02;
	float block = 1.0 - smoothstep(-soft, soft, edge);
	float state = luck(id);
	vec4 g = texture(grime, at * 0.45 + seed);
	vec4 g2 = texture(grime, at * 1.7 + 0.37);

	// what you see through it
	vec2 through = at - vec2(size.x * 0.5, 0.0) - q * dot(q, q) * 0.42 + (vec2(luck(id + 3.0), luck(id + 9.0)) - 0.5) * 0.045;
	float lamp = 0.30 + 0.95 * exp(-dot(through - vec2(0.35, 0.62), through - vec2(0.35, 0.62)) * 1.5);
	float seen = lamp * (0.72 + 0.5 * luck(id + 5.0)) * (0.55 + 0.75 * smoothstep(-0.42, 0.0, edge) * 0.8);
	seen *= 1.0 - 0.975 * person(through) * there;
	float dirt = smoothstep(0.35, 0.80, g.r * 0.6 + g2.g * 0.4 + 0.22 * (1.0 - UV.y) * luck(id + 1.0));
	seen *= 1.0 - 0.72 * dirt;
	// cracks, and a few that are gone or painted over
	float crack = 0.0;
	if (state < 0.16) {
		vec2 c = q - (vec2(luck(id + 2.0), luck(id + 4.0)) - 0.5) * 0.4;
		float turn = atan(c.y, c.x) / 6.2832 * 7.0 + 0.25 * sin(length(c) * 22.0);
		crack = 1.0 - smoothstep(0.02, 0.06, abs(fract(turn) - 0.5) * length(c) * 2.0);
	}
	seen = mix(seen, seen * 0.25, crack);
	float gone = step(0.94, state);
	seen *= 1.0 - 0.97 * gone;
	float paint = step(0.80, state) * (1.0 - gone);
	seen *= 1.0 - 0.80 * paint * smoothstep(0.25, 0.5, g2.r);

	vec3 frame = vec3(0.075, 0.066, 0.058) * (0.5 + 0.9 * g2.g);
	frame = mix(frame, vec3(0.085, 0.036, 0.016), smoothstep(0.5, 0.75, g.b));
	vec3 warm = mix(vec3(1.0, 0.20, 0.022), vec3(1.0, 0.37, 0.075), clamp(seen, 0.0, 1.0));
	ALBEDO = mix(frame, vec3(0.05, 0.042, 0.034) * (1.0 - gone), block);
	EMISSION = warm * seen * block * glow * 0.80 + warm * (1.0 - block) * 0.030 * glow;
	ROUGHNESS = mix(0.75, 0.16 + 0.5 * dirt, block * (1.0 - gone));
	SPECULAR = 0.5 * (1.0 - gone * block);
	vec2 slope = normalize(q + 0.0001) * smoothstep(-0.16, 0.0, edge) * block * 0.7;
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(normalize(vec3(slope, 1.0)), 0.0)).xyz);
}
