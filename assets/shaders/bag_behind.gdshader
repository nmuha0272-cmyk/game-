shader_type canvas_item;
// The game behind the open bag: out of focus and dark at the edges.
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform float amount = 1.0;

void fragment() {
	vec3 c = vec3(0.0);
	for (int i = 0; i < 12; i++) {
		float a = float(i) * 2.4;
		c += textureLod(screen, SCREEN_UV + vec2(cos(a), sin(a) * 1.7) * 0.0035 * sqrt(float(i)) * amount, 2.0 * amount).rgb;
	}
	c /= 12.0;
	vec2 m = UV - 0.5;
	c = mix(c, vec3(dot(c, vec3(0.3, 0.6, 0.1))), 0.5) * mix(1.0, 0.42 - dot(m, m) * 0.6, amount);
	COLOR = vec4(c, 1.0);
}
