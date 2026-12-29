class_name File
extends MeshInstance3D
## Kale filesi: sol yan + üst/arka + sağ yan tek bir ağ. Düğümler ip gibi davranır:
## çekince gerilir, itince buruşur, bırakınca salınıp eski yerine döner (Verlet).
## Satır 0 üst direk, son satır yer. Uyurken işlem yapmaz.

const YAN := 5
const ARKA := 18
const SUT := YAN * 2 + ARKA + 1
const SAT := 13
const SIK := 4
const X := Saha.YARI + Saha.DIREK
const Y := Saha.YUK + Saha.DIREK
const TOP_R := 0.11

var top: RigidBody3D
var en_derin := 0.0
var sure_us := 0                 # sınama: en uzun ip hesabı (mikrosaniye)
var _yer := PackedVector3Array() # duruş
var _dis := PackedVector3Array() # dışarı yön
var _p := PackedVector3Array()
var _o := PackedVector3Array()
var _sabit := PackedByteArray()
var _ia := PackedInt32Array()
var _ib := PackedInt32Array()
var _il := PackedFloat32Array()
var _resim: Image
var _doku: ImageTexture
var _mal: ShaderMaterial
var _uyanik := 0.0
var _tek := false
var _birik := 0.0
var _n := Vector3.FORWARD
var _icte := true                # top kalenin içinden mi değiyor
var _onceki := Vector3(0, 0, 1)
var _temas_t := 9.0
var _guc := 0.0                 # 0 normal, 1 sert şut: file huni gibi uzar
var _asili := -1.0              # top huninin ucunda dönerek asılı kaldığı süre

func _ready() -> void:
	var m := SUT * SAT
	_yer.resize(m)
	_dis.resize(m)
	_sabit.resize(m)
	for j in SAT:
		for i in SUT:
			var u := float(i)
			var v := float(j) / (SAT - 1)
			var k := j * SUT + i
			_yer[k] = _yuzey(u, v)
			var a := _yuzey(minf(u + 0.05, SUT - 1.0), v) - _yuzey(maxf(u - 0.05, 0.0), v)
			var b := _yuzey(u, minf(v + 0.01, 1.0)) - _yuzey(u, maxf(v - 0.01, 0.0))
			var n := b.cross(a).normalized()
			if n.dot(_yer[k] - Vector3(0, 0.9, -0.5)) < 0.0:
				n = -n
			_dis[k] = n
			var kose := (i == YAN or i == YAN + ARKA) and j == 4
			_sabit[k] = 1 if i == 0 or i == SUT - 1 or j == 0 or j == SAT - 1 or kose else 0
	for j in SAT:
		for i in SUT:
			var k := j * SUT + i
			for q: int in [k + 1 if i < SUT - 1 else -1, k + SUT if j < SAT - 1 else -1]:
				if q >= 0 and not (_sabit[k] and _sabit[q]):
					_ia.append(k)
					_ib.append(q)
					_il.append(_yer[k].distance_to(_yer[q]) * 1.045)
	_p = _yer.duplicate()
	_o = _yer.duplicate()
	_resim = Image.create_empty(SUT, SAT, false, Image.FORMAT_RGBAF)
	_doku = ImageTexture.create_from_image(_resim)
	_mal = ShaderMaterial.new()
	_mal.shader = preload("res://kod/file.gdshader")
	_mal.set_shader_parameter("esneme", _doku)
	mesh = _orgu()
	material_override = _mal
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 2.0
	_taban()

## Üst direkten arkaya, oradan yere inen kesit (z, y). v 0..1
static func _kesit(v: float) -> Vector2:
	var a := Vector2(0.0, Y)
	var b := Vector2(-1.05, Y - 0.05)
	var c := Vector2(-1.32, Y - 0.30)
	var d := Vector2(-2.0, 0.02)
	if v < 0.27:
		return a.lerp(b, v / 0.27)
	if v < 0.37:
		var t := (v - 0.27) / 0.10
		var e := Vector2(-1.24, Y - 0.07)
		return b.lerp(e, t).lerp(e.lerp(c, t), t)
	return c.lerp(d, (v - 0.37) / 0.63)

static func _yuzey(u: float, v: float) -> Vector3:
	var k := _kesit(v)
	if u <= YAN or u >= YAN + ARKA:
		var sol := u <= YAN
		var s := u / YAN if sol else (SUT - 1.0 - u) / YAN
		var p := Vector2(0.0, Y * (1.0 - v)).lerp(k, s)
		var sis := 0.05 * sin(PI * s) * sin(PI * v)
		return Vector3((-X - sis) if sol else (X + sis), p.y, p.x)
	var x := (u - YAN) / ARKA * 2.0 - 1.0
	var g := 1.0 - x * x
	var sark := 0.13 * g * sin(PI * clampf(v / 0.40, 0.0, 1.0))
	var karin := 0.10 * g * sin(PI * clampf((v - 0.30) / 0.70, 0.0, 1.0))
	return Vector3(x * X, k.y - sark, k.x - karin)

