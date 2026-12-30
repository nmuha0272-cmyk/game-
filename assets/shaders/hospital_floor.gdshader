shader_type spatial;
// The hospital's checkered floor from the pack: worn, water-stained and broken pictures,
// mixed so they don't repeat, with our own dirt and standing water on top. 2 m to a picture.
uniform sampler2D worn : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D worn_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D worn_orm : filter_linear_mipmap, repeat_enable;
uniform sampler2D broken : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D broken_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D broken_orm : filter_linear_mipmap, repeat_enable;
uniform sampler2D stained : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stained_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grime : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float wetness = 0.30;
varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 uv = place.xz * 0.5;
	vec2 cell = floor(uv);
	float luck = fract(sin(dot(cell, vec2(41.3, 289.1))) * 45758.5);
	uv += vec2(floor(luck * 4.0), floor(fract(luck * 7.0) * 4.0)) * 0.25;  // (whole tiles, so the checks go on)
	vec2 dx = dFdx(place.xz * 0.5);
	vec2 dy = dFdy(place.xz * 0.5);
	bool bad = luck > 0.55;
	vec3 col = bad ? textureGrad(broken, uv, dx, dy).rgb : textureGrad(worn, uv, dx, dy).rgb;
	vec3 n = bad ? textureGrad(broken_n, uv, dx, dy).rgb : textureGrad(worn_n, uv, dx, dy).rgb;
	vec3 orm = bad ? textureGrad(broken_orm, uv, dx, dy).rgb : textureGrad(worn_orm, uv, dx, dy).rgb;
	if (luck < 0.30) {
		col = textureGrad(stained, uv, dx, dy).rgb;
		n = textureGrad(stained_n, uv, dx, dy).rgb;
	}
	vec4 g = texture(grime, place.xz * 0.11);
	vec4 g2 = texture(grime, place.xz * 0.47);
	float dirt = smoothstep(0.35, 0.95, g2.g * 0.55 + g.g * 0.45);
	col = mix(col * 0.72, vec3(0.055, 0.045, 0.032), dirt * 0.60);
	float level = g.r * 0.8 + g2.r * 0.2;
	float damp = smoothstep(0.86 - wetness, 1.02 - wetness, level);
	float pool = smoothstep(1.0 - wetness * 0.62, 1.03 - wetness * 0.62, level);
	ALBEDO = col * (1.0 - 0.40 * damp - 0.25 * pool);
	ROUGHNESS = mix(mix(mix(orm.g, 0.9, dirt * 0.5), 0.30, damp * 0.8), 0.04, pool);
	AO = orm.r;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = 1.0 - pool;
}
