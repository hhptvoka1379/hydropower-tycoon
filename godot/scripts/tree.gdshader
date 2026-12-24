shader_type spatial;
render_mode cull_disabled, specular_disabled, world_vertex_coords;
global uniform vec4 wind;
// The alpha of a corner's colour says what it is (land.gd, LEAF to BLOOM): 1 is wood, or green all the year.
uniform float season = 1.0;      // 0 raw early spring, 1 hay time
varying float bud;               // 1 a bare twig, 0 a leaf fully out, -1 blossom

float dress(inout vec4 c, inout vec3 at, vec3 foot) {
	float shut = 0.0;
	if (c.a > 0.99) return 0.0;
	if (abs(c.a - 0.485) < 0.01) {      // the thick of a hedge: dark, and lower, while nothing covers it
		shut = 1.0 - smoothstep(0.1, 0.6, season);
		c.rgb = mix(c.rgb, vec3(0.27, 0.23, 0.19), shut);
		at.y -= max(at.y - foot.y, 0.0) * 0.22 * shut;
		return 0.0;
	}
	if (c.a < 0.47) {            // blossom: thorn first, on the bare twig, then apple
		bool apple = c.a > 0.25;
		float turn = apple ? (c.a - 0.28) / 0.17 : (c.a - 0.05) / 0.17;
		float out_ = apple ? smoothstep(0.1, 0.4, season) * (1.0 - 0.9 * smoothstep(0.65, 1.0, season)) : 0.75 - 0.55 * smoothstep(0.5, 1.0, season);
		if (turn < out_) return -1.0;
		c.rgb = mix(vec3(0.42, 0.56, 0.2), vec3(0.34, 0.47, 0.17), fract(turn * 7.0));
		shut = 1.0 - smoothstep(0.25, 0.75, season);
	} else {                     // each spray opens in its own time
		float turn = clamp((c.a - 0.5) / 0.45, 0.0, 1.0);
		shut = 1.0 - smoothstep(turn * 0.68, turn * 0.68 + 0.32, season);
	}
	vec3 twig = mix(vec3(0.37, 0.32, 0.28), vec3(0.45, 0.41, 0.29), fract(c.a * 53.0));
	vec3 fresh = c.rgb * vec3(1.12, 1.1, 0.95);      // the first green is a yellow one
	c.rgb = mix(mix(c.rgb, fresh, 4.0 * shut * (1.0 - shut)), twig, smoothstep(0.35, 1.0, shut));
	if (shut > 0.97 && fract(c.a * 31.0) < 0.35) at = foot;      // nothing there yet, and nothing to draw
	return shut;
}
void vertex() {
	vec3 foot = MODEL_MATRIX[3].xyz;
	bud = dress(COLOR, VERTEX, foot);
	float up = max(VERTEX.y - foot.y, 0.0);
	float out_ = length(VERTEX.xz - foot.xz);
	float gust = 0.5 + 0.5 * sin(dot(foot.xz, wind.xy) * 0.3 - wind.w * 3.0);
	// The whole tree gives a little; the far twigs give more, each in its own time.
	float sway = up * up * 0.0011 * (0.4 + gust + 0.5 * sin(TIME * 0.9 + foot.z));
	float twig = out_ * 0.012 * sin(TIME * 2.4 + VERTEX.x * 0.8 + VERTEX.z * 1.1 + VERTEX.y) * (0.3 + gust);
	VERTEX.xz += wind.xy * (sway + twig) * wind.z;
	VERTEX.y += twig * 0.6 * wind.z;
}
void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = 1.0;
}
