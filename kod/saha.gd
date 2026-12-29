class_name Saha
extends Node3D
## Gece stadı: çim, kale, file, tribün, ışık. Hepsi kodla kurulur, ayrı model gerekmez.

const YARI := 3.66
const YUK := 2.44
const DERIN := 1.8
const DIREK := 0.06
var file: File

func _ready() -> void:
	_isik()
	_cim()
	_kale()
	_tribun()

func _isik() -> void:
	var c := Environment.new()
	c.background_mode = Environment.BG_COLOR
	c.background_color = Color("070d20")
	c.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	c.ambient_light_color = Color("8fa6d8")
	c.ambient_light_energy = 0.38
	c.tonemap_mode = Environment.TONE_MAPPER_AGX
	c.tonemap_exposure = 1.0
	c.adjustment_enabled = true
	c.adjustment_contrast = 1.08
	c.adjustment_saturation = 1.12
	c.glow_enabled = true
	c.glow_intensity = 0.5
	c.fog_enabled = true
	c.fog_light_color = Color("16254d")
	c.fog_density = 0.006
	c.fog_sky_affect = 0.0
	var d := WorldEnvironment.new()
	d.environment = c
	add_child(d)
	for a: Array in [[Vector3(-55, 32, 0), 0.95, true, Color("fff3dc")], [Vector3(-35, -150, 0), 0.4, false, Color("bcd0ff")]]:
		var l := DirectionalLight3D.new()
		l.rotation_degrees = a[0]
		l.light_energy = a[1]
		l.shadow_enabled = a[2]
		l.light_color = a[3]
		l.directional_shadow_max_distance = 45.0
		add_child(l)

func _cim() -> void:
	var m := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(120, 130)
	var s := ShaderMaterial.new()
	s.shader = preload("res://kod/cim.gdshader")
	p.material = s
	m.mesh = p
	m.position.z = 45.0
	add_child(m)
	_kati(Vector3(120, 1, 130), Vector3(0, -0.5, 45), 0.5, 0.7)

func _kati(boyut: Vector3, yer: Vector3, sekme: float, surtunme: float) -> StaticBody3D:
	var g := StaticBody3D.new()
	var f := PhysicsMaterial.new()
	f.bounce = sekme
	f.friction = surtunme
	g.physics_material_override = f
	var c := CollisionShape3D.new()
	var k := BoxShape3D.new()
	k.size = boyut
	c.shape = k
	g.add_child(c)
	g.position = yer
	add_child(g)
	return g

func _cubuk(a: Vector3, b: Vector3) -> void:
	var g := StaticBody3D.new()
	var f := PhysicsMaterial.new()
	# topun kendi sekmesi 0; motor iki cismin sekmesini toplar
	f.bounce = 0.5
	f.friction = 0.05
	g.physics_material_override = f
	g.add_to_group("direk")
	var cm := CylinderMesh.new()
	cm.top_radius = DIREK
	cm.bottom_radius = DIREK
	cm.height = a.distance_to(b) + DIREK
	var ml := StandardMaterial3D.new()
	ml.albedo_color = Color(0.95, 0.95, 0.95)
	ml.roughness = 0.35
	cm.material = ml
	var m := MeshInstance3D.new()
	m.mesh = cm
	var c := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = DIREK
	s.height = cm.height
	c.shape = s
	g.add_child(m)
	g.add_child(c)
	g.position = (a + b) * 0.5
	if absf(a.y - b.y) < 0.01:
		g.rotation.z = PI / 2.0
	add_child(g)

func _kale() -> void:
	# iç yüzler kale ölçüsünde: 7.32 x 2.44
	var x := YARI + DIREK
	var y := YUK + DIREK
	_cubuk(Vector3(-x, 0, 0), Vector3(-x, y, 0))
	_cubuk(Vector3(x, 0, 0), Vector3(x, y, 0))
	_cubuk(Vector3(-x, y, 0), Vector3(x, y, 0))
	file = File.new()
	add_child(file)

func _kutu(boyut: Vector3, yer: Vector3, m: Material) -> void:
	var b := MeshInstance3D.new()
	var k := BoxMesh.new()
	k.size = boyut
	k.material = m
	b.mesh = k
	b.position = yer
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(b)

