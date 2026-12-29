extends Node3D
## İlk dikey dilim: ceza sahası önünden şut, kaleci, dönen top, gol.
## Akış: BEKLE -> GUC (basılı tut, yeşilde bırak) -> HEDEF (sürükle, halka daralınca bırak) -> VURUS -> UCUS -> TOP_SERBEST -> SONUC
## Bütün denge kod/kurallar.gd içinde. Burada sayı uydurma, oradan çağır.

enum Hal { BEKLE, GUC, HEDEF, VURUS, UCUS, TOP_SERBEST, SONUC, FORMA, DONEN }

const B := Kurallar.BIRIM
const TOP_R := 0.11
const KALECI_Z := 0.69          # kaleci çizginin önünde durur
const EL_Z := 0.93              # topla buluştuğu düzlem
const HEDEF_SURE := 4.2

## Deneme için dışarı açık: oyuncu özellikleri ve rakip
@export_range(20, 99) var sut_ozelligi := 32.0
@export_range(20, 99) var hiz_ozelligi := 32.0
@export_range(0, 100) var enerji := 100.0
@export_range(0.0, 1.0) var kaleci_gucu := 0.3

var hal := Hal.BEKLE
var t := 0.0
var bar := 0.0
var kal := 1
var birakilan := 0.0
var parmak := Vector2.ZERO
var basili := false
var basili_t := 0.0
var faz := 0.0
var yazi := ""
var yazi_renk := Color.WHITE

var top_yeri := Vector3.ZERO     # vuruş noktası (metre)
var hedef := Vector3.ZERO        # kale düzleminde varış (metre)
var hiz := 0.0                   # m/sn
var yol := 0.0
var ucus_t := 0.0              # vuruştan beri geçen süre; kaleci bununla oynar
var uzunluk := 1.0
var kurtaris := {}
var oyuncu: Oyuncu
var kaleci: Oyuncu
var savunmaci: Oyuncu
var savunmaci2: Oyuncu
var arkadas: Oyuncu
var rakipler: Array[Oyuncu] = []
var sutor: Oyuncu               # son vuran: sen ya da takım arkadaşın
var vurus_sure := 0.36          # vuruş hareketinin topa değmesine kalan süre
var zorla := -1                 # -1 hesapla, 0 gol, 1 kurtarır (arkadaşın şutu)
# dönen top
var donen := 0                  # bu pozisyonda kaçıncı dönüş
var donen_t := 0.0
var sure := 0.0                 # >0 ise ikinci vuruş için kalan toplam süre
var gecikme := {}               # Oyuncu -> kaç sn sonra koşmaya başlar
var top_kay := Vector3.ZERO     # top ayağa alınırken görüntü kayması
var dokunuyor := false
var alt_yazi := ""
var kapan := {}                 # Oyuncu -> kenara çekileceği yer
var direk_t := -1.0
var dokum := {ben = 0, arkadas = 0, savunma = 0, disari = 0}
var saha: Saha
var top: RigidBody3D
var kam: Camera3D
var vitrin_isik: OmniLight3D     # yalnız oyuncu ekranında yanar
var arayuz: Control
var yaziF: Font
var sarsinti := 0.0
var gol_oldu := false
var kam_gecis: Tween
var gol_kam := {}
var atis := 0
var gol := 0
var direk := 0
var no := 18                    # forma numarası, user://ayar.json içinde saklanır
var yuz_no := 0
var yuz_sekme := false
var no_yazi := ""
var dugmeler: Dictionary = {}    # ad -> Rect2, her çizimde yenilenir

func _ready() -> void:
	randomize()
	_ayar_oku()
	yaziF = _kalin_font()
	saha = Saha.new()
	add_child(saha)
	_top_kur()
	saha.file.top = top
	kam = Camera3D.new()
	kam.keep_aspect = Camera3D.KEEP_WIDTH
	kam.current = true
	add_child(kam)
	vitrin_isik = OmniLight3D.new()
	vitrin_isik.light_color = Color("ffe9d2")
	vitrin_isik.light_energy = 0.45
	vitrin_isik.omni_range = 5.0
	vitrin_isik.visible = false
	add_child(vitrin_isik)
	# öbürlerine senden farklı, birbirinden de farklı yüzler
	var y := range(Oyuncu.YUZ_SAYISI)
	y.erase(yuz_no)
	y.shuffle()
	oyuncu = Oyuncu.new("ev", yuz_no, no)
	kaleci = Oyuncu.new("kaleci", y[0], 1)
	savunmaci = Oyuncu.new("rakip", y[1], 4)
	savunmaci2 = Oyuncu.new("rakip", y[2], 3)
	arkadas = Oyuncu.new("arkadas", y[3], 7)
	rakipler = [savunmaci, savunmaci2]
	kaleci.zemin_koru = true
	sutor = oyuncu
	for o: Oyuncu in [oyuncu, kaleci, savunmaci, savunmaci2, arkadas]:
		add_child(o)
	var k := CanvasLayer.new()
	add_child(k)
	arayuz = Control.new()
	arayuz.set_anchors_preset(Control.PRESET_FULL_RECT)
	arayuz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arayuz.draw.connect(_ciz)
	k.add_child(arayuz)
	yeni()

func _kalin_font() -> Font:
	var f := FontVariation.new()
	f.base_font = load("res://varlik/baslik.ttf")
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 900}
	return f

func _top_kur() -> void:
	top = RigidBody3D.new()
	top.mass = 0.43
	top.continuous_cd = true
	top.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	top.linear_damp = 0.15
	top.angular_damp = 0.6
	var f := PhysicsMaterial.new()
	f.bounce = 0.0
	f.friction = 0.5
	top.physics_material_override = f
	var c := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = TOP_R
	c.shape = s
	top.add_child(c)
	var m := MeshInstance3D.new()
	var k := SphereMesh.new()
	k.radius = TOP_R
	k.height = TOP_R * 2.0
	var y := ShaderMaterial.new()
	y.shader = preload("res://kod/top.gdshader")
	k.material = y
	m.mesh = k
	top.add_child(m)
	top.contact_monitor = true
	top.max_contacts_reported = 4
	top.body_entered.connect(_top_degdi)
	add_child(top)

