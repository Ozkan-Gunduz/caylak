extends Node3D
## İlk dikey dilim: ceza sahası önünden şut, kaleci, dönen top, gol.
## Akış: BEKLE -> GUC (basılı tut, yeşilde bırak) -> HEDEF (sürükle, halka daralınca bırak) -> VURUS -> UCUS -> TOP_SERBEST -> SONUC
## Bütün denge kod/kurallar.gd içinde. Burada sayı uydurma, oradan çağır.

enum Hal { BEKLE, GUC, HEDEF, VURUS, UCUS, TOP_SERBEST, SONUC, FORMA }

const B := Kurallar.BIRIM
const TOP_R := 0.11
const KALECI_Z := 0.69          # kaleci çizginin önünde durur
const EL_Z := 0.93              # topla buluştuğu düzlem
const HEDEF_SURE := 4.2

## Deneme için dışarı açık: oyuncu özellikleri ve rakip
@export_range(20, 99) var sut_ozelligi := 32.0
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
var saha: Saha
var top: RigidBody3D
var kam: Camera3D
var arayuz: Control
var yaziF: Font
var sarsinti := 0.0
var gol_oldu := false
var kam_gecis: Tween
var kam_eski := []
var atis := 0
var gol := 0
var direk := 0
var no := 18                    # forma numarası, user://ayar.json içinde saklanır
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
	oyuncu = Oyuncu.new("ev", 1, no)
	kaleci = Oyuncu.new("kaleci", 0, 1)
	savunmaci = Oyuncu.new("rakip", 2, 4)
	for o: Oyuncu in [oyuncu, kaleci, savunmaci]:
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
	kurtaris = {}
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
	_kamera_kur()

func _temas() -> float:
	return Oyuncu.klip("sut").temas

## Ayağın topa değdiği kare tam topun arkasına gelecek şekilde yerleştir
func _oyuncu_yerlestir(h: Vector3) -> void:
	var k := Oyuncu.klip("sut")
	var d := h - top_yeri
	var a := atan2(d.x, d.z)
	var az: float = k.az + TOP_R
	var ax: float = k.ax
	oyuncu.rotation.y = a
	oyuncu.position = Vector3(top_yeri.x - (cos(a) * ax + sin(a) * az), 0, top_yeri.z - (-sin(a) * ax + cos(a) * az))

## Kamera topun arkasında, top ile kale arasındaki doğrunun üstünde: ikisi de hep kadrajda
func _kamera_kur() -> void:
	if kam_gecis:
		kam_gecis.kill()
	var d := Vector3(top_yeri.x, 0, top_yeri.z).normalized()
	kam.position = Vector3(top_yeri.x, 0, top_yeri.z) + d * 6.6 + Vector3(0, 2.9, 0)
	kam.look_at(Vector3(d.x * 1.2, 0.35, 0))
	var uzak := Vector2(kam.position.x, kam.position.z).length()
	kam.fov = rad_to_deg(2.0 * atan(4.7 / uzak))

# ---------------------------------------------------------------- girdi

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenDrag:
		parmak = e.position
	elif e is InputEventScreenTouch:
		parmak = e.position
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
				_forma_kamera()
			"tamam":
				_ayar_yaz()
				hal = Hal.BEKLE
				yeni()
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

func _forma_kamera() -> void:
	yazi = ""
	oyuncu.surdur()
	oyuncu.oynat("dur", 0.3)
	var arka := -oyuncu.global_basis.z
	var o := oyuncu.position + Vector3(0, 1.12, 0)
	kam.position = o + arka * 3.0 + oyuncu.global_basis.x * 0.5 + Vector3(0, 0.15, 0)
	kam.look_at(o + Vector3(0, -0.42, 0))
	kam.fov = 26.0

func _ayar_oku() -> void:
	if FileAccess.file_exists("user://ayar.json"):
		var a: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://ayar.json"))
		if a is Dictionary:
			no = clampi(int(a.get("no", 18)), 1, 99)

