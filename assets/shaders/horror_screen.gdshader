// The "found footage" look over the whole screen: dark corners (vignette),
// moving film grain, a tiny bit of color fringing at the edges, and a slow
// flicker in brightness. Turn it down in Settings if it's too much.
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform float vignette = 0.55;
uniform float grain = 0.026;
uniform float fringe = 0.00008;
uniform float sharp = 0.35;
// Extra darkness and redness when hurt (set from the HUD when downed).
uniform float hurt : hint_range(0.0, 1.0) = 0.0;

float rand(vec2 co) {
	return fract(sin(dot(co, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 from_center = uv - 0.5;
	float dist = length(from_center);

	// Color fringing grows toward the edges.
	vec2 shift = from_center * dist * fringe * 40.0 * strength;
	vec3 col;
	col.r = texture(screen_tex, uv + shift).r;
	col.g = texture(screen_tex, uv).g;
	col.b = texture(screen_tex, uv - shift).b;

	// Crisper: what stands out from its neighbors stands out a little more.
	vec2 px = SCREEN_PIXEL_SIZE;
	vec3 around = (texture(screen_tex, uv + vec2(px.x, 0.0)).rgb + texture(screen_tex, uv - vec2(px.x, 0.0)).rgb
			+ texture(screen_tex, uv + vec2(0.0, px.y)).rgb + texture(screen_tex, uv - vec2(0.0, px.y)).rgb) * 0.25;
	col = max(col + clamp(texture(screen_tex, uv).rgb - around, -0.12, 0.12) * sharp * 2.0 * strength, 0.0);

	// Bright lamps bleed a little warm light into the dark around them, like on film.
	vec3 soft = textureLod(screen_tex, uv, 4.0).rgb;
	col += max(soft - 0.35, 0.0) * vec3(0.30, 0.16, 0.09) * strength;

	// Vignette: the corners get darker, but you can always see what's there.
	float v = smoothstep(0.28, 0.80, dist);
	col *= 1.0 - v * clamp(vignette * 1.1, 0.0, 0.8) * strength;

	// Shadows lean a little blue-green, lights a little warm.
	float light = clamp(dot(col, vec3(0.3, 0.6, 0.1)), 0.0, 1.0);
	col *= mix(vec3(1.0), mix(vec3(0.93, 1.02, 1.05), vec3(1.04, 1.0, 0.94), smoothstep(0.05, 0.5, light)), strength);

	// Grain that changes every frame.
	float n = rand(uv * vec2(1920.0, 1080.0) + fract(TIME * 7.13)) - 0.5;
	col += n * grain * strength;

	// Slow, subtle brightness flicker.
	col *= 1.0 - 0.015 * strength * sin(TIME * 23.0) * sin(TIME * 3.7);

	// Hurt: red, darker edges.
	float edge = hurt * smoothstep(0.22, 0.72, dist);
	col = mix(col, col * vec3(1.0, 0.35, 0.3), hurt * smoothstep(0.1, 0.6, dist));
	col = mix(col, vec3(0.2, 0.004, 0.0), edge * 0.6);

	COLOR = vec4(col, 1.0);
}
