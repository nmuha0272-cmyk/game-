shader_type canvas_item;
// One pocket in the bag (bag_menu.gd).
uniform vec2 size = vec2(136.0, 112.0);
uniform float full = 1.0;
uniform float picked = 0.0;
uniform float held = 0.0;
uniform float hover = 0.0;
uniform float closed = 0.0;  // no room here yet: sewn shut

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float box(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }

void fragment() {
	vec2 p = UV * size;
	float d = box(p - size * 0.5, size * 0.5 - 5.0, 7.0);
	float inside = 1.0 - smoothstep(-1.0, 0.5, d);
	vec2 m = UV - vec2(0.5, 0.42);
	// a dark hollow with a soft pool of light behind the thing
	float glow = exp(-dot(m * vec2(1.25, 1.5), m * vec2(1.25, 1.5)) * 7.0);
	vec3 c = mix(vec3(0.012, 0.013, 0.011), vec3(0.115, 0.112, 0.088), glow * (0.35 + 0.65 * full));
	c += vec3(0.07, 0.06, 0.04) * hover * (0.3 + glow);
	c += vec3(0.11, 0.062, 0.018) * picked * (0.25 + glow);
	c *= smoothstep(0.0, 16.0, p.y - 5.0) * 0.55 + 0.45;                  // shadow under the top lip
	c += (hash(floor(p)) - 0.5) * 0.012;
	vec2 e = min(p, size - p);
	float along = e.x < e.y ? p.y : p.x;
	float dash = step(0.3, fract(along / 9.0));
	float seam = (1.0 - smoothstep(0.6, 1.5, abs(d - 2.6))) * dash;
	vec3 thread = mix(vec3(0.42, 0.37, 0.26), vec3(0.95, 0.66, 0.25), max(picked, held * 0.55));
	float a = inside * 0.93;
	if (closed > 0.5) {
		// stitches across
		float x1 = abs((p.x - size.x * 0.5) * 0.7 - (p.y - size.y * 0.5)) / 1.22;
		float x2 = abs((p.x - size.x * 0.5) * 0.7 + (p.y - size.y * 0.5)) / 1.22;
		float near = 1.0 - smoothstep(17.0, 19.0, length(p - size * 0.5));
		c = vec3(0.03, 0.03, 0.022);
		c = mix(c, thread * 0.6, near * (1.0 - smoothstep(0.7, 1.7, min(x1, x2))));
		a = inside * 0.5;
		seam *= 0.45;
	}
	float line = (1.0 - smoothstep(0.7, 1.8, abs(d))) * picked;
	c = mix(c, vec3(0.95, 0.66, 0.25), line);
	c = mix(c, thread, seam);
	// shadow around it on the cloth
	float drop = (1.0 - smoothstep(0.0, 5.0, d)) * 0.4;
	COLOR = vec4(c, max(max(a, seam * 0.85), drop * (1.0 - inside)));
}
