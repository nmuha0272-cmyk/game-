shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// One falling drop: a long thin streak, bright in the middle, soft at both ends.
uniform vec4 colour : source_color = vec4(0.761, 0.8, 0.788, 0.2); // from rain.blend
uniform float glow = 0.5;                                          // from rain.blend

void fragment() {
	float across = clamp(1.0 - abs(UV.x * 2.0 - 1.0), 0.0, 1.0);  // (tiny far drops can land outside 0 - 1)
	float along = smoothstep(0.0, 0.35, UV.y) * (1.0 - smoothstep(0.7, 1.0, UV.y));
	ALBEDO = colour.rgb * (0.6 + glow);
	ALPHA = colour.a * across * along * COLOR.a * smoothstep(0.4, 2.5, -VERTEX.z);
	ALPHA = clamp(ALPHA * (1.0 - smoothstep(18.0, 34.0, -VERTEX.z)), 0.0, 1.0);
}
