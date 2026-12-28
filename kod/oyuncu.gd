class_name Oyuncu
extends Node3D
## oyuncu.glb sarmalayıcısı: forma giydirir, saç seçer, klip oynatır ya da klibi elle konumlar.
## Model +Z'ye bakar, 1.80 m, yerde y = 0.

const MODEL := preload("res://varlik/oyuncu.glb")
static var _klipler: Dictionary = {}

## forma -> [sırt numarası rengi, şort numarası rengi]
const NUMARA_RENK := {ev = ["0d3a42", "ffcb1f"], arkadas = ["0d3a42", "ffcb1f"], rakip = ["0a1230", "2358c8"], kaleci = ["0b2a22", "f2f2ee"]}
const NUMARA_BOY := 256

## Baktığı yer (dünya). bakis 0 ise animasyonun kendi baş açısı kalır
var bak_yeri := Vector3.ZERO
var bakis := 0.0
var _bakis_simdi := 0.0
var _hiz := 0.0
var _tut := -1.0          # klip bu ana gelince donar
var _yazi: Label
var _tuval: SubViewport
var iskelet: Skeleton3D
var anim: AnimationPlayer
var _model: Node3D

func _init(forma := "ev", sac := 1, no := 9) -> void:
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
	for i in 3:
		(_model.find_child("sac%d" % i, true, false) as Node3D).visible = i == sac
	giydir(forma)

static func klip(ad: String) -> Dictionary:
	return _klipler[ad]

func giydir(forma: String) -> void:
	var doku: Texture2D = load("res://varlik/forma_%s.png" % forma)
	for m: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			if m.mesh.surface_get_material(i).resource_name == "kumas":
				var k := ShaderMaterial.new()
				k.shader = preload("res://kod/forma.gdshader")
				k.set_shader_parameter("doku", doku)
				k.set_shader_parameter("kabartma", preload("res://varlik/oyuncu_normal.png"))
				k.set_shader_parameter("numara", _tuval.get_texture())
				k.set_shader_parameter("numara_renk", Color(NUMARA_RENK[forma][0]))
				k.set_shader_parameter("sort_renk", Color(NUMARA_RENK[forma][1]))
				m.set_surface_override_material(i, k)
				continue
			var y := m.mesh.surface_get_material(i).duplicate() as BaseMaterial3D
			y.albedo_texture = doku
			m.set_surface_override_material(i, y)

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
	anim.advance(dt)
	if _tut >= 0.0 and anim.current_animation_position >= _tut:
		anim.speed_scale = 0.0
	var s := exp(-9.0 * dt)
	_model.position *= s
	_model.rotation.y *= s
	_bakis_simdi = move_toward(_bakis_simdi, bakis, dt * 3.0)
	if _bakis_simdi > 0.001:
		_basi_cevir(_bakis_simdi)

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