func _ayar_yaz() -> void:
	var f := FileAccess.open("user://ayar.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({no = no}))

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
	kal = Kurallar.kalite(birakilan, Kurallar.pencere(sut_ozelligi, kaleci_gucu, enerji), enerji)
	if kal == Kurallar.YESIL:
		Input.vibrate_handheld(20)
	_yaz(["ERKEN" if birakilan < 0.8 else "GEÇ", "FENA DEĞİL", "YEŞİL"][kal], _renk(kal))
	hal = Hal.HEDEF
	t = 0.0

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
	hal = Hal.VURUS
	t = 0.0
	_oyuncu_yerlestir(hedef)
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
	var menzil := Kurallar.kaleci_menzili(kaleci_gucu, kal, varis, z) + randfn(0.0, 0.15)
	var isabet := absf(hedef.x) < Saha.YARI - TOP_R and hedef.y < Saha.YUK - TOP_R
	if absf(hedef.x) > 6.6 * B or hedef.y > 3.0:
		return
	var tutar := isabet and ad < menzil
	var yu := z * 1.2 + 0.22
	var ucar := ad > 1.15
	var ad_klip := ""
	if ucar:
		ad_klip = "dalisA" if yu < 0.95 else "dalis"
	else:
		ad_klip = "cok" if yu < 0.85 else ("gogus" if yu < 2.15 else "uzan")
	var k := Oyuncu.klip(ad_klip)
	var g := signf(fark) if fark != 0.0 else 1.0
	var el: Array = k.el
	# elin yatayda ulaşacağı yer: kurtarıyorsa top, kurtaramıyorsa menzilinin sonu
	var el_x := p.x if tutar else kaleci.position.x + g * minf(ad - 0.6, maxf(1.0, menzil)) * B
	var v := hiz / B * exp(-0.18 * varis)
	kurtaris = {klip = ad_klip, varis = varis, tutar = tutar, yer = p, x0 = kaleci.position.x,
		x1 = (el_x - g * float(el[0])) if ucar else el_x, dy = clampf(p.y - float(el[1]), -0.35, 0.7) if ucar else 0.0,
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
	kaleci.position.y = float(kurtaris.dy) * (u * u if sonra == 0.0 else maxf(0.0, 1.0 - sonra / 0.22))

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
		top.global_transform = Transform3D(top.global_basis, top_yeri)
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
		if _savunmaci_kesti(p):
			_yaz("SAVUNMAYA ÇARPTI", Color.WHITE)
			_serbest(Vector3(v.x * 0.2 + randf_range(-4, 4), randf_range(1, 4), absf(v.z) * 0.3))
			return
		top.global_position = p
		top.rotate_x(-hiz * dt / TOP_R * 0.35)
		# direk, file ve gerisi gerçek fizik
		if p.z < 0.55:
			_serbest(v)
	elif hal == Hal.TOP_SERBEST or hal == Hal.SONUC:
		_top_izle(dt)

func _savunmaci_kesti(p: Vector3) -> bool:
	var d := Vector2(p.x - savunmaci.position.x, p.z - savunmaci.position.z).length()
	return d < 0.55 and p.y < 1.7

func _kurtardi() -> void:
	if kurtaris.yakalar:
		_yaz("KALECİ TUTTU", Color.WHITE)
		_bitir()
	else:
		_yaz("KALECİ ÇELDİ", Color.WHITE)
		_serbest(Vector3(float(kurtaris.yon) * randf_range(3, 6), randf_range(1.5, 4), randf_range(2.5, 6)))

func _top_izle(dt: float) -> void:
	yol += dt
	var p := top.global_position
	if not gol_oldu and hal == Hal.TOP_SERBEST and p.z < -TOP_R and p.z > -2.3 and absf(p.x) < Saha.YARI and p.y < Saha.YUK:
		gol_oldu = true
		gol += 1
		_yaz("GOL", Color("ffcb1f"))
		top.linear_damp = 0.9
		_gol_kamerasi(p)
		sarsinti = 0.25
		Input.vibrate_handheld(60)
		Engine.time_scale = 0.35
		get_tree().create_timer(0.45, true, false, true).timeout.connect(func() -> void: Engine.time_scale = 1.0)
		oyuncu.oynat("yumruk", 0.3)
		savunmaci.oynat("uzgun", 0.4)
		_bitir()
	elif hal == Hal.TOP_SERBEST and yol > 2.2:
		if yazi == "":
			oyuncu.oynat("uzgun", 0.45)
			_yaz("AUT", Color.WHITE)
		_bitir()

## Golde kamera kalenin çaprazına iner, filenin esnemesi görünür; sonra sevinen oyuncuya döner
func _gol_kamerasi(p: Vector3) -> void:
	kam_eski = [kam.global_transform, kam.fov]
	var s := -signf(p.x) if absf(p.x) > 0.4 else 1.0
	var yer := Vector3(clampf(p.x + s * 3.3, -4.6, 4.6), 1.35, 2.7)
	var b := Transform3D(Basis(), yer).looking_at(Vector3(p.x + s * 0.35, clampf(p.y * 0.8, 0.75, 1.35), -1.5))
	if kam_gecis:
		kam_gecis.kill()
	kam_gecis = create_tween().set_ignore_time_scale(true)
	kam_gecis.tween_method(_kam_ara.bind(kam_eski[0], b, float(kam_eski[1]), 42.0), 0.0, 1.0, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	kam_gecis.tween_interval(1.5)
	kam_gecis.tween_method(_kam_ara.bind(b, kam_eski[0], 42.0, float(kam_eski[1])), 0.0, 1.0, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

func _kam_ara(u: float, a: Transform3D, b: Transform3D, f0: float, f1: float) -> void:
	kam.global_transform = a.interpolate_with(b, u)
	kam.fov = lerpf(f0, f1, u)

func _bitir() -> void:
	hal = Hal.SONUC
	t = 0.0

## Vuruştan sonra oyuncu donup kalmaz: hareket bitince doğrulur, gözü topta
func _tepkiler() -> void:
	for o: Oyuncu in [oyuncu, kaleci, savunmaci]:
		o.bak_yeri = top.global_position
	if hal < Hal.UCUS or hal == Hal.FORMA:
		return
	if ucus_t > 0.25:
		oyuncu.bakis = 0.9
	if ucus_t > 0.62 and oyuncu.anim.current_animation in ["sut", ""]:
		oyuncu.oynat("dur", 0.5)
	if kurtaris.is_empty():
		kaleci.bakis = 0.9

func _process(dt: float) -> void:
	t += dt
	_tepkiler()
	match hal:
		Hal.GUC:
			bar += dt / (1.08 - 0.2 * kaleci_gucu)
		Hal.HEDEF:
			if basili:
				basili_t += dt
			# hedef seçilirken topa ağır ağır yaklaşır
			oyuncu.poz("sut", _temas() - (0.36 + 0.44 * exp(-t * 1.1)))
			if t > HEDEF_SURE:
				if basili:
					basili = false
					_vur()
				else:
					_yaz("GEÇ KALDIN", Color.WHITE)
					_bitir()
		Hal.VURUS:
			if t >= 0.36:
				hal = Hal.UCUS
				t = 0.0
				ucus_t = 0.0
				_kaleci_planla()
		Hal.UCUS, Hal.TOP_SERBEST:
			ucus_t += dt
			_kaleci_isle()
		Hal.SONUC:
			ucus_t += dt
			_kaleci_isle()
			if not kurtaris.is_empty() and kurtaris.get("yakalar", false):
				top.global_position = top.global_position.lerp(kaleci.eller() + Vector3(0, 0, 0.1), 1.0 - exp(-dt * 14.0))
	if hal != Hal.FORMA and hal != Hal.HEDEF and hal != Hal.BEKLE and hal != Hal.GUC and oyuncu.anim.speed_scale == 0.0:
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
	if hal == Hal.BEKLE or hal == Hal.GUC:
		_bar_ciz()
		if hal == Hal.BEKLE:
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
	_dugme("forma", Rect2(14, 100, 132, 46), "Forma no  %d" % no, Color("0b1534e6"), Color("ffcb1f"), 24)

## Numara ekranı: oyuncunun sırtı üstte, tuşlar altta. Her dokunuş formaya anında işler
func _forma_ciz(g: Vector2) -> void:
	_metin(Vector2(0, 84), "Forma numaran", 42, Color.WHITE, g.x)
	var en := minf(112.0, (g.x - 56.0) / 3.0)
	var boy := 54.0
	var x0 := (g.x - en * 3.0 - 16.0) / 2.0
	var y0 := g.y - boy * 5.0 - 32.0 - 36.0
	var tus := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "sil", "0"]
	for i in tus.size():
		var k := Rect2(x0 + (i % 3) * (en + 8.0), y0 + (i / 3) * (boy + 8.0), en, boy)
		_dugme(tus[i], k, "Sil" if tus[i] == "sil" else tus[i], Color("0b1534f2"), Color.WHITE, 26 if tus[i] == "sil" else 34)
	_dugme("tamam", Rect2(x0, y0 + 4.0 * (boy + 8.0), en * 3.0 + 16.0, boy), "%d numarayı giy" % no, Color("ffcb1f"), Color("0a1024"), 30)

func _bar_ciz() -> void:
	var a := kam.unproject_position(top_yeri)
	var k := Rect2(clampf(a.x - 95.0, 14.0, arayuz.size.x - 40.0), a.y - 150.0, 22, 164)
	var h := Kurallar.pencere(sut_ozelligi, kaleci_gucu, enerji)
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
