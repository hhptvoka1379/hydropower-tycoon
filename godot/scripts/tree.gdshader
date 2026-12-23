shader_type spatial;
render_mode cull_disabled, specular_disabled, world_vertex_coords;
global uniform vec4 wind;

void vertex() {
	vec3 foot = MODEL_MATRIX[3].xyz;
	float up = max(VERTEX.y - foot.y, 0.0);
	float out_ = length(VERTEX.xz - foot.xz);
	float gust = 0.5 + 0.5 * sin(dot(foot.xz, wind.xy) * 0.3 - wind.w * 3.0);
	// The whole tree gives a little; the far twigs give more, each in its own time.
	float sway = up * up * 0.0011 * (0.4 + gust + 0.5 * sin(TIME * 0.9 + foot.z));
	float twig = out_ * 0.012 * sin(TIME * 2.4 + VERTEX.x * 0.8 + VERTEX.z * 1.1 + VERTEX.y) * (0.3 + gust);
	VERTEX.xz += wind.xy * (sway + twig) * wind.z;
	VERTEX.y += twig * 0.6 * wind.z;
}
void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = 1.0;
}
