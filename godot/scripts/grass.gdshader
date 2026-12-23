shader_type spatial;
render_mode cull_disabled, specular_disabled;
void vertex() {
	float up = VERTEX.y;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.x += up * up * (0.05 * sin(TIME * 1.3 + w.x * 0.5 + w.z * 0.35) + 0.015 * sin(TIME * 3.7 + w.z * 2.0));
}
void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.2)) * 1.15;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 1.0;
}
