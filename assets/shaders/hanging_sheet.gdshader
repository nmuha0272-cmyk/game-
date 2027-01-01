shader_type spatial;
render_mode cull_disabled;
// A bed sheet on a washing line: it hangs from its top edge (UV.y = 0), moves a little all the
// time, and gives way when you walk into it.
uniform sampler2D grime : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.36, 0.34, 0.28);
varying vec3 place;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	place = world;
	float loose = UV.y * UV.y;
	float wind = sin(TIME * 0.9 + world.x * 1.7 + world.z) * 0.05 + sin(TIME * 1.7 + world.x * 3.1) * 0.02;
	vec2 away = world.xz - CAMERA_POSITION_WORLD.xz;
	float push = smoothstep(1.15, 0.1, length(away)) * 0.75;
	VERTEX.z += loose * (wind + push * (away.y >= 0.0 ? 1.0 : -1.0));
	VERTEX.y += loose * push * 0.18;
}

void fragment() {
	float dirt = texture(grime, place.xy * 0.35 + place.z).r;
	float low = texture(grime, place.xy * vec2(0.9, 0.3)).r;
	vec3 cloth = tint * mix(0.55, 1.05, dirt);
	float stain = smoothstep(0.50, 0.72, low) * smoothstep(0.25, 0.95, UV.y);
	cloth = mix(cloth, vec3(0.07, 0.008, 0.005), stain * 0.92);
	ALBEDO = cloth;
	ROUGHNESS = 0.95;
	BACKLIGHT = cloth * 0.25;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
