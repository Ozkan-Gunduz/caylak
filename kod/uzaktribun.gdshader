shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// Uzak tribünler: tek yüzeyde, insanları shader çizer. UV metre cinsinden (x yan, y yukarı)
float r1(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 g = UV / vec2(0.62, 0.78);
	g.x += 0.5 * mod(floor(g.y), 2.0);
	vec2 i = floor(g), f = fract(g);
	float a = r1(i), b = r1(i + 7.3), c = r1(i + 19.1);
	vec3 k = a < 0.36 ? vec3(0.58, 0.32, 0.012) : (a < 0.52 ? vec3(0.008, 0.053, 0.072) : (a < 0.68 ? vec3(0.34, 0.32, 0.29) : (a < 0.86 ? vec3(0.017, 0.030, 0.078) : vec3(0.10, 0.018, 0.03))));
	vec3 ten = mix(vec3(0.20, 0.08, 0.04), vec3(0.48, 0.24, 0.13), b);
	float x = f.x - 0.5 + (c - 0.5) * 0.16;
	float fw = fwidth(g.x) + 0.02;
	float gov = smoothstep(0.36 + fw, 0.36 - fw, abs(x)) * step(f.y, 0.62);
	float kafa = smoothstep(0.17 + fw, 0.17 - fw, length(vec2(x, (f.y - 0.76) * 1.2)));
	vec3 r = mix(vec3(0.004, 0.007, 0.020), k, gov);
	r = mix(r, ten, kafa);
	// çok uzakta tek tek seçilmez, ortalama renge döner
	r = mix(r, vec3(0.13, 0.085, 0.035), smoothstep(0.45, 1.1, fwidth(g.x)));
	ALBEDO = r * mix(0.75, 0.35, clamp(UV.y / 13.0, 0.0, 1.0)) * (0.75 + 0.5 * c);
}
