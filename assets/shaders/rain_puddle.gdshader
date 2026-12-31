shader_type spatial;
render_mode blend_mix, depth_draw_never;
// A puddle in the yard: an uneven edge, and rings where the rain hits it.
uniform sampler2D grime : filter_linear_mipmap, repeat_enable;
varying vec3 place;

float luck(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 45758.5);
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 from = (UV - 0.5) * 2.0;
	float edge = length(from) + (texture(grime, place.xz * 0.23).r - 0.5) * 0.9 + (texture(grime, place.xz * 0.9).g - 0.5) * 0.25;
	vec2 slope = vec2(0.0);
	for (int layer = 0; layer < 3; layer++) {
		vec2 p = place.xz * 5.0 + float(layer) * 3.7;
		vec2 cell = floor(p);
		float when = luck(cell + float(layer) * 13.0);
		float age = fract(TIME * 1.3 + when);
		vec2 mid = vec2(luck(cell + 1.7 + floor(TIME * 1.3 + when)), luck(cell + 5.1 + floor(TIME * 1.3 + when))) * 0.5 + 0.25;
		vec2 away = fract(p) - mid;
		float d = length(away);
		slope += normalize(away + 0.0001) * sin((d - age * 0.35) * 70.0) * smoothstep(0.07, 0.0, abs(d - age * 0.35)) * (1.0 - age) * smoothstep(0.5, 0.3, d);
	}
	ALBEDO = vec3(0.012, 0.013, 0.014);
	ROUGHNESS = 0.05;
	SPECULAR = 0.75;
	ALPHA = smoothstep(0.80, 0.62, edge) * 0.92;
	NORMAL = normalize((VIEW_MATRIX * vec4(slope.x * 0.35, 1.0, slope.y * 0.35, 0.0)).xyz);
}
