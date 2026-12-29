shader_type spatial;
render_mode unshaded;
// An old TV's screen: dark glass when it's off, snow when it's on. `shape` lets a
// tall thin figure stand in the snow for a moment.
uniform float on = 0.0;
uniform float shape = 0.0;
uniform vec4 screen = vec4(0.12, 0.76, 0.35, 0.97); // where the glass is in the picture (x0, y0, x1, y1)

float rand(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = clamp((UV - screen.xy) / (screen.zw - screen.xy), 0.0, 1.0);
	float frame = floor(TIME * 24.0);
	float snow = rand(floor(uv * vec2(150.0, 110.0)) + mod(frame, 97.0));
	snow = snow * 0.75 + 0.25 * rand(vec2(floor(uv.y * 110.0), mod(frame, 89.0)));
	float roll = smoothstep(0.12, 0.0, abs(fract(uv.y + TIME * 0.17) - 0.5));
	snow = snow * (0.7 + 0.5 * roll) * (0.85 + 0.15 * sin(uv.y * 340.0));
	// Head, narrow shoulders, arms that hang too low.
	vec2 p = vec2((uv.x - 0.5) * 1.35, 1.0 - uv.y); // (the picture is stored upside down)
	float body = smoothstep(0.045, 0.03, length((p - vec2(0.012, 0.24)) * vec2(1.0, 0.7)));
	body = max(body, smoothstep(0.075, 0.06, abs(p.x)) * smoothstep(0.31, 0.34, p.y));
	body = max(body, smoothstep(0.02, 0.012, abs(abs(p.x) - 0.115)) * smoothstep(0.34, 0.37, p.y) * smoothstep(0.93, 0.9, p.y));
	snow *= 1.0 - 0.8 * body * shape;
	float edge = smoothstep(0.0, 0.08, uv.x) * smoothstep(1.0, 0.92, uv.x) * smoothstep(0.0, 0.08, uv.y) * smoothstep(1.0, 0.92, uv.y);
	ALBEDO = mix(vec3(0.006, 0.009, 0.008), vec3(0.75, 0.86, 1.0) * snow * edge * 1.3, on);
}
