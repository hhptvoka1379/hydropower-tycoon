shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Broad shallow water. What lies under it and what stands round it are both taken from the picture already drawn:
// near your feet you look through to the bed, further off you see the bank and the sky turned over.
uniform float speed = 0.3;          // metres a second
uniform vec3 top : source_color = vec3(0.3, 0.5, 0.7);
uniform vec3 horizon : source_color = vec3(0.8);
uniform float light = 1.0;
global uniform vec4 wind;
global uniform vec3 sun_way;
global uniform vec4 sun_light : source_color;
uniform sampler2D drawn : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D deep_ : hint_depth_texture, repeat_disable, filter_nearest;
const int STEPS = 14;
varying vec3 wpos;

float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1137)); p += dot(p, p.yx + 33.3); return fract((p.x + p.y) * p.x); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
// Slope of the noise, so ripples need one look-up each.
vec2 slope(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f), du = 6.0 * f * (1.0 - f);
	float a = hash(i), b = hash(i + vec2(1, 0)), c = hash(i + vec2(0, 1)), d = hash(i + vec2(1, 1));
	return du * (vec2(b - a, c - a) + (a - b - c + d) * u.yx);
}
vec3 sky(vec3 r) {
	float d = max(dot(r, sun_way), 0.0);
	return mix(horizon, top, smoothstep(0.0, 0.6, r.y)) + sun_light.rgb * (pow(d, 5.0) * 0.13 + pow(d, 60.0) * 0.3);
}
// How far off, in metres, the thing drawn at this spot on the screen is.
float off(vec2 uv, mat4 inv) {
	vec4 v = inv * vec4(uv * 2.0 - 1.0, textureLod(deep_, uv, 0.0).r, 1.0);
	return -v.z / v.w;
}
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 v = normalize(wpos - CAMERA_POSITION_WORLD);
	float far = -VERTEX.z;
	// Slow broad swells, small ripples on them, and a breath of wind on the top. All of it calms with distance.
	vec2 p = wpos.xz - vec2(0.0, TIME * speed);
	vec2 g = slope(p * vec2(0.9, 0.45)) * vec2(0.9, 0.45) * 0.05;
	g += slope(p * vec2(3.1, 1.7) + noise(p) * 1.5) * vec2(3.1, 1.7) * (0.006 + speed * 0.022) / (1.0 + far * 0.07);
	g += slope(wpos.xz * 5.5 - wind.xy * TIME * 0.9) * 0.022 * wind.z * smoothstep(0.35, 0.7, noise(wpos.xz * 0.13 - wind.xy * TIME * 0.25)) / (1.0 + far * 0.12);
	vec3 n = normalize(vec3(-g.x, 1.0, -g.y));

	// Down through it. Bend the look a little, unless that would catch something standing in front.
	vec2 uv = SCREEN_UV + n.xz * vec2(1.0, -1.0) * 0.35 / (1.0 + far * 0.6);
	if (off(uv, INV_PROJECTION_MATRIX) < far) uv = SCREEN_UV;
	float under = off(uv, INV_PROJECTION_MATRIX);
	float depth = (under - far) / max(far, 0.01) * (CAMERA_POSITION_WORLD.y - wpos.y);     // straight down
	if (depth < 0.0) depth = 0.3;       // the very edge of your own hand
	float through = depth / max(-v.y, 0.12) * 0.5 + depth;
	vec3 murk = vec3(0.075, 0.07, 0.035) * light;
	vec3 bed = textureLod(drawn, uv, 0.0).rgb * mix(vec3(1.0), vec3(0.85, 0.8, 0.66), smoothstep(0.0, 0.12, depth));
	// The ripples gather the sun into a net of light that runs over the bed.
	vec2 on = (wpos.xz + v.xz / max(-v.y, 0.12) * depth) * 4.2 - vec2(0.0, TIME * speed * 1.2);
	on += (vec2(noise(on * 0.7 + TIME * 0.3), noise(on * 0.7 + 9.0 - TIME * 0.25)) - 0.5) * 1.6;
	float net = 1.0 - abs(noise(on + vec2(TIME * 0.22, 0.0)) - noise(on * 1.37 + vec2(3.0, TIME * 0.27))) * 2.6;
	net = smoothstep(0.25, 1.0, net);
	bed *= 1.0 + (net * net * 0.75 - 0.12) * min(sun_light.a, 1.5) * smoothstep(0.02, 0.2, depth) / (1.0 + far * 0.12);
	bed = mix(murk, bed, exp(-through * vec3(0.55, 0.62, 1.0)));

	// Up off it. Follow the turned look across the picture until it goes behind something.
	vec3 r = reflect(v, n);
	r.y = max(r.y, 0.02);
	vec3 seen = sky(r);
	vec3 rv = normalize((VIEW_MATRIX * vec4(r, 0.0)).xyz);
	float reach = 0.4 + far * 0.1;
	vec3 q = VERTEX;
	for (int i = 0; i < STEPS; i++) {
		vec3 was = q;
		q += rv * reach;
		vec4 c = PROJECTION_MATRIX * vec4(q, 1.0);
		vec2 s = c.xy / c.w * 0.5 + 0.5;
		if (c.w < 0.05 || s.x < 0.0 || s.x > 1.0 || s.y > 1.0 || s.y < 0.0) break;
		float there = off(s, INV_PROJECTION_MATRIX);
		float gap = -q.z - there;
		if (gap > 0.0 && gap < reach * 1.5 + 0.3 && there > far * 0.7) {     // not your own hands
			// Between the last step and this one: close in on where it goes behind.
			vec3 a = was, b = q;
			for (int k = 0; k < 5; k++) {
				q = (a + b) * 0.5;
				c = PROJECTION_MATRIX * vec4(q, 1.0);
				s = c.xy / c.w * 0.5 + 0.5;
				gap = -q.z - off(s, INV_PROJECTION_MATRIX);
				if (gap > 0.0) b = q; else a = q;
			}
			if (gap < reach * 0.35 + 0.2) {
				vec2 rim = smoothstep(vec2(0.0), vec2(0.08), s) * smoothstep(vec2(1.0), vec2(0.92), s);
				seen = mix(seen, textureLod(drawn, s, 0.0).rgb, rim.x * rim.y);
				break;
			}
			q = b;
		}
		reach *= 1.3;
	}
	float shine = 0.02 + 0.98 * pow(1.0 - clamp(dot(-v, n), 0.0, 1.0), 4.2);
	vec3 c = mix(bed, seen * 0.94, clamp(shine, 0.0, 1.0));
	c += sun_light.rgb * pow(max(dot(r, sun_way), 0.0), 420.0) * 1.6;

	// White only where it breaks: running water against the bank, a stone or a leg.
	float shoal = smoothstep(0.1, 0.0, depth) * smoothstep(0.12, 0.5, speed);
	float lace = noise(p * vec2(7.0, 4.5)) * 0.6 + noise(p * vec2(17.0, 11.0) + 4.0) * 0.4;
	c = mix(c, vec3(0.75, 0.76, 0.72) * light, shoal * smoothstep(0.5, 0.72, lace) * 0.6);
	ALBEDO = c;
	ALPHA = smoothstep(0.0, 0.025, depth);
}
