class_name Oyuncu
extends Node3D
## oyuncu.glb sarmalayıcısı: forma giydirir, saç seçer, klip oynatır ya da klibi elle konumlar.
## Model +Z'ye bakar, 1.80 m, yerde y = 0.

const MODEL := preload("res://varlik/oyuncu.glb")
static var _klipler: Dictionary = {}

## forma -> [sırt numarası rengi, şort numarası rengi]
const NUMARA_RENK := {ev = ["0d3a42", "ffcb1f"], arkadas = ["0d3a42", "ffcb1f"], rakip = ["0a1230", "2358c8"], kaleci = ["0b2a22", "f2f2ee"]}
const NUMARA_BOY := 256
const YUZ_SAYISI := 10
const TEN_KISMA := Color(0.84, 0.80, 0.77)   # projektör altında açık ten beyaza kaçmasın
static var _yuzler: Array = []
static var _yuz_doku := {}
var yuz_no := 0
var _forma := "ev"
var _bas: MeshInstance3D

## Baktığı yer (dünya). bakis 0 ise animasyonun kendi baş açısı kalır
var bak_yeri := Vector3.ZERO
var bakis := 0.0
var _bakis_simdi := 0.0
var _hiz := 0.0
## Eller: el_yeri'ndeki topu iki yandan kavrar (dünya). el_w 0..1
var el_yeri := Vector3.ZERO
var el_w := 0.0
var zemin_koru := false          # gövde yere girmesin (kaleci)
var _tutulan: Node3D             # göğse çekilen top
var _tut_yer := Vector3.ZERO
var _tut_t := 0.0
var _ek := Vector3.ZERO          # bu karede modele eklenen kayma (geri alınır)
var _tut := -1.0          # klip bu ana gelince donar
var _yazi: Label
var _tuval: SubViewport
var iskelet: Skeleton3D
var anim: AnimationPlayer
var _model: Node3D

func _init(forma := "ev", yuz_ := 0, no := 9) -> void:
	_numara_kur(no)
	_model = MODEL.instantiate()
	add_child(_model)
	iskelet = _model.find_children("*", "Skeleton3D", true, false)[0]
	anim = _model.find_children("*", "AnimationPlayer", true, false)[0]
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	if _klipler.is_empty():
		_klipler = JSON.parse_string(FileAccess.get_file_as_string("res://veri/denge.json")).klipler
	for ad: String in _klipler:
		anim.get_animation(ad).loop_mode = Animation.LOOP_LINEAR if _klipler[ad].dongu else Animation.LOOP_NONE
	# modelde on kafa var; takılı olan dışındakiler atılır
	for i in YUZ_SAYISI:
		var b := _model.find_child("yuz%d" % i, true, false)
		b.get_parent().remove_child(b)
		b.free()
	if _yuzler.is_empty():
		_yuzler = JSON.parse_string(FileAccess.get_file_as_string("res://veri/yuzler.json"))
	yuz_no = yuz_
	giydir(forma)
	yuz(yuz_)

static func klip(ad: String) -> Dictionary:
	return _klipler[ad]

func giydir(forma: String) -> void:
	_forma = forma
	var doku: Texture2D = load("res://varlik/forma_%s.png" % forma)
	var m: MeshInstance3D = _model.find_child("govde", true, false)
	for i in m.mesh.get_surface_count():
		var asil := m.mesh.surface_get_material(i)
		if asil.resource_name == "kumas":
			var k := ShaderMaterial.new()
			k.shader = preload("res://kod/forma.gdshader")
			k.set_shader_parameter("doku", doku)
			k.set_shader_parameter("kabartma", preload("res://varlik/oyuncu_normal.png"))
			k.set_shader_parameter("numara", _tuval.get_texture())
			k.set_shader_parameter("numara_renk", Color(NUMARA_RENK[forma][0]))
			k.set_shader_parameter("sort_renk", Color(NUMARA_RENK[forma][1]))
			m.set_surface_override_material(i, k)
		else:
			var y := asil.duplicate() as BaseMaterial3D
			if asil.resource_name == "krampon":
				y.albedo_texture = doku
			m.set_surface_override_material(i, y)

