shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, specular_schlick_ggx;
// The car's windows in the rain: beads of water, and drops that let go and run.
// On the windshield the wipers sweep them away and they come back behind them.
uniform vec4 tint : source_color = vec4(0.03, 0.035, 0.04, 0.24);
uniform float wet = 1.0;
uniform float speed = 1.0;            // the wind while driving pushes the drops up the windshield
uniform float wiper_phase = 0.0;      // the same number the wipers use
uniform bool wiping = true;
uniform vec4 pivots = vec4(0.558, 1.19, 0.075, 1.19); // where the two wipers turn: x, y, x, y
uniform float lay = 2.05;             // meters along the glass for each meter up (it leans back)
uniform float wiper_length = 0.66;
uniform float sweep = 1.65;           // radians
varying vec3 spot;
varying vec3 facing;

float r1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec2 r2(vec2 p) { return vec2(r1(p), r1(p + 17.3)); }

void vertex() { spot = VERTEX; facing = NORMAL; }

// Beads sitting on the glass. xy: which way the water leans, z: how much water.
vec3 beads(vec2 p, float size, float grow, float seed) {
	vec2 cell = floor(p / size);
	vec2 at = fract(p / size) - 0.5;
	float who = r1(cell + seed);
	if (who < 0.52) return vec3(0.0);  // leave gaps: real drops are never even
	float life = fract(TIME * (0.10 + 0.12 * who) + who * 9.0);
	vec2 off = (r2(cell + seed * 3.0) - 0.5) * 0.7;
	float big = 0.33 * (0.25 + 0.75 * r1(cell + seed * 5.0)) * smoothstep(0.0, 0.25, life) * (1.0 - smoothstep(0.85, 1.0, life)) * grow;
	vec2 d = at - off;
	float inside = 1.0 - smoothstep(big * 0.7, big + 0.001, length(d));
	return vec3(d / max(big, 0.02) * inside, inside);
}

// A drop running along the glass with a thin trail behind it.
vec3 runners(vec2 p, float dir, float grow) {
	vec2 size = vec2(0.045, 0.42);
	float column = floor(p.x / size.x);
	float pace = 0.10 + 0.22 * r1(vec2(column, 4.0));
	p.y -= dir * TIME * pace * mix(1.0, 2.2, r1(vec2(column, 9.0)));
	vec2 cell = vec2(column, floor(p.y / size.y));
	if (r1(cell) < 0.45) return vec3(0.0);
	float wiggle = sin(p.y * 38.0 + r1(cell) * 40.0) * 0.12;
	vec2 at = vec2(fract(p.x / size.x) - 0.5 + wiggle, fract(p.y / size.y));
	float head = dir > 0.0 ? 0.85 : 0.15;
	vec2 d = vec2(at.x * size.x, (at.y - head) * size.y) / 0.0065;
	float drop = 1.0 - smoothstep(0.75, 1.0, length(d * vec2(1.0, 0.75)));
	float behind = dir > 0.0 ? head - at.y : at.y - head;
	float trail = (1.0 - smoothstep(0.035, 0.07, abs(at.x))) * step(0.0, behind) * (1.0 - smoothstep(0.0, 0.7, behind)) * 0.45;
	return vec3(d * drop + vec2(at.x * 8.0 * trail, 0.0), max(drop, trail)) * grow;
}

// How long ago a wiper passed here (0 = just now, 1 = never / a whole sweep ago).
float since_wiped(vec2 q, vec2 pivot) {
	vec2 d = q - pivot;
	float len = length(d);
	float angle = atan(d.y, -d.x);
	if (len > wiper_length || len < 0.10 || angle < 0.0 || angle > sweep) return 1.0;
	// wiper angle = (sin(phase) * 0.5 + 0.5) * sweep, solved for the phase
	float a = asin(clamp(angle / sweep * 2.0 - 1.0, -1.0, 1.0));
	float s1 = mod(wiper_phase - a, TAU);
	float s2 = mod(wiper_phase - (PI - a), TAU);
	return min(s1, s2) / TAU;
}

void fragment() {
	bool front = abs(facing.z) > 0.3 && spot.z > 0.1;  // (some files have the glass inside out)
	// Flatten the glass: along the car for the side windows, across for front and back.
	vec2 p = abs(facing.x) > 0.6 ? vec2(spot.z, spot.y) : vec2(spot.x, spot.y * lay);
	float grow = 1.0;
	if (front && wiping) {
		float ago = min(since_wiped(vec2(spot.x, (spot.y - pivots.y) * lay), vec2(pivots.x, 0.0)),
				since_wiped(vec2(spot.x, (spot.y - pivots.w) * lay), vec2(pivots.z, 0.0)));
		grow = smoothstep(0.03, 0.85, ago);
	}
	float dir = front ? speed * 2.0 - 1.0 : -1.0;
	dir = dir > 0.0 ? 1.0 : -1.0;
	vec3 water = beads(p, 0.018, grow, 1.0) + beads(p + 0.31, 0.034, grow, 2.0) * 1.2 + beads(p + 0.7, 0.009, grow, 3.0) * 0.8;
	water += runners(p, dir, smoothstep(0.2, 0.8, grow)) * 1.3;
	water *= wet;
	float amount = clamp(water.z, 0.0, 1.0);
	vec2 lean = clamp(water.xy, -1.0, 1.0);
	NORMAL = normalize(NORMAL + (TANGENT * lean.x + BINORMAL * lean.y) * 0.9 * amount);
	// Each bead shows the view upside down: bright below (the lit road), dark above.
	float shine = smoothstep(0.1, 0.9, -lean.y) * amount;
	ALBEDO = mix(tint.rgb, vec3(0.10, 0.115, 0.13), amount);
	EMISSION = vec3(0.35, 0.40, 0.46) * shine * 0.15;
	ROUGHNESS = 0.04;
	SPECULAR = 0.6;
	ALPHA = clamp(tint.a + amount * 0.26 + shine * 0.25, 0.0, 0.85);
}
