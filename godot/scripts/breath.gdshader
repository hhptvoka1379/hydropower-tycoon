shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
// One puff of breath, over and over. The instance stands at the mouth and faces where they face.
uniform float cold = 1.0;
global uniform vec4 wind;
varying float age;

float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1137)); p += dot(p, p.yx + 33.3); return fract((p.x + p.y) * p.x); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	age = fract(TIME / 3.6 + INSTANCE_CUSTOM.x) * 1.9;      // out for half the time, then nothing
	vec3 at = MODEL_MATRIX[3].xyz;
	float big = length(MODEL_MATRIX[0].xyz);
	float t = min(age, 1.0);
	at -= normalize(MODEL_MATRIX[2].xyz) * 0.25 * sqrt(t) * big;
	at += vec3(wind.x * 0.12, 0.13, wind.y * 0.12) * t * t;
	vec2 q = VERTEX.xy * mix(0.05, 0.42, sqrt(t)) * big * step(age, 1.0);
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(at, 1.0) + vec4(q, 0.0, 0.0));
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float n = noise(UV * 3.5 + vec2(age * 0.8, -age * 1.4));
	float a = smoothstep(1.0, 0.1, length(p) + (n - 0.5) * 0.7);
	ALBEDO = vec3(0.72, 0.75, 0.78);
	ALPHA = a * cold * 0.34 * smoothstep(0.0, 0.08, age) * (1.0 - smoothstep(0.25, 1.0, age));
}
