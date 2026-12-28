shader_type spatial;
// Çim: biçme şeritleri ve çizgiler metre cinsinden. Kale çizgisi z = 0, saha +z yönünde.
varying vec3 w;
float kutu(vec2 p, vec2 a, vec2 b, float k) {
	vec2 m = (a + b) * 0.5, h = (b - a) * 0.5;
	vec2 d = abs(p - m) - h;
	float s = length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
	float f = fwidth(s);
	return 1.0 - smoothstep(k - f, k + f, abs(s));
}
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float gur(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = w.xz;
	float serit = step(0.5, fract(p.y / 5.5));
	vec3 c = mix(vec3(0.060, 0.150, 0.050), vec3(0.082, 0.195, 0.062), serit);
	c *= 0.88 + 0.12 * gur(p * 0.9) + 0.12 * gur(p * 7.0) + 0.22 * gur(p * 38.0) * (1.0 - smoothstep(0.01, 0.06, fwidth(p.y)));
	float k = kutu(p, vec2(-20.16, 0.0), vec2(20.16, 16.5), 0.06);
	k = max(k, kutu(p, vec2(-9.16, 0.0), vec2(9.16, 5.5), 0.06));
	k = max(k, kutu(p, vec2(-34.0, 0.0), vec2(34.0, 105.0), 0.06));
	k = max(k, 1.0 - smoothstep(0.10, 0.12, distance(p, vec2(0.0, 11.0))));
	float r = abs(distance(p, vec2(0.0, 11.0)) - 9.15);
	k = max(k, (1.0 - smoothstep(0.05, 0.05 + fwidth(r), r)) * step(16.5, p.y));
	ALBEDO = mix(c, vec3(0.78), k * 0.9);
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
}
