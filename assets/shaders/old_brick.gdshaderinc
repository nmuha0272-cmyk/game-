// Dark old hospital brick: every brick its own color, soot and rain streaks from above,
// moss from below. `at`: along the wall and up, in meters. g, g2: the grime picture, big and small.
float brick_luck(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void old_brick(vec2 at, vec4 g, vec4 g2, float drip, float detail, out vec3 col, out float rough, out vec2 slope) {
	float row = floor(at.y / 0.078);
	vec2 p = vec2(at.x / 0.235 + 0.5 * mod(row, 2.0), at.y / 0.078);
	vec2 id = floor(p);
	vec2 q = fract(p);
	float luck = brick_luck(id);
	float edge_x = min(q.x, 1.0 - q.x) * 0.235;
	float edge_y = min(q.y, 1.0 - q.y) * 0.078;
	float chipped = 0.004 + 0.004 * g2.r;
	float brick = smoothstep(chipped, chipped + 0.004, min(edge_x, edge_y));
	vec3 clay = mix(vec3(0.215, 0.080, 0.052), vec3(0.105, 0.046, 0.036), luck);
	clay = mix(clay, vec3(0.045, 0.036, 0.034), step(0.86, brick_luck(id + 7.0)));  // burnt ones
	clay *= 0.75 + 0.5 * g2.g;
	vec3 mortar = vec3(0.115, 0.108, 0.098) * (0.7 + 0.5 * g2.a);
	col = mix(mix(mortar, vec3(0.105, 0.055, 0.043), 0.65), mix(mortar, clay, brick), detail);
	slope = vec2(sign(q.x - 0.5) * (1.0 - smoothstep(0.0, 0.012, edge_x)), sign(q.y - 0.5) * (1.0 - smoothstep(0.0, 0.012, edge_y))) * detail * 0.6;
	slope += (vec2(brick_luck(id + 3.0), brick_luck(id + 5.0)) - 0.5) * 0.10 * detail;
	// white salt that came out of the wall, soot, water, moss
	col = mix(col, vec3(0.24, 0.23, 0.21), smoothstep(0.66, 0.90, g.r * 0.6 + g2.b * 0.4) * 0.45);
	col *= 0.55 + 0.65 * g.g;
	col = mix(col, vec3(0.030, 0.026, 0.023), 0.50 * drip);
	float moss = (1.0 - smoothstep(0.1, 1.3 + 1.2 * g.b, at.y)) * smoothstep(0.30, 0.65, g2.r * 0.6 + g.a * 0.4);
	col = mix(col, vec3(0.030, 0.042, 0.018), moss * 0.85);
	rough = mix(0.72, 0.30, max(drip * 0.8, 0.35 * g.b));  // wet from the rain
}

// Is this bit of wall on the outside of the station? (The rooms: the station, the infirmary, the stair house.)
bool weather_side(vec3 p, vec3 n) {
	if (p.y < -0.5 || abs(n.y) > 0.7) {
		return false;
	}
	vec3 out_there = p + n * 0.2;
	bool in_station = abs(out_there.x) < 10.1 && out_there.z > -16.1 && out_there.z < 0.1;
	bool in_infirmary = out_there.x > -18.2 && out_there.x < -9.8 && out_there.z > -12.2 && out_there.z < -1.8;
	bool in_stairs = out_there.x > 7.8 && out_there.x < 10.2 && out_there.z > -22.6 && out_there.z < -15.8;
	return !(in_station || in_infirmary || in_stairs);
}
