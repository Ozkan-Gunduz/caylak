class_name Saha
extends Node3D
## Gece stadı: çim, kale, file, tribün, ışık. Hepsi kodla kurulur, ayrı model gerekmez.

const YARI := 3.66
const YUK := 2.44
const DERIN := 1.8
const DIREK := 0.06
var _file: ShaderMaterial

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
	c.ambient_light_energy = 0.45
	c.tonemap_mode = Environment.TONE_MAPPER_ACES
	c.glow_enabled = true
	c.glow_intensity = 0.5
	c.fog_enabled = true
	c.fog_light_color = Color("16254d")
	c.fog_density = 0.006
	var d := WorldEnvironment.new()
	d.environment = c
	add_child(d)
	for a: Array in [[Vector3(-52, 38, 0), 1.7, true, Color("fff3dc")], [Vector3(-40, -140, 0), 0.7, false, Color("bcd0ff")]]:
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
	_kati(Vector3(120, 1, 130), Vector3(0, -0.5, 45), 0.55, 0.8)

func _kati(boyut: Vector3, yer: Vector3, sekme: float, surtunme: float) -> void:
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

func _cubuk(a: Vector3, b: Vector3) -> void:
	var g := StaticBody3D.new()
	var f := PhysicsMaterial.new()
	f.bounce = 0.7
	g.physics_material_override = f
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
	_file = ShaderMaterial.new()
	_file.shader = preload("res://kod/file.gdshader")
	# arka, üst, yanlar
	_ag(Vector3(-x, 0, -DERIN), Vector3(2 * x, 0, 0), Vector3(0, y, 0.7), 40, 16)
	_ag(Vector3(-x, y, -DERIN + 0.7), Vector3(2 * x, 0, 0), Vector3(0, 0, DERIN - 0.7), 40, 8)
	for k: float in [-x, x]:
		_ag(Vector3(k, 0, -DERIN), Vector3(0, 0, DERIN), Vector3(0, y, 0), 10, 14)
		_kati(Vector3(0.05, y, DERIN), Vector3(k, y / 2, -DERIN / 2 - 0.1), 0.0, 1.0)
	_kati(Vector3(2 * x, y, 0.1), Vector3(0, y / 2, -DERIN + 0.2), 0.05, 1.0)

func _ag(o: Vector3, u: Vector3, v: Vector3, nu: int, nv: int) -> void:
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := u.cross(v).normalized()
	for i in nu + 1:
		for j in nv + 1:
			t.set_normal(n)
			t.set_uv(Vector2(u.length() * i / nu, v.length() * j / nv))
			t.add_vertex(o + u * (float(i) / nu) + v * (float(j) / nv))
	for i in nu:
		for j in nv:
			var a := i * (nv + 1) + j
			for q: int in [a, a + 1, a + nv + 1, a + 1, a + nv + 2, a + nv + 1]:
				t.add_index(q)
	var m := MeshInstance3D.new()
	m.mesh = t.commit()
	m.material_override = _file
	add_child(m)

func file_salla(yer: Vector3, hiz: float) -> void:
	_file.set_shader_parameter("nokta", yer)
	var f := func(g: float) -> void: _file.set_shader_parameter("guc", g)
	var t := create_tween()
	t.tween_method(f, 0.0, clampf(hiz * 0.03, 0.15, 0.7), 0.09).set_ease(Tween.EASE_OUT)
	t.tween_method(f, clampf(hiz * 0.03, 0.15, 0.7), 0.0, 1.1).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

func _tribun() -> void:
	var beton := StandardMaterial3D.new()
	beton.albedo_color = Color("141c36")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var k := CapsuleMesh.new()
	k.radius = 0.2
	k.height = 0.95
	k.radial_segments = 8
	k.rings = 2
	var km := StandardMaterial3D.new()
	km.vertex_color_use_as_albedo = true
	k.material = km
	mm.mesh = k
	const SIRA := 14
	const EN := 90
	mm.instance_count = SIRA * EN
	var renk := [Color("ffcb1f"), Color("0d3a42"), Color("e8e4d8"), Color("7a2430"), Color("2b3350")]
	var r := RandomNumberGenerator.new()
	r.seed = 18
	for s in SIRA:
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(62, 0.5, 0.9)
		bm.material = beton
		b.mesh = bm
		b.position = Vector3(0, 1.2 + s * 0.5, -7.5 - s * 0.9)
		add_child(b)
		for e in EN:
			var y := Vector3((e - EN / 2.0) * 0.66 + r.randf_range(-0.1, 0.1), 1.9 + s * 0.5 + r.randf_range(-0.08, 0.08), -7.5 - s * 0.9)
			var i := s * EN + e
			mm.set_instance_transform(i, Transform3D(Basis(), y))
			mm.set_instance_color(i, (renk[r.randi() % renk.size()] as Color) * r.randf_range(0.6, 1.0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	add_child(mi)
