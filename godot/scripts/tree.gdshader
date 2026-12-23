shader_type spatial;
render_mode cull_disabled, specular_disabled;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.x += VERTEX.y * VERTEX.y * 0.0009 * sin(TIME * 0.9 + w.z * 0.2);
}
void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = 1.0;
}
