shader_type spatial;
// The pack's walls: cream paint above, green below, each in 2 m panels picked at random
// so nothing repeats, with our own dirt, damp and mold on top. Works in world space.
uniform sampler2D cream_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cream_b : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cream_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cream_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cream_c_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cream_d_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D green_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D green_b : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D green_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D green_b_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D green_c_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grime : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float floor_y = -9.0;
uniform float split_height = 1.0;
varying vec3 place;

// The side that faces the weather is bare, washed-out concrete: no green paint out there.
bool weather_side(vec3 p, vec3 n) {
	if (p.y < -0.5 || abs(n.y) > 0.7) {
		return false;
	}
	p += n * 0.2;
	return !((abs(p.x) < 10.1 && p.z > -16.1 && p.z < 0.1) || (p.x > -18.2 && p.x < -9.8 && p.z > -12.2 && p.z < -1.8)
			|| (p.x > 7.8 && p.x < 10.2 && p.z > -22.6 && p.z < -15.8));
}

varying vec3 facing;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = normalize(facing);
	bool flat_top = abs(n.y) > 0.7;
	vec3 right = flat_top ? vec3(1.0, 0.0, 0.0) : (abs(n.x) > abs(n.z) ? vec3(0.0, 0.0, -sign(n.x)) : vec3(sign(n.z), 0.0, 0.0));
	vec3 up = flat_top ? vec3(0.0, 0.0, -1.0) : vec3(0.0, 1.0, 0.0);
	float h = place.y - floor_y;
	bool outside = weather_side(place, n);
	float along = dot(place, right) * 0.5;
	vec2 dx = vec2(dFdx(along), -dFdx(dot(place, up)) * 0.5);
	vec2 dy = vec2(dFdy(along), -dFdy(dot(place, up)) * 0.5);
	float luck = fract(sin(floor(along) * 91.7 + dot(right, vec3(3.1, 0.0, 7.7)) + floor(dot(place, n) * 2.0 + 0.5) * 17.3) * 43758.5);
	float high = flat_top ? dot(place, up) : (outside ? h : h - split_height);
	vec3 col;
	vec3 bump = vec3(0.5, 0.5, 1.0);
	float rough = 0.78;
	if (high >= 0.0 || flat_top) {
		vec2 uv = vec2(along, 1.0 - high * 0.5);
		if (luck < 0.18) { col = textureGrad(cream_a, uv, dx, dy).rgb; }
		else if (luck < 0.42) { col = textureGrad(cream_b, uv, dx, dy).rgb; }
		else if (luck < 0.70) { col = textureGrad(cream_c, uv, dx, dy).rgb; bump = textureGrad(cream_c_n, uv, dx, dy).rgb; }
		else { col = textureGrad(cream_d, vec2(uv.x, uv.y - 0.06), dx, dy).rgb; bump = textureGrad(cream_d_n, vec2(uv.x, uv.y - 0.06), dx, dy).rgb; }
	} else {
		vec2 uv = vec2(along, 1.0 - h / split_height);
		vec2 tall = vec2(1.0, 2.0);
		luck = fract(luck * 7.3);
		if (luck < 0.2) { col = textureGrad(green_a, uv, dx * tall, dy * tall).rgb; }
		else if (luck < 0.6) { col = textureGrad(green_b, uv, dx * tall, dy * tall).rgb; bump = textureGrad(green_b_n, uv, dx * tall, dy * tall).rgb; }
		else { col = textureGrad(green_c, uv, dx * tall, dy * tall).rgb; bump = textureGrad(green_c_n, uv, dx * tall, dy * tall).rgb; }
		rough = 0.55;
	}
	vec2 at = vec2(dot(place, right), dot(place, up));
	vec4 g = texture(grime, at * 0.17);
	vec4 g2 = texture(grime, at * 0.53 + 0.31);
	col *= 0.62 + 0.30 * g.r;
	col = mix(col, col * vec3(1.0, 0.86, 0.62), 0.45 * g.b);
	float edge = smoothstep(0.018, 0.012, abs(high));
	col = mix(col, vec3(0.05, 0.045, 0.035), edge * 0.8);
	// rusty water down from the ceiling, dirt up from the floor, mold in between
	float drip = smoothstep(0.58, 0.92, texture(grime, at * vec2(0.31, 0.10)).b * (0.45 + 0.24 * clamp(h, 0.0, 3.0)));
	col = mix(col, col * vec3(0.48, 0.36, 0.23), 0.75 * drip);
	float dirt = 1.0 - smoothstep(0.0, 0.30 + 0.50 * g.r, h);
	col = mix(col, vec3(0.03, 0.026, 0.02), dirt * 0.75);
	float mold = smoothstep(3.1 - 1.1 * g.b * g.r, 3.15, h) + smoothstep(0.62, 0.80, g.g * 0.6 + g2.g * 0.4) * 0.65;
	col = mix(col, vec3(0.035, 0.045, 0.030), clamp(mold, 0.0, 1.0) * 0.75);
	if (outside) {
		col = mix(col, vec3(dot(col, vec3(0.3, 0.55, 0.15))) * vec3(1.0, 0.99, 0.95), 0.65) * 1.05;
	}
	ALBEDO = col;
	ROUGHNESS = mix(rough, 0.38, 0.6 * drip);
	vec3 b = bump * 2.0 - 1.0;
	b.z = sqrt(max(0.0, 1.0 - dot(b.xy, b.xy)));
	NORMAL = normalize((VIEW_MATRIX * vec4(right * b.x + up * b.y + n * b.z, 0.0)).xyz);
}
