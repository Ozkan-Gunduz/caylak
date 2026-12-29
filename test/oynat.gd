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
	if a.size() > 0 and a[0] == "dar":
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(klasor))
		var n := 0
		await _kaleci_resmi()
		for h: Array in [[2.0, -1.2, 1.3], [-4.0, 3.2, 0.6]]:
			await _dibine(h[0], h[1], h[2], "p%d" % n)
			n += 1
		for dx: float in [0.4, -1.3, 2.6]:
			for y: float in [0.15, 1.0, 2.1]:
				var o := await _kaleciye(dx, y, true, "")
				print("KALECİ ", dx, " ", y, "  temas ", o[0], "  tutarken ", o[1], "  alçak ", o[2])
		for hz: float in [9.0, 18.0, 26.0]:
			await _hizda(hz)
	elif a.size() > 0 and a[0] == "resim":
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(klasor))
		for i in 2:
			await _vurus(i, true)
		await _kaleci_resmi()
		await _direge(true, 3.70, 1.1, 0)
		await _aut()
		await _gol_resmi()
		await _donen_resmi()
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
		sahne._dugme_mi((sahne.dugmeler["sekme_yuz"] as Rect2).get_center())
		await _bekle(24)
		for i in 2:
			await _kare("y_%d" % i)
			sahne._dugme_mi((sahne.dugmeler["ileri"] as Rect2).get_center())
			await _bekle(5)
		sahne._dugme_mi((sahne.dugmeler["tamam"] as Rect2).get_center())
		await _bekle(10)
		await _kare("f_3")
	else:
		var n := int(a[0]) if a.size() > 0 else 100
		for i in n:
			await _vurus(i, false)
		await _direkler()
		await _fileler()
		await _kaleciler()
		print("DÖNEN: ", sahne.dokum)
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
	_bosalt()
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
			if resim and g % 40 == 0:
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
	_bosalt()
	sahne._vur()
	sahne.hedef = Vector3(x, y, 0)
	sahne.kaleci.position.x = 40
	sahne.saha.file.sifirla()
	var arka := 0.0
	var girdi := -1
	var g := 0
	while g < 400:
		await process_frame
		g += 1
		arka = minf(arka, sahne.top.global_position.z)
		if girdi < 0 and sahne.top.global_position.z < -0.9:
			girdi = g
		if resim != "" and girdi > 0 and g - girdi in [1, 3, 5, 7, 10, 14, 20, 28, 40, 60]:
			await _kare("%s_%03d" % [resim, g - girdi])
	var p: Vector3 = sahne.top.global_position
	return [snappedf(sahne.saha.file.en_derin, 0.01), snappedf(arka, 0.01), p.snappedf(0.01), sahne.yazi]

## Senin yetiştiğin bir dönen topu baştan sona çeker
func _donen_resmi() -> void:
	for deneme in 25:
		sahne.yeni()
		sahne.hal = sahne.Hal.BEKLE
		await _bekle(4)
		var once: int = sahne.dokum.ben
		sahne.kal = 0
		sahne.birakilan = 0.6
		sahne.hal = sahne.Hal.HEDEF
		sahne._vur()
		sahne.hedef = Vector3(sahne.kaleci.position.x + 1.3 * (1 if deneme % 2 else -1), 1.0, 0)
		sahne.zorla = 1
		var n := 0
		var g := 0
		var bek := 0
		while sahne.hal != sahne.Hal.SONUC and g < 500:
			await process_frame
			g += 1
			if sahne.hal == sahne.Hal.DONEN and n < 40:
				n += 1
				if n % 9 == 1:
					await _kare("r%02d_a%02d" % [deneme, n])
			if sahne.dokum.ben > once:
				bek += 1
				if bek in [2, 8, 16, 34]:
					await _kare("r%02d_b%02d" % [deneme, bek])
				if bek == 12:
					sahne._bas()
				if bek == 60:
					sahne._birak()
					sahne.kal = 2
				if bek == 66:
					sahne.parmak = sahne.kam.unproject_position(Vector3(-3.0 if sahne.kaleci.position.x > 0 else 3.0, 0.9, 0))
					sahne._bas()
				if bek == 90:
					await _kare("r%02d_c1" % deneme)
				if bek == 104:
					sahne._birak()
				if bek in [128, 140, 150, 165]:
					await _kare("r%02d_d%03d" % [deneme, bek])
		if sahne.dokum.ben == once:
			for f in DirAccess.get_files_at(ProjectSettings.globalize_path(klasor)):
				if f.begins_with("r"):
					DirAccess.remove_absolute(ProjectSettings.globalize_path(klasor) + "/" + f)
		if sahne.dokum.ben > once:
			await _bekle(20)
			await _kare("r%02d_e" % deneme)
			return
	push_error("dönen topa hiç yetişilemedi")