func _top_degdi(cisim: Node) -> void:
	if hal != Hal.TOP_SERBEST or gol_oldu:
		return
	if cisim.is_in_group("direk"):
		direk += 1
		direk_t = 0.0
		sarsinti = maxf(sarsinti, 0.12)
		Input.vibrate_handheld(35)
		if yazi == "":
			_yaz("DİREK", Color.WHITE)

## Yeni pozisyon. Web sürümündeki "hucum" aralığı: x 9..31, y 21..32 oyun birimi
func yeni() -> void:
	hal = Hal.BEKLE
	t = 0.0
	bar = 0.0
	basili = false
	gol_oldu = false
	yazi = ""
	alt_yazi = ""
	kurtaris = {}
	donen = 0
	sure = 0.0
	zorla = -1
	direk_t = -1.0
	vurus_sure = 0.36
	sutor = oyuncu
	top_kay = Vector3.ZERO
	kapan.clear()
	for o: Oyuncu in [oyuncu, kaleci, savunmaci, savunmaci2, arkadas]:
		o.hemen()
	Engine.time_scale = 1.0
	top_yeri = Vector3(randf_range(-9.0, 9.0) * B, TOP_R, (randf_range(21.0, 29.0) - 6.0) * B)
	top.freeze = true
	top.linear_damp = 0.15
	top.linear_velocity = Vector3.ZERO
	top.angular_velocity = Vector3.ZERO
	top.global_position = top_yeri
	top.reset_physics_interpolation()
	hedef = Vector3.ZERO
	_oyuncu_yerlestir(Vector3(0, 0, 0))
	oyuncu.poz("sut", _temas() - 0.8)
	oyuncu.bakis = 0.0
	kaleci.bakis = 0.0
	savunmaci.bakis = 0.9
	kaleci.aynala(false)
	kaleci.position = Vector3(clampf(top_yeri.x * 0.26, -1.9 * B, 1.9 * B), 0, KALECI_Z)
	kaleci.surdur()
	kaleci.oynat("hazir", 0.0)
	# bir savunmacı şut açısının kenarında durur
	var yan := -signf(top_yeri.x) if absf(top_yeri.x) > 0.5 else 1.0
	savunmaci.position = Vector3(top_yeri.x * 0.6 + yan * randf_range(1.6, 2.8), 0, top_yeri.z * 0.55)
	savunmaci.rotation.y = atan2(top_yeri.x - savunmaci.position.x, top_yeri.z - savunmaci.position.z)
	savunmaci.surdur()
	savunmaci.oynat("sav", 0.0)
	# açık tarafta takım arkadaşı ve onu tutan ikinci savunmacı
	arkadas.position = Vector3(-yan * randf_range(6.6, 8.2), 0, randf_range(6.0, 8.5))
	arkadas.oynat("bekle", 0.0)
	savunmaci2.position = arkadas.position + Vector3(yan * 1.1, 0, -1.7)
	savunmaci2.oynat("sav", 0.0)
	for o: Oyuncu in [arkadas, savunmaci2]:
		o.bakis = 0.9
		o.rotation.y = atan2(top_yeri.x - o.position.x, top_yeri.z - o.position.z)
	_kamera_kur()

func _temas() -> float:
	return Oyuncu.klip("sut").temas

## Ayağın topa değdiği kare tam topun arkasına gelecek yer ve yön
func _vurus_yeri(h: Vector3) -> Array:
	var k := Oyuncu.klip("sut")
	var d := h - top_yeri
	var a := atan2(d.x, d.z)
	var az: float = k.az + TOP_R
	var ax: float = k.ax
	return [Vector3(top_yeri.x - (cos(a) * ax + sin(a) * az), 0, top_yeri.z - (-sin(a) * ax + cos(a) * az)), a]

func _oyuncu_yerlestir(h: Vector3) -> void:
	var y := _vurus_yeri(h)
	oyuncu.position = y[0]
	oyuncu.rotation.y = y[1]

## Kamera topun arkasında, top ile kale arasındaki doğrunun üstünde: ikisi de hep kadrajda.
## yakin: kaleye çok yakın ve dar açılı toplarda kamera yana savrulmaz
func _kamera_hedef(yer: Vector3, yakin := false) -> Array:
	var d := (Vector3(yer.x * 0.55, 0, yer.z + 3.0) if yakin else Vector3(yer.x, 0, yer.z)).normalized()
	var k := Vector3(yer.x, 0, yer.z) + d * 6.6 + Vector3(0, 2.9, 0)
	var b := Transform3D(Basis(), k).looking_at(Vector3(lerpf(d.x * 1.2, yer.x * 0.45, 1.0 if yakin else 0.0), 0.35, 0))
	return [b, rad_to_deg(2.0 * atan(4.7 / Vector2(k.x, k.z).length()))]

func _kamera_kur() -> void:
	gol_kam = {}
	if kam_gecis:
		kam_gecis.kill()
	var k := _kamera_hedef(top_yeri)
	kam.global_transform = k[0]
	kam.fov = k[1]

# ---------------------------------------------------------------- girdi

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenDrag:
		parmak = e.position
	elif e is InputEventScreenTouch:
		parmak = e.position
		dokunuyor = e.pressed
		if e.pressed and _dugme_mi(e.position):
			return
		if e.pressed:
			_bas()
		else:
			_birak()

## Çizilen düğmelerden birine mi dokunuldu
func _dugme_mi(p: Vector2) -> bool:
	for ad: String in dugmeler:
		if not (dugmeler[ad] as Rect2).has_point(p):
			continue
		match ad:
			"forma":
				hal = Hal.FORMA
				no_yazi = ""
				t = 0.0
				yuz_sekme = false
				_forma_kamera()
			"tamam":
				_ayar_yaz()
				hal = Hal.BEKLE
				yeni()
			"sekme_no", "sekme_yuz":
				yuz_sekme = ad == "sekme_yuz"
				_forma_kamera()
			"geri", "ileri":
				yuz_no = posmod(yuz_no + (1 if ad == "ileri" else -1), Oyuncu.YUZ_SAYISI)
				oyuncu.yuz(yuz_no)
				_yuz_cakisma()
			"sil":
				no_yazi = no_yazi.left(-1)
			_:
				var y := no_yazi + ad if no_yazi.length() < 2 else ad
				if y != "0":
					no_yazi = y
					no = int(y)
					oyuncu.numara(no)
		return true
	return hal == Hal.FORMA