func _orgu() -> ArrayMesh:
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
	return t.commit()

## Filenin bağlandığı yer çubukları ve arka köşe askıları
func _taban() -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("d9dde8")
	m.roughness = 0.45
	var kose := _kesit(4.0 / (SAT - 1))
	# yerde çerçeve; üst köşeler geriye doğru yere çakılı ince halatlarla gerilir
	for c: Array in [[Vector3(-X, 0.03, 0), Vector3(-X, 0.03, -2.0), 0.028], [Vector3(X, 0.03, 0), Vector3(X, 0.03, -2.0), 0.028], [Vector3(-X, 0.03, -2.0), Vector3(X, 0.03, -2.0), 0.028],
			[Vector3(-X, kose.y, kose.x), Vector3(-X - 0.55, 0.0, -3.5), 0.007], [Vector3(X, kose.y, kose.x), Vector3(X + 0.55, 0.0, -3.5), 0.007]]:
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

## Top şu an çerçevenin içinden geçerek mi arkada
func icte() -> bool:
	var p := top.global_position
	if _onceki.z >= 0.0 and p.z < 0.0:
		var c := _onceki.lerp(p, _onceki.z / maxf(1e-5, _onceki.z - p.z))
		return absf(c.x) < X and c.y < Y
	return _icte

## Sınama: duruş yerinden en çok uzaklaşan düğüm (m)
func salinim() -> float:
	var en := 0.0
	for k in _p.size():
		en = maxf(en, _p[k].distance_to(_yer[k]))
	return en

func sifirla() -> void:
	en_derin = 0.0

func _physics_process(dt: float) -> void:
	if top == null:
		return
	var p := top.global_position
	var deger := false
	_temas_t += dt
	# kale çizgisini nereden geçtiği, fileye hangi yüzünden değeceğini belirler
	if p.z >= 0.0 or top.freeze:
		_icte = absf(p.x) < X and p.y < Y
	elif _onceki.z >= 0.0:
		# çizgiyi tam geçtiği nokta
		var c := _onceki.lerp(p, _onceki.z / maxf(1e-5, _onceki.z - p.z))
		_icte = absf(c.x) < X and c.y < Y
	_onceki = p
	if not top.freeze and p.z < 0.1 and p.z > -5.5 and absf(p.x) < X + 1.9 and p.y < Y + 1.0:
		deger = _topla(p, dt)
	if not deger:
		_mal.set_shader_parameter("top", Vector3(0, -50, 0))
	if _uyanik <= 0.0:
		return
	_uyanik -= dt
	# ip hesabı saniyede 60
	_birik += dt
	if _birik < 1.0 / 61.0:
		return
	var h := minf(_birik, 1.0 / 40.0)
	_birik = 0.0
	var t0 := Time.get_ticks_usec()
	_yuru(h, p if deger else Vector3(0, -50, 0))
	sure_us = maxi(sure_us, Time.get_ticks_usec() - t0)
	for k in _p.size():
		var d := _p[k] - _yer[k]
		_resim.set_pixel(k % SUT, k / SUT, Color(d.x, d.y, d.z))
	_doku.update(_resim)

## Top ile file arasındaki kuvvet: file topu yakalar, hızını yutar, bırakır; top dibe düşer
func _topla(p: Vector3, dt: float) -> bool:
	var en := 1e9
	var e := 0
	for k in _yer.size():
		var m := _yer[k].distance_squared_to(p)
		if m < en:
			en = m
			e = k
	# yönü komşularla yumuşat: köşede ani dönmesin
	var n := Vector3.ZERO
	var yuz := 0.0
	var wt := 0.0
	for k in _yer.size():
		var d2 := _yer[k].distance_squared_to(p)
		if d2 < en + 0.8:
			var w := exp(-(d2 - en) * 7.0)
			n += _dis[k] * w
			yuz += (p - _yer[k]).dot(_dis[k]) * w
			wt += w
	if wt < 1e-5 or n.length() < 1e-5:
		return false
	n = n.normalized()
	var derin := yuz / wt + TOP_R
	if not _icte:
		# dışarıdan: yüzey aynı, itme yönü ters
		n = -n
		derin = TOP_R - yuz / wt
	if p.z > 0.0 or derin <= 0.0 or derin > (3.2 if _icte else 1.1):
		return false
	_n = n
	var v := top.linear_velocity
	var vn := v.dot(n)
	# ilk santimler boşluk, sonra ipler hızla gerilir
	if _temas_t > 0.35 and vn > 0.5:
		_guc = smoothstep(14.0, 23.0, vn) if _icte else 0.0
		_asili = -1.0
		# ilk değme: bütün file şutun hızıyla orantılı sarsılır
		for k in _p.size():
			if not _sabit[k]:
				var d2 := _p[k].distance_squared_to(p)
				_o[k] -= n * (vn * 0.050 * exp(-d2 * 0.30) / 60.0)
	_temas_t = 0.0
	if _guc > 0.25 and _icte:
		return _huni(p, n, v, vn, derin, dt)
	var kuv := 70.0 * derin + 520.0 * derin * derin if _icte else 320.0 * derin + 2600.0 * derin * derin
	kuv += (8.0 if vn > 0.0 else 16.0) * vn * smoothstep(0.0, 0.25, derin)
	v -= n * maxf(kuv, 0.0) * dt if vn > 0.0 else n * maxf(kuv, -4.0) * dt
	# file topu fırlatmaz, bırakır
	if v.dot(n) < -1.8:
		v += n * (-1.8 - v.dot(n)) * minf(1.0, 40.0 * dt)
	# ip sürtünmesi
	v -= (v - n * v.dot(n)) * minf(1.0, (2.0 if _icte else 9.0) * dt)
	top.linear_velocity = _etek(p, v, derin)
	# fileye değen top hızını kaybeder, kale içinde uzun uzun yuvarlanmaz
	top.linear_damp = maxf(top.linear_damp, 2.8)
	top.angular_velocity *= exp(-8.0 * dt)
	en_derin = maxf(en_derin, derin)
	_uyanik = 5.0
	_mal.set_shader_parameter("top", p)
	_mal.set_shader_parameter("yon", n)
	return true

