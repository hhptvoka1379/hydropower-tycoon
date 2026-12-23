shader_type fog;
// Mist that lies in the low ground. weather.gd fills in the ground and what the hour asks for.
uniform sampler2D ground : filter_linear, repeat_disable;     // r the ground, g the same smoothed out wide
uniform vec4 area;           // corner and size of what `ground` covers
uniform float thick = 0.0;   // how much light a metre of it stops, down in the hollows
uniform float tall = 2.0;    // it halves about every so many metres up
uniform float banks = 0.5;   // 0 an even veil, 1 broken into separate drifts
uniform vec3 tint = vec3(0.9);
uniform vec3 eye;
global uniform vec4 wind;

float hash(vec3 p) {
	p = fract(p * 0.3183 + vec3(0.11, 0.17, 0.13));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
float noise(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void fog() {
	vec3 p = WORLD_POSITION;
	vec2 g = texture(ground, (p.xz - area.xy) / area.zw).rg;
	vec3 q = p - vec3(wind.x, 0.0, wind.y) * TIME * 0.35;
	float n = noise(q * vec3(0.05, 0.09, 0.05)) * 0.65 + noise(q * vec3(0.17, 0.3, 0.17) + TIME * 0.03) * 0.35;
	// Its upper side heaves, so it stands higher in some places than others.
	float up = max(p.y - g.g + (0.5 - n) * tall * 2.6, 0.0);
	float d = exp2(-up / tall);
	d *= mix(0.45, 1.0, clamp((g.g - g.r) * 1.3, 0.0, 1.0));
	d *= mix(1.0, smoothstep(0.36, 0.66, n) * 1.7, banks);
	d *= smoothstep(1.5, 20.0, distance(p, eye));      // it opens round you
	DENSITY = d * thick;
	ALBEDO = tint;
}
