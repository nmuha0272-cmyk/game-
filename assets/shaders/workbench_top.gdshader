shader_type canvas_item;
// The workbench seen from above (workbench_menu.gd): five worn planks, screws, and the lamp.
uniform sampler2D planks : source_color, repeat_enable, filter_linear_mipmap;
uniform vec2 size = vec2(1100.0, 626.0);

float hash(float n) { return fract(sin(n * 127.1) * 43758.5); }

void fragment() {
	vec2 p = UV * size;
	float wide = size.y / 5.0;
	float k = floor(p.y / wide);
	float y = mod(p.y, wide);
	vec3 c = texture(planks, vec2(p.x / 900.0 + hash(k) * 3.0, p.y / 470.0 + hash(k + 9.0))).rgb;
	c *= vec3(0.66, 0.60, 0.56) * (0.84 + 0.28 * hash(k + 4.0));
	// the gaps between the planks, with a lighter worn edge
	float gap = min(y, wide - y);
	c *= mix(0.12, 1.0, smoothstep(0.8, 3.2, gap));
	c *= 1.0 + 0.22 * (1.0 - smoothstep(3.0, 8.0, gap));
	// screw heads at both ends
	vec2 s = vec2(min(p.x, size.x - p.x) - 17.0, y - wide * 0.5);
	float r = length(s);
	vec3 head = vec3(0.20, 0.19, 0.18) * (1.15 - 0.05 * (s.x + s.y));
	float turn = hash(k + 2.0) * 3.14;
	head *= mix(0.25, 1.0, smoothstep(0.9, 1.7, abs(s.x * sin(turn) + s.y * cos(turn))));
	c = mix(c * mix(0.45, 1.0, smoothstep(6.5, 10.0, r)), head, 1.0 - smoothstep(6.0, 7.0, r));
	// the lamp: a warm pool in the middle, dark corners
	vec2 away = (UV - vec2(0.5, 0.42)) * vec2(size.x / size.y, 1.0);
	c *= vec3(1.0, 0.90, 0.74) * (0.30 + 1.15 * exp(-dot(away, away) * 1.7));
	vec2 edge = min(p, size - p);
	c *= mix(0.35, 1.0, smoothstep(0.0, 5.0, min(edge.x, edge.y)));
	COLOR = vec4(c, COLOR.a);
}
