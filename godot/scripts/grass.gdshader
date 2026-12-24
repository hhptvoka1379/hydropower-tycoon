shader_type spatial;
render_mode cull_disabled, specular_disabled, world_vertex_coords;
global uniform vec4 wind;      // which way it blows (x, z), how hard, how far the gusts have come
// The alpha of a tuft's colour says what it is (land.gd, SORT): turf 1, hay 0.8, hay that will be mown 0.7, corn 0.6,
// rush 0.4, and flowers from 0.1 to 0.3 in the order they open.
uniform float season = 1.0;    // 0 raw early spring, 1 hay time
uniform float mown = -1e6;     // the scythes have come this far, going south

float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1137)); p += dot(p, p.yx + 33.3); return fract((p.x + p.y) * p.x); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	vec3 foot = MODEL_MATRIX[3].xyz;
	float up = max(VERTEX.y - foot.y, 0.0);
	float sort = COLOR.a;
	float grown = mix(0.62, 1.0, season);
	float dead = 0.62;              // how much of it is last year's
	if (sort < 0.33) {
		grown = smoothstep(0.0, 0.12, season * 0.31 + 0.11 - sort);
		dead = 0.0;
	} else if (sort < 0.5) {
		grown = 0.8 + 0.2 * season;
		dead = 0.95;
	} else if (sort < 0.65) {
		grown = mix(0.26, 1.0, season);
		dead = 0.0;
	} else if (sort < 0.85) {
		grown = mix(0.34, 1.0, season * season);
		if (sort < 0.75 && foot.z < mown) grown = 0.2;
	}
	if (sort > 0.65 && sort < 0.85) COLOR.rgb = mix(COLOR.rgb, vec3(0.74, 0.63, 0.4) * (0.6 + 0.5 * COLOR.g), season * season * 0.5 * smoothstep(0.25, 0.8, up));      // ripe at the top
	if (season < 1.0) {
		dead *= (1.0 - season) * (0.8 + 0.8 * noise(foot.xz * 0.45 + 31.0));
		if (sort > 0.33) COLOR.rgb = mix(COLOR.rgb, dot(COLOR.rgb, vec3(0.45, 0.5, 0.05)) * vec3(1.0, 1.0, 0.7), 0.4 * (1.0 - season));
		COLOR.rgb = mix(COLOR.rgb, vec3(0.66, 0.59, 0.38) * dot(COLOR.rgb, vec3(0.7)), clamp(dead, 0.0, 1.0));
		// The snow and the rain have laid the old growth flat, every patch its own way.
		float laid = (1.0 - season) * step(0.65, sort) * up * (0.3 + 0.7 * noise(foot.xz * 0.21 + 7.0));
		float to = noise(foot.xz * 0.06) * 12.0;
		VERTEX.xz += vec2(cos(to), sin(to)) * laid;
	}
	if (sort < 0.75 && sort > 0.65 && foot.z < mown) COLOR.rgb = mix(COLOR.rgb, vec3(0.68, 0.66, 0.36), 0.5);
	VERTEX.y = foot.y + up * grown;
	up *= grown;
	// A gust is a broad front that runs across the meadow; everything it reaches leans over and shivers.
	vec2 along = vec2(dot(foot.xz, wind.xy), dot(foot.xz, vec2(-wind.y, wind.x)));
	float gust = smoothstep(0.35, 0.8, noise(vec2(along.x * 0.09 - wind.w, along.y * 0.035)));
	float shiver = sin(TIME * 2.1 + foot.x * 1.7 + foot.z * 2.3) * 0.3 + sin(TIME * 5.3 + foot.z * 4.1) * 0.12;
	float lean = (0.05 + gust * 0.42 + shiver * (0.12 + gust * 0.3)) * wind.z * up * up / (0.35 + up);
	VERTEX.xz += wind.xy * lean;
	VERTEX.y -= lean * lean * 0.5 / max(up, 0.1);
	COLOR.rgb *= 1.0 + gust * 0.22 * min(up, 1.0);      // it shows its paler side
}
void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.2)) * 1.15;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	BACKLIGHT = ALBEDO * 0.35;
	ROUGHNESS = 1.0;
}
