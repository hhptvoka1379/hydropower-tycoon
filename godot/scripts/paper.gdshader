shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D ink : filter_linear_mipmap_anisotropic;
uniform sampler2D paper : source_color, repeat_enable;
uniform sampler2D seen : filter_linear;
uniform sampler2D pen : hint_default_black, filter_linear;
uniform sampler2D jobs : hint_default_black, filter_linear_mipmap_anisotropic;
uniform bool is_map = false;
uniform vec2 me = vec2(-1.0);
uniform vec2 half_size = vec2(0.25, 0.35);
uniform float open = 1.0;
varying vec2 pos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	pos = VERTEX.xy;
	vec2 u = VERTEX.xy / half_size;
	VERTEX.z += u.x * u.x * 0.03 + sin(u.y * 3.0 + u.x) * 0.006 + (1.0 - open) * abs(u.x) * 0.3;
}
void fragment() {
	vec2 edge = half_size - abs(pos);
	float torn = (noise(pos * 90.0) - 0.4) * 0.007;
	if (min(edge.x, edge.y) < 0.004 + torn) discard;
	vec3 c = texture(paper, pos * 1.6 + 0.5).rgb;
	// Fold lines and thumbed edges.
	vec2 fold = abs(vec2(abs(pos.x) - (is_map ? half_size.x * 0.34 : 9.0), pos.y));
	c *= 1.0 - 0.16 * smoothstep(0.004, 0.0, min(fold.x, fold.y)) - 0.05 * smoothstep(0.02, 0.0, min(fold.x, fold.y));
	c *= mix(0.72, 1.0, smoothstep(0.0, 0.045, min(edge.x, edge.y) + noise(pos * 25.0) * 0.012));
	vec2 u = UV;
	vec4 cut = texture(ink, u);
	float a = cut.a * (1.0 - smoothstep(0.25, 0.7, cut.r));
	if (is_map) {
		float s = texture(seen, u).r;
		a *= smoothstep(0.35, 0.6, s + (noise(pos * 130.0) - 0.5) * 0.45);
		// Ink put there later shows wherever you have been or not.
		a = max(a, smoothstep(0.25, 0.65, texture(pen, u).r + (noise(pos * 500.0) - 0.5) * 0.3));
		// Your jobs, over everything: words on paper left clear for them, and red for the one in hand.
		vec3 j = texture(jobs, u).rgb;
		a = max(a * (1.0 - smoothstep(0.2, 0.8, j.g)), smoothstep(0.2, 0.7, j.r + (noise(pos * 700.0) - 0.5) * 0.22));
		c = mix(c, vec3(0.5, 0.05, 0.03), smoothstep(0.2, 0.7, j.b + (noise(pos * 700.0) - 0.5) * 0.22) * 0.92);
		// The mark you make for yourself: a small red cross.
		vec2 d = (u - me) * half_size * 2.0;
		d = mat2(vec2(0.76, 0.65), vec2(-0.65, 0.76)) * d;
		float cross_ = min(max(abs(d.x) - 0.0018, abs(d.y) - 0.012), max(abs(d.y) - 0.0018, abs(d.x) - 0.012));
		c = mix(c, vec3(0.55, 0.12, 0.07), smoothstep(0.0008, -0.0006, cross_));
	}
	c = mix(c, vec3(0.022, 0.016, 0.011), a * (0.86 + 0.14 * noise(pos * 400.0)));
	c *= 0.52;           // paper in the open would dazzle
	ALBEDO = FRONT_FACING ? c : texture(paper, pos).rgb * 0.7;
	EMISSION = c * 0.2;
	ROUGHNESS = 1.0;
}
