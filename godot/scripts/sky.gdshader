shader_type sky;
uniform vec3 top : source_color;
uniform vec3 horizon : source_color;
uniform float glow = 0.5;

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void sky() {
	float y = max(EYEDIR.y, 0.0);
	// Laid on a flat sheet overhead, so it never has to join up with itself.
	vec2 a = vec2(EYEDIR.x * 3.2 + EYEDIR.z * 0.6, y * 15.0 + EYEDIR.z * 1.3) + 20.0;
	// Long level strokes, as if dragged across with a dry brush.
	float s = noise(a * vec2(1.0, 1.0) + TIME * 0.004) * 0.5 + noise(a * vec2(2.6, 3.0) + 7.0) * 0.3 + noise(a * vec2(9.0, 7.0)) * 0.2;
	vec3 c = mix(horizon, top, smoothstep(0.0, 0.6, y + (s - 0.5) * 0.22));
	c = mix(c, mix(horizon, vec3(1.0), 0.12), smoothstep(0.5, 0.74, s) * 0.6 * smoothstep(0.02, 0.14, y));
	float d = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
	c += LIGHT0_COLOR * (pow(d, 7.0) * 0.16 + pow(d, 90.0) * 0.4) * glow;
	COLOR = c;
}
