// The ground and the carved underground. Picks a texture by which way a
// surface faces, in world space, so it never stretches:
//   facing up, near the surface   -> dirt and gravel (outside)
//   facing up, underground        -> concrete floor
//   walls                         -> cinder blocks
//   facing down (ceilings)        -> plain concrete
shader_type spatial;

uniform sampler2D ground_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ground_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ground_rough : filter_linear_mipmap, repeat_enable;
uniform sampler2D floor_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D floor_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D floor_rough : filter_linear_mipmap, repeat_enable;
uniform sampler2D wall_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wall_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wall_rough : filter_linear_mipmap, repeat_enable;
uniform sampler2D ceiling_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ceiling_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ceiling_rough : filter_linear_mipmap, repeat_enable;

uniform float ground_scale = 0.25;
uniform float floor_scale = 0.3;
uniform float wall_scale = 0.56;
uniform float ceiling_scale = 0.22;
// Above this height an upward face counts as "outside".
uniform float surface_height = -0.5;
uniform vec3 underground_tint : source_color = vec3(0.85, 0.9, 0.85);
uniform float normal_strength = 0.85;
// Ceilings are smooth old plaster: strong bumps up there look like TV static.
uniform float ceiling_bumps = 0.25;
uniform vec3 ceiling_tint : source_color = vec3(0.62, 0.62, 0.6);

// Underground: old institution paint, flaking off dirty blocks, wet floors.
uniform sampler2D grime : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float floor_height = -9.0;    // the level's main floor
uniform float room_height = 3.05;
uniform vec3 paint_top : source_color = vec3(0.60, 0.58, 0.50);
uniform vec3 paint_bottom : source_color = vec3(0.25, 0.31, 0.28);
uniform float paint_line = 1.22;      // where the two paints meet, meters up
uniform float paint_left : hint_range(0.0, 1.0) = 0.66;
uniform float wetness : hint_range(0.0, 1.0) = 0.42;

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec3 unpack(vec3 n) {
	vec3 t = n * 2.0 - 1.0;
	t.xy *= normal_strength;
	return t;
}

