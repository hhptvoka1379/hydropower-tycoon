shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
// Things held up to be looked at carry their own light, high on the left, whatever the hour.
// Colour comes from the points of the mesh; the less solid the colour, the more it shines.
uniform float day = 1.0;

void vertex() {
	Z_CLIP_SCALE = 0.3;      // drawn before anything you happen to stand against
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float key = max(dot(n, normalize(vec3(-0.45, 0.7, 0.62))), 0.0);
	float shine = pow(max(dot(n, normalize(vec3(-0.25, 0.42, 0.9))), 0.0), 22.0) * (1.0 - COLOR.a) * 0.9;
	vec3 c = COLOR.rgb;
	ALBEDO = (c * (vec3(0.5, 0.5, 0.53) + vec3(0.8, 0.76, 0.69) * key) + c * shine) * day;
}
