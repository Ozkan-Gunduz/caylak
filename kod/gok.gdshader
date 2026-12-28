shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// Tribün arkası gece göğü: stat ışığının aydınlattığı pus
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float h = clamp((w.y - 6.0) / 34.0, 0.0, 1.0);
	vec3 c = mix(vec3(0.030, 0.062, 0.150), vec3(0.004, 0.007, 0.022), pow(h, 0.6));
	ALBEDO = c;
}
