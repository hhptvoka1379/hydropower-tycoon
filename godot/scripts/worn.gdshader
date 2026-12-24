shader_type spatial;
render_mode cull_disabled;
// The modelled people: their own painted pictures, with ceramic and cloth laid over them. worn.gd makes the mask.
#include "res://scripts/people.gdshaderinc"

uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap;
uniform sampler2D mask : filter_nearest;             // red: which stuff, as in body.gd; green and blue: metres to the whole picture, across and down

const float WHOLE = 8.0;

void fragment() {
	vec4 m = texture(mask, UV);
	int kind = int(m.r * 255.0 + 0.5);
	vec3 c = texture(paint, UV).rgb;
	vec3 o = texture(orm, UV).rgb;
	vec3 t = texture(relief, UV).rgb * 2.0 - 1.0;
	t.z = sqrt(max(0.0, 1.0 - dot(t.xy, t.xy)));
	t.xy *= kind == 0 ? 0.5 : 1.0;                    // porcelain has no pores
	vec3 n = normalize(TANGENT * t.x + BINORMAL * t.y + NORMAL * t.z);
	vec2 whole = m.gb * WHOLE;
	vec2 ux = dFdx(UV) * whole;
	vec2 uy = dFdy(UV) * whole;
	float far = length(VERTEX);
	int k = kind < 2 ? 5 : kind - 2;
	float here = 1.0 - (kind < 2 ? smoothstep(0.5, 1.3, far) : smoothstep(NEAR, FAR, far));
	vec3 w = vec3(0.5);
	if (here > 0.0) {
		float s = 1.0 / piece(k);
		w = textureGrad(weave, vec3(UV * whole * s, float(k)), ux * s, uy * s).rgb;
	}
	cloth = kind < 2 ? 0.0 : 1.0;
	if (kind < 2) {
		flesh = kind == 0 ? 0.6 : 0.0;
		nap = 0.0;
		dull = clamp(o.g * 0.7 - 0.05, 0.1, 0.5);
		if (kind == 0) {
			c = mix(c, vec3(0.80, 0.56, 0.46), 0.30 * smoothstep(0.08, 0.24, dot(c, vec3(0.3, 0.6, 0.1))));     // a pale ground under the painter's colours
		}
		c = glazed(c, (1.0 - o.r) * 0.5);
		c *= 1.0 - 0.10 * here * (1.0 - w.b);
		n = normalize(n + NORMAL * 2.0 * max(0.0, 0.35 - dot(n, VIEW)));         // painted relief turned from the eye would mirror the sky, as under a chin
	} else {
		flesh = 0.0;
		dull = 1.0;
		nap = nap_of(k);
		c *= mix(1.0, 0.62 + 0.62 * w.b, here);
		vec2 rise = (w.rg - 0.5) * 4.0 * here;
		n = bump(n, dFdx(VERTEX), dFdy(VERTEX), vec2(dot(rise, ux), dot(rise, uy)));
	}
	ALBEDO = c;
	NORMAL = n;
	AO = kind < 2 ? mix(1.0, o.r, 0.6) : o.r;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
