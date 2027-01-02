class_name Serpinti
extends Node3D
# Yakın zemin ayrıntısı: gerçek geometrili çakıl, kuru yaprak, dal kırıntısı ve filiz.
# Oyuncunun çevresinde karo karo, sabit tohumdan üretilir.

const KARO := 4.0
var A: Arazi
var menzil := 14.0
var _mesh: Array = []       # [Mesh, karo başına adet]
var _karolar := {}
var _merkez := Vector2i(1 << 30, 0)
var _kuyruk: Array = []

func kur(arazi: Arazi, kalite: int) -> void:
	A = arazi
	menzil = [9.0, 14.0, 18.0][kalite]
	var carpan: float = [0.5, 1.0, 1.4][kalite]
	var taslar := StandardMaterial3D.new()
	taslar.albedo_texture = load("res://doku/kabuk_a.png")
	taslar.albedo_color = Color(0.74, 0.66, 0.6)
	taslar.uv1_triplanar = true
	taslar.uv1_scale = Vector3.ONE * 6.0
	taslar.roughness = 0.86
	taslar.vertex_color_use_as_albedo = true
	var yaprak := StandardMaterial3D.new()
	yaprak.vertex_color_use_as_albedo = true
	yaprak.vertex_color_is_srgb = true
	yaprak.roughness = 0.7
	yaprak.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in 2:
		_mesh.append([_tas(11 + i, taslar), 7.0 * carpan, 0.012, 0.055, 0.35])
	_mesh.append([_yaprak(Color(0.55, 0.36, 0.17), yaprak), 5.0 * carpan, 0.6, 1.4, -0.002])
	_mesh.append([_yaprak(Color(0.38, 0.22, 0.11), yaprak), 4.0 * carpan, 0.6, 1.5, -0.002])
	_mesh.append([_yaprak(Color(0.47, 0.42, 0.2), yaprak), 3.0 * carpan, 0.5, 1.2, -0.002])
	_mesh.append([_filiz(yaprak), 7.0 * carpan, 0.5, 1.5, 0.0])

func _tas(tohum: int, mal: Material) -> Mesh:
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 8
	s.rings = 4
	var d := s.get_mesh_arrays()
	var v: PackedVector3Array = d[Mesh.ARRAY_VERTEX]
	var ind: PackedInt32Array = d[Mesh.ARRAY_INDEX]
	var g := FastNoiseLite.new()
	g.seed = tohum
	g.frequency = 0.9
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in ind:
		var p := v[i]
		var q := p * (1.0 + g.get_noise_3dv(p * 1.3) * 0.75)
		q.y *= 0.55
		# dibe doğru kararır: temas gölgesi
		var k := lerpf(0.35, 1.05, clampf(q.y * 1.4 + 0.55, 0.0, 1.0))
		st.set_color(Color(k, k, k))
		st.add_vertex(q)
	st.generate_normals()
	st.set_material(mal)
	return st.commit()

func _yaprak(renk: Color, mal: Material) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 7
	var nokta := func(i: int, y: float) -> void:
		var t := float(i) / N
		var g := sin(t * PI) * 0.022 * (1.0 + 0.18 * sin(t * 21.0))
		var h := 0.004 + pow(t - 0.5, 2.0) * 0.05 + absf(y) * 0.008
		var k := 0.75 + t * 0.35 - (0.25 if y == 0.0 else 0.0)
		st.set_color(Color(renk.r * k, renk.g * k, renk.b * k))
		st.add_vertex(Vector3((t - 0.5) * 0.11, h, y * g))
	for i in N:
		for y: float in [-1.0, 0.0]:
			nokta.call(i, y)
			nokta.call(i + 1, y)
			nokta.call(i, y + 1.0)
			nokta.call(i, y + 1.0)
			nokta.call(i + 1, y)
			nokta.call(i + 1, y + 1.0)
	st.generate_normals()
	st.set_material(mal)
	return st.commit()

func _filiz(mal: Material) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for i in 9:
		var a := i * 2.4
		var yon := Vector3(cos(a), 0, sin(a))
		var yan := Vector3(-yon.z, 0, yon.x) * 0.005
		var boy := r.randf_range(0.04, 0.09)
		var P := [Vector3.ZERO, yon * boy * 0.3 + Vector3.UP * boy * 0.7, yon * boy * 0.85 + Vector3.UP * boy * 0.85]
		var G := [1.0, 0.8, 0.05]
		for s in 2:
			var c0 := Color(0.14, 0.2, 0.06).lerp(Color(0.36, 0.46, 0.14), s * 0.5)
			var c1 := Color(0.14, 0.2, 0.06).lerp(Color(0.36, 0.46, 0.14), (s + 1) * 0.5)
			for q: Array in [[P[s] - yan * G[s], c0], [P[s + 1] - yan * G[s + 1], c1], [P[s] + yan * G[s], c0], [P[s] + yan * G[s], c0], [P[s + 1] - yan * G[s + 1], c1], [P[s + 1] + yan * G[s + 1], c1]]:
				st.set_color(q[1])
				st.set_normal(Vector3.UP)
				st.add_vertex(q[0])
	st.set_material(mal)
	return st.commit()

func guncel(k: Vector3, hepsi := false) -> void:
	var m := Vector2i(floori(k.x / KARO), floori(k.z / KARO))
	if m != _merkez:
		_merkez = m
		var n := int(ceil(menzil / KARO))
		var gerek := {}
		for i in range(-n, n + 1):
			for j in range(-n, n + 1):
				if Vector2(i, j).length() * KARO <= menzil:
					gerek[m + Vector2i(i, j)] = true
		for c: Vector2i in _karolar.keys():
			if not gerek.has(c):
				for d: Node in _karolar[c]:
					d.queue_free()
				_karolar.erase(c)
		_kuyruk = gerek.keys().filter(func(c: Vector2i) -> bool: return not _karolar.has(c))
		_kuyruk.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - m).length_squared() < (b - m).length_squared())
	var son := Time.get_ticks_usec() + 1500
	while not _kuyruk.is_empty() and (hepsi or Time.get_ticks_usec() < son):
		_kur(_kuyruk.pop_front())

func _kur(c: Vector2i) -> void:
	var r := RandomNumberGenerator.new()
	var gur := FastNoiseLite.new()
	gur.frequency = 0.23
	var L: Array = []
	for t in _mesh.size():
		r.seed = hash(Vector3i(c.x, c.y, t + 91))
		var tip: Array = _mesh[t]
		var T: Array[Transform3D] = []
		for q in int(tip[1]):
			var x := (c.x + r.randf()) * KARO
			var z := (c.y + r.randf()) * KARO
			# öbeklenme: döküntü her yere eşit yayılmaz
			if gur.get_noise_2d(x + t * 37.0, z) + r.randf() * 0.5 < 0.08:
				continue
			if A.derinlik(x, z) > -0.04:
				continue
			var n := A.normal(x, z, 0.25)
			var s := lerpf(tip[2], tip[3], pow(r.randf(), 2.0))
			var b := Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, r.randf() * TAU) * Basis.from_scale(Vector3.ONE * s)
			var yk := A.y(x, z) + (float(tip[4]) * s if t < 2 else float(tip[4]))
			T.append(Transform3D(b, Vector3(x, yk, z)))
		if T.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = tip[0]
		mm.instance_count = T.size()
		for i in T.size():
			mm.set_instance_transform(i, T[i])
		var d := MultiMeshInstance3D.new()
		d.multimesh = mm
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		d.visibility_range_end = menzil + KARO
		add_child(d)
		L.append(d)
	_karolar[c] = L