## Senin seçtiğin yüz başka birinde varsa ona boştaki bir yüz ver
func _yuz_cakisma() -> void:
	var dolu := [yuz_no]
	var hepsi: Array[Oyuncu] = [kaleci, savunmaci, savunmaci2, arkadas]
	for o in hepsi:
		dolu.append(o.yuz_no)
	for o in hepsi:
		if o.yuz_no == yuz_no:
			for i in Oyuncu.YUZ_SAYISI:
				if not i in dolu:
					o.yuz(i)
					return

## Numara sekmesinde sırt, yüz sekmesinde yüz görünür; arkada hep stat vardır
func _forma_kamera() -> void:
	yazi = ""
	oyuncu.surdur()
	oyuncu.oynat("capraz" if yuz_sekme else "dur", 0.3)
	oyuncu.hemen()
	oyuncu.rotation.y = (0.22 if yuz_sekme else PI)
	var o := oyuncu.position + Vector3(0, 1.12, 0)
	if yuz_sekme:
		o.y = 1.62
		kam.position = o + Vector3(0.0, 0.04, 1.75)
		kam.look_at(o + Vector3(0, -0.075, 0))
		kam.fov = 14.5
		vitrin_isik.position = kam.position + Vector3(-0.9, 0.35, -0.2)
	else:
		kam.position = o + Vector3(-0.5, 0.15, 3.0)
		kam.look_at(o + Vector3(0, -0.42, 0))
		kam.fov = 26.0
		vitrin_isik.position = kam.position + Vector3(0.8, 0.6, -0.5)

func _ayar_oku() -> void:
	if FileAccess.file_exists("user://ayar.json"):
		var a: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://ayar.json"))
		if a is Dictionary:
			no = clampi(int(a.get("no", 18)), 1, 99)
			yuz_no = clampi(int(a.get("yuz", 0)), 0, Oyuncu.YUZ_SAYISI - 1)

