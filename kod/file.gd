class_name File
extends MeshInstance3D
## Kale filesi: sol yan + üst/arka + sağ yan tek bir kumaş gibi açılır.
## Satır 0 üst direk/direk tepesi, son satır yer. İlk ve son sütun direklere bağlı.
## Esneme kaba bir ızgarada dalga denklemiyle yürür, görüntüyü sık örgülü mesh verir. Uyurken işlem yapmaz.

const YAN := 5            # yan filenin sütun aralığı
const ARKA := 18          # arkanın sütun aralığı
const SUT := YAN * 2 + ARKA + 1
const SAT := 13
const SIK := 3            # görüntü ızgarası kaç kat sık
const X := Saha.YARI + Saha.DIREK
const Y := Saha.YUK + Saha.DIREK
const TOP_R := 0.11

var top: RigidBody3D
var en_derin := 0.0       # sınama için: topun fileyi en çok ittiği mesafe
var _yer := PackedVector3Array()
var _dis := PackedVector3Array()
var _d := PackedVector3Array()
var _h := PackedVector3Array()
var _resim: Image
var _doku: ImageTexture
var _uyanik := 0.0

func _ready() -> void:
	_yer.resize(SUT * SAT)
	_dis.resize(SUT * SAT)
	_d.resize(SUT * SAT)
	_h.resize(SUT * SAT)
	for j in SAT:
		for i in SUT:
			var u := float(i)
			var v := float(j) / (SAT - 1)
			_yer[j * SUT + i] = _yuzey(u, v)
			var a := _yuzey(minf(u + 0.05, SUT - 1.0), v) - _yuzey(maxf(u - 0.05, 0.0), v)
			var b := _yuzey(u, minf(v + 0.01, 1.0)) - _yuzey(u, maxf(v - 0.01, 0.0))
			var n := b.cross(a).normalized()
			# dışarı bakan yön
			if n.dot(_yer[j * SUT + i] - Vector3(0, 0.9, -0.5)) < 0.0:
				n = -n
			_dis[j * SUT + i] = n
	_resim = Image.create_empty(SUT, SAT, false, Image.FORMAT_RGBAF)
	_doku = ImageTexture.create_from_image(_resim)
	var m := ShaderMaterial.new()
	m.shader = preload("res://kod/file.gdshader")
	m.set_shader_parameter("esneme", _doku)
	mesh = _orgu()
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 2.0
	_askilar()

## Üst direkten arkaya, oradan yere inen kesit (z, y). v 0..1
static func _kesit(v: float) -> Vector2:
	var a := Vector2(0.0, Y)
	var b := Vector2(-1.0, Y - 0.04)
	var c := Vector2(-1.28, Y - 0.30)
	var d := Vector2(-2.05, 0.0)
	if v < 0.27:
		return a.lerp(b, v / 0.27)
	if v < 0.37:
		var t := (v - 0.27) / 0.10
		return a.lerp(b, 1.0).lerp(Vector2(-1.2, Y - 0.06), t).lerp(Vector2(-1.2, Y - 0.06).lerp(c, t), t)
	return c.lerp(d, (v - 0.37) / 0.63)

static func _yuzey(u: float, v: float) -> Vector3:
	var k := _kesit(v)
	if u <= YAN or u >= YAN + ARKA:
		var sol := u <= YAN
		var s := u / YAN if sol else (SUT - 1.0 - u) / YAN     # 0 direk, 1 arka köşe
		var p := Vector2(0.0, Y * (1.0 - v)).lerp(k, s)
		var sis := 0.09 * sin(PI * s) * sin(PI * v)
		return Vector3((-X - sis) if sol else (X + sis), p.y, p.x)
	var x := (u - YAN) / ARKA * 2.0 - 1.0
	var g := 1.0 - x * x
	# üstte kendi ağırlığıyla sarkar, arkada karnı çıkar, kıvrımlar inişte belirginleşir
	var sark := 0.17 * g * sin(PI * clampf(v / 0.40, 0.0, 1.0))
	var karin := 0.15 * g * sin(PI * clampf((v - 0.30) / 0.70, 0.0, 1.0))
	var kivrim := 0.035 * sin(x * 15.0 + v * 2.5) * smoothstep(0.0, 0.5, v) * smoothstep(0.0, 0.15, 1.0 - absf(x))
	return Vector3(x * X, k.y - sark, k.x - karin - kivrim)

