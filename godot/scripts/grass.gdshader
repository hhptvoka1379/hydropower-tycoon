shader_type spatial;
render_mode cull_disabled, specular_disabled, world_vertex_coords;
global uniform vec4 wind;      // which way it blows (x, z), how hard, how far the gusts have come

float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1137)); p += dot(p, p.yx + 33.3); return fract((p.x + p.y) * p.x); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	vec3 foot = MODEL_MATRIX[3].xyz;
	float up = max(VERTEX.y - foot.y, 0.0);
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