## Kafayı değiştirir: biçim, saç, sakal, göz; kol ve bacak teni de ona uyar
func yuz(i: int) -> void:
	yuz_no = posmod(i, YUZ_SAYISI)
	if _bas:
		_bas.free()
	var g := MODEL.instantiate()
	_bas = g.find_child("yuz%d" % yuz_no, true, false)
	_bas.get_parent().remove_child(_bas)
	_bas.owner = null
	iskelet.add_child(_bas)
	_bas.skeleton = NodePath("..")
	g.free()
	if not _yuz_doku.has(yuz_no):
		var r := Image.new()
		r.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://varlik/yuz_%d.bin" % yuz_no))
		r.generate_mipmaps()
		_yuz_doku[yuz_no] = ImageTexture.create_from_image(r)
	for s in _bas.mesh.get_surface_count():
		var y := _bas.mesh.surface_get_material(s).duplicate() as BaseMaterial3D
		y.albedo_texture = _yuz_doku[yuz_no]
		y.texture_repeat = true
		if y.resource_name != "goz":
			y.metallic_specular = 0.3
			y.albedo_color = TEN_KISMA
		_bas.set_surface_override_material(s, y)
	# doku gibi doğrusal uzayda kısılır, boyunla kol aynı tonda kalsın
	var ten := (Color(_yuzler[yuz_no].ten).srgb_to_linear() * TEN_KISMA.srgb_to_linear()).linear_to_srgb()
	var m: MeshInstance3D = _model.find_child("govde", true, false)
	for s in m.mesh.get_surface_count():
		var y := m.get_surface_override_material(s) as BaseMaterial3D
		if y == null:
			continue
		match m.mesh.surface_get_material(s).resource_name:
			"ten":
				y.albedo_color = ten
			"kol":
				y.albedo_color = Color("12996b") if _forma == "kaleci" else ten
			"el":
				y.albedo_color = Color("ecece6") if _forma == "kaleci" else ten
				# kaleci eldiveni elden dolgun
				y.grow = _forma == "kaleci"
				y.grow_amount = 0.0055

## Numara küçük bir tuvale yazılır, forma shader'ı oradan okur. 1..99
func _numara_kur(no: int) -> void:
	_tuval = SubViewport.new()
	_tuval.size = Vector2i(NUMARA_BOY, NUMARA_BOY)
	_tuval.transparent_bg = true
	_tuval.disable_3d = true
	_yazi = Label.new()
	_yazi.size = Vector2(NUMARA_BOY, NUMARA_BOY)
	_yazi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_yazi.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var f := FontVariation.new()
	f.base_font = load("res://varlik/baslik.ttf")
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 900}
	_yazi.add_theme_font_override("font", f)
	_yazi.add_theme_font_size_override("font_size", 236)
	_tuval.add_child(_yazi)
	add_child(_tuval)
	numara(no)

func numara(no: int) -> void:
	_yazi.text = str(no) if no > 0 else ""
	_tuval.render_target_update_mode = SubViewport.UPDATE_ONCE

func oynat(ad: String, gecis := 0.22, bastan := 0.0) -> void:
	_tut = -1.0
	anim.speed_scale = 1.0
	anim.play(ad, gecis)
	if bastan > 0.0:
		anim.seek(bastan, true)

func _process(dt: float) -> void:
	_model.position -= _ek
	_ek = Vector3.ZERO
	anim.advance(dt)
	if _tut >= 0.0 and anim.current_animation_position >= _tut:
		anim.speed_scale = 0.0
	var s := exp(-9.0 * dt)
	_model.position *= s
	_model.rotation.y *= s
	if zemin_koru:
		_yerden_kaldir()
	if _tutulan:
		_topu_tut(dt)
	if el_w > 0.001:
		_govde_uzan()
		if zemin_koru:
			_yerden_kaldir()
		_kol(1.0, "kolL", "onL", "elL")
		_kol(-1.0, "kolR", "onR", "elR")
	_bakis_simdi = move_toward(_bakis_simdi, bakis, dt * 3.0)
	if _bakis_simdi > 0.001:
		_basi_cevir(_bakis_simdi)

const _KALIN := {kalca = 0.13, gogus = 0.13, kafa = 0.02, kolL = 0.07, kolR = 0.07, onL = 0.045, onR = 0.045, baL = 0.06, baR = 0.06, ayL = 0.085, ayR = 0.085}

