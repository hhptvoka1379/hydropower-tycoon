shader_type spatial;
render_mode cull_back;
// People. Like the plain clay, but faces (vertex alpha nought) keep a little light of their own while the
// sun is up, so that they can be read under a hat brim at midday. At dawn and dusk they dim with the rest.
global uniform vec4 sun_light;
uniform float lift = 0.42;

void fragment() {
	vec3 c = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) {
		c = mix(pow((c + vec3(0.055)) / 1.055, vec3(2.4)), c / 12.92, vec3(lessThan(c, vec3(0.04045))));
	}
	ALBEDO = c;
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
	EMISSION = c * lift * (1.0 - COLOR.a) * clamp(sun_light.a / 1.4, 0.0, 1.0);
}
