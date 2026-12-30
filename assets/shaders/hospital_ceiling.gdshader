shader_type spatial;
// Ceiling tiles from the hospital pack: the picture holds four, every tile gets one of them.
uniform sampler2D tiles : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tiles_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 corner;  // where the first tile starts, in the level
uniform vec2 tile = vec2(0.7);
varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 at = (place.xz - corner) / tile;
	vec2 id = floor(at);
	float luck = fract(sin(dot(id, vec2(12.98, 78.23))) * 43758.5);
	vec2 q = vec2(step(0.62, luck), step(0.70, fract(luck * 9.0)));  // (mostly the clean one)
	vec2 uv = (clamp(fract(at), 0.01, 0.99) + q) * 0.5;
	vec2 dx = dFdx(at) * 0.5;
	vec2 dy = dFdy(at) * 0.5;
	ALBEDO = textureGrad(tiles, uv, dx, dy).rgb * 0.62;
	NORMAL_MAP = textureGrad(tiles_n, uv, dx, dy).rgb;
	ROUGHNESS = 0.95;
}