func _kay(d: Vector3) -> void:
	# dünya kayması; _model'in ana düğümü bu oyuncu (ölçeksiz)
	var y := global_basis.inverse() * d
	_ek += y
	_model.position += y

## En alçak eklem zeminin altındaysa modeli o kadar kaldırır
func _yerden_kaldir() -> void:
	var en := 0.0
	var g := iskelet.global_transform
	for ad: String in _KALIN:
		en = minf(en, (g * iskelet.get_bone_global_pose(iskelet.find_bone(ad)).origin).y - float(_KALIN[ad]))
	if en < 0.0:
		_kay(Vector3(0, -en, 0))

var alcak_kemik := ""
func alcak() -> float:
	var en := 9.0
	for ad: String in _KALIN:
		var y := (iskelet.global_transform * iskelet.get_bone_global_pose(iskelet.find_bone(ad)).origin).y - float(_KALIN[ad])
		if y < en:
			en = y
			alcak_kemik = ad
	return en

## Top kaleciye geçer: önce yakaladığı yerde, sonra göğsüne çeker
func tut_topu(n: Node3D) -> void:
	_tutulan = n
	_tut_t = 0.0
	_tut_yer = _gogus().affine_inverse() * n.global_position
	el_w = 1.0

func birak() -> void:
	_tutulan = null
	el_w = 0.0

func _gogus() -> Transform3D:
	return iskelet.global_transform * iskelet.get_bone_global_pose(iskelet.find_bone("gogus"))

func _topu_tut(dt: float) -> void:
	_tut_t += dt
	var u := smoothstep(0.10, 0.62, _tut_t)
	var g := _gogus()
	var y := g * _tut_yer.lerp(Vector3(0, 0.02, 0.27), u)
	# kolun yetişemeyeceği kadar uzaktaysa top ele gelir
	var om := iskelet.global_transform * ((iskelet.get_bone_global_pose(iskelet.find_bone("kolL")).origin + iskelet.get_bone_global_pose(iskelet.find_bone("kolR")).origin) * 0.5)
	var f := y - om
	if f.length() > 0.54:
		y = om + f.normalized() * 0.54
	y.y = maxf(y.y, 0.115)
	_tutulan.global_position = y
	el_yeri = y

## Kol yetmiyorsa gövde topa doğru uzanır: elle top arasında boşluk kalmaz
func _govde_uzan() -> void:
	var g := iskelet.global_transform
	var o := g * ((iskelet.get_bone_global_pose(iskelet.find_bone("kolL")).origin + iskelet.get_bone_global_pose(iskelet.find_bone("kolR")).origin) * 0.5)
	var d := el_yeri - o
	var fazla := d.length() - 0.53
	if fazla > 0.0:
		_kay(d.normalized() * fazla * el_w)

# Sol elin dinlenme duruşu (modelden ölçüldü): parmak ekseni, avucun baktığı yön, avuç ortası
const _EL_EKSEN := Vector3(0.2495, -0.9300, 0.2700)
const _EL_AVUC := Vector3(-0.9263, -0.3105, -0.2133)
const AVUC_ILERI := 0.066
const AVUC_KALIN := 0.016

func _avuc_ofset(yan: float) -> Vector3:
	return Vector3(_EL_EKSEN.x * yan, _EL_EKSEN.y, _EL_EKSEN.z) * AVUC_ILERI + Vector3(_EL_AVUC.x * yan, _EL_AVUC.y, _EL_AVUC.z) * AVUC_KALIN

