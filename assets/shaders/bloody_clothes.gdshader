shader_type spatial;
// Clothes and skin of somebody the Creep got to: a plain color or a flannel pattern,
// soaked with blood around the wound, with splashes further away.
render_mode cull_disabled;

uniform vec3 color : source_color = vec3(0.3);
uniform vec3 stripe : source_color = vec3(0.02);
uniform bool flannel = false;
uniform vec3 wound;  // where it hurt (in the level)
uniform float reach = 0.55;
uniform sampler2D grime : filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 at;
varying vec3 place;

void vertex() {
	at = VERTEX;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = abs(NORMAL);
	vec4 g = texture(grime, at.xy * 1.3 + at.z);
	vec4 g2 = texture(grime, at.zy * 3.1 + at.x);
	vec3 col = color;
	if (flannel) {
		vec2 s = fract(vec2(at.x + at.z * 0.6, at.y) * 11.0);
		float bars = step(0.5, s.x) * 0.5 + step(0.5, s.y) * 0.5;
		float thin = step(0.93, fract(s.x + 0.25)) + step(0.93, fract(s.y + 0.25));
		col = mix(col, stripe, bars * 0.85) + thin * 0.05;
	}
	col *= 0.70 + 0.45 * g2.r;
	float far = distance(place, wound);
	float wet = smoothstep(reach * 1.5, reach * 0.55, far + (g.g - 0.5) * 0.45);
	wet = max(wet, smoothstep(0.80, 0.86, g2.g) * smoothstep(1.5, 0.4, far));
	ALBEDO = mix(col, vec3(0.115, 0.004, 0.003) * (0.55 + 0.6 * g2.r), wet * 0.95);
	ROUGHNESS = mix(0.92, 0.13 + 0.25 * g2.g, wet);
	SPECULAR = 0.55;
}