func _ayar_yaz() -> void:
	var f := FileAccess.open("user://ayar.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({no = no, yuz = yuz_no}))

func _bas() -> void:
	match hal:
		Hal.BEKLE:
			hal = Hal.GUC
			bar = 0.0
		Hal.HEDEF:
			basili = true
			basili_t = 0.0
			faz = randf() * 6.0
		Hal.SONUC:
			if t > 0.6:
				yeni()

func _birak() -> void:
	if hal == Hal.GUC:
		if bar < 0.12:
			hal = Hal.BEKLE
		else:
			_guc_al()
	elif hal == Hal.HEDEF and basili:
		basili = false
		_vur()

func _guc_al() -> void:
	birakilan = _bar_degeri()
	kal = Kurallar.kalite(birakilan, _pencere(), enerji)
	if kal == Kurallar.YESIL:
		Input.vibrate_handheld(20)
	_yaz(["ERKEN" if birakilan < 0.8 else "GEÇ", "FENA DEĞİL", "YEŞİL"][kal], _renk(kal))
	hal = Hal.HEDEF
	t = 0.0

## Dönen topta süre akar, yeşil daralır
func _pencere() -> float:
	if sure > 0.0:
		return Kurallar.pencere(sut_ozelligi, kaleci_gucu, enerji, t / sure if hal != Hal.HEDEF else 1.0, 1.1)
	return Kurallar.pencere(sut_ozelligi, kaleci_gucu, enerji)

func _bar_degeri() -> float:
	var m := fmod(bar, 2.0)
	return m if m < 1.0 else 2.0 - m

## Parmağın kale düzlemindeki yeri, oyun biriminde: x ortadan uzaklık, y yükseklik
func _nisan() -> Vector2:
	var o := kam.project_ray_origin(parmak)
	var d := kam.project_ray_normal(parmak)
	if d.z > -0.01:
		return Vector2(0, 0)
	var p := o + d * (-o.z / d.z)
	var x := p.x / B
	var y := maxf(0.0, (p.y / B - 0.22) / 1.2)
	x = clampf(x, -4.7, 4.7) if absf(x) < 6.0 else x
	y = minf(y, 2.5) if y < 4.2 else 3.6
	var w := Kurallar.titreme(sut_ozelligi, kal, enerji, basili_t, faz)
	return Vector2(x + w.x, maxf(0.0, y + w.y))

func _halka() -> float:
	var uzak := Vector2(top_yeri.x, top_yeri.z).length() / B
	return Kurallar.halka(sut_ozelligi, kaleci_gucu, kal, enerji, uzak, basili_t)

# ---------------------------------------------------------------- vuruş ve uçuş

func _vur() -> void:
	var n := _nisan()
	var a := randf() * TAU
	var r := sqrt(randf()) * _halka()
	n += Vector2(cos(a) * r, sin(a) * r * 0.72)
	hedef = Vector3(n.x * B, maxf(TOP_R, Kurallar.yukseklik_metre(maxf(0.0, n.y))), 0)
	hiz = Kurallar.sut_hizi(sut_ozelligi, birakilan, kal, enerji) * B
	uzunluk = Vector2(hedef.x - top_yeri.x, hedef.z - top_yeri.z).length()
	yol = 0.0
	atis += 1
	yazi = ""
	alt_yazi = ""
	sure = 0.0
	sutor = oyuncu
	zorla = -1
	vurus_sure = 0.36
	kurtaris = {}
	hal = Hal.VURUS
	t = 0.0
	var y := _vurus_yeri(hedef)
	oyuncu.yerles(y[0], y[1])
	oyuncu.surdur()
	oyuncu.anim.seek(_temas() - 0.36, true)

func _top_konumu(s: float) -> Vector3:
	var k := s / uzunluk
	return Vector3(lerpf(top_yeri.x, hedef.x, k), lerpf(TOP_R, hedef.y, k), lerpf(top_yeri.z, hedef.z, k))

## Kaleci: topun eline geleceği anı ve yeri hesaplar, uzanıp uzanamayacağına karar verir
func _kaleci_planla() -> void:
	var s := uzunluk * (top_yeri.z - EL_Z) / top_yeri.z
	# yol = v/k (1 - e^-kt), k = 0.18
	var varis := -log(maxf(0.02, 1.0 - s * 0.18 / hiz)) / 0.18
	var p := _top_konumu(s)
	var z := maxf(0.0, (p.y / B - 0.22) / 1.2)
	var fark := p.x - kaleci.position.x
	var ad := absf(fark) / B
	var menzil := Kurallar.kaleci_menzili(kaleci_gucu, kal, varis, z, donen > 0) + randfn(0.0, 0.15)
	var isabet := absf(hedef.x) < Saha.YARI - TOP_R and hedef.y < Saha.YUK - TOP_R
	if absf(hedef.x) > 6.6 * B or hedef.y > 3.0:
		return
	var tutar := (isabet and ad < menzil) if zorla < 0 else zorla == 1
	var yu := z * 1.2 + 0.22
	var ucar := ad > 1.15
	var ad_klip := ""
	if ucar:
		ad_klip = "dalisA" if yu < 0.95 else "dalis"
	else:
		ad_klip = "cok" if yu < 1.05 else ("gogus" if yu < 2.15 else "uzan")
	var k := Oyuncu.klip(ad_klip)
	var g := signf(fark) if fark != 0.0 else 1.0
	var el: Array = k.el
	# elin yatayda ulaşacağı yer: kurtarıyorsa top, kurtaramıyorsa menzilinin sonu
	var el_x := p.x if tutar else kaleci.position.x + g * minf(ad - 0.6, maxf(1.0, menzil)) * B
	var v := hiz / B * exp(-0.18 * varis)
	kurtaris = {klip = ad_klip, varis = varis, tutar = tutar, yer = p, x0 = kaleci.position.x,
		x1 = (el_x - g * float(el[0])) if ucar else el_x, dy = clampf(p.y - float(el[1]), -0.75, 0.95) if ucar else 0.0,
		temas = float(k.temas), yon = g, ucar = ucar, basladi = false,
		yakalar = tutar and ((v < 22.0 + kaleci_gucu * 7.0 and ad < menzil - 0.7) if ucar else (v < 33.0 or randf() < 0.6))}

func _kaleci_isle() -> void:
	if kurtaris.is_empty():
		return
	var bas: float = maxf(0.0, kurtaris.varis - kurtaris.temas)
	if ucus_t < bas:
		return
	if not kurtaris.basladi:
		kurtaris.basladi = true
		kaleci.aynala(kurtaris.yon < 0.0 and kurtaris.ucar)
		kaleci.oynat(kurtaris.klip, 0.08)
	var u := clampf((ucus_t - bas) / maxf(0.05, kurtaris.varis - bas), 0.0, 1.0)
	var sonra := maxf(0.0, ucus_t - float(kurtaris.varis))
	kaleci.position.x = lerpf(kurtaris.x0, kurtaris.x1, pow(u, 1.35))
	# yükseklik farkı kalçanın yerden yüksekliğiyle orantılı uygulanır: düşerken yere gömülmez
	var kalca := kaleci.iskelet.get_bone_global_pose(kaleci.iskelet.find_bone("kalca")).origin.y
	kaleci.position.y = float(kurtaris.dy) * u * u * clampf((kalca - 0.19) / 0.80, 0.0, 1.0)
	# eller topun geleceği yere uzanır; çeldiyse bırakır, tuttuysa bırakmaz
	if kurtaris.tutar and not kaleci._tutulan:
		kaleci.el_yeri = kurtaris.yer
		kaleci.el_w = smoothstep(float(kurtaris.varis) - 0.24, float(kurtaris.varis) - 0.02, ucus_t) * (1.0 - smoothstep(0.06, 0.32, sonra))
	# atak sürüyorsa çabuk toparlanır
	if hal != Hal.SONUC and sonra > 0.25:
		kaleci.anim.speed_scale = 1.8
		if sonra > (1.3 if kurtaris.ucar else 0.65):
			_kaleci_kalk()

func _kaleci_kalk() -> void:
	var y: float = kaleci.position.x + (float(kurtaris.yon) * 0.35 if kurtaris.ucar else 0.0)
	kurtaris = {}
	kaleci.birak()
	kaleci.aynala(false)
	kaleci.yerles(Vector3(y, 0, KALECI_Z), 0.0)
	kaleci.oynat("hazir", 0.3)

## Atak sürerken kaleci yan adımla açıyı kapatır
func _kaleci_kay(dt: float) -> void:
	var h := clampf(top.global_position.x * 0.3, -1.5, 1.5) - kaleci.position.x
	if absf(h) > 0.12:
		kaleci.position.x += signf(h) * minf(absf(h), 2.35 * dt)
		kaleci.aynala(h < 0.0)
		if kaleci.anim.current_animation != "yan":
			kaleci.oynat("yan", 0.15)
	elif kaleci.anim.current_animation == "yan":
		kaleci.aynala(false)
		kaleci.oynat("hazir", 0.2)

func _serbest(v: Vector3) -> void:
	hal = Hal.TOP_SERBEST
	top.freeze = false
	top.linear_velocity = v
	# az dönme: çok olunca top direğe sürtünüp havalanıyordu
	top.angular_velocity = Vector3(v.z, 0, -v.x) * 1.2
	yol = 0.0

func _physics_process(dt: float) -> void:
	if hal <= Hal.VURUS or hal == Hal.FORMA:
		# donmuş cisim bir önceki hareketini bitirebiliyor; vuruşa kadar yerinde tut
		top.global_transform = Transform3D(top.global_basis, top_yeri + top_kay)
	elif hal == Hal.UCUS:
		var once := top.global_position
		hiz *= exp(-0.18 * dt)
		yol += hiz * dt
		var p := _top_konumu(yol)
		var v := (p - once) / dt
		if not kurtaris.is_empty() and kurtaris.tutar and p.z <= EL_Z:
			top.global_position = kurtaris.yer
			_kurtardi()
			return
		if sutor == oyuncu and _savunmaci_kesti(p):
			_yaz("SAVUNMAYA ÇARPTI", Color.WHITE)
			_serbest(_sahaya_donus(randf_range(4.0, 8.0), randf_range(1.0, 3.5)))
			_donen_basla()
			return
		top.global_position = p
		top.rotate_x(-hiz * dt / TOP_R * 0.35)
		# direk, file ve gerisi gerçek fizik
		if p.z < 0.55:
			_serbest(v)
	elif hal == Hal.TOP_SERBEST or hal == Hal.SONUC:
		_top_izle(dt)
	elif hal == Hal.DONEN:
		_donen_isle(dt)

func _savunmaci_kesti(p: Vector3) -> bool:
	for o in rakipler:
		if Vector2(p.x - o.position.x, p.z - o.position.z).length() < 0.55 and p.y < 1.7:
			return true
	return false

func _kurtardi() -> void:
	if kurtaris.yakalar:
		_yaz("KALECİ TUTTU", Color.WHITE)
		kaleci.tut_topu(top)
		_bitir()
	else:
		_yaz("KALECİ ÇELDİ", Color.WHITE)
		if absf(top.global_position.x) > 1.6 and randf() > 0.6:
			# yana, kornere çeldi
			_serbest(Vector3(signf(top.global_position.x) * randf_range(6, 9), randf_range(1.5, 3), -randf_range(1.0, 2.2)))
		else:
			_serbest(_sahaya_donus(randf_range(6.0, 11.0), randf_range(1.5, 4.0)))
			_donen_basla()

# ---------------------------------------------------------------- dönen top

## Kaleciden ya da savunmadan dönen topun hızı: kabaca şutun geldiği yöne, geniş bir yelpazeyle
func _sahaya_donus(h: float, yukari: float) -> Vector3:
	var p := top.global_position
	var a := atan2(oyuncu.position.x - p.x, maxf(4.0, oyuncu.position.z - p.z)) + randfn(0.0, 0.5)
	a = clampf(a, -1.25, 1.25)
	return Vector3(sin(a) * h, yukari, cos(a) * h)

## Atak kapanmaz: herkes topa koşar, ilk yetişen oynar. Üçüncü dönüşte yalnız savunma koşar
func _donen_basla() -> void:
	donen += 1
	donen_t = 0.0
	hal = Hal.DONEN
	direk_t = -1.0
	kapan.clear()
	gecikme = {oyuncu: 0.0 if donen < 3 else 99.0, arkadas: randf_range(0.2, 0.6) if donen < 3 else 99.0}
	for o in rakipler:
		gecikme[o] = randf_range(0.6, 1.1) - kaleci_gucu * 0.45
	if kam_gecis:
		kam_gecis.kill()

func _donen_isle(dt: float) -> void:
	donen_t += dt
	var p := top.global_position
	if _gol_mu(p):
		return
	if p.z < -0.15 or absf(p.x) > 14.0 or donen_t > 3.4:
		dokum.disari += 1
		_yaz("TOP DIŞARIDA", Color.WHITE)
		_kosanlari_durdur()
		return _bitir()
	# topun az sonra olacağı yere koş
	var v := top.linear_velocity
	var h := Vector3(p.x + v.x * 0.32, 0, maxf(0.5, p.z + v.z * 0.32))
	var alinir := p.y < 1.06 and donen_t > 0.25
	for o: Oyuncu in gecikme:
		if donen_t < float(gecikme[o]):
			continue
		var kh := Kurallar.rakip_kosu_hizi(kaleci_gucu)
		if o == oyuncu:
			kh = Kurallar.kosu_hizi(hiz_ozelligi, enerji)
		elif o == arkadas:
			kh = Kurallar.ARKADAS_KOSU
		o.kos_git(h, kh * B, dt)
		if alinir and Vector2(p.x - o.position.x, p.z - o.position.z).length() < (0.86 if o == oyuncu else 0.79):
			if o == oyuncu:
				_ben_al(p)
			elif o == arkadas:
				_arkadas_vur(p)
			else:
				_uzaklastir(o, p)
			return

func _kosanlari_durdur() -> void:
	for o: Oyuncu in [oyuncu, arkadas, savunmaci, savunmaci2]:
		if o.anim.current_animation in ["kos", "tempo", "yuru"]:
			o.oynat("bekle" if o != oyuncu else "dur", 0.35)

func _topu_al(p: Vector3) -> void:
	top.linear_velocity = Vector3.ZERO
	top.angular_velocity = Vector3.ZERO
	top.freeze = true
	top_yeri = Vector3(clampf(p.x, -9.0, 9.0), TOP_R, maxf(p.z, 2.0))
	top_kay = p - top_yeri

## Top sende: kısa sürede bir vuruş daha
func _ben_al(p: Vector3) -> void:
	dokum.ben += 1
	_topu_al(p)
	hal = Hal.BEKLE
	t = 0.0
	bar = 0.0
	basili = false
	sure = Kurallar.donen_sure(kaleci_gucu)
	_yaz("DÖNEN TOP SENDE", Color("ffcb1f"))
	Input.vibrate_handheld(15)
	var y := _vurus_yeri(Vector3.ZERO)
	oyuncu.yerles(y[0], y[1])
	oyuncu.bakis = 0.0
	oyuncu.tut("sut", _temas() - 0.62, _temas() - 0.36)
	_kosanlari_durdur()
	# savunma dibine girmesin: en az 1.8 m açılır
	for o in rakipler:
		var d := Vector3(o.position.x - top_yeri.x, 0, o.position.z - top_yeri.z)
		if d.length() < 1.8:
			d = d.normalized() if d.length() > 0.1 else Vector3.RIGHT
			# şut yolunun tam üstünde durma
			kapan[o] = top_yeri + (d + Vector3(0.5 * signf(d.x + 0.01), 0, 0)).normalized() * 1.9
	# arkadaş da vuruş alanından çıkıp açığa kaçar
	var ay := arkadas.position - top_yeri
	if Vector2(ay.x, ay.z).length() < 3.2:
		kapan[arkadas] = Vector3(top_yeri.x + (3.4 if ay.x > 0.0 else -3.4), 0, maxf(1.8, top_yeri.z - 1.2))
	var k := _kamera_hedef(top_yeri, true)
	kam_gecis = create_tween()
	kam_gecis.tween_method(_kam_ara.bind(kam.global_transform, k[0], kam.fov, float(k[1])), 0.0, 1.0, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	# parmak zaten ekrandaysa güç hemen dolmaya başlar
	if dokunuyor:
		_bas()

func _arkadas_vur(p: Vector3) -> void:
	dokum.arkadas += 1
	var en_yakin := 9.0
	for o in rakipler:
		en_yakin = minf(en_yakin, o.position.distance_to(arkadas.position) / B)
	var olur := randf() < Kurallar.arkadas_gol(Vector2(p.x, p.z).length() / B, en_yakin, kaleci_gucu)
	_topu_al(p)
	sutor = arkadas
	zorla = 0 if olur else 1
	kal = 1
	var s := 1.0 if kaleci.position.x < 0.0 else -1.0
	hedef = Vector3(s * randf_range(3.5, 4.6) * B if olur else clampf(kaleci.position.x + randf_range(-2.0, 2.0), -3.0, 3.0), Kurallar.yukseklik_metre(randf_range(0.1, 1.7)), 0)
	hiz = 30.0 * B
	uzunluk = Vector2(hedef.x - top_yeri.x, hedef.z - top_yeri.z).length()
	yol = 0.0
	if not kurtaris.is_empty():
		_kaleci_kalk()
	var y := _vurus_yeri(hedef)
	arkadas.yerles(y[0], y[1])
	arkadas.oynat("sut", 0.1, _temas() - 0.2)
	_kosanlari_durdur()
	yazi = ""
	vurus_sure = 0.2
	hal = Hal.VURUS
	t = 0.0

func _uzaklastir(o: Oyuncu, p: Vector3) -> void:
	dokum.savunma += 1
	_yaz("SAVUNMA UZAKLAŞTIRDI", Color.WHITE)
	o.oynat("sut", 0.08, _temas() - 0.05)
	_kosanlari_durdur()
	_serbest(Vector3(randf_range(-5, 5), randf_range(4, 6.5), randf_range(9, 13)))
	_bitir()

func _top_izle(dt: float) -> void:
	yol += dt
	# golden sonra top içeride kalır
	if gol_oldu and top.linear_velocity.z > 0.0 and top.global_position.z > -1.1:
		top.linear_velocity.z *= exp(-7.0 * dt)
	var p := top.global_position
	if hal == Hal.TOP_SERBEST and _gol_mu(p):
		return
	if hal == Hal.TOP_SERBEST and direk_t >= 0.0:
		direk_t += dt
		# direkten sahaya dönen topta da atak sürer
		if direk_t > 0.12 and p.z > 0.2 and top.linear_velocity.z > 0.5:
			return _donen_basla()
	if hal == Hal.TOP_SERBEST and yol > 2.2:
		if yazi == "":
			oyuncu.oynat("uzgun", 0.45)
			_yaz("AUT", Color.WHITE)
		_bitir()

func _gol_mu(p: Vector3) -> bool:
	# yan fileden içeri kıvrılan top gol değildir
	if gol_oldu or not saha.file.icte() or not (p.z < -TOP_R and p.z > -2.3 and absf(p.x) < Saha.YARI and p.y < Saha.YUK):
		return false
	gol_oldu = true
	_yaz("GOL", Color("ffcb1f"))
	if sutor == oyuncu:
		gol += 1
		alt_yazi = "Dönen topu affetmedin" if donen > 0 else ""
	else:
		alt_yazi = "Dönen topu arkadaşın tamamladı"
	top.linear_damp = 0.9
	_gol_kamerasi(p)
	sarsinti = 0.25
	Input.vibrate_handheld(60)
	oyuncu.oynat("yumruk", 0.3)
	arkadas.oynat("yumruk", 0.35)
	for o in rakipler:
		o.oynat("uzgun", 0.4)
	_bitir()
	return true

## Golde kamera kalenin çaprazına iner ve topu izler; kalecinin arkasında kalmayan açıyı seçer
func _gol_kamerasi(p: Vector3) -> void:
	if kam_gecis:
		kam_gecis.kill()
	var v := top.linear_velocity
	var varis := Vector3(clampf(p.x + v.x * 0.12, -3.3, 3.3), clampf(p.y, 0.5, 1.6), -1.4)
	var s := -signf(varis.x) if absf(varis.x) > 0.4 else 1.0
	var en := -1e9
	var kesme := false
	var yer := Vector3.ZERO
	for a: Array in [[3.3, 1.35, 2.7, 0.5], [-3.3, 1.35, 2.7, 0.35], [2.4, 2.5, 3.3, 0.3], [-2.4, 2.5, 3.3, 0.2], [1.0, 3.2, 3.6, 0.0], [-1.0, 3.2, 3.6, 0.0]]:
		var y := Vector3(clampf(varis.x + s * float(a[0]), -5.4, 5.4), a[1], a[2])
		var bos := 9.0
		for o: Oyuncu in [kaleci, savunmaci, savunmaci2]:
			for k: String in ["kafa", "gogus", "kalca", "ayL", "ayR", "elL", "elR"]:
				var n := o.iskelet.global_transform * o.iskelet.get_bone_global_pose(o.iskelet.find_bone(k)).origin
				bos = minf(bos, n.distance_to(Geometry3D.get_closest_point_to_segment(n, y, varis)))
		# direk topun önüne gelmesin
		var gx := lerpf(y.x, varis.x, y.z / (y.z - varis.z))
		if absf(gx) > 3.25:
			bos = minf(bos, 0.5)
		# 1.2 m'den fazlası fark etmez; açıların kendi sırası (a[3]) belirler
		var puan := minf(bos, 1.2) * 2.0 + float(a[3])
		if puan > en:
			en = puan
			yer = y
	# sert şutta kamera kalenin yan arkasına geçer: huninin derinliği yandan okunur
	if v.length() > 18.5 and v.z < -14.0:
		var yan := signf(varis.x) if absf(varis.x) > 0.05 else 1.0
		yer = Vector3(clampf(varis.x + yan * 3.7, -6.4, 6.4), 1.1, -4.7)
		varis.z = -2.2
		kesme = true
	gol_kam = {t = 0.0, kes = kesme, yer = yer, bas = kam.global_transform, f0 = kam.fov, bak = varis}

func _gol_kam_isle(dt: float) -> void:
	gol_kam.t += dt
	var u: float = gol_kam.t
	var p := top.global_position
	var h := Vector3(clampf(p.x, -3.5, 3.5), clampf(p.y, 0.55, 1.7), clampf(p.z, -3.4, -0.8))
	gol_kam.bak = (gol_kam.bak as Vector3).lerp(h, 1.0 - exp(-9.0 * dt))
	var b := Transform3D(Basis(), gol_kam.yer).looking_at(gol_kam.bak)
	var g := 1.0 - pow(1.0 - clampf(u / 0.30, 0.0, 1.0), 3.0)
	if gol_kam.kes:
		# kesmeyle geçilir, dönülürken de kesilir: boş saha taranmaz
		if u < 1.55:
			kam.global_transform = b
			kam.fov = 46.0
		else:
			kam.global_transform = gol_kam.bas
			kam.fov = gol_kam.f0
			gol_kam = {}
		return
	if u < 1.7:
		_kam_ara(g, gol_kam.bas, b, gol_kam.f0, 42.0)
	else:
		_kam_ara(smoothstep(1.7, 2.35, u), b, gol_kam.bas, 42.0, gol_kam.f0)
		if u > 2.35:
			gol_kam = {}

func _kam_ara(u: float, a: Transform3D, b: Transform3D, f0: float, f1: float) -> void:
	kam.global_transform = a.interpolate_with(b, u)
	kam.fov = lerpf(f0, f1, u)

func _bitir() -> void:
	hal = Hal.SONUC
	t = 0.0

## Vuruştan sonra oyuncu donup kalmaz: hareket bitince doğrulur, gözü topta
func _tepkiler() -> void:
	for o: Oyuncu in [oyuncu, kaleci, savunmaci, savunmaci2, arkadas]:
		o.bak_yeri = top.global_position
	if hal == Hal.FORMA:
		oyuncu.bak_yeri = kam.global_position
		oyuncu.bakis = 0.75 if yuz_sekme else 0.0
	vitrin_isik.visible = hal == Hal.FORMA
	if hal < Hal.UCUS or hal == Hal.FORMA:
		return
	if ucus_t > 0.25:
		oyuncu.bakis = 0.9
	if hal != Hal.DONEN and ucus_t > 0.62:
		for o: Oyuncu in [oyuncu, arkadas, savunmaci, savunmaci2]:
			if o.anim.current_animation in ["sut", ""]:
				o.oynat("dur", 0.5)
	if kurtaris.is_empty():
		kaleci.bakis = 0.9

func _process(dt: float) -> void:
	t += dt
	_tepkiler()
	if not gol_kam.is_empty():
		_gol_kam_isle(dt)
	top_kay *= exp(-12.0 * dt)
	if donen > 0 and (hal <= Hal.HEDEF or hal == Hal.DONEN):
		# atak sürüyor: kaleci toparlanır, açıyı kapatır; savunma kenara açılır
		ucus_t += dt
		if kurtaris.is_empty():
			_kaleci_kay(dt)
		else:
			_kaleci_isle()
		for o: Oyuncu in kapan:
			o.kos_git(kapan[o], 4.0, dt)
	if hal == Hal.DONEN:
		# top ile koşan oyuncu birlikte kadrajda kalır
		var kp := top.global_position
		var kh := _kamera_hedef(Vector3(clampf(lerpf(kp.x, oyuncu.position.x, 0.55), -9, 9), 0, clampf(maxf(kp.z, oyuncu.position.z - 1.0), 3.0, 18.0)), true)
		var ku := 1.0 - exp(-2.6 * dt)
		_kam_ara(ku, kam.global_transform, kh[0], kam.fov, kh[1])
	if sure > 0.0 and hal <= Hal.GUC and t > sure:
		if hal == Hal.GUC:
			_guc_al()
		else:
			sure = 0.0
			_yaz("GEÇ KALDIN", Color.WHITE)
			_kosanlari_durdur()
			_bitir()
	match hal:
		Hal.GUC:
			bar += dt / (1.08 - 0.2 * kaleci_gucu)
		Hal.HEDEF:
			if basili:
				basili_t += dt
			# hedef seçilirken topa ağır ağır yaklaşır
			if donen == 0:
				oyuncu.poz("sut", _temas() - (0.36 + 0.44 * exp(-t * 1.1)))
			if t > (HEDEF_SURE if donen == 0 else 3.0):
				if basili:
					basili = false
					_vur()
				else:
					_yaz("GEÇ KALDIN", Color.WHITE)
					_bitir()
		Hal.VURUS:
			if t >= vurus_sure:
				hal = Hal.UCUS
				t = 0.0
				ucus_t = 0.0
				top_kay = Vector3.ZERO
				if not kurtaris.is_empty():
					_kaleci_kalk()
				_kaleci_planla()
		Hal.UCUS, Hal.TOP_SERBEST:
			ucus_t += dt
			_kaleci_isle()
		Hal.SONUC:
			ucus_t += dt
			_kaleci_isle()
	if hal in [Hal.VURUS, Hal.UCUS, Hal.TOP_SERBEST, Hal.SONUC] and oyuncu.anim.speed_scale == 0.0:
		oyuncu.surdur()
	sarsinti = maxf(0.0, sarsinti - dt * 0.5)
	kam.h_offset = randf_range(-1, 1) * sarsinti * 0.25
	kam.v_offset = randf_range(-1, 1) * sarsinti * 0.25
	arayuz.queue_redraw()

# ---------------------------------------------------------------- çizim

func _renk(k: int) -> Color:
	return [Color("e2433a"), Color("ffcb1f"), Color("2fd65f")][k]

func _yaz(s: String, r: Color) -> void:
	yazi = s
	yazi_renk = r

func _ciz() -> void:
	var g := arayuz.size
	dugmeler.clear()
	if hal == Hal.FORMA:
		_forma_ciz(g)
		return
	_metin(Vector2(0, 74), "%d şut, %d gol" % [atis, gol], 24, Color("c9d3ee"), g.x)
	if yazi != "":
		_metin(Vector2(0, 122), yazi, 46, yazi_renk, g.x)
	if alt_yazi != "":
		_metin(Vector2(0, 156), alt_yazi, 24, Color.WHITE, g.x)
	if sure > 0.0 and hal <= Hal.GUC:
		var k := Rect2(g.x * 0.5 - 90, 140, 180, 7)
		arayuz.draw_rect(k, Color("070d20cc"))
		arayuz.draw_rect(Rect2(k.position, Vector2(k.size.x * clampf(1.0 - t / sure, 0, 1), k.size.y)), Color("ffcb1f"))
	if hal == Hal.BEKLE or hal == Hal.GUC:
		_bar_ciz()
		if hal == Hal.BEKLE and donen == 0:
			_forma_dugmesi()
		_metin(Vector2(0, g.y - 70), "Basılı tut, yeşilde bırak", 26, Color.WHITE, g.x)
	elif hal == Hal.HEDEF:
		_metin(Vector2(0, g.y - 70), "Halka daralınca bırak" if basili else "Kaleye dokun, hedefi seç", 26, Color.WHITE, g.x)
		if basili:
			_halka_ciz()
	elif hal == Hal.SONUC and t > 0.6:
		_metin(Vector2(0, g.y - 70), "Yeni pozisyon için dokun", 26, Color.WHITE, g.x)

func _metin(p: Vector2, s: String, b: int, r: Color, en: float) -> void:
	arayuz.draw_string_outline(yaziF, p, s, HORIZONTAL_ALIGNMENT_CENTER, en, b, 6, Color("070d20"))
	arayuz.draw_string(yaziF, p, s, HORIZONTAL_ALIGNMENT_CENTER, en, b, r)

func _dugme(ad: String, k: Rect2, s: String, zemin: Color, renk: Color, boy: int) -> void:
	dugmeler[ad] = k
	var e := 9.0
	arayuz.draw_colored_polygon(PackedVector2Array([k.position + Vector2(e, 0), Vector2(k.end.x, k.position.y), k.end - Vector2(e, 0), Vector2(k.position.x, k.end.y)]), zemin)
	arayuz.draw_string(yaziF, Vector2(k.position.x, k.get_center().y + boy * 0.34), s, HORIZONTAL_ALIGNMENT_CENTER, k.size.x, boy, renk)

func _forma_dugmesi() -> void:
	_dugme("forma", Rect2(14, 100, 132, 46), "Oyuncun  %d" % no, Color("0b1534e6"), Color("ffcb1f"), 24)

## Numara ekranı: oyuncunun sırtı üstte, tuşlar altta. Her dokunuş formaya anında işler
func _forma_ciz(g: Vector2) -> void:
	var yari := (g.x - 44.0) / 2.0
	_dugme("sekme_no", Rect2(18, 52, yari, 46), "Numara", Color("ffcb1f") if not yuz_sekme else Color("0b1534e6"), Color("0a1024") if not yuz_sekme else Color.WHITE, 28)
	_dugme("sekme_yuz", Rect2(26 + yari, 52, yari, 46), "Yüz", Color("ffcb1f") if yuz_sekme else Color("0b1534e6"), Color("0a1024") if yuz_sekme else Color.WHITE, 28)
	var en := minf(112.0, (g.x - 56.0) / 3.0)
	var boy := 54.0
	var x0 := (g.x - en * 3.0 - 16.0) / 2.0
	var y0 := g.y - boy * 5.0 - 32.0 - 36.0
	if yuz_sekme:
		var a := y0 + 3.0 * (boy + 8.0)
		_dugme("geri", Rect2(x0, a, en, boy), "Önceki", Color("0b1534f2"), Color.WHITE, 26)
		_dugme("ileri", Rect2(x0 + 2.0 * (en + 8.0), a, en, boy), "Sonraki", Color("0b1534f2"), Color.WHITE, 26)
		_metin(Vector2(0, a + 38.0), "%d / %d" % [yuz_no + 1, Oyuncu.YUZ_SAYISI], 30, Color.WHITE, g.x)
		_dugme("tamam", Rect2(x0, a + boy + 8.0, en * 3.0 + 16.0, boy), "Bu yüzle oyna", Color("ffcb1f"), Color("0a1024"), 30)
		return
	var tus := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "sil", "0"]
	for i in tus.size():
		var k := Rect2(x0 + (i % 3) * (en + 8.0), y0 + (i / 3) * (boy + 8.0), en, boy)
		_dugme(tus[i], k, "Sil" if tus[i] == "sil" else tus[i], Color("0b1534f2"), Color.WHITE, 26 if tus[i] == "sil" else 34)
	_dugme("tamam", Rect2(x0, y0 + 4.0 * (boy + 8.0), en * 3.0 + 16.0, boy), "%d numarayı giy" % no, Color("ffcb1f"), Color("0a1024"), 30)

func _bar_ciz() -> void:
	var a := kam.unproject_position(top_yeri)
	var k := Rect2(clampf(a.x - 95.0, 14.0, arayuz.size.x - 40.0), a.y - 150.0, 22, 164)
	var h := _pencere()
	arayuz.draw_rect(k, Color("070d20e6"))
	var bitik := enerji < Kurallar.BITIK_SINIR
	arayuz.draw_rect(Rect2(k.position.x, k.position.y + (1.0 - Kurallar.BAR_HEDEF - h) * k.size.y, k.size.x, 2.0 * h * k.size.y), _renk(1 if bitik else 2))
	arayuz.draw_rect(k, Color.WHITE, false, 2.0)
	if hal == Hal.GUC:
		var y := k.position.y + (1.0 - _bar_degeri()) * k.size.y
		arayuz.draw_rect(Rect2(k.position.x - 8, y - 3, k.size.x + 16, 7), Color.WHITE)

func _halka_ciz() -> void:
	var n := _nisan()
	var r := _halka()
	var c := PackedVector2Array()
	for i in 49:
		var a := TAU * i / 48.0
		var x := (n.x + cos(a) * r) * B
		var y := maxf(0.02, Kurallar.yukseklik_metre(n.y + sin(a) * r * 0.72))
		c.append(kam.unproject_position(Vector3(x, y, 0)))
	arayuz.draw_polyline(c, Color("070d20cc"), 6.0, true)
	arayuz.draw_polyline(c, Color("5cf28c") if r < 0.62 else Color.WHITE, 3.0, true)
	var m := kam.unproject_position(Vector3(n.x * B, Kurallar.yukseklik_metre(n.y), 0))
	arayuz.draw_line(kam.unproject_position(top_yeri), m, Color(_renk(kal), 0.85), 4.0, true)
	arayuz.draw_circle(m, 4.0, Color("ffcb1f"))
