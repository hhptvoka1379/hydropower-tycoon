shader_type spatial;
render_mode cull_disabled, unshaded;
// Still water, painted: the banks and sky are worked out from where a reflected ray would land.
uniform float speed = 0.3;
uniform vec3 top : source_color = vec3(0.3, 0.5, 0.7);
uniform vec3 horizon : source_color = vec3(0.8);
uniform float light = 1.0;
uniform float bend = 2.5;
varying vec3 wpos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float cx(float z) { return bend * (sin(z * 0.06 + 0.4) - sin(0.28)); }
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 v = normalize(wpos - eye);
	float far = length(wpos - eye);
	vec2 p = vec2(wpos.x * 1.8, wpos.z * 0.6 - TIME * speed * 2.0);
	vec2 g = vec2(noise(p * 2.3 + vec2(0.4, 0.0)) - noise(p * 2.3), noise(p * 5.0 + vec2(0.0, 0.4)) - noise(p * 5.0));
	float rough = 0.05 + speed * 0.5;
	vec3 r = reflect(v, normalize(vec3(g.x * rough, 1.0, g.y * rough * 1.6)));
	// Follow the reflected ray to the reeds on whichever bank it is heading for.
	float side = sign(r.x + 0.0001);
	float t = max((cx(wpos.z) + side * 7.6 - wpos.x) / (r.x + side * 0.0001), 0.0);
	vec3 h = wpos + r * min(t, 90.0);
	float reeds = 0.75 + 0.9 * noise(vec2(h.z * 0.7, side)) + 0.55 * noise(vec2(h.z * 9.0, side * 3.0));
	float bank = 1.0 - smoothstep(reeds - 0.25, reeds + 0.35, h.y);
	bank = max(bank, 1.0 - smoothstep(0.0, 0.1, r.y));
	vec3 sky = mix(horizon, top, smoothstep(0.0, 0.65, r.y + (noise(vec2(r.x * 3.0, r.y * 14.0)) - 0.5) * 0.12));
	vec3 grown = mix(vec3(0.05, 0.045, 0.022), vec3(0.17, 0.095, 0.04), noise(vec2(h.z * 6.0, h.y * 0.8))) * light;
	vec3 seen = mix(sky, grown, bank * 0.93);
	float look = mix(0.42, 1.0, pow(1.0 - clamp(-v.y, 0.0, 1.0), 1.6));
	vec3 deep = vec3(0.028, 0.032, 0.02) * light;
	vec3 c = mix(deep, seen, look);
	// Weed and scum lying on slack water; broken light on moving water.
	float scum = smoothstep(0.63, 0.7, noise(wpos.xz * vec2(0.9, 0.7)) * 0.7 + noise(wpos.xz * 5.0) * 0.3) * smoothstep(0.2, 0.0, speed);
	c = mix(c, vec3(0.075, 0.085, 0.03) * light, scum * 0.8);
	float glint = smoothstep(0.74, 0.82, noise(p * vec2(2.2, 4.4)) * 0.55 + noise(p * vec2(6.0, 11.0) + 3.0) * 0.45);
	c += horizon * glint * (0.12 + speed) * 0.75;
	ALBEDO = c;
	ALPHA = mix(0.88, 1.0, clamp(far / 14.0, 0.0, 1.0));
}
