shader_type spatial;
render_mode cull_disabled, shadows_disabled, unshaded, depth_draw_never;
// Altıgen gözlü kale filesi. Biçimi kod/file.gd kurar; esneme "esneme" dokusundan okunur.
uniform sampler2D esneme : filter_nearest, repeat_disable;
varying vec3 w;
// sütun ve satır arasında yumuşak (B-spline) geçiş: kaba ızgara köşeli görünmesin
vec3 oku(vec2 g) {
	ivec2 n = textureSize(esneme, 0);
	vec2 i = floor(g), f = g - i;
	vec4 a = vec4((1.0 - f.x) * (1.0 - f.x) * (1.0 - f.x), 3.0 * f.x * f.x * f.x - 6.0 * f.x * f.x + 4.0, -3.0 * f.x * f.x * f.x + 3.0 * f.x * f.x + 3.0 * f.x + 1.0, f.x * f.x * f.x) / 6.0;
	vec4 b = vec4((1.0 - f.y) * (1.0 - f.y) * (1.0 - f.y), 3.0 * f.y * f.y * f.y - 6.0 * f.y * f.y + 4.0, -3.0 * f.y * f.y * f.y + 3.0 * f.y * f.y + 3.0 * f.y + 1.0, f.y * f.y * f.y) / 6.0;
	vec3 t = vec3(0.0);
	for (int y = 0; y < 4; y++)
		for (int x = 0; x < 4; x++)
			t += texelFetch(esneme, clamp(ivec2(i) + ivec2(x - 1, y - 1), ivec2(0), n - 1), 0).xyz * a[x] * b[y];
	return t;
}
void vertex() {
	vec2 n = vec2(textureSize(esneme, 0)) - 1.0;
	float kenar = sin(UV2.x * PI) * sin(UV2.y * PI);
	VERTEX += oku(UV2 * n) * smoothstep(0.0, 0.12, kenar);
	// hafif esinti
	VERTEX += NORMAL * 0.022 * kenar * sin(TIME * 1.3 + UV.x * 1.7 + UV.y * 1.1);
	w = VERTEX;
}
// en yakın altıgen kenarına uzaklık (göz genişliği 1)
float altigen(vec2 p) {
	const vec2 s = vec2(1.0, 1.7320508);
	vec2 a = mod(p, s) - s * 0.5, b = mod(p - s * 0.5, s) - s * 0.5;
	vec2 g = dot(a, a) < dot(b, b) ? a : b;
	g = abs(g);
	return 0.5 - max(g.x, dot(g, s * 0.5));
}
void fragment() {
	const float GOZ = 0.165, IP = 0.0095;
	float d = altigen(UV / GOZ) * GOZ;
	float f = max(fwidth(UV.x), fwidth(UV.y));
	float ip = clamp((IP - d) / f + 0.5, 0.0, 1.0) * min(1.0, 2.0 * IP / f + 0.35);
	float orta = 0.24;
	// kıvrımlar ışığı farklı alır: levha değil kumaş gibi görünür
	vec3 n = normalize(cross(dFdx(w), dFdy(w)));
	float isik = 0.30 + 0.95 * pow(abs(dot(n, normalize(vec3(0.45, 0.66, 0.60)))), 2.2);
	ALBEDO = vec3(0.90, 0.94, 1.0) * isik;
	ALPHA = mix(ip, orta, smoothstep(0.035, 0.08, f)) * clamp(0.55 + 0.5 * isik, 0.0, 1.0);
}
