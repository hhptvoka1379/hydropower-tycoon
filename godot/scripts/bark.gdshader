shader_type spatial;
// Everything timber.gd makes: bark by kind, bare and torn wood, growth rings, moss, mud, wet, leaves, silt.
// What each corner carries is set out at the top of timber.gd.
uniform float wet_line = -0.2;      // the height, in the world, that the water has reached
varying vec3 wpos;
varying flat int kind;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
// Joins up with itself every `turn` cells, so there is no seam down the log.
float noise(vec2 p, float turn) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mod(i.x, turn), b = mod(i.x + 1.0, turn);
	return mix(mix(hash(vec2(a, i.y)), hash(vec2(b, i.y)), f.x), mix(hash(vec2(a, i.y + 1.0)), hash(vec2(b, i.y + 1.0)), f.x), f.y);
}
// Oak and alder: plates with furrows between. Gives height and a tone for each plate.
vec2 plates(vec2 at, float rad, float wide, float tall) {
	float n = max(4.0, round(6.283 * rad / wide));
	float x = at.x * n + (noise(vec2(at.x * n, at.y / tall * 1.7), n) - 0.5) * 0.7 + (noise(vec2(at.x * n * 3.0, at.y / tall * 6.0), n * 3.0) - 0.5) * 0.35;
	float col = mod(floor(x), n);
	float y = at.y / tall * (0.75 + 0.5 * hash(vec2(col, 3.0))) + hash(vec2(col, 9.0)) * 17.0;
	y += (noise(vec2(at.x * n * 2.0, at.y / tall * 3.0), n * 2.0) - 0.5) * 0.5;
	float side = min(fract(x), 1.0 - fract(x)) * wide;
	float end = min(fract(y), 1.0 - fract(y)) * tall * 0.8;
	float h = min(smoothstep(0.0, wide * 0.38, side), 0.45 + 0.55 * smoothstep(0.0, wide * 0.3, end));      // furrows run deep, cross cracks do not
	return vec2(h, hash(vec2(col, floor(y))));
}
// Ash and willow: ridges that part and meet again in long diamonds.
vec2 net(vec2 at, float rad, float wide, float tall) {
	float n = max(3.0, round(6.283 * rad / wide));
	vec2 p = vec2(at.x * n, at.y / tall);
	p += (vec2(noise(p * vec2(1.0, 1.6), n), noise(p * vec2(1.0, 2.1) + vec2(0.0, 40.0), n)) - 0.5) * 0.9;
	vec2 q = abs(fract(vec2(p.x + p.y, p.x - p.y)) - 0.5) * 2.0;
	return vec2(smoothstep(0.05, 0.8, max(q.x, q.y)), noise(p * 2.0, n * 2.0));
}
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	kind = int(round(COLOR.r * 255.0 / 16.0));
}
void fragment() {
	float bare = COLOR.g, moss = COLOR.b, end = COLOR.a;
	float rad = UV2.x, seed = floor(UV2.y), mud = fract(UV2.y);
	float far = length(VERTEX);
	float near = 1.0 - smoothstep(3.0, 14.0, far);      // fine marks go before they can shimmer
	float n = max(4.0, round(6.283 * rad / 0.05));
	vec2 at = vec2(UV.x, UV.y + seed * 3.7);
	float h = 1.0;          // 0 in a furrow, 1 on the face
	float deep = 0.0;       // how deep those furrows are, in metres
	vec3 c;
	if (kind == 6) {        // dead leaves and reeds: UV.x picks the colour, UV.y runs foot to tip
		c = mix(vec3(0.085, 0.05, 0.026), vec3(0.24, 0.105, 0.032), smoothstep(0.0, 0.35, UV.x));
		c = mix(c, vec3(0.36, 0.28, 0.14), smoothstep(0.35, 0.65, UV.x));
		c = mix(c, vec3(0.13, 0.15, 0.045), smoothstep(0.75, 1.0, UV.x));
		c *= 0.65 + 0.5 * UV.y;
	} else if (kind == 7) { // silt with leaf litter trodden into it, UV in metres
		float a = noise(UV * 7.0, 4096.0), b = noise(UV * 45.0 + 9.0, 4096.0);
		c = mix(vec3(0.05, 0.037, 0.024), vec3(0.13, 0.1, 0.066), a);
		c = mix(c, mix(vec3(0.17, 0.085, 0.03), vec3(0.2, 0.16, 0.085), a), smoothstep(0.55, 0.75, b) * 0.5 * near);
		h = a * 0.6 + b * 0.4;
		deep = 0.02;
	} else if (end > 0.5) { // end grain, UV in metres from the pith
		float d = length(UV), turn = atan(UV.y, UV.x) / 6.2832 + 0.5;
		float wob = noise(vec2(turn * 9.0, seed), 9.0);
		float ring = 0.5 + 0.5 * cos((d + (wob - 0.5) * 0.02) * 6.2832 / 0.011);
		float heart = 1.0 - smoothstep(0.55, 0.72, d / rad + (wob - 0.5) * 0.12);
		vec3 sap = vec3(0.4, 0.3, 0.165), core = vec3(0.27, 0.185, 0.095);
		if (kind == 0) core = vec3(0.17, 0.1, 0.05);
		if (kind == 2) { sap = vec3(0.4, 0.24, 0.125); core = vec3(0.3, 0.155, 0.07); }
		if (kind == 5) { sap = vec3(0.23, 0.215, 0.19); core = vec3(0.19, 0.175, 0.155); }
		c = mix(sap, core, heart);
		float ray = turn * 11.0, cell = floor(ray);      // cracks that opened as it dried
		float crack = smoothstep(0.13, 0.03, abs(fract(ray) - 0.5) * d / rad * 1.6) * step(0.5, hash(vec2(cell, seed))) * smoothstep(0.08, 0.35, d / rad);
		h = mix(1.0, ring, 0.35 * near) * (1.0 - crack);
		c *= 0.72 + 0.3 * noise(UV * 26.0 + seed, 4096.0);
		deep = 0.004;
	} else {
		vec3 low, high;
		vec2 b;
		if (kind == 0) { b = plates(at, rad, 0.052, 0.17); low = vec3(0.06, 0.047, 0.035); high = vec3(0.31, 0.265, 0.205); deep = 0.014; }
		else if (kind == 1) { b = net(at, rad, 0.05, 0.24); low = vec3(0.15, 0.138, 0.108); high = vec3(0.35, 0.33, 0.27); deep = 0.007; }
		else if (kind == 2) { b = plates(at, rad, 0.034, 0.05); low = vec3(0.055, 0.044, 0.036); high = vec3(0.245, 0.2, 0.165); deep = 0.006; }
		else if (kind == 3) { b = net(at, rad, 0.085, 0.42); low = vec3(0.095, 0.077, 0.049); high = vec3(0.32, 0.268, 0.18); deep = 0.016; }
		else {              // birch: white, with short dark bars and black scars
			float row = at.y / 0.028, bar = hash(vec2(floor(row), 5.0));
			float dash = smoothstep(0.62, 0.68, noise(vec2(at.x * 13.0, floor(row) * 3.1), 13.0)) * step(0.4, bar) * smoothstep(0.5, 0.25, abs(fract(row) - 0.5));
			float scar = smoothstep(0.74, 0.86, noise(vec2(at.x * 4.0, at.y * 3.2), 4.0) * 0.8 + noise(vec2(at.x * 12.0, at.y * 14.0), 12.0) * 0.25);
			b = vec2(1.0 - max(dash * 0.8 * near, scar), noise(vec2(at.x * 4.0, at.y * 5.0), 4.0));
			low = vec3(0.04, 0.036, 0.032); high = vec3(0.5, 0.475, 0.41); deep = 0.004;
		}
		h = mix(0.7, b.x, near * smoothstep(0.02, 0.05, rad) * 0.7 + (kind == 4 ? 0.3 : 0.15));
		float grit = noise(vec2(at.x * n * 5.0, at.y * 40.0), n * 5.0) * 0.5 + noise(vec2(at.x * n * 14.0, at.y * 190.0), n * 14.0) * 0.5;
		c = mix(low, high, h) * (0.75 + 0.4 * b.y) * mix(1.0, (kind == 4 ? 0.9 : 0.75) + (kind == 4 ? 0.2 : 0.5) * grit, near);
		// Bark gone: it comes away in ragged patches with the pale wood under it.
		float edge = noise(vec2(at.x * 5.0, at.y * 2.6), 5.0) * 0.72 + noise(vec2(at.x * n, at.y * 13.0), n) * 0.28;
		float gone = kind == 5 ? 1.0 : smoothstep(edge - 0.03, edge + 0.03, bare * 1.12 - 0.06);
		if (gone > 0.0) {
			float grain = noise(vec2(at.x * n * 3.0, at.y * 2.3), n * 3.0) * 0.6 + noise(vec2(at.x * n * 8.0, at.y * 6.0), n * 8.0) * 0.4;
			vec3 wood = vec3(0.56, 0.45, 0.285);          // pale where it is torn, greyer where it has lain bare
			if (kind == 0) wood = vec3(0.47, 0.335, 0.19);
			if (kind == 2) wood = vec3(0.52, 0.35, 0.205);
			wood = mix(wood * vec3(0.62, 0.62, 0.68), wood, smoothstep(0.55, 1.0, bare));
			if (kind == 5) wood = vec3(0.36, 0.345, 0.31);
			float split = smoothstep(0.3, 0.2, noise(vec2(at.x * n, at.y * 0.7), n)) * near;
			wood *= (0.6 + 0.6 * grain) * (1.0 - 0.7 * split);
			c = mix(c, wood, gone);
			h = mix(h, 0.25 + 0.3 * grain - 0.25 * split, gone);
		}
	}
	if (kind < 6) {
		float tuft = 0.5, tip = 0.5;
		if (moss + mud > 0.05) {
			vec2 q = end > 0.5 ? UV + 50.0 : vec2(UV.x * round(6.283 * rad * 10.0 + 1.0) / 10.0, at.y);
			float turn = end > 0.5 ? 4096.0 : round(6.283 * rad * 10.0 + 1.0);
			tuft = noise(q * 10.0, turn) * 0.7 + noise(q * 30.0, turn * 3.0) * 0.3;
			tip = noise(q * 110.0, turn * 11.0);
		}
		float m = smoothstep(0.42, 0.56, moss * 0.85 + (tuft - 0.5) * 0.7);
		c = mix(c, mix(vec3(0.045, 0.062, 0.012), vec3(0.17, 0.2, 0.04), mix(0.5, tip, near)) * (0.7 + 0.6 * tuft), m);
		h = mix(h, 0.8 + 0.5 * tip * near, m);
		float cake = smoothstep(0.4, 0.62, mud + (tuft - 0.5) * 0.55 - h * 0.12);
		c = mix(c, vec3(0.105, 0.078, 0.05) * (0.7 + 0.5 * tip), cake * 0.92);
	}
	// Under the water's mark all of it is dark, with a scummy line where the top of the water stood.
	float lap = wpos.y - wet_line + (noise(wpos.xz * 5.0, 4096.0) - 0.5) * 0.14;
	float wet = 1.0 - smoothstep(-0.05, 0.05, lap);
	float slime = wet * smoothstep(-0.5, -0.02, lap);
	c = mix(c, c * vec3(0.6, 0.72, 0.42), slime * 0.7);
	c *= mix(1.0, 0.46, wet);
	ALBEDO = c * mix(0.6, 1.0, clamp(h, 0.0, 1.0));
	ROUGHNESS = mix(0.95, 0.42, wet);
	SPECULAR = mix(0.15, 0.45, wet);
	// Lean the surface by how the height changes across the screen.
	float up = h * deep * near;
	vec3 px = dFdx(VERTEX), py = dFdy(VERTEX);
	vec3 rx = cross(py, NORMAL), ry = cross(NORMAL, px);
	float area = dot(px, rx);
	vec3 slope = sign(area) * (dFdx(up) * rx + dFdy(up) * ry);
	NORMAL = normalize(abs(area) * NORMAL - slope);
}
