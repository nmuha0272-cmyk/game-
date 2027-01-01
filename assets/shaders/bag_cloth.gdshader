shader_type canvas_item;
// The inside of an old army bag (bag_menu.gd): canvas, a leather strap, stitches, and the
// light of your torch, which follows the mouse a little.
uniform sampler2D cloth : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D leather : source_color, repeat_enable, filter_linear_mipmap;
uniform vec2 size = vec2(1120.0, 600.0);
uniform vec2 torch = vec2(0.4, 0.4);
uniform float strap_y = 236.0;
uniform float strap_to = 760.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
// dashes along a line: `along` runs with it, `off` is how far away from it
float stitch(float along, float off) {
	return (1.0 - smoothstep(0.8, 1.7, abs(off))) * smoothstep(0.28, 0.36, abs(fract(along / 13.0) - 0.5) * -1.0 + 0.66);
}

void fragment() {
	vec2 p = UV * size;
	vec2 edge2 = min(p, size - p);
	float edge = min(edge2.x, edge2.y);
	// rough, worn outline
	float ragged = edge + (noise(p * 0.09) - 0.5) * 5.0 + (noise(p * 0.5) - 0.5) * 2.0;
	float weave = dot(texture(cloth, p / 420.0).rgb, vec3(0.33));
	vec3 c = mix(vec3(0.085, 0.092, 0.064), vec3(0.33, 0.325, 0.22), smoothstep(0.05, 0.75, weave));
	c *= 0.86 + 0.14 * sin(p.x * 1.9) * sin(p.y * 1.9);
	c *= mix(0.62, 1.1, noise(p * 0.008 + 3.0));                         // faded and dirty
	float damp = smoothstep(0.6, 0.78, noise(p * 0.0065 + 11.0));
	c *= mix(vec3(1.0), vec3(0.5, 0.42, 0.36), damp);
	// leather edge all around, with a seam
	float rim = 1.0 - smoothstep(13.0, 14.5, edge);
	vec3 hide = texture(leather, p / 380.0).rgb * vec3(0.5, 0.42, 0.36);
	c = mix(c * smoothstep(8.0, 34.0, edge), hide, rim);
	float along = edge2.x < edge2.y ? p.y : p.x;
	c = mix(c, vec3(0.5, 0.43, 0.3), 0.75 * stitch(along, edge - 19.0));
	// the strap between what is in your hands and the bag
	if (p.x > 14.0 && p.x < strap_to) {
		float d = abs(p.y - strap_y);
		c *= 1.0 - 0.6 * (1.0 - smoothstep(13.0, 24.0, d));
		float on = 1.0 - smoothstep(13.0, 14.0, d);
		c = mix(c, hide * (1.25 - d * 0.03), on);
		c = mix(c, vec3(0.5, 0.43, 0.3), 0.7 * on * stitch(p.x, d - 9.5));
	}
	// a pool of light behind the thing you look at
	vec2 pool = (p - vec2(940.0, 140.0)) / vec2(190.0, 120.0);
	c *= 1.0 + 1.0 * exp(-dot(pool, pool) * 1.3);
	// torch light
	vec2 away = (UV - torch) * vec2(size.x / size.y, 1.0);
	c *= 0.62 + 1.25 * exp(-dot(away, away) * 2.6);
	c += (hash(p + floor(TIME * 12.0)) - 0.5) * 0.018;
	COLOR = vec4(c, smoothstep(1.0, 3.0, ragged) * COLOR.a);
}
