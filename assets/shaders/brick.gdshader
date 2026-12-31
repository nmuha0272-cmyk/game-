shader_type spatial;
// The outside of the old hospital (scripts/environment/station_front.gd). World space, so all the walls line up.
#include "res://assets/shaders/old_brick.gdshaderinc"
uniform sampler2D grime : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 place;
varying vec3 facing;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 right = abs(n.x) > abs(n.z) ? vec3(0.0, 0.0, -sign(n.x)) : vec3(n.z < 0.0 ? -1.0 : 1.0, 0.0, 0.0);
	vec3 up = abs(n.y) > 0.7 ? vec3(0.0, 0.0, -1.0) : vec3(0.0, 1.0, 0.0);
	vec2 at = vec2(dot(place, right), dot(place, up));
	vec4 g = texture(grime, at * 0.10);
	vec4 g2 = texture(grime, at * 0.61 + 0.31);
	float drip = smoothstep(0.42, 0.85, texture(grime, at * vec2(0.37, 0.045)).b);
	vec2 slope;
	vec3 col;
	float rough;
	old_brick(at, g, g2, drip, 1.0 - smoothstep(0.015, 0.05, fwidth(at.x) + fwidth(at.y)), col, rough, slope);
	ALBEDO = col;
	ROUGHNESS = rough;
	NORMAL = normalize((VIEW_MATRIX * vec4(n + right * slope.x + up * slope.y, 0.0)).xyz);
}
