shader_type spatial;
// Klasik desen: 12 koyu beşgen, aralarında ince dikiş
varying vec3 o;
void vertex() { o = VERTEX; }
void fragment() {
	vec3 n = normalize(o);
	const float F = 1.618034;
	vec3 e[6] = {vec3(0, 1, F), vec3(0, 1, -F), vec3(1, F, 0), vec3(1, -F, 0), vec3(F, 0, 1), vec3(F, 0, -1)};
	float a = 0.0, b = 0.0;
	for (int i = 0; i < 6; i++) {
		float d = abs(dot(n, normalize(e[i])));
		if (d > a) { b = a; a = d; } else if (d > b) { b = d; }
	}
	float f = fwidth(a) + 0.002;
	float bes = smoothstep(0.925 - f, 0.925 + f, a);
	float dik = (1.0 - smoothstep(0.004, 0.012 + f, a - b)) * (1.0 - bes);
	ALBEDO = mix(vec3(0.82), vec3(0.03, 0.04, 0.08), bes) * (1.0 - 0.45 * dik);
	ROUGHNESS = 0.38;
}
