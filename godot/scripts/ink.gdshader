shader_type canvas_item;
// The finish laid over the picture: a slight drag of the brush, and scratched ink where it is dark.
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform float strength = 1.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float scratch(vec2 p, float angle, float seed) {
	float s = sin(angle), c = cos(angle);
	p = mat2(vec2(c, -s), vec2(s, c)) * p;
	p.y += noise(vec2(p.x * 0.012, floor(p.y / 40.0))) * 14.0;
	return smoothstep(0.7, 0.92, noise(vec2(p.x * 0.016 + seed, p.y * 0.42)));
}
void fragment() {
	vec2 px = SCREEN_UV / SCREEN_PIXEL_SIZE * (900.0 * SCREEN_PIXEL_SIZE.y);
	vec2 drag = vec2(noise(px * vec2(0.05, 0.16)) - 0.5, noise(px * vec2(0.16, 0.05) + 9.0) - 0.5) * 0.0034 * strength;
	vec3 c = texture(screen, SCREEN_UV + drag).rgb;
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	float dark = 1.0 - smoothstep(0.05, 0.42, l);
	float mid = 1.0 - smoothstep(0.2, 0.62, l);
	float ink = scratch(px, 1.42, 0.0) * mid * 0.3 + scratch(px, 1.05, 5.0) * dark * 0.35 + scratch(px, -1.2, 11.0) * dark * 0.3;
	float cut = scratch(px, 1.25, 23.0) * dark * 0.1;
	c *= 1.0 - ink * strength;
	c += cut * strength * vec3(0.7, 0.64, 0.5);
	c *= 0.975 + 0.05 * noise(px * 0.9);
	vec2 e = SCREEN_UV - 0.5;
	c *= 1.0 - dot(e, e) * 0.42;
	COLOR = vec4(c, 1.0);
}
