extends SceneTree
## Sahneyi kendi kendine oynatır.
## Resimli: godot --rendering-method gl_compatibility --fixed-fps 60 -s res://test/oynat.gd -- resim
## Sayım:   godot --headless --fixed-fps 60 -s res://test/oynat.gd -- 200
var sahne: Node
var dokum := {}
var klasor := "res://build/kareler"

func _initialize() -> void:
	seed(18)
	sahne = (load("res://sahne/sut.tscn") as PackedScene).instantiate()
	root.add_child(sahne)
	_basla()

func _basla() -> void:
	var a := OS.get_cmdline_user_args()
	await _bekle(10)
	if a.size() > 0 and a[0] == "resim":
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(klasor))
		for i in 4:
			await _vurus(i, true)
		await _direge(true, 3.70, 1.1, 0)
		await _aut()
		await _gol_resmi()
		sahne.yeni()
		await _bekle(6)
		sahne._dugme_mi((sahne.dugmeler["forma"] as Rect2).get_center())
		await _bekle(20)
		await _kare("f_1")
		for s: String in ["7", "4"]:
			sahne._dugme_mi((sahne.dugmeler[s] as Rect2).get_center())
			await _bekle(4)
		await _bekle(6)
		await _kare("f_2")
		sahne._dugme_mi((sahne.dugmeler["tamam"] as Rect2).get_center())
		await _bekle(10)
		await _kare("f_3")
	else:
		var n := int(a[0]) if a.size() > 0 else 100
		for i in n:
			await _vurus(i, false)
		await _direkler()
		await _fileler()
		print("SONUÇ: ", sahne.atis, " şut, ", sahne.gol, " gol  ", dokum)
	quit(0)

## Topu doğrudan direğe yollar; çarpmadan sonra hızlanıyor mu, havalanıyor mu bakar
func _direge(resim: bool, x: float, y: float, i: int) -> Array:
	sahne.yeni()
	await _bekle(4)
	sahne.top_yeri = Vector3(0.5, 0.11, 14)
	sahne._kamera_kur()
	await _bekle(4)
	sahne.birakilan = 0.8
	sahne.kal = 2
	sahne.hal = sahne.Hal.HEDEF
	sahne.parmak = Vector2.ZERO
	sahne._vur()
	sahne.hedef = Vector3(x, y, 0)
	sahne.uzunluk = Vector2(x - 0.5, 14).length()
	sahne.kaleci.position.z = 60
	var once: int = sahne.direk
	var ilk := 0.0
	var son := 0.0
	var tepe := 0.0
	for g in 170:
		await process_frame
		if sahne.direk == once:
			ilk = maxf(ilk, sahne.hiz)
		else:
			son = maxf(son, sahne.top.linear_velocity.length())
			tepe = maxf(tepe, sahne.top.global_position.y)
			if resim and g % 10 == 0:
				await _kare("d%d_%03d" % [i, g])
	sahne.kaleci.position.z = 0.69
	return [sahne.direk - once, snappedf(ilk, 0.1), snappedf(son, 0.1), snappedf(tepe, 0.01), sahne.yazi]

func _direkler() -> void:
	for h: Array in [[3.70, 0.3], [3.72, 1.1], [3.76, 1.9], [-3.70, 0.8], [1.0, 2.50], [-2.0, 2.46], [3.68, 2.44]]:
		var r := await _direge(false, h[0], h[1], 0)
		print("DİREK ", h, " çarpma ", r[0], " önce ", r[1], " sonra ", r[2], " m/sn, tepe ", r[3], " m, ", r[4])

## Kaleci yokken fileye giden top: ne kadar esniyor, içeride kalıyor mu
func _fileye(x: float, y: float, resim: String) -> Array:
	sahne.yeni()
	await _bekle(6)
	sahne.kal = 2
	sahne.birakilan = 0.8
	sahne.hal = sahne.Hal.HEDEF
	sahne.savunmaci.position.z = 60
	sahne._vur()
	sahne.hedef = Vector3(x, y, 0)
	sahne.kaleci.position.x = 40
	sahne.saha.file.sifirla()
	var arka := 0.0
	var girdi := -1
	var g := 0
	while g < 330:
		await process_frame
		g += 1
		arka = minf(arka, sahne.top.global_position.z)
		if girdi < 0 and sahne.top.global_position.z < -0.9:
			girdi = g
		if resim != "" and girdi > 0 and g - girdi in [4, 20, 34, 48, 70, 110, 190]:
			await _kare("%s_%03d" % [resim, g - girdi])
	var p: Vector3 = sahne.top.global_position
	return [snappedf(sahne.saha.file.en_derin, 0.01), snappedf(arka, 0.01), p.snappedf(0.01), sahne.yazi]

func _gol_resmi() -> void:
	await _fileye(-2.4, 1.7, "g")

func _fileler() -> void:
	for h: Array in [[0.0, 1.0], [-2.4, 1.7], [3.2, 0.4], [-3.4, 2.1], [1.5, 2.2], [3.45, 1.2]]:
		var r := await _fileye(h[0], h[1], "")
		print("FİLE ", h, " esneme ", r[0], " m, en geri z ", r[1], ", son yer ", r[2], ", ", r[3])

func _aut() -> void:
	sahne.yeni()
	await _bekle(6)
	sahne.kal = 2
	sahne.birakilan = 0.8
	sahne.hal = sahne.Hal.HEDEF
	sahne._vur()
	sahne.hedef = Vector3(6.5, 2.0, 0)
	sahne.savunmaci.position.z = 60
	for g in 260:
		await process_frame
		if g in [60, 130, 200, 259]:
			await _kare("a_%03d" % g)

func _bekle(n: int) -> void:
	for i in n:
		await process_frame

func _kare(ad: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [klasor, ad])

func _vurus(i: int, resim: bool) -> void:
	sahne.yeni()
	await _bekle(8)
	if resim:
		await _kare("%d_1_bekle" % i)
	sahne._bas()
	sahne.bar = [0.8, 0.8, 0.72, 0.8][i % 4]
	if resim:
		await _kare("%d_2_guc" % i)
	sahne._birak()
	await _bekle(12)
	var x: float = [2.6, -2.9, 2.2, -2.4][i % 4] if resim else -signf(sahne.savunmaci.position.x - sahne.top_yeri.x * 0.55) * randf_range(2.3, 3.2)
	var y: float = [0.5, 1.7, 0.9, 1.2][i % 4]
	sahne.parmak = sahne.kam.unproject_position(Vector3(x, y, 0))
	sahne._bas()
	sahne.basili_t = 0.6
	await _bekle(3)
	if resim:
		await _kare("%d_3_hedef" % i)
	sahne._birak()
	var g := 0
	var temas := false
	while sahne.hal != sahne.Hal.SONUC and g < 420:
		await process_frame
		g += 1
		if resim and sahne.hal == sahne.Hal.UCUS and not temas:
			temas = true
			await _kare("%d_4_temas" % i)
		if resim and sahne.hal != sahne.Hal.VURUS and g % 9 == 0 and g < 100:
			await _kare("%d_5_ucus_%03d" % [i, g])
	var ad := "%s/%s" % [["kırmızı", "sarı", "yeşil"][sahne.kal], sahne.yazi]
	dokum[ad] = int(dokum.get(ad, 0)) + 1
	if g >= 420:
		push_error("Vuruş %d sonuçlanmadı, hal %d" % [i, sahne.hal])
	if resim:
		await _bekle(14)
		await _kare("%d_6_sonuc" % i)
