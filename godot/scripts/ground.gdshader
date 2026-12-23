shader_type spatial;
render_mode specular_disabled;
// One ground for the whole valley. Land bakes where mud, way, stones and plough lie (`splat`) and the
// colour of what grows (`tint`), a texel to the metre; `grain` gives each of them its texture.
uniform sampler2D splat : filter_linear, repeat_disable;
uniform sampler2D tint : source_color, filter_linear, repeat_disable;
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mend : source_color, filter_linear, repeat_disable;      // what comes back once the stream runs, and how much
uniform vec2 eased;         // how far that is, below the first jam and above it
uniform float weir;         // where that jam lies
uniform vec2 from;
uniform vec2 size;
varying vec3 w;

void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	// The same picture three times, at sizes and angles that never line up, hides that it repeats.
	vec4 a = texture(grain, w.xz * 0.29);
	vec4 b = texture(grain, mat2(vec2(0.82, 0.57), vec2(-0.57, 0.82)) * w.xz * 0.083);
	vec4 c = texture(grain, mat2(vec2(0.31, -0.95), vec2(0.95, 0.31)) * w.xz * 0.0137);
	float far = smoothstep(12.0, 70.0, length(VERTEX));
	vec4 g = mix(a * 0.62 + b * 0.38, b * 0.45 + c * 0.55, far);
	vec2 u = (w.xz - from + (c.ga - b.ga) * 2.4 + (b.rb - 0.45) * 1.1 + 0.5) / size;
	vec4 s = texture(splat, u);
	float inside = step(0.0, min(min(u.x, u.y), min(1.0 - u.x, 1.0 - u.y)));
	s *= inside;
	vec4 back = texture(mend, u);
	back.a *= inside * (w.z > weir ? eased.x : eased.y);
	vec3 grass = mix(texture(tint, u).rgb, back.rgb, back.a);
	s.r *= 1.0 - 0.85 * back.a;
	if (inside < 0.5) {        // other people's fields, too far off to be more than patches
		vec2 f = mat2(vec2(0.94, 0.34), vec2(-0.34, 0.94)) * w.xz / vec2(74.0, 52.0);
		float which = fract(sin(dot(floor(f), vec2(12.9, 78.2))) * 43758.5);
		grass = mix(vec3(0.13, 0.22, 0.035), which < 0.75 ? vec3(0.22, 0.27, 0.06) : vec3(0.17, 0.11, 0.06), which < 0.75 ? which : 0.8);
		vec2 rim = abs(fract(f) - 0.5) * vec2(74.0, 52.0);
		grass = mix(grass, vec3(0.035, 0.06, 0.018), max(step(35.6, rim.x), step(24.6, rim.y)));
	}
	grass *= 0.32 + 0.95 * g.r;
	// Edges break up along the grain: stones stand proud, grass creeps in over mud.
	float mud = smoothstep(0.28, 0.62, s.r + (g.g - g.r) * 0.55);
	float way = smoothstep(0.3, 0.6, s.g + (g.a - g.r) * 0.6);
	float stones = smoothstep(0.35, 0.55, s.b + (g.b - 0.45) * 0.7);
	float soil = smoothstep(0.3, 0.6, s.a + (g.a - g.r) * 0.45);
	vec3 col = grass;
	col = mix(col, mix(vec3(0.055, 0.034, 0.02), vec3(0.2, 0.135, 0.082), g.a), soil);
	col = mix(col, mix(vec3(0.035, 0.026, 0.017), vec3(0.145, 0.108, 0.07), g.g), mud);
	col = mix(col, mix(vec3(0.115, 0.08, 0.05), vec3(0.34, 0.26, 0.17), g.a * 0.6 + g.r * 0.25 + c.g * 0.25), way);
	col = mix(col, mix(vec3(0.05, 0.045, 0.036), vec3(0.34, 0.31, 0.25), g.b), stones);
	ALBEDO = col;
	ROUGHNESS = 1.0;
}
