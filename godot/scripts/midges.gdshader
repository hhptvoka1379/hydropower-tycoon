shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Midges dancing over the water. Every one of a swarm stands at its middle and is flown from there.
global uniform vec4 sun_light : source_color;

void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	vec3 at = MODEL_MATRIX[3].xyz;
	float t = TIME * (0.8 + c.w * 0.7) + c.x * 40.0;
	vec3 o = (c.xyz - 0.5) * vec3(1.7, 1.3, 1.7);
	o += vec3(sin(t * 1.7 + c.y * 9.0), sin(t * 3.1 + c.z * 9.0) * 0.9, cos(t * 1.3 + c.x * 9.0)) * 0.24;
	o += vec3(sin(t * 7.0), cos(t * 9.0), sin(t * 8.0 + 2.0)) * 0.035;
	o.y += sin(TIME * 0.6 + at.z) * 0.15;      // the whole swarm rises and sinks
	vec4 v = VIEW_MATRIX * vec4(at + o, 1.0);
	float far = -v.z;
	v.xy += VERTEX.xy * step(far, 18.0) * (0.6 + c.w * 0.6) * (0.7 + far * 0.13);      // never so small that it is lost
	POSITION = PROJECTION_MATRIX * v;
}
void fragment() {
	ALBEDO = mix(vec3(0.09, 0.075, 0.06), sun_light.rgb, 0.55 * sun_light.a);
}
