class_name Oyuncu
extends Node3D
## oyuncu.glb sarmalayıcısı: forma giydirir, saç seçer, klip oynatır ya da klibi elle konumlar.
## Model +Z'ye bakar, 1.80 m, yerde y = 0.

const MODEL := preload("res://varlik/oyuncu.glb")
static var _klipler: Dictionary = {}

var iskelet: Skeleton3D
var anim: AnimationPlayer
var _model: Node3D

func _init(forma := "ev", sac := 1) -> void:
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
			var y := m.mesh.surface_get_material(i).duplicate() as BaseMaterial3D
			y.albedo_texture = doku
			m.set_surface_override_material(i, y)

func oynat(ad: String, gecis := 0.22, bastan := 0.0) -> void:
	anim.play(ad, gecis)
	if bastan > 0.0:
		anim.seek(bastan, true)

func _process(dt: float) -> void:
	anim.advance(dt)

## Klibi t anında dondurur (güç doldururken koşu başı pozu gibi)
func poz(ad: String, t: float) -> void:
	if anim.current_animation != ad:
		anim.play(ad, 0.0)
	anim.speed_scale = 0.0
	anim.seek(t, true)

func surdur() -> void:
	anim.speed_scale = 1.0

func aynala(evet: bool) -> void:
	_model.scale.x = -1.0 if evet else 1.0

## İki elin ortası, dünya konumu
func eller() -> Vector3:
	var l := iskelet.get_bone_global_pose(iskelet.find_bone("elL")).origin
	var r := iskelet.get_bone_global_pose(iskelet.find_bone("elR")).origin
	return iskelet.global_transform * ((l + r) * 0.5)
