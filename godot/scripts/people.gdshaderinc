// The two stuffs of everybody: painted ceramic for skin, hair, buttons and boots; woven cloth for what is worn.
// Pieces of cloth come from weave.gd.
uniform sampler2DArray weave : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float fine = 1.0;            // Hob's threads are finer than ours

varying float cloth;                 // 0 glazed, 1 cloth
varying float flesh;                 // how much light goes a little way in
varying float nap;                   // how much the edges light up
varying float dull;                  // of the glaze

const float NEAR = 3.0;              // threads begin to fade here, and are gone at FAR
const float FAR = 8.0;

// Metres to one piece of each kind: linen, twill, knit, felt, leather, crackle.
float piece(int kind) {
	return (kind == 0 ? 0.036 : kind == 1 ? 0.046 : kind == 2 ? 0.046 : kind == 3 ? 0.05 : kind == 4 ? 0.022 : 0.11) * fine;
}

float nap_of(int kind) {
	return kind == 0 ? 0.25 : kind == 1 ? 0.75 : kind == 2 ? 0.7 : kind == 3 ? 1.0 : 0.1;
}

// Bend a normal by how fast the height changes from one dot of the screen to the next.
vec3 bump(vec3 n, vec3 px, vec3 py, vec2 dh) {
	vec3 a = cross(py, n);
	vec3 b = cross(n, px);
	float det = dot(px, a);
	return normalize(abs(det) * n - sign(det) * (dh.x * a + dh.y * b));
}

// Colour lies deeper where glaze has run together, and paler where it is thin.
vec3 glazed(vec3 c, float hollow) {
	vec3 deep = c * c / max(max(c.r, max(c.g, c.b)), 0.05);
	return mix(c, deep * 0.82, clamp(hollow, 0.0, 1.0)) * (1.0 + 0.10 * clamp(-hollow, 0.0, 1.0));
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	float nv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 lit = LIGHT_COLOR * ATTENUATION;
	if (cloth > 0.5) {
		float w = clamp((nl + 0.12) / 1.12, 0.0, 1.0);
		float edge = 1.0 - nv;
		DIFFUSE_LIGHT += lit / PI * (w + nap * edge * edge * edge * (0.25 + 0.75 * w));
	} else {
		vec3 soft = vec3(0.34, 0.13, 0.08) * flesh;
		DIFFUSE_LIGHT += lit / PI * clamp((vec3(nl) + soft) / (1.0 + soft), 0.0, 1.0);
		float through = pow(clamp(dot(VIEW, -LIGHT), 0.0, 1.0), 3.0) * clamp(flesh - 0.6, 0.0, 1.0);
		DIFFUSE_LIGHT += lit / PI * through * vec3(1.6, 0.5, 0.3);
		float slant = 0.045 + 0.6 * pow(1.0 - nv, 5.0);
		if (SPECULAR_AMOUNT < 0.01) {        // the sky's own light: the whole of it lies in the glaze, softly
			vec3 r = reflect(-VIEW, NORMAL);
			SPECULAR_LIGHT += LIGHT_COLOR * slant * (1.0 - dull) * 2.2 * smoothstep(-0.05, 0.75, dot(r, LIGHT));
		} else if (nl > 0.0) {
			vec3 h = normalize(VIEW + LIGHT);
			float nh = clamp(dot(NORMAL, h), 0.0, 1.0);
			float a = mix(0.05, 0.30, dull);
			float d = nh * nh * (a * a - 1.0) + 1.0;
			SPECULAR_LIGHT += lit * nl * min(slant, 0.10) * min(a * a / (PI * d * d), 6.0) * 0.55;
		}
	}
}