func _isikli(c: Color, guc: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(c.r * guc, c.g * guc, c.b * guc)
	return m

## Karşı kale arkası ve iki yan: kalenin arkasından bakan kamera boşluk görmesin
func _uzak_tribun() -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://kod/uzaktribun.gdshader")
	for y: Array in [[Vector3(0, 0, 66), PI, 104.0], [Vector3(-46, 0, 26), PI / 2.0, 92.0], [Vector3(46, 0, 26), -PI / 2.0, 92.0]]:
		var kok := Node3D.new()
		kok.position = y[0]
		kok.rotation.y = y[1]
		add_child(kok)
		var en: float = y[2]
		var t := SurfaceTool.new()
		t.begin(Mesh.PRIMITIVE_TRIANGLES)
		# ön kenar 1.1 m, arkaya doğru yükselen basamak düzlemi
		for q: Array in [[-1, 0], [1, 0], [1, 1], [-1, 0], [1, 1], [-1, 1]]:
			t.set_uv(Vector2((float(q[0]) * 0.5 + 0.5) * en, float(q[1]) * 15.0))
			t.add_vertex(Vector3(float(q[0]) * en * 0.5, 1.1 + float(q[1]) * 8.5, -float(q[1]) * 12.4))
		var mi := MeshInstance3D.new()
		mi.mesh = t.commit()
		mi.material_override = m
		kok.add_child(mi)
		for k: Array in [[Vector3(en, 1.0, 0.2), Vector3(0, 0.5, 0.3), Color("0a1230"), 1.0], [Vector3(en, 0.07, 0.22), Vector3(0, 1.03, 0.3), Color("ffcb1f"), 1.2], [Vector3(en, 0.6, 9.0), Vector3(0, 13.6, -9.5), Color("060a18"), 1.0]]:
			var b := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = k[0]
			bm.material = _isikli(k[2], k[3])
			b.mesh = bm
			b.position = k[1]
			b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			kok.add_child(b)
		for i in 8:
			var b := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(5.0, 0.6, 0.2)
			bm.material = _isikli(Color("fff4dc"), 2.4)
			b.mesh = bm
			b.position = Vector3((i - 3.5) * en / 9.0, 13.1, -4.9)
			b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			kok.add_child(b)

func _tribun() -> void:
	_uzak_tribun()
	# arkaya kaçan top panolardan döner
	_kati(Vector3(74, 7, 0.4), Vector3(0, 3.5, -7.7), 0.15, 0.6)
	const SIRA := 17
	const EN := 104
	const ARKA := -9.0
	var beton := _isikli(Color("0c1329"), 1.0)
	var r := RandomNumberGenerator.new()
	r.seed = 18
	# insanlar: gövde ve baş ayrı çoklu örgü. Işıksız; renk sıraya göre karartılır, göz sahada kalsın
	var g := BoxMesh.new()
	g.size = Vector3(0.44, 0.62, 0.26)
	var b := SphereMesh.new()
	b.radius = 0.13
	b.height = 0.28
	b.radial_segments = 8
	b.rings = 4
	var mm: Array[MultiMesh] = []
	for ag: PrimitiveMesh in [g, b]:
		var y := StandardMaterial3D.new()
		y.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		y.vertex_color_use_as_albedo = true
		ag.material = y
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.use_colors = true
		m.mesh = ag
		m.instance_count = SIRA * EN
		mm.append(m)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	var renk := [Color("c89a1c"), Color("c89a1c"), Color("16414c"), Color("9c9a93"), Color("23304f"), Color("5a2630")]
	var ten := [Color("b98564"), Color("9c6a4c"), Color("7c5138")]
	for s in SIRA:
		var y0 := 1.5 + s * 0.48
		var z0 := ARKA - s * 0.85
		_kutu(Vector3(74, 0.48, 0.85), Vector3(0, y0 - 0.55, z0), beton)
		var karar := lerpf(0.55, 0.20, float(s) / SIRA)
		for e in EN:
			var i := s * EN + e
			var x := (e - EN / 2.0) * 0.62 + r.randf_range(-0.12, 0.12)
			var h := r.randf_range(-0.1, 0.12)
			var dolu := r.randf() < 0.93
			var o := Basis().scaled(Vector3.ONE * (1.0 if dolu else 0.001)).rotated(Vector3.UP, r.randf_range(-0.4, 0.4))
			mm[0].set_instance_transform(i, Transform3D(o, Vector3(x, y0 + h, z0)))
			mm[1].set_instance_transform(i, Transform3D(o, Vector3(x + r.randf_range(-0.03, 0.03), y0 + h + 0.45, z0 + 0.03)))
			var k := karar * r.randf_range(0.6, 1.15)
			var a: Color = renk[r.randi() % renk.size()]
			var t: Color = ten[r.randi() % ten.size()]
			mm[0].set_instance_color(i, Color(a.r * k, a.g * k, a.b * k))
			mm[1].set_instance_color(i, Color(t.r * k, t.g * k, t.b * k))
	# saha kenarı ışıklı reklam panoları (uydurma markalar)
	_kutu(Vector3(74, 0.95, 0.15), Vector3(0, 0.48, ARKA + 1.6), _isikli(Color("0a1230"), 1.0))
	_kutu(Vector3(74, 0.05, 0.17), Vector3(0, 0.98, ARKA + 1.6), _isikli(Color("ffcb1f"), 1.3))
	var f := FontVariation.new()
	f.base_font = load("res://varlik/baslik.ttf")
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 900}
	var marka := ["ÇAYLAK", "GÜNEŞ FIRINI", "MERKEZ LASTİK", "KUZEY ÇAY", "DEMİR YAPI"]
	for i in 11:
		var l := Label3D.new()
		l.text = marka[i % marka.size()]
		l.font = f
		l.font_size = 96
		l.pixel_size = 0.0068
		l.outline_size = 0
		l.modulate = Color("ffcb1f") if i % 2 == 0 else Color("dfe6ff")
		l.position = Vector3((i - 5) * 5.4, 0.46, ARKA + 1.69)
		add_child(l)
	# çatı ve projektörler
	var ust := 1.5 + SIRA * 0.48
	_kutu(Vector3(78, 0.5, 12), Vector3(0, ust + 4.4, ARKA - SIRA * 0.85 + 4.0), _isikli(Color("060a18"), 1.0))
	for i in 9:
		_kutu(Vector3(3.6, 0.42, 0.2), Vector3((i - 4) * 6.2, ust + 4.0, ARKA - SIRA * 0.85 + 10.0), _isikli(Color("fff4dc"), 2.6))
	var gok := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(260, 90)
	var gm := ShaderMaterial.new()
	gm.shader = preload("res://kod/gok.gdshader")
	q.material = gm
	gok.mesh = q
	gok.position = Vector3(0, 40, -45)
	add_child(gok)