void fragment() {
	vec3 wn = normalize(world_normal);
	vec3 w = pow(abs(wn), vec3(4.0));
	w /= (w.x + w.y + w.z);

	// Walls: project along X and along Z.
	vec2 uv_x = world_pos.zy * wall_scale;
	vec2 uv_z = world_pos.xy * wall_scale;
	vec3 alb_x = texture(wall_albedo, uv_x).rgb;
	vec3 alb_z = texture(wall_albedo, uv_z).rgb;
	float r_x = texture(wall_rough, uv_x).r;
	float r_z = texture(wall_rough, uv_z).r;
	vec3 tn_x = unpack(texture(wall_normal, uv_x).rgb);
	vec3 tn_z = unpack(texture(wall_normal, uv_z).rgb);

	// Floors and ceilings: project along Y.
	vec3 alb_y; float r_y; vec3 tn_y;
	if (wn.y > 0.0) {
		if (world_pos.y > surface_height) {
			vec2 uv = world_pos.xz * ground_scale;
			alb_y = texture(ground_albedo, uv).rgb;
			r_y = texture(ground_rough, uv).r;
			tn_y = unpack(texture(ground_normal, uv).rgb);
		} else {
			vec2 uv = world_pos.xz * floor_scale;
			alb_y = texture(floor_albedo, uv).rgb;
			r_y = texture(floor_rough, uv).r;
			tn_y = unpack(texture(floor_normal, uv).rgb);
		}
	} else {
		vec2 uv = world_pos.xz * ceiling_scale;
		alb_y = texture(ceiling_albedo, uv).rgb * ceiling_tint;
		// Damp patches, bigger than the texture, so it never looks tiled.
		alb_y *= 0.7 + 0.6 * texture(ceiling_albedo, uv * 0.13).g;
		r_y = texture(ceiling_rough, uv).r;
		tn_y = unpack(texture(ceiling_normal, uv).rgb);
		tn_y.xy *= ceiling_bumps;
	}

	vec3 albedo = alb_x * w.x + alb_y * w.y + alb_z * w.z;
	float rough = r_x * w.x + r_y * w.y + r_z * w.z;
	float flat_floor = 0.0;
	if (world_pos.y < surface_height) {
		albedo *= underground_tint;
		float wall = clamp(1.0 - w.y, 0.0, 1.0);
		if (wall > 0.02) {
			// Soften the photo's black joints: the bumps already show them.
			vec3 bare = mix(albedo, vec3(0.36, 0.35, 0.32), 0.45);
			vec2 at = (w.x > w.z ? world_pos.zy : world_pos.xy);
			vec4 g = texture(grime, at * vec2(0.19, 0.19));
			vec4 g2 = texture(grime, at * vec2(0.61, 0.61) + 0.37);
			float up = world_pos.y - floor_height;
			bool main_floor = up > -0.2 && up < room_height + 0.3;
			// Paint: dark below, pale above. It has flaked most low down.
			float flake = g.g * 0.62 + g2.g * 0.38;
			float keep = paint_left + (main_floor ? 0.16 * smoothstep(0.0, 1.6, up) - 0.12 : 0.0);
			float painted = smoothstep(keep + 0.015, keep - 0.015, flake);
			float lip = smoothstep(keep + 0.05, keep, flake) - painted;  // the raw edge of a flake
			float line = main_floor ? smoothstep(paint_line - 0.012, paint_line + 0.012, up + (g2.a - 0.5) * 0.02) : 1.0;
			vec3 coat = mix(paint_bottom, paint_top, line);
			coat *= 0.78 + 0.34 * g.r + 0.10 * (g2.a - 0.5);
			coat *= mix(vec3(1.0), albedo / 0.45, 0.22);  // the blocks show through a little
			vec3 col = mix(bare * 0.8, coat, painted) * (1.0 - 0.45 * lip);
			// Water has run down from the ceiling and left rust and dirt.
			float from_top = main_floor ? smoothstep(0.4, room_height, up) : 0.4;
			float streak = smoothstep(0.62, 0.95, texture(grime, at * vec2(0.33, 0.09)).b * (0.62 + 0.5 * from_top));
			col = mix(col, col * vec3(0.50, 0.38, 0.26), streak * 0.85);
			if (main_floor) {
				float low = 1.0 - smoothstep(0.0, 0.55 + 0.5 * g.r, up);
				float high = smoothstep(room_height - 0.7 * g.b, room_height, up);
				col *= 1.0 - 0.62 * low - 0.45 * high;
			}
			albedo = mix(albedo, col, wall);
			rough = mix(rough, mix(0.88, 0.50 + 0.25 * g2.r, painted) - 0.22 * streak, wall);
		}
		if (wn.y > 0.5) {
			// Old poured concrete: big slabs with open joints, cracks, worn paths and rust stains,
			// and water standing in the low spots.
			vec2 at = world_pos.xz;
			vec4 g = texture(grime, at * 0.083);
			vec4 g2 = texture(grime, at * 0.37);
			vec4 g3 = texture(grime, at * 1.7 + 0.21);
			vec2 slab = at / vec2(2.0, 2.4) + 0.5;
			vec2 id = floor(slab);
			float luck = fract(sin(dot(id, vec2(41.3, 289.1))) * 45758.5);
			vec2 gap = (0.5 - abs(fract(slab) - 0.5)) * vec2(2.0, 2.4) + (g3.a - 0.5) * 0.02;
			float near = min(gap.x, gap.y);
			float joint = smoothstep(0.016, 0.005, near);
			float crumbled = smoothstep(0.02 + 0.13 * smoothstep(0.52, 0.75, g2.g), 0.0, near) * (1.0 - joint);
			float line = abs(texture(grime, at * 0.16 + luck * 3.0).g - 0.5) + (g3.g - 0.5) * 0.02;
			float crack = smoothstep(0.011, 0.002, line) * step(0.35, luck);
			albedo = mix(albedo, vec3(dot(albedo, vec3(0.33))), 0.45);
			albedo *= (0.50 + 0.55 * g2.r) * (0.80 + 0.34 * luck);
			albedo = mix(albedo, vec3(0.215, 0.205, 0.185) * (0.85 + 0.3 * g3.r), crumbled * 0.45);
			float oil = smoothstep(0.60, 0.80, g.g * 0.6 + g2.b * 0.4);
			albedo *= 1.0 - 0.55 * oil;
			float stain = smoothstep(0.58, 0.82, texture(grime, at * 0.21 + 0.6).b);
			albedo = mix(albedo, albedo * vec3(1.05, 0.68, 0.42), stain * 0.75);
			float speck = smoothstep(0.70, 0.82, g3.b * 0.6 + texture(grime, at * 5.3).g * 0.4);
			albedo = mix(albedo, vec3(0.20, 0.19, 0.165), speck * 0.3);
			albedo *= 1.0 - 0.88 * joint - 0.72 * crack * (1.0 - joint);
			rough = mix(rough, 0.95, max(speck, max(joint, crumbled)));
			tn_y.xy += vec2(dFdx(line), -dFdy(line)) * crack * 2.0;
			tn_y.xy *= 1.0 - 0.55 * max(crumbled, speck);
			float level = g.r * 0.8 + g2.r * 0.2 + 0.03 * crack + 0.05 * joint;
			float damp = smoothstep(1.0 - wetness - 0.12, 1.0 - wetness + 0.05, level);
			float puddle = smoothstep(1.0 - wetness * 0.62, 1.0 - wetness * 0.62 + 0.05, level);
			albedo *= 1.0 - 0.45 * damp - 0.25 * puddle;
			rough = mix(rough, 0.34 + 0.2 * g2.a, damp * 0.85);
			rough = mix(rough, 0.03, puddle);
			flat_floor = max(damp * 0.35, puddle * 0.97);
		}
	}
	ALBEDO = albedo;
	ROUGHNESS = rough;
	tn_y.xy *= 1.0 - flat_floor;

	// "Whiteout" blend of the three normal maps into a world normal.
	vec3 nx = vec3(tn_x.xy + wn.zy, abs(tn_x.z) * wn.x);
	vec3 ny = vec3(tn_y.xy + wn.xz, abs(tn_y.z) * wn.y);
	vec3 nz = vec3(tn_z.xy + wn.xy, abs(tn_z.z) * wn.z);
	vec3 n = normalize(nx.zyx * w.x + ny.xzy * w.y + nz.xyz * w.z);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