## İki kemikli kol çözümü: avuç içi topa yapışır, parmaklar topun ön yüzüne doğru sarar,
## bilek topun gerisinde kalır, dirsek doğal tarafında durur
func _kol(yan: float, omuz: String, dirsek: String, bilek: String) -> void:
	var io := iskelet.find_bone(omuz)
	var idd := iskelet.find_bone(dirsek)
	var ib := iskelet.find_bone(bilek)
	var go := iskelet.get_bone_global_pose(io)
	var gd := iskelet.get_bone_global_pose(idd)
	var gb := iskelet.get_bone_global_pose(ib)
	var dun := iskelet.global_transform
	var yuk := (dun.basis.inverse() * Vector3.UP).normalized()
	var top_ := dun.affine_inverse() * el_yeri
	var gogus := iskelet.get_bone_global_pose(iskelet.find_bone("gogus")).basis.orthonormalized()
	var orta := (go.origin + iskelet.get_bone_global_pose(iskelet.find_bone("kolR" if yan > 0.0 else "kolL")).origin) * 0.5
	var bak := (top_ - orta).normalized()
	var e := gogus.x - bak * gogus.x.dot(bak)
	e = e.normalized() if e.length() > 0.05 else gogus.x
	# topun merkezinden avuca: yandan ve biraz arkadan
	var yon := (e * yan * 0.86 - bak * 0.42).normalized()
	if _tutulan:
		# göğse çekerken eller topu alttan destekler
		yon = (yon - gogus.y * 0.55 * smoothstep(0.15, 0.6, _tut_t)).normalized()
	if zemin_koru:
		# yerdeki topta alttaki el topun altına değil yanına-arkasına gelir
		for tur in 6:
			if (dun * (top_ + yon * 0.125)).y >= 0.06:
				break
			yon = (yon + yuk * 0.35).normalized()
	var eks := bak - yon * bak.dot(yon)
	eks = eks.normalized() if eks.length() > 0.05 else yuk
	var r0 := Vector3(_EL_EKSEN.x * yan, _EL_EKSEN.y, _EL_EKSEN.z).normalized()
	var r1 := Vector3(_EL_AVUC.x * yan, _EL_AVUC.y, _EL_AVUC.z)
	r1 = (r1 - r0 * r1.dot(r0)).normalized()
	var don := Basis(eks, -yon, eks.cross(-yon)) * Basis(r0, r1, r0.cross(r1)).inverse()
	var h := top_ + yon * 0.112 - don * _avuc_ofset(yan)
	var o := go.origin
	var a := go.origin.distance_to(gd.origin)
	var b := gd.origin.distance_to(gb.origin)
	var d := h - o
	var u := clampf(d.length(), absf(a - b) + 0.02, a + b - 0.004)
	var yd := d.normalized()
	h = o + yd * u
	var kut := (gd.origin - o).normalized() * 0.6 + gogus * Vector3(yan * 0.55, -0.55, -0.25)
	kut -= yd * kut.dot(yd)
	kut = kut.normalized()
	var ca := (a * a + u * u - b * b) / (2.0 * a * u)
	var sa := sqrt(maxf(0.0, 1.0 - ca * ca))
	var dy := o + yd * a * ca + kut * a * sa
	if zemin_koru:
		for tur in 8:
			if (dun * dy).y >= 0.055:
				break
			kut += yuk * 0.45
			kut -= yd * kut.dot(yd)
			kut = kut.normalized()
			dy = o + yd * a * ca + kut * a * sa
	var q1 := _hizala(gd.origin - o, dy - o) * go.basis.get_rotation_quaternion()
	var par := iskelet.get_bone_global_pose(iskelet.get_bone_parent(io)).basis.get_rotation_quaternion()
	_kemik(io, par.inverse() * q1)
	var g2 := iskelet.get_bone_global_pose(idd)
	var b2 := iskelet.get_bone_global_pose(ib)
	var q2 := _hizala(b2.origin - g2.origin, h - g2.origin) * g2.basis.get_rotation_quaternion()
	# ön kol bileğin dönüşünün yarısını üstlenir: bilek burkulmuş durmaz
	var eld := don.get_rotation_quaternion()
	var ek := (h - g2.origin).normalized()
	var far := eld * q2.inverse()
	var bur := Quaternion(ek.x * Vector3(far.x, far.y, far.z).dot(ek), ek.y * Vector3(far.x, far.y, far.z).dot(ek), ek.z * Vector3(far.x, far.y, far.z).dot(ek), far.w)
	if bur.length() > 1e-3:
		q2 = Quaternion.IDENTITY.slerp(bur.normalized(), 0.5) * q2
	_kemik(idd, iskelet.get_bone_global_pose(io).basis.get_rotation_quaternion().inverse() * q2)
	_kemik(ib, iskelet.get_bone_global_pose(idd).basis.get_rotation_quaternion().inverse() * eld)

func _kemik(i: int, q: Quaternion) -> void:
	iskelet.set_bone_pose_rotation(i, iskelet.get_bone_pose_rotation(i).slerp(q.normalized(), el_w))

static func _hizala(a: Vector3, b: Vector3) -> Quaternion:
	a = a.normalized()
	b = b.normalized()
	if a.dot(b) < -0.999:
		return Quaternion(Vector3.UP, PI)
	return Quaternion(a, b)