## Kaleciye istenen yere top yollar; avuç-top boşluğunu ve gövdenin zemine girişini ölçer
func _kaleciye(dx: float, y: float, tutsun: bool, resim: String) -> Array:
	sahne.yeni()
	await _bekle(6)
	_bosalt()
	sahne.top_yeri = Vector3(0.0, 0.11, 13)
	sahne.kaleci.position.x = 0.0
	sahne.kal = 2
	sahne.birakilan = 0.7
	sahne.hal = sahne.Hal.HEDEF
	sahne._vur()
	sahne.hedef = Vector3(dx * 1.07, y, 0)
	sahne.uzunluk = Vector2(dx * 1.07, 13).length()
	sahne.zorla = 1
	var bos := 0.0
	var temas := -1.0
	var al := 9.0
	var son := -1
	for g in 210:
		await process_frame
		if not sahne.kurtaris.is_empty():
			sahne.kurtaris.yakalar = tutsun
			var a: float = sahne.kaleci.alcak()
			if a < -0.03 and al >= -0.03:
				print("  GÖMÜLDÜ ", snappedf(a, 0.01), " ", sahne.kaleci.alcak_kemik, " kare ", g, " klip ", sahne.kaleci.anim.current_animation, " ", snappedf(sahne.kaleci.anim.current_animation_position, 0.01), " konum ", sahne.kaleci.position.snappedf(0.01), " model ", sahne.kaleci._model.position.snappedf(0.01), " ek ", sahne.kaleci._ek.snappedf(0.01), " el ", snappedf(sahne.kaleci.el_w, 0.01), " u ", snappedf(sahne.ucus_t, 0.01), " varis ", snappedf(sahne.kurtaris.varis, 0.01), " hal ", sahne.hal)
			al = minf(al, a)
		if resim != "":
			var o: Vector3 = sahne.kaleci.position
			sahne.kam.global_position = Vector3(dx * 0.7 + 1.2, 1.3, 4.2)
			sahne.kam.look_at(Vector3(dx * 0.7, 0.85, 0.7))
			sahne.kam.fov = 34.0
		if sahne.hal == sahne.Hal.SONUC or sahne.hal == sahne.Hal.DONEN or sahne.hal == sahne.Hal.TOP_SERBEST:
			son += 1
			if son == 0:
				await process_frame
				temas = sahne.kaleci.avuc_boslugu(sahne.top.global_position if tutsun else sahne.kurtaris.yer)
			if tutsun and son > 0:
				bos = maxf(bos, sahne.kaleci.avuc_boslugu(sahne.top.global_position))
			if resim != "" and son in [0, 8, 20, 40, 80]:
				await _kare("%s_%02d" % [resim, son])
	return [snappedf(temas, 0.01), snappedf(bos, 0.01), snappedf(al, 0.01)]

func _kaleci_resmi() -> void:
	await _kaleciye(2.4, 0.9, true, "k1")
	await _kaleciye(-1.9, 0.2, true, "k2")
	await _kaleciye(0.3, 1.0, true, "k3")
	await _kaleciye(-2.6, 2.0, false, "k4")

func _kaleciler() -> void:
	for dx: float in [0.4, -1.3, 2.6]:
		for y: float in [0.15, 0.6, 1.0, 1.5, 2.1]:
			var r := await _kaleciye(dx, y, true, "")
			print("KALECİ ", dx, " ", y, "  temas ", r[0], "  tutarken en çok ", r[1], "  en alçak ", r[2])

