shader_type spatial;
render_mode cull_disabled, specular_disabled, world_vertex_coords;
// Every blade of grass in sight (grass.gd). The tiles hold only where blades could stand; what stands there, how tall and what
// colour comes from the place in the world, out of small pictures of the valley, so nothing changes when a tile moves on.
global uniform vec4 wind;      // which way it blows (x, z), how hard, how far the gusts have come
uniform sampler2D high : filter_linear, repeat_disable;       // the ground, a texel to the metre, as in all of these
uniform sampler2D grows : filter_nearest, repeat_disable;     // what grows there (grass.gd, the list of names), and a slow noise
uniform sampler2D way : filter_linear, repeat_disable;        // how trodden
uniform sampler2D tint : filter_linear, repeat_disable;       // the ground's own colour
uniform sampler2D mend : filter_linear, repeat_disable;       // what comes back once the stream runs, and how much
uniform sampler2D drift : filter_linear, repeat_enable;       // three noises, repeating
uniform vec2 from;
uniform vec2 size;
uniform vec2 eased;            // how far each meadow has come back, below the first jam and above it
uniform float weir;            // where that jam lies
uniform float season = 1.0;    // 0 raw early spring, 1 hay time
uniform float mown = -1e6;     // the scythes have come this far, going south
varying vec3 paint;
varying vec3 disc;             // where on a flower this is, and whether it has a yellow eye

const int PASTURE = 2, MEADOW = 3, DRY = 4, BOG = 5, BARLEY = 6, WHEAT = 7, FALLOW = 8, WOOD = 9, REED = 10, LOW_REED = 11, WITHY = 12;
const int TURF = 0, HAY = 1, RUSH = 2, CORN = 3, WEED = 4;

vec3 dice(ivec2 at, int n) {
	uvec3 v = uvec3(uint(at.x + 65536), uint(at.y + 65536), uint(n)) * 1664525u + 1013904223u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	v ^= v >> 16u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	return vec3(v >> 8u) / 16777216.0;
}

