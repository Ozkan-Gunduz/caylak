shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Kale filesi: ip deseni + topun çarptığı yerde şişme
uniform vec3 nokta = vec3(0.0);
uniform float guc = 0.0;
uniform vec3 yon = vec3(0.0, 0.0, -1.0);
varying vec3 w;
void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float d = distance(w, nokta);
	vec3 it = yon * guc * exp(-d * d * 1.6);
	VERTEX += (inverse(MODEL_MATRIX) * vec4(it, 0.0)).xyz;
}
void fragment() {
	vec2 g = abs(fract(UV / 0.12) - 0.5);
	float kenar = max(g.x, g.y);
	float f = fwidth(kenar);
	ALBEDO = vec3(0.92);
	ROUGHNESS = 0.9;
	// uzakta ipler pikselden ince: desen yerine ortalama örtücülük, titreşim olmaz
	float ip = smoothstep(0.455 - f, 0.455 + f, kenar);
	ALPHA = mix(ip * 0.8, 0.13, smoothstep(0.12, 0.42, f));
}
