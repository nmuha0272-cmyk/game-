shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Leafy branches in a storm: they toss about, and light shines through them.
uniform sampler2D leaf : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 colour : source_color = vec3(0.8, 0.84, 0.68);
uniform float wind = 1.0;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float high = clamp(VERTEX.y / 9.0, 0.05, 1.0);
	float gust = 0.6 + 0.4 * sin(TIME * 0.7 + w.x * 0.05);
	vec3 push = vec3(sin(TIME * 2.3 + w.x * 0.7 + w.y * 0.9), 0.45 * sin(TIME * 3.7 + w.y * 1.7 + w.x), sin(TIME * 1.9 + w.y * 0.8));
	VERTEX += push * 0.10 * wind * high * gust + vec3(0.12, 0.0, 0.06) * high * wind * gust;
}

void fragment() {
	vec4 c = texture(leaf, UV);
	ALBEDO = c.rgb * colour * (FRONT_FACING ? 1.0 : 0.8);
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.25;
	ROUGHNESS = 0.3;
	SPECULAR = 0.5;
	BACKLIGHT = vec3(0.10, 0.13, 0.05);
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
}
