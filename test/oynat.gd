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
	else:
		var n := int(a[0]) if a.size() > 0 else 100
		for i in n:
			await _vurus(i, false)
		print("SONUÇ: ", sahne.atis, " şut, ", sahne.gol, " gol  ", dokum)
	quit(0)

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
	var x: float = [2.6, -2.9, 2.2, -2.4][i % 4] if resim else -signf(sahne.savunmaci.position.x - sahne.top_yeri.x * 0.55) * randf_range(1.6, 3.0)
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