## Avuç ile top yüzeyi arasındaki en büyük boşluk (sınama)
func avuc_boslugu(p: Vector3) -> float:
	var en := 0.0
	for k: Array in [["elL", 1.0], ["elR", -1.0]]:
		var g := iskelet.global_transform * iskelet.get_bone_global_pose(iskelet.find_bone(k[0]))
		en = maxf(en, (g * _avuc_ofset(k[1])).distance_to(p) - 0.11)
	return en

## Başı gövdenin izin verdiği kadar bak_yeri'ne döndürür (yana 70, yukarı aşağı 25 derece)
func _basi_cevir(w: float) -> void:
	var kafa := iskelet.find_bone("kafa")
	var govde := iskelet.get_bone_global_pose(iskelet.find_bone("gogus"))
	var h := iskelet.global_transform.affine_inverse() * bak_yeri - iskelet.get_bone_global_pose(kafa).origin
	if h.length() < 0.2:
		return
	var on := govde.basis.z
	var g := atan2(on.x, on.z)
	var y := g + clampf(wrapf(atan2(h.x, h.z) - g, -PI, PI), -1.2, 1.2)
	var e := clampf(-atan2(h.y, Vector2(h.x, h.z).length()), -0.45, 0.42)
	var istenen := govde.basis.get_rotation_quaternion().inverse() * Quaternion.from_euler(Vector3(e, y, 0))
	iskelet.set_bone_pose_rotation(kafa, iskelet.get_bone_pose_rotation(kafa).slerp(istenen, w))

## Klibi t anında dondurur (güç doldururken koşu başı pozu gibi)
func poz(ad: String, t: float) -> void:
	_tut = -1.0
	if anim.current_animation != ad:
		anim.play(ad, 0.0)
	anim.speed_scale = 0.0
	anim.seek(t, true)

## Klibi t0'dan başlatır, t1'de dondurur (dönen topta vuruşa hazır bekleme)
func tut(ad: String, t0: float, t1: float, gecis := 0.16) -> void:
	oynat(ad, gecis, t0)
	_tut = t1

## Düğüm yeni yerine hemen geçer, görüntü oraya kayarak yetişir: sıçrama görünmez
func yerles(yer: Vector3, aci: float) -> void:
	var g := _model.global_position
	var a := _model.global_rotation.y if _model.scale.x > 0.0 else rotation.y
	position = yer
	rotation.y = aci
	_model.position = global_transform.affine_inverse() * g
	if _model.scale.x > 0.0:
		_model.rotation.y = wrapf(a - aci, -PI, PI)

func hemen() -> void:
	birak()
	_ek = Vector3.ZERO
	_model.position = Vector3.ZERO
	_model.rotation = Vector3.ZERO
	_hiz = 0.0

## Hedefe koşar; hızına uyan koşu klibini, ayak kaymayacak tempoda oynatır (m/sn)
func kos_git(h: Vector3, hiz: float, dt: float) -> void:
	var d := Vector3(h.x - position.x, 0, h.z - position.z)
	var u := d.length()
	_hiz = move_toward(_hiz, minf(hiz, u * 6.0), 16.0 * dt)
	if u > 0.03:
		position += d / u * minf(_hiz * dt, u)
	if _hiz > 0.4:
		rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), 1.0 - exp(-11.0 * dt))
	var ad := "kos" if _hiz > 2.9 else ("tempo" if _hiz > 1.3 else ("yuru" if _hiz > 0.3 else "bekle"))
	if anim.current_animation != ad:
		oynat(ad, 0.2)
	if _hiz > 0.3:
		anim.speed_scale = clampf(_hiz / float(_klipler[ad].hiz), 0.6, 1.7)
	else:
		anim.speed_scale = 1.0

func surdur() -> void:
	_tut = -1.0
	anim.speed_scale = 1.0

func aynala(evet: bool) -> void:
	_model.scale.x = -1.0 if evet else 1.0

## İki elin ortası, dünya konumu
func eller() -> Vector3:
	var l := iskelet.get_bone_global_pose(iskelet.find_bone("elL")).origin
	var r := iskelet.get_bone_global_pose(iskelet.find_bone("elR")).origin
	return iskelet.global_transform * ((l + r) * 0.5)