func _orgu() -> ArrayMesh:
	var am := ArrayMesh.new()
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tab := 0
	for parca: Array in [[0, YAN], [YAN, YAN + ARKA], [YAN + ARKA, SUT - 1]]:
		var nu: int = (int(parca[1]) - int(parca[0])) * SIK
		var nv := (SAT - 1) * SIK
		var arka := int(parca[0]) == YAN
		var boy := 0.0
		for j in nv + 1:
			var v := float(j) / nv
			if j > 0:
				boy += _kesit(v).distance_to(_kesit(float(j - 1) / nv))
			for i in nu + 1:
				var u := float(parca[0]) + float(i) / SIK
				var p := _yuzey(u, v)
				var a := _yuzey(minf(u + 0.05, float(parca[1])), v) - _yuzey(maxf(u - 0.05, float(parca[0])), v)
				var b := _yuzey(u, minf(v + 0.01, 1.0)) - _yuzey(u, maxf(v - 0.01, 0.0))
				var n := b.cross(a)
				t.set_normal(n.normalized() if n.length() > 1e-7 else Vector3.BACK)
				t.set_uv(Vector2(p.x, boy) if arka else Vector2(p.z, p.y))
				t.set_uv2(Vector2(u / (SUT - 1.0), v))
				t.add_vertex(p)
		for j in nv:
			for i in nu:
				var o := tab + j * (nu + 1) + i
				for q: int in [o, o + 1, o + nu + 1, o + 1, o + nu + 2, o + nu + 1]:
					t.add_index(q)
		tab += (nu + 1) * (nv + 1)
	return t.commit(am)

## Arkadaki iki direk ve fileyi geren halatlar
func _askilar() -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("8c97b5")
	m.roughness = 0.5
	for s: float in [-1.0, 1.0]:
		var kose := Vector3(s * X, _kesit(0.30).y, _kesit(0.30).x)
		var dip := Vector3(s * (X + 0.15), 0.0, -2.75)
		var tepe := dip + Vector3(0, 2.62, 0)
		for c: Array in [[dip, tepe, 0.035], [tepe, kose, 0.009]]:
			var a: Vector3 = c[0]
			var b: Vector3 = c[1]
			var k := CylinderMesh.new()
			k.top_radius = c[2]
			k.bottom_radius = c[2]
			k.height = a.distance_to(b)
			k.radial_segments = 8
			k.material = m
			var g := MeshInstance3D.new()
			g.mesh = k
			g.position = (a + b) * 0.5
			var y := (b - a).normalized()
			var x := y.cross(Vector3(0.3, 0.1, 1.0)).normalized()
			g.basis = Basis(x, y, x.cross(y))
			add_child(g)

func sifirla() -> void:
	en_derin = 0.0

func _physics_process(dt: float) -> void:
	if top == null:
		return
	var p := top.global_position
	var yakin := not top.freeze and p.z < 0.15 and p.z > -3.2 and absf(p.x) < X + 0.6 and p.y < Y + 0.3
	if yakin:
		_topla(p, dt)
	if _uyanik <= 0.0:
		return
	_uyanik -= dt
	_yuru(dt)
	for j in SAT:
		for i in SUT:
			var d := _d[j * SUT + i]
			_resim.set_pixel(i, j, Color(d.x, d.y, d.z))
	_doku.update(_resim)

## Top fileye değiyorsa düğümleri iter, file de topu yavaşlatıp geri bırakır
func _topla(p: Vector3, dt: float) -> void:
	var en := 1e9
	var e := 0
	for k in _yer.size():
		var m := _yer[k].distance_squared_to(p)
		if m < en:
			en = m
			e = k
	var n := _dis[e]
	var derin := (p - _yer[e]).dot(n) + TOP_R
	var icten := p.z < 0.0 and absf(p.x) < X + 0.5 and derin > 0.0 and derin < 1.6
	if not icten:
		return
	var v := top.linear_velocity
	var vn := v.dot(n)
	# yay + sürtünme: ilk temasta yumuşak, derinleştikçe sert
	var a := -n * (170.0 * derin + 260.0 * derin * derin + maxf(vn, 0.0) * 11.0)
	v += a * dt
	# file topu kavrar: yana kayma ve geri sekme sönümlenir
	v -= (v - n * v.dot(n)) * minf(1.0, 5.0 * dt)
	if v.dot(n) < -2.2:
		v += n * (-2.2 - v.dot(n)) * minf(1.0, 30.0 * dt)
	top.linear_velocity = v
	top.angular_velocity *= exp(-6.0 * dt)
	en_derin = maxf(en_derin, derin)
	_uyanik = 3.5
	for k in _yer.size():
		var f := _yer[k] + _d[k] - p
		var yan := (f - n * f.dot(n)).length()
		if yan < 0.55:
			# topun üstünde tam, çevresinde çadır gibi inen itme
			var ist := derin * exp(-yan * yan * 9.0)
			var su := _d[k].dot(n)
			if ist > su:
				_d[k] += n * (ist - su)
				_h[k] = n * maxf(vn, 0.0) * exp(-yan * yan * 9.0)

func _yuru(dt: float) -> void:
	const C := 95.0        # dalga hızı
	const K := 26.0        # eski biçimine dönme
	const S := 2.6         # sönüm
	var y := _d.duplicate()
	for j in range(1, SAT - 1):
		for i in range(1, SUT - 1):
			var k := j * SUT + i
			var l := y[k - 1] + y[k + 1] + y[k - SUT] + y[k + SUT] - y[k] * 4.0
			_h[k] = (_h[k] + (l * C - y[k] * K) * dt) * (1.0 - S * dt)
			_d[k] = y[k] + _h[k] * dt
