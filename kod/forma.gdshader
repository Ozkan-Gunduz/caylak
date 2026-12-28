shader_type spatial;
render_mode cull_disabled; // yakadan bakınca içi de görünür
// Kumaş: forma dokusu + sırtta ve şortta oyuncunun numarası
uniform sampler2D doku : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D kabartma : hint_normal, filter_linear_mipmap;
uniform sampler2D numara : filter_linear, repeat_disable, hint_default_transparent;
uniform vec3 numara_renk : source_color = vec3(0.05, 0.22, 0.26);
uniform vec3 sort_renk : source_color = vec3(1.0, 0.8, 0.12);
float num(vec2 u) {
	return (u.x > 0.0 && u.x < 1.0 && u.y > 0.0 && u.y < 1.0) ? texture(numara, u).a : 0.0;
}
void fragment() {
	vec3 c = texture(doku, UV).rgb;
	// doku yerleşimi: üst yarı forma (sol ön, sağ arka), sağ altta şort. Bkz. glb çevirici
	if (UV.y < 0.5 && UV.x > 0.5) {
		vec2 q = vec2((UV.x - 0.5) * 1.44 - 0.36, 1.56 - UV.y * 1.44);
		c = mix(c, numara_renk, num(vec2(0.5 - q.x / 0.27, 1.0 - (q.y - 1.07) / 0.27)));
	} else if (UV.x > 0.5 && UV.x < 0.75 && UV.y > 0.5 && UV.y < 0.75) {
		vec2 q = vec2((UV.x - 0.5) * 2.08 - 0.26, 1.02 - (UV.y - 0.5) * 2.08);
		c = mix(c, sort_renk, num(vec2((q.x - 0.165) / 0.085 + 0.5, 1.0 - (q.y - 0.625) / 0.085)));
	}
	ALBEDO = c * COLOR.rgb;
	NORMAL_MAP = texture(kabartma, UV).rgb;
	ROUGHNESS = 0.82;
	SPECULAR = 0.25;
}