## Sert şut: file arkaya uzar, top ucunda dönerek bir an asılı kalır, sonra file onu geri bırakır
func _huni(p: Vector3, n: Vector3, v: Vector3, vn: float, derin: float, dt: float) -> bool:
	if _asili < 0.0:
		# hedef derinlik şutun gücüyle artar; sona doğru sertleşen fren
		# etek yere bağlı: alçaktan gelen top fileyi o kadar uzatamaz
		var hd := lerpf(0.9, 1.75, _guc) * lerpf(0.3, 1.0, smoothstep(0.2, 1.1, p.y))
		var kalan := maxf(0.03, hd - derin)
		v -= n * vn * minf(1.0, vn / kalan * 0.62 * dt)
		v -= (v - n * v.dot(n)) * minf(1.0, 6.0 * dt)
		v += Vector3.UP * 9.8 * dt
		if v.dot(n) < 1.6 or derin >= hd:
			_asili = 0.0
	if _asili >= 0.0:
		_asili += dt
		var sure := lerpf(0.12, 0.34, _guc)
		if _asili < sure:
			# yer çekimi yenilir, top yerinde titreyerek döner
			v = v * exp(-26.0 * dt) + Vector3.UP * 9.8 * dt
			top.angular_velocity = n * 42.0
		else:
			# ipler toplanır: top içeri doğru bırakılır ve düşer
			_guc = 0.0
			_asili = -1.0
			v = -n * 2.6 + Vector3.DOWN * 0.6
			top.angular_velocity = -n.cross(Vector3.UP) * 6.0
			top.linear_damp = maxf(top.linear_damp, 2.0)
	top.linear_velocity = _etek(p, v, derin)
	en_derin = maxf(en_derin, derin)
	_uyanik = 5.0
	_mal.set_shader_parameter("top", p)
	_mal.set_shader_parameter("yon", n)
	return true

## Fileyi dışarı iten top alt demirin altından kaçmaz: gerilen etek onu yukarıda tutar
func _etek(p: Vector3, v: Vector3, derin: float) -> Vector3:
	if _icte and derin > 0.14 and p.y < 0.34:
		v.y = maxf(v.y, (0.34 - p.y) * 9.0)
	return v

func _yuru(h: float, topp: Vector3) -> void:
	var son := exp(-1.15 * h)
	var don := 46.0 * h * h
	var var_top := topp.y > -10.0
	for k in _p.size():
		if _sabit[k]:
			continue
		var c := _p[k]
		var y := c + (c - _o[k]) * son + (_yer[k] - c) * don
		_o[k] = c
		if y.y < 0.02:
			y.y = 0.02
		_p[k] = y
	for tur in 3:
		for q in _ia.size():
			var a := _ia[q]
			var b := _ib[q]
			var d := _p[b] - _p[a]
			var u := d.length()
			var f := u - _il[q]
			# ip yalnız gerilince çeker, toplanınca hafifçe direnir
			if f < 0.0:
				f *= 0.10
			if u < 1e-5:
				continue
			d *= f / u
			if _sabit[a]:
				_p[b] -= d
			elif _sabit[b]:
				_p[a] += d
			else:
				d *= 0.5
				_p[a] += d
				_p[b] -= d
		if var_top:
			# topun çevresindeki düğümler topun dışında, çadır gibi
			for k in _p.size():
				if _sabit[k]:
					continue
				var f := _p[k] - topp
				if f.length_squared() > 0.5:
					continue
				var s := f.dot(_n)
				var lat := (f - _n * s).length()
				var ist := 0.12 - lat * lerpf(0.62, 1.35, _guc)
				if s < ist and s > -0.75:
					_p[k] += _n * (ist - s)