## Direk dibine şut: topun yolu ve görüntüsü, oyunun kendi kamerasıyla
func _dibine(x0: float, x: float, y: float, resim: String) -> void:
	sahne.yeni()
	await _bekle(6)
	_bosalt()
	sahne.top_yeri = Vector3(x0, 0.11, 14)
	sahne._kamera_kur()
	await _bekle(3)
	sahne.kal = 2
	sahne.birakilan = 0.8
	sahne.hal = sahne.Hal.HEDEF
	sahne._vur()
	sahne.hedef = Vector3(x, y, 0)
	sahne.uzunluk = Vector2(x - x0, 14).length()
	sahne.zorla = 0
	print("DİP top ", x0, " hedef ", x, " ", y)
	var n := -1
	var satir := ""
	for g in 260:
		await process_frame
		var p: Vector3 = sahne.top.global_position
		if n < 0 and p.z < 1.2:
			n = 0
		if n >= 0:
			n += 1
			if n < 40 and n % 3 == 0 or n in [50, 70, 100]:
				satir += " %d:(%.2f %.2f %.2f)" % [n, p.x, p.y, p.z]
			if resim != "" and n in [6, 9, 12, 16, 22, 30, 40, 60]:
				await _kare("%s_%02d" % [resim, n])
	print("   ", satir, "  ", sahne.yazi, " direk ", sahne.direk)

## Aynı noktaya farklı hızda: file hıza göre mi oynuyor
func _hizda(hz: float) -> void:
	sahne.yeni()
	await _bekle(30)
	_bosalt()
	sahne.top_yeri = Vector3(0, 0.11, 12)
	sahne.kal = 2
	sahne.birakilan = 0.8
	sahne.hal = sahne.Hal.HEDEF
	sahne._vur()
	sahne.hedef = Vector3(-1.5, 1.2, 0)
	sahne.uzunluk = Vector2(1.5, 12).length()
	sahne.hiz = hz
	sahne.zorla = 0
	sahne.saha.file.sifirla()
	var n := -1
	var s := ""
	for g in 300:
		await process_frame
		if n < 0 and sahne.saha.file.en_derin > 0.0:
			n = 0
		if n >= 0:
			n += 1
			if n in [4, 8, 14, 22, 32, 45, 60, 90, 130]:
				s += " %d:%.2f" % [n, sahne.saha.file.salinim()]
	print("HIZ ", hz, " esneme ", snappedf(sahne.saha.file.en_derin, 0.01), "  salınım", s, "  top ", sahne.top.global_position.snappedf(0.01), " ", sahne.yazi)

func _gol_resmi() -> void:
	await _fileye(-2.4, 1.7, "g")

func _fileler() -> void:
	sahne.saha.file.sure_us = 0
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
	_bosalt()
	for g in 260:
		await process_frame
		if g in [60, 130, 200, 259]:
			await _kare("a_%03d" % g)

func _bosalt() -> void:
	for o: Node3D in [sahne.savunmaci, sahne.savunmaci2, sahne.arkadas]:
		o.position.z = 60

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
	var bek := 0
	while sahne.hal != sahne.Hal.SONUC and g < 900:
		await process_frame
		g += 1
		# dönen top sende: insan gibi .25 sn sonra bas, yarı yeşil yarı sarı bırak, köşeye vur
		if sahne.donen > 0 and sahne.hal == sahne.Hal.BEKLE:
			bek += 1
			if bek > 15:
				bek = 0
				sahne._bas()
		elif sahne.donen > 0 and sahne.hal == sahne.Hal.GUC and sahne.bar >= (0.79 if i % 2 else 0.71):
			sahne._birak()
		elif sahne.donen > 0 and sahne.hal == sahne.Hal.HEDEF:
			bek += 1
			if bek == 14:
				var s := -1.0 if sahne.kaleci.position.x > 0 else 1.0
				sahne.parmak = sahne.kam.unproject_position(Vector3(s * randf_range(2.3, 3.2), randf_range(0.3, 1.7), 0))
				sahne._bas()
			elif bek == 52:
				bek = 0
				sahne._birak()
		if resim and sahne.hal == sahne.Hal.UCUS and not temas:
			temas = true
			await _kare("%d_4_temas" % i)
		if resim and sahne.hal != sahne.Hal.VURUS and g % 9 == 0 and g < 100:
			await _kare("%d_5_ucus_%03d" % [i, g])
	var ad := "%s/%s" % [["kırmızı", "sarı", "yeşil"][sahne.kal], sahne.yazi]
	dokum[ad] = int(dokum.get(ad, 0)) + 1
	if g >= 900:
		push_error("Vuruş %d sonuçlanmadı, hal %d" % [i, sahne.hal])
	if resim:
		await _bekle(14)
		await _kare("%d_6_sonuc" % i)
