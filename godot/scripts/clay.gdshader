shader_type spatial;
render_mode cull_back;
// Bodies made of clay in body.gd: colour from the points; CUSTOM0 is where each point was modelled and which stuff
// it is, so that threads stay on the coat when the coat moves; CUSTOM1 which way it faced there, and how hollow it lies.
#include "res://scripts/people.gdshaderinc"

uniform float satin = 0.35;          // how dull the glaze on skin is: a face of few planes would flash

varying vec3 rest;
varying vec3 faced;
varying float hollow;
varying flat int kind;               // 0 skin, 1 any other glaze, then linen, twill, knit, felt, leather

void vertex() {
	rest = CUSTOM0.xyz;
	kind = int(CUSTOM0.w + 0.5);
	faced = CUSTOM1.xyz;
	hollow = CUSTOM1.w;
}

void fragment() {
	vec3 c = COLOR.rgb;
	c = mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
	vec3 rx = dFdx(rest);
	vec3 ry = dFdy(rest);
	float far = length(VERTEX);
	vec3 n = normalize(NORMAL);
	int k = kind < 2 ? 5 : kind - 2;
	float here = 1.0 - (kind < 2 ? smoothstep(0.3, 0.8, far) : smoothstep(NEAR, FAR, far));
	vec3 rise = vec3(0.0);
	float high = 0.0;
	if (here > 0.0) {
		float s = 1.0 / piece(k);
		vec3 w = pow(abs(normalize(faced)), vec3(6.0));
		w /= w.x + w.y + w.z;
		vec3 p = rest * s;
		vec3 dx = rx * s;
		vec3 dy = ry * s;
		float l = float(k);
		vec3 a = textureGrad(weave, vec3(p.zy, l), dx.zy, dy.zy).rgb;
		vec3 b = textureGrad(weave, vec3(p.xz, l), dx.xz, dy.xz).rgb;
		vec3 d = textureGrad(weave, vec3(p.xy, l), dx.xy, dy.xy).rgb;
		a.rg = (a.rg - 0.5) * 4.0 * w.x;
		b.rg = (b.rg - 0.5) * 4.0 * w.y;
		d.rg = (d.rg - 0.5) * 4.0 * w.z;
		rise = vec3(b.r + d.r, a.g + d.g, a.r + b.g) * here;
		high = a.b * w.x + b.b * w.y + d.b * w.z;
	}
	cloth = kind < 2 ? 0.0 : 1.0;
	if (kind < 2) {
		flesh = kind == 0 ? 0.6 + clamp(-hollow * 1.4, 0.0, 0.4) : 0.0;
		nap = 0.0;
		dull = kind == 0 ? satin : 0.3;
		c = glazed(c, hollow);
		c *= 1.0 - 0.10 * here * (1.0 - high);
	} else {
		flesh = 0.0;
		dull = 1.0;
		nap = nap_of(k);
		c *= mix(1.0, 0.62 + 0.62 * high, here) * (1.0 - 0.35 * clamp(hollow, 0.0, 1.0));
		n = bump(n, px, py, vec2(dot(rise, rx), dot(rise, ry)));
	}
	ALBEDO = c;
	NORMAL = n;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