void vertex() {
	// VERTEX is the foot, UV where on the blade (side, up), CUSTOM0 the way to the middle of its tuft, ring and rank, number.
	vec2 foot = VERTEX.xz;
	vec2 out_ = -(MODEL_MATRIX * vec4(CUSTOM0.x, 0.0, CUSTOM0.y, 0.0)).xz;
	ivec2 spot = ivec2(round((foot - out_) * 32.0));      // the same for all of a tuft
	vec2 mid = vec2(spot) / 32.0;
	int ring = int(CUSTOM0.z);
	float rank = fract(CUSTOM0.z);
	float s = UV.x;
	float t = UV.y;
	vec3 a = dice(spot, 0);                       // the tuft's luck, height, hue
	vec3 b = dice(spot, int(CUSTOM0.w));          // the blade's own
	vec3 e = fract(b * vec3(61.7, 47.3, 83.9));

	ivec2 cell = ivec2(round(mid + (a.yz - 0.5) * 0.9 - from));
	vec4 what = texelFetch(grows, clamp(cell, ivec2(0), ivec2(size) - 1), 0);
	int land = int(what.r * 255.0 + 0.5);
	float n = what.g * 2.0 - 1.0;
	bool corn = land == BARLEY || land == WHEAT;
	if (corn) foot.y = round(foot.y * 2.0) * 0.5 + (b.x - 0.5) * 0.12;      // sown in rows along the lands
	vec2 uv = (foot - from + 0.5) / size;
	float ground = textureLod(high, uv, 0.0).r;
	float far = distance(CAMERA_POSITION_WORLD, vec3(foot.x, ground, foot.y));

	float here;                                    // each ring gives way to the next, blade by blade
	if (ring == 0) here = 1.0 - smoothstep(0.0, 2.5, far - 7.0 - 3.5 * rank);
	else if (ring == 1) here = smoothstep(0.0, 2.5, far - 6.0 - 3.5 * rank) * (1.0 - smoothstep(0.0, 4.0, far - 22.0 - 9.0 * rank));
	else here = smoothstep(0.0, 5.0, far - 20.0 - 9.0 * rank) * (1.0 - smoothstep(0.0, 10.0, far - 55.0 - 13.0 * rank));
	float worn = textureLod(way, uv, 0.0).r;
	if (land == 0 || here <= 0.0 || texelFetch(way, clamp(ivec2(round(foot - from)), ivec2(0), ivec2(size) - 1), 0).r > 0.2745) {
		VERTEX = vec3(foot.x, -500.0, foot.y);     // folded away to nothing
	} else {
		vec4 lush = textureLod(drift, mid / 43.0, 0.0);
		vec4 better = textureLod(mend, uv, 0.0);
		float back = better.a * (foot.y > weir ? eased.x : eased.y);
		vec3 under = mix(textureLod(tint, uv, 0.0).rgb, better.rgb, back);
		vec3 c = under * (1.15 + a.z * 0.2 + b.z * 0.15);

		int kind = TURF;
		float tall = 0.09 + a.y * 0.15;
		float kept = 1.0;                          // how many of the blades stand here
		float bloom = 0.0;                         // how many are flowers instead
		float clover = 0.0;
		if (land == REED || land == LOW_REED || ((land == BOG || land == WITHY) && a.x < 0.42 * (1.0 - back * 0.85))) {
			kind = RUSH;
			tall = (0.75 + a.y * 0.95) * (land == REED || land == WITHY ? 1.0 : 0.62);
			kept = 0.3;
			vec3 olive = vec3(0.5, 0.55, 0.23);
			c = n > -0.05 ? mix(olive, vec3(0.62, 0.42, 0.23), smoothstep(0.08, 0.4, n + a.z * 0.2)) : mix(olive, vec3(0.4, 0.58, 0.2), 0.8);
			c = mix(c, vec3(0.8, 0.71, 0.44), b.z * b.z * b.z * 0.7) * 1.15;
		} else if (land <= PASTURE) {
			clover = smoothstep(0.52, 0.66, lush.r);
			bloom = 0.004 + 0.045 * smoothstep(0.52, 0.7, lush.g);
			tall *= 0.75 + 0.6 * lush.b;
			if (land == PASTURE && a.x > 0.9) {
				kind = n > 0.2 ? WEED : HAY;
				tall = n > 0.2 ? 0.3 + a.y * 0.25 : 0.35;
			}
		} else if (land == MEADOW) {
			kind = HAY;
			tall = (0.42 + a.y * 0.36) * (0.75 + 0.5 * lush.b);
			clover = 0.5 * smoothstep(0.52, 0.66, lush.r);
			bloom = 0.005 + 0.035 * smoothstep(0.45, 0.72, lush.g);
		} else if (land == DRY) {
			kept = a.x < 0.45 * (1.0 - back) ? 0.0 : 1.0;
			kind = a.x > 0.8 - back * 0.7 ? HAY : TURF;
			tall = mix(0.1, 0.38, back) + a.y * mix(0.18, 0.34, back);
			clover = 0.5 * back * smoothstep(0.52, 0.66, lush.r);
			bloom = back * (0.005 + 0.035 * smoothstep(0.45, 0.72, lush.g));
		} else if (land == BOG) {
			if (a.z < back) { kind = HAY; tall = 0.2 + a.y * 0.28; }
		} else if (corn) {
			kind = CORN;
			tall = (land == BARLEY ? 0.4 : 0.55) + b.y * 0.14;
			kept = 0.5;
			c *= 1.08;
		} else if (land == FALLOW) {
			kept = a.x < 0.86 ? 0.0 : 1.0;
		} else if (land == WOOD) {
			kept = a.x < 0.35 ? 0.0 : 0.6;
			if (a.x > 0.62 && n <= 0.02) kind = WEED;
			tall = 0.24 + a.y * 0.2;
			bloom = n > 0.02 && a.x > 0.55 ? 0.12 : 0.0;
		}
		if (kind == WEED) {
			kept = 0.35;
			c = mix(vec3(0.42, 0.57, 0.22), vec3(0.54, 0.66, 0.28), a.z);
		}
		bool cut = land == DRY && foot.y + (lush.b - 0.5) * 1.5 < mown;
		bool flower = kept > 0.0 && b.x < bloom;
		bool leaf = !flower && !cut && b.x < bloom + clover * 0.4;

		// what the season has made of it
		float grown = mix(0.62, 1.0, season);
		float dead = 0.62;                         // how much of it is last year's
		if (kind == HAY) grown = mix(0.34, 1.0, season * season);
		else if (kind == RUSH) { grown = 0.8 + 0.2 * season; dead = 0.95; }
		else if (kind == CORN) { grown = mix(0.26, 1.0, season); dead = 0.0; }
		float up = tall * grown * (kind == RUSH || kind == CORN ? 0.6 + 0.4 * b.y : 0.4 + 0.6 * b.y);
		if (cut) up = 0.05 + 0.05 * b.y;
		up *= 1.0 - 0.6 * smoothstep(0.03, 0.27, worn);
		bool low = kind == TURF || cut;
		if (ring == 2 && (low || flower || leaf)) here = 0.0;
		if (!flower && e.x > kept) here = 0.0;

		float wide = kind == RUSH ? 0.009 : kind == CORN ? 0.0085 : kind == WEED ? 0.017 : kind == HAY ? 0.0052 : 0.0068;
		wide *= (0.7 + 0.6 * e.y) * (ring == 0 ? 1.0 + 0.05 * far : ring == 1 ? 1.4 + 0.11 * far : 3.0 + 0.09 * far);
		if (ring == 1 && low) wide *= 1.25;
		vec2 away = normalize(foot - CAMERA_POSITION_WORLD.xz + 0.001);
		float turn = b.z * TAU;
		vec2 dir = normalize(out_ * 9.0 + vec2(cos(turn), sin(turn)) + 0.001);
		vec2 side = normalize(mix(vec2(-dir.y, dir.x), vec2(-away.y, away.x), ring == 0 ? 0.35 : 0.8) + 0.001);
		disc = vec3(0.0);
		vec3 p = vec3(0.0);
		if (flower || leaf) {
			float open = 1.0;
			float r;
			vec3 face;
			if (leaf) {
				up = (0.045 + 0.05 * e.y) * mix(0.5, 1.0, season) + (kind == HAY ? up * 0.3 : 0.0);
				r = 0.017;
				face = normalize(vec3(away.x, 0.35, away.y));
				c = mix(vec3(0.27, 0.47, 0.19), vec3(0.36, 0.56, 0.24), e.z);
				dead = 0.3;
			} else {
				float when = 0.1 + e.y * (land == WOOD ? 0.12 : 0.2);
				open = cut ? 0.0 : smoothstep(0.0, 0.12, season * 0.31 + 0.11 - when);
				up = max(tall * grown * 0.95, 0.07) * (0.8 + 0.3 * e.z);
				r = 0.0135;
				face = normalize(vec3(away.x * 0.8, 0.75, away.y * 0.8));
				dead = 0.0;
				if (land == WOOD) c = vec3(0.5, 0.5, 0.86);
				else if (clover > 0.3 && e.x < 0.6) c = e.x < 0.25 ? vec3(0.7, 0.45, 0.58) : vec3(0.88, 0.87, 0.78);      // clover, red and white
				else if (when > 0.2 && kind == HAY) c = e.x < 0.35 ? vec3(0.6, 0.34, 0.25) : e.x < 0.6 ? vec3(0.62, 0.42, 0.6) : vec3(0.97, 0.95, 0.88);
				else if (e.x < 0.4) c = vec3(0.98, 0.84, 0.25);
				else { c = vec3(0.97, 0.95, 0.88); disc.z = 1.0; }
			}
			vec2 q = t > 0.99 ? vec2(0.0, 1.0) : t > 0.01 ? vec2(s * 0.95, 0.31) : vec2(s * 0.59, -0.81);      // five corners of a round thing
			disc.xy = q;
			r *= open * here * (1.0 + 0.07 * far) * (0.8 + 0.4 * e.z);
			p = vec3(-away.y, 0.0, away.x) * q.x * r + face * q.y * r;
			p.y += up * (0.3 + 0.7 * here);
			if (open * here <= 0.0) p = vec3(0.0);
		} else {
			up *= here;
			bool stem = kind == HAY && !cut && e.z > 0.8 && season > 0.5;
			float w = t > 0.99 ? 0.0 : t > 0.01 ? 0.78 : 1.0;
			if (stem) {                            // a thin stalk with a seed head
				w = t > 0.99 ? 0.0 : t > 0.01 ? 0.8 : 0.25;
				if (t > 0.01 && t < 0.99) t = 0.84;
				up *= 1.2;
			}
			float bend = (stem ? 0.08 : 0.12 + 0.5 * e.y) * (kind == RUSH ? 0.5 : 1.0);
			p = vec3(dir.x * bend * t * t, t - 0.35 * bend * t * t, dir.y * bend * t * t) * up;
			p.xz += side * s * w * wide * min(1.0, here * 3.0);
			c *= mix(0.55 + 0.25 * smoothstep(6.0, 30.0, far), 1.0, t);
			if (kind == HAY) c = mix(c, vec3(0.74, 0.63, 0.4) * (0.6 + 0.5 * c.g), season * season * (stem ? 0.8 : 0.5) * smoothstep(0.25, 0.8, p.y));      // ripe at the top
			if (cut) c = mix(c, vec3(0.68, 0.66, 0.36), 0.5);
			if (here <= 0.0) p = vec3(0.0);
		}
		if (season < 1.0) {
			dead *= (1.0 - season) * (0.8 + 0.8 * lush.b);
			if (!flower) c = mix(c, dot(c, vec3(0.45, 0.5, 0.05)) * vec3(1.0, 1.0, 0.7), 0.4 * (1.0 - season));
			c = mix(c, vec3(0.66, 0.59, 0.38) * dot(c, vec3(0.7)), clamp(dead, 0.0, 1.0));
			// The snow and the rain have laid the old growth flat, every patch its own way.
			if (kind != RUSH && kind != CORN) p.xz += vec2(cos(lush.r * 25.0), sin(lush.r * 25.0)) * (1.0 - season) * p.y * (0.3 + 0.7 * lush.g);
		}
		// A gust is a broad front that runs across the meadow; everything it reaches leans over and shivers.
		vec2 along = vec2(dot(mid, wind.xy), dot(mid, vec2(-wind.y, wind.x)));
		float gust = smoothstep(0.35, 0.8, textureLod(drift, vec2(along.x * 0.09 - wind.w, along.y * 0.035) / 8.0, 0.0).r);
		float shiver = sin(TIME * 2.1 + foot.x * 1.7 + foot.y * 2.3) * 0.3 + sin(TIME * 5.3 + foot.y * 4.1 + b.x * 2.0) * 0.12;
		float lean = (0.05 + gust * 0.42 + shiver * (0.12 + gust * 0.3)) * wind.z * p.y * p.y / (0.35 + max(p.y, 0.0));
		p.xz += wind.xy * lean;
		p.y -= lean * lean * 0.5 / max(p.y, 0.1);
		c *= 1.0 + gust * 0.22 * clamp(p.y, 0.0, 1.0);      // it shows its paler side
		paint = pow(max(c, vec3(0.0)), vec3(2.2)) * 1.15;
		VERTEX = vec3(foot.x, ground - 0.02, foot.y) + p;
	}
}

void fragment() {
	ALBEDO = mix(paint, vec3(0.75, 0.5, 0.05), disc.z * step(dot(disc.xy, disc.xy), 0.12));
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	BACKLIGHT = paint * 0.35;
	ROUGHNESS = 1.0;
}
