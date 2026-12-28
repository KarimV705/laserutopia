// The shader of the mockups. One program draws every variant; `style` picks the
// way the face is painted, `paint` its colours, `edge` how it meets the scene.
// Coordinates are pixels of the scene: 256 across, 192 down.
const FRAGMENT = `
precision highp float;
uniform sampler2D scene, face;
uniform vec2 canvas, faceSize, faceTexels;
uniform vec3 t0, t1, t2, t3, t4;
uniform int style, paint, edge;
uniform float time, appear;

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
vec2 hash2(vec2 p) { return vec2(hash(p), hash(p + 17.17)); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0, a = 0.5;
	for (int i = 0; i < 4; i++) { v += a * noise(p); p = p * 2.03 + 11.7; a *= 0.5; }
	return v;
}
float bayer(vec2 p) {
	vec2 a = mod(floor(p), 2.0), b = mod(floor(p / 2.0), 2.0);
	return (4.0 * mod(a.x * 2.0 + a.y * 3.0, 4.0) + mod(b.x * 2.0 + b.y * 3.0, 4.0)) / 16.0 + 0.03;
}
// Nearest cell: xy its middle, z how far from its wall, w its number.
vec4 cells(vec2 p) {
	vec2 i = floor(p), best = vec2(0), id = vec2(0);
	float d1 = 9.0, d2 = 9.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 c = i + vec2(x, y), at = c + 0.15 + 0.7 * hash2(c);
		float d = distance(p, at);
		if (d < d1) { d2 = d1; d1 = d; best = at; id = c; } else if (d < d2) d2 = d;
	}
	return vec4(best, d2 - d1, hash(id + 3.3));
}

vec3 bgAt(vec2 p) { return texture2D(scene, (floor(clamp(p, vec2(0), vec2(255, 191))) + 0.5) / vec2(256, 192)).rgb; }
vec3 raw(vec2 p) {
	vec2 f = (p - vec2(128.0 - faceSize.x / 2.0, 192.0 - faceSize.y)) / faceSize;
	if (f.x < 0.0 || f.x > 1.0 || f.y < 0.0 || f.y > 1.0) return vec3(0);
	return texture2D(face, f).rgb;
}
// Light that the scene throws on the bust.
vec3 ambient(vec2 p, float r) {
	vec3 c = vec3(0);
	for (int i = 0; i < 14; i++) {
		float a = float(i) * 2.4;
		c += bgAt(p + r * sqrt((float(i) + 0.5) / 14.0) * vec2(cos(a), sin(a)));
	}
	return c / 14.0;
}
// Brush strokes: the calmest of four quarters around the point.
float brush(vec2 p, float r) {
	float best = 9.0, tone = 0.0;
	for (int q = 0; q < 4; q++) {
		vec2 s = vec2(q == 0 || q == 2 ? 1.0 : -1.0, q < 2 ? 1.0 : -1.0);
		float m = 0.0, v = 0.0;
		for (int y = 0; y < 4; y++) for (int x = 0; x < 4; x++) {
			float l = raw(p + s * vec2(x, y) * r / 3.0).r;
			m += l; v += l * l;
		}
		m /= 16.0; v = v / 16.0 - m * m;
		if (v < best) { best = v; tone = m; }
	}
	return tone;
}
vec3 ramp(vec3 a, vec3 b, vec3 c, vec3 d, vec3 e, float t) {
	t = clamp(t, 0.0, 1.0) * 4.0;
	return t < 1.0 ? mix(a, b, t) : t < 2.0 ? mix(b, c, t - 1.0) : t < 3.0 ? mix(c, d, t - 2.0) : mix(d, e, t - 3.0);
}
vec3 place(float t) { return ramp(t0, t1, t2, t3, t4, t); }
vec3 pigment(float t) {
	if (paint == 1) return place(t);
	if (paint == 2) return ramp(vec3(.16, .11, .30), vec3(.45, .24, .32), vec3(.75, .46, .38), vec3(.92, .75, .60), vec3(.99, .95, .87), t);
	return ramp(vec3(.094, .133, .42), vec3(.23, .28, .61), vec3(.44, .53, .78), vec3(.78, .77, .90), vec3(.985, .98, 1.0), t);
}
float grey(vec3 c) { return dot(c, vec3(.3, .59, .11)); }

void main() {
	vec2 p = vec2(gl_FragCoord.x, canvas.y - gl_FragCoord.y) / canvas * vec2(256, 192);
	vec2 q = floor(p) + 0.5;
	vec3 bg = bgAt(p);

	// The bust casts a shadow on the scene, in the scene's own pixels.
	float shade = raw(q - vec2(7, -2)).b * 0.75;
	if (shade > bayer(q) * 0.9 + 0.12) bg = mix(bg, t0, 0.42);

	vec3 f = raw(p);
	float mask = f.g, depth = f.b;
	vec2 at = p;

	// --- how the bust meets the scene ---
	float rough = fbm(p * 0.13 + 3.0);
	float foot = smoothstep(193.0, 160.0, p.y + (rough - 0.5) * 34.0);
	float body, lip = 0.0, square = 0.0;
	if (edge == 0) {
		// Soft: thins out like wet paint.
		body = mask * smoothstep(0.36, 0.60, depth + (rough - 0.5) * 0.16) * foot;
	} else if (edge == 1) {
		// Chips: the plaster has come off in flakes.
		vec4 c = cells(p * 0.17 + rough * 0.7);
		vec4 c2 = cells(p * 0.17 + rough * 0.7 + vec2(0.12, 0.16));
		float keep = raw(c.xy / 0.17 - rough * 4.0).b - 0.5 + (c.w - 0.5) * 0.42 - (1.0 - smoothstep(196.0, 150.0, p.y)) * 0.55 * c.w;
		body = mask * smoothstep(0.02, 0.05, keep + 0.13);
		lip = body * (1.0 - smoothstep(0.03, 0.12, c.z)) * (1.0 - smoothstep(-0.10, 0.10, keep));
	} else {
		// Pixels: the bust falls apart into the squares of the scene.
		float side = 4.0;
		vec2 cell = floor(p / side);
		float r = hash(cell), slope = clamp((p.x - 128.0) / 90.0, -1.0, 1.0);
		vec2 mid = (cell + 0.5) * side;
		float dm = raw(mid).b;
		float loose = 0.66 + 0.15 * slope + smoothstep(150.0, 200.0, mid.y) * 0.45;
		square = smoothstep(loose + 0.20, loose - 0.10, dm);
		body = smoothstep(0.35, 0.65, mix(mask, raw(mid).g, step(0.3, square))) * step(square * 0.95, r);
		// Some squares have drifted off.
		vec2 from = mid - (0.35 + r) * vec2(13.0, -5.0) - vec2(2.0, 0.0);
		if (body < 0.5 && raw(from).b > 0.42 && raw(from).b < 0.8 && raw(from).g > 0.5 && hash(cell + 9.0) > 0.66) { body = 1.0; at = from; square = 1.0; }
		if (square > 0.45) at = at == p ? q : floor(at) + 0.5;
		foot = 1.0;
	}
	if (body < 0.004) { gl_FragColor = vec4(bg, 1); return; }

	// --- the paint ---
	float tone = style == 4 || square > 0.45 ? raw(at).r : brush(at, style == 0 ? 2.6 : 1.7);
	float wall = fbm(at * 0.9), stain = fbm(at * 0.045 + 7.0);
	vec3 light = ambient(p, 40.0);
	vec3 c;
	float crackA = cells(at * 0.075 + 0.35 * vec2(fbm(at * 0.1), fbm(at * 0.1 + 9.0)) * 2.0).z;
	float crackB = cells(at * 0.21 + 0.6 * fbm(at * 0.16)).z;
	// Cracks come and go: a whole net of them looks like tiles.
	float here = smoothstep(0.46, 0.58, fbm(at * 0.052 + 31.0));
	float cracks = max((1.0 - smoothstep(0.0, 0.028, crackA)) * here, 0.6 * (1.0 - smoothstep(0.0, 0.045, crackB)) * here * smoothstep(0.48, 0.62, stain));

	if (style == 0) {
		// Fresco: worn pigment on plaster.
		float t = tone + (stain - 0.5) * 0.16 + (wall - 0.5) * 0.10;
		c = pigment(mix(t, floor(t * 7.0 + 0.5) / 7.0, 0.45));
		float worn = smoothstep(0.55, 0.68, fbm(at * 0.075 + 21.0) + (wall - 0.5) * 0.25);
		c = mix(c, mix(pigment(0.86), light, 0.25), worn * 0.55);
		c = mix(c, pigment(0.10), cracks * 0.55);
		c += 0.05 * (noise(at * 2.6) - 0.5);
	} else if (style == 1) {
		// Mural: painted straight on the scene, which shows through.
		float t = tone * 0.92 + 0.04 + (stain - 0.5) * 0.12;
		vec3 own = pigment(t);
		float under = grey(bg) - 0.5;
		c = own + under * 0.26 * (1.0 - tone * 0.55);
		c = mix(c, place(t), paint == 1 ? 0.0 : 0.35);
		c = mix(c, bg, 0.12 + 0.30 * (1.0 - smoothstep(0.50, 0.85, depth)));
		c = mix(c, t0, cracks * 0.30);
	} else if (style == 2) {
		// Sinopia: the red drawing under a fresco, painted only in part.
		float e = 1.1;
		vec2 g = vec2(raw(at + vec2(e, 0)).r - raw(at - vec2(e, 0)).r, raw(at + vec2(0, e)).r - raw(at - vec2(0, e)).r);
		float line = smoothstep(0.07, 0.24, length(g));
		float outline = 1.0 - smoothstep(0.0, 0.10, abs(raw(at).b - 0.50));
		float done = smoothstep(0.40, 0.62, fbm(at * 0.028 + 2.0) + (128.0 - at.x) / 210.0 + (90.0 - at.y) / 420.0 + 0.10);
		vec3 plaster = mix(pigment(0.90), light, 0.22) + (wall - 0.5) * 0.10;
		float hatch = smoothstep(0.35, 0.75, sin((at.x + at.y) * 2.1 + noise(at * 0.4) * 1.5) * 0.5 + 0.5);
		vec3 sepia = mix(t2, vec3(0.60, 0.20, 0.26), 0.75);
		vec3 drawing = mix(plaster, sepia, clamp(line * 0.95 + outline * 0.7 + hatch * smoothstep(0.55, 0.15, tone) * 0.65, 0.0, 1.0));
		c = mix(drawing, pigment(tone + (stain - 0.5) * 0.12), done);
		c = mix(c, sepia, line * done * 0.25);
		c = mix(c, pigment(0.12), cracks * 0.35);
	} else if (style == 3) {
		// Smalt: a mosaic whose stones catch the light in turn.
		float k = 0.42;
		vec2 flow = vec2(raw(at + vec2(2, 0)).r - raw(at - vec2(2, 0)).r, raw(at + vec2(0, 2)).r - raw(at - vec2(0, 2)).r);
		vec4 s = cells(at * k);
		vec2 mid = s.xy / k;
		float t = raw(mid).r;
		float jitter = s.w - 0.5;
		c = pigment(t + jitter * 0.13);
		c = mix(c, place(t + 0.1), step(0.86, s.w) * 0.7);
		float glint = pow(max(0.0, sin(time * 1.3 + s.w * 40.0 + mid.x * 0.05)), 18.0) * step(0.55, s.w);
		c += glint * 0.35 * t4;
		c *= 0.93 + 0.14 * smoothstep(-0.6, 0.6, dot(at - mid, vec2(-0.5, -0.8)));
		c = mix(mix(c, pigment(t * 0.45), 0.75), c, smoothstep(0.01, 0.10, s.z));
	} else {
		// Laser: cut into dark plaster line by line, the lines still glow.
		float l = brush(at, 1.4);
		float y = at.y * 0.46 - l * 2.6 + fbm(at * 0.03) * 1.2;
		float w = abs(fract(y) - 0.5) * 2.0;
		float cut = 1.0 - smoothstep(l * 0.98 - 0.12, l * 0.98 + 0.10, w);
		vec3 base = mix(pigment(0.04), pigment(l * 0.42), 0.6) + (wall - 0.5) * 0.06;
		vec3 beam = mix(pigment(0.62 + l * 0.38), t4, 0.25);
		c = mix(base, beam, cut);
		float scan = exp(-pow((at.y - mod(time * 34.0, 240.0)) / 5.0, 2.0));
		c += scan * (0.18 + 0.5 * cut) * t3;
	}

	// --- the light of the scene lies on the face ---
	vec2 n = vec2(raw(p - vec2(3, 0)).b - raw(p + vec2(3, 0)).b, raw(p - vec2(0, 3)).b - raw(p + vec2(0, 3)).b);
	n = length(n) > 0.001 ? normalize(n) : vec2(0, -1);
	vec3 beyond = ambient(p + n * 22.0, 12.0);
	float rim = (1.0 - smoothstep(0.50, 0.74, depth)) * smoothstep(0.35, 0.75, grey(beyond));
	c *= mix(vec3(1), light / max(grey(light), 0.12), 0.20);
	c = mix(c, beyond * 1.08, rim * (style == 3 ? 0.30 : 0.50));
	// Lower down it sinks into the haze of the place.
	c = mix(c, mix(light, t0, 0.35), smoothstep(150.0, 200.0, p.y) * 0.38);
	c = mix(c, mix(vec3(0.97, 0.95, 0.96), light, 0.3), lip * 0.75);

	if (square > 0.45) {
		// Loose squares take the tones of the scene, with its dither.
		float t = clamp(grey(c) * 1.05, 0.0, 1.0) * 4.0;
		float i = floor(t + bayer(q));
		vec3 pal = i < 0.5 ? t0 : i < 1.5 ? t1 : i < 2.5 ? t2 : i < 3.5 ? t3 : t4;
		c = mix(c, pal, smoothstep(0.45, 0.8, square) * 0.85);
	}

	// Coming into being, patch by patch.
	float come = smoothstep(0.0, 0.12, appear * 1.15 - fbm(floor(p / 2.0) * 0.07) * 0.9 - 0.1 * hash(floor(p / 2.0)));
	gl_FragColor = vec4(mix(bg, c, body * come), 1);
}
`;
