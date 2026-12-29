shader_type spatial;
render_mode cull_disabled, shadows_disabled, unshaded, depth_draw_never;
// Baklava gözlü ip file. Biçimi kod/file.gd'deki ip hesabı verir ("esneme" dokusu),
// topun değdiği yerde yüzey topun dışını tam sarar.
uniform sampler2D esneme : filter_nearest, repeat_disable;
uniform vec3 top = vec3(0.0, -50.0, 0.0);
uniform vec3 yon = vec3(0.0, 0.0, -1.0);
varying vec3 w;
varying float gerilme;
// düğümlerin üstünden geçen yumuşak eğri (Catmull-Rom)
vec4 kr(float t) {
	return 0.5 * vec4(-t * t * t + 2.0 * t * t - t, 3.0 * t * t * t - 5.0 * t * t + 2.0, -3.0 * t * t * t + 4.0 * t * t + t, t * t * t - t * t);
}
vec3 oku(vec2 g) {
	ivec2 n = textureSize(esneme, 0);
	vec2 i = floor(g), f = g - i;
	vec4 a = kr(f.x), b = kr(f.y);
	vec3 t = vec3(0.0);
	for (int y = 0; y < 4; y++)
		for (int x = 0; x < 4; x++)
			t += texelFetch(esneme, clamp(ivec2(i) + ivec2(x - 1, y - 1), ivec2(0), n - 1), 0).xyz * a[x] * b[y];
	return t;
}
void vertex() {
	vec2 n = vec2(textureSize(esneme, 0)) - 1.0;
	float kenar = sin(UV2.x * PI) * sin(UV2.y * PI);
	VERTEX += oku(UV2 * n);
	VERTEX += NORMAL * 0.012 * kenar * sin(TIME * 1.1 + UV.x * 1.3 + UV.y * 0.9);
	// top: yüzey hiçbir yerde topun içinden geçmesin
	vec3 d = VERTEX - top;
	float s = dot(d, yon);
	float lat = length(d - yon * s);
	float h = 0.135 - lat * lat * 2.1;
	float k = smoothstep(0.62, 0.30, lat) * step(-0.75, s) * smoothstep(0.0, 0.18, kenar); // direğe bağlı kenar kopmasın
	float m = max(h - s + 0.03, 0.0);
	float it = m * m / (m + 0.03) * k;
	VERTEX += yon * it;
	gerilme = it;
	w = VERTEX;
}
void fragment() {
	const float GOZ = 0.105, IP = 0.0048;
	vec2 p = vec2(UV.x + UV.y, UV.x - UV.y) * 0.70710678 / GOZ;
	vec2 g = (0.5 - abs(fract(p) - 0.5)) * GOZ;
	vec2 fw = fwidth(p) * GOZ + 1e-5;
	// ip pikselden inceyse kalınlığı değil örtücülüğü azalır: titreşmez, uzakta ince bir tül olur
	vec2 kal = max(vec2(IP), fw * 0.55);
	vec2 c = clamp((kal - g) / fw + 0.5, 0.0, 1.0) * min(vec2(1.0), IP / kal * 1.35);
	float ip = 1.0 - (1.0 - c.x) * (1.0 - c.y);
	float dugum = 1.0 - smoothstep(IP * 1.3, IP * 2.4, length(g));
	ip = max(ip, dugum * min(1.0, IP / max(kal.x, kal.y) * 1.35));
	vec3 n = normalize(cross(dFdx(w), dFdy(w)));
	float isik = 0.62 + 0.38 * abs(dot(n, normalize(vec3(0.30, 0.55, 0.78))));
	ALBEDO = vec3(0.93, 0.95, 1.0) * (isik + gerilme * 0.4);
	ALPHA = ip * 0.95;
}
