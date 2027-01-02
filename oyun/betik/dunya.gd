class_name Dunya
extends Node3D
# Gök, güneş, arazi, su, bitki örtüsü, yuva ve ortam sesleri

var A: Arazi
var B: Bitkiler
var S: Serpinti
var cevre: Environment
var gunes: DirectionalLight3D
var gok_mal: ShaderMaterial
var yuva := Vector3.ZERO
var su_kiyi := Vector3.ZERO     # yuvaya en yakın içme yeri
var suru_yeri := Vector3.ZERO
var av_yeri := Vector3.ZERO
var _ortam := {}
var _gok := {}

func kur(donem: Dictionary) -> void:
	A = Arazi.new()
	add_child(A)
	A.kur(donem.harita, donem.zemin.olcek)
	var ton: Array = donem.bolge.ton
	A.mal.set_shader_parameter("bolge_ton", Vector3(ton[0], ton[1], ton[2]))
	_yer_sec()
	_isik_kur()
	_su_kur()
	B = Bitkiler.new()
	B.kalite = int(Oyun.ayar.kalite)
	add_child(B)
	B.bos_alanlar = [Vector3(yuva.x, yuva.z, 3.0 + 1.5 * maxf(1.0, float(Oyun.tur.en)))]
	B.kur(A, donem.bitkiler, donem.harita)
	A.yuva_k = clampf(sqrt(float(Oyun.tur.en)), 0.75, 1.9)
	_yuva_kur()
	S = Serpinti.new()
	add_child(S)
	S.kur(A, int(Oyun.ayar.kalite))
	# yuvaya ağaç altında okunur kalsın diye yumuşak dolgu ışığı
	var dolgu := OmniLight3D.new()
	dolgu.light_color = Color(1.0, 0.86, 0.68)
	dolgu.light_energy = 0.7
	dolgu.omni_range = 3.2
	dolgu.position = yuva + Vector3(0, 1.3, 0)
	add_child(dolgu)
	A.yuva_p = Vector2(yuva.x, yuva.z)
	for ad in ["ruzgar", "su", "bocek"]:
		var p := AudioStreamPlayer.new()
		var s: AudioStreamOggVorbis = load("res://ses/ortam/%s.ogg" % ad)
		s.loop = true
		p.stream = s
		p.volume_db = -60.0
		add_child(p)
		p.play()
		_ortam[ad] = p

func _ara(mx: float, mz: float, r: float, olc: Callable) -> Vector3:
	var en := -1e9
	var yer := Vector3(mx, 0, mz)
	var x := mx - r
	while x <= mx + r:
		var z := mz - r
		while z <= mz + r:
			var p: float = olc.call(x, z)
			if p > en:
				en = p
				yer = Vector3(x, A.y(x, z), z)
			z += 4.0
		x += 4.0
	return yer

func _su_uzakligi(x: float, z: float) -> float:
	for r in [6.0, 12.0, 20.0, 30.0, 42.0, 56.0]:
		for i in 16:
			var a := i * TAU / 16.0
			if A.derinlik(x + cos(a) * r, z + sin(a) * r) > 0.06:
				return r
	return 99.0

func _duzluk(x: float, z: float, r: float) -> float:
	var h := A.y(x, z)
	var f := 0.0
	for i in 8:
		var a := i * TAU / 8.0
		f += absf(A.y(x + cos(a) * r, z + sin(a) * r) - h)
	return f / 8.0

func _yer_sec() -> void:
	# yuva: kuru, düz, suya 20-40 m
	yuva = _ara(0.0, 60.0, 150.0, func(x: float, z: float) -> float:
		if A.derinlik(x, z) > -0.6:
			return -1e8
		var s := _su_uzakligi(x, z)
		return -absf(s - 30.0) * 0.4 - _duzluk(x, z, 7.0) * 14.0 - Vector2(x, z - 60.0).length() * 0.02)
	su_kiyi = _ara(yuva.x, yuva.z, 60.0, func(x: float, z: float) -> float:
		var d := A.derinlik(x, z)
		if d > -0.02 or d < -0.35 or A.normal(x, z).y < 0.9:
			return -1e8
		var ya := false
		for i in 8:
			if A.derinlik(x + cos(i * TAU / 8.0) * 3.0, z + sin(i * TAU / 8.0) * 3.0) > 0.08:
				ya = true
		return -Vector2(x - yuva.x, z - yuva.z).length() if ya else -1e8)
	suru_yeri = _ara(yuva.x - 110.0, yuva.z + 30.0, 60.0, func(x: float, z: float) -> float:
		if A.derinlik(x, z) > -0.4:
			return -1e8
		return -_su_uzakligi(x, z) * 0.3 - _duzluk(x, z, 6.0) * 10.0)
	av_yeri = _ara(yuva.x + 60.0, yuva.z + 70.0, 30.0, func(x: float, z: float) -> float:
		if A.derinlik(x, z) > -0.4:
			return -1e8
		return -_duzluk(x, z, 8.0) * 10.0)

func _isik_kur() -> void:
	gunes = DirectionalLight3D.new()
	gunes.shadow_enabled = true
	gunes.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	gunes.directional_shadow_max_distance = [40.0, 60.0, 85.0][int(Oyun.ayar.kalite)]
	gunes.directional_shadow_split_1 = 0.2
	gunes.directional_shadow_blend_splits = true
	gunes.shadow_bias = 0.04
	gunes.shadow_normal_bias = 1.2
	gunes.light_angular_distance = 0.0
	add_child(gunes)
	gok_mal = ShaderMaterial.new()
	gok_mal.shader = load("res://golge/gok.gdshader")
	var gok := Sky.new()
	gok.sky_material = gok_mal
	gok.radiance_size = Sky.RADIANCE_SIZE_128
	gok.process_mode = Sky.PROCESS_MODE_QUALITY
	cevre = Environment.new()
	cevre.background_mode = Environment.BG_SKY
	cevre.sky = gok
	cevre.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	cevre.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	cevre.tonemap_mode = Environment.TONE_MAPPER_ACES
	cevre.tonemap_white = 6.0
	cevre.glow_enabled = true
	cevre.glow_intensity = 0.5
	cevre.glow_bloom = 0.03
	cevre.glow_hdr_threshold = 1.1
	cevre.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	cevre.fog_enabled = true
	cevre.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	cevre.fog_aerial_perspective = 0.55
	cevre.fog_sky_affect = 0.0
	cevre.fog_sun_scatter = 0.25
	var we := WorldEnvironment.new()
	we.environment = cevre
	add_child(we)
	_gok = Oyun.oku("res://gok/gok.json")
	hava("gunduz")

func hava(ad: String) -> void:
	var j: Dictionary = _gok[ad]
	gok_mal.set_shader_parameter("resim", load("res://gok/%s.jpg" % ad))
	var b := FileAccess.get_file_as_bytes("res://gok/%s.bin" % ad)
	gok_mal.set_shader_parameter("isik", ImageTexture.create_from_image(Image.create_from_data(256, 128, false, Image.FORMAT_RGBH, b)))
	var az: float = (j.gunes[0] - 0.5) * TAU
	var el: float = PI * 0.5 - j.gunes[1] * PI
	var d := Vector3(cos(az) * cos(el), sin(el), sin(az) * cos(el))
	gunes.look_at_from_position(d * 10.0, Vector3.ZERO, Vector3.UP)
	# [güneş rengi, güneş gücü, ufuk, sis rengi, sis yoğunluğu]
	var H: Dictionary = {
		"gunduz": [Color(1.0, 0.95, 0.86), 1.9, Color(0.66, 0.72, 0.78), Color(0.58, 0.66, 0.76), 0.0022],
		"ikindi": [Color(1.0, 0.83, 0.62), 2.0, Color(0.77, 0.66, 0.55), Color(0.70, 0.55, 0.43), 0.0036],
		"aksam": [Color(1.0, 0.76, 0.56), 2.3, Color(0.74, 0.58, 0.48), Color(0.64, 0.48, 0.42), 0.0034],
		"sisli": [Color(0.95, 0.94, 0.9), 1.3, Color(0.70, 0.73, 0.74), Color(0.66, 0.70, 0.71), 0.0075],
		"kul": [Color(1.0, 0.7, 0.48), 1.9, Color(0.55, 0.44, 0.36), Color(0.46, 0.36, 0.30), 0.0065]}
	var v: Array = H[ad]
	gunes.light_color = v[0]
	gunes.light_energy = v[1]
	gok_mal.set_shader_parameter("ufuk", v[2])
	cevre.ambient_light_energy = 1.6 if ad == "kul" else 1.0
	cevre.tonemap_exposure = 1.38 if ad == "kul" else (1.22 if ad == "aksam" else 0.95)
	cevre.fog_light_color = v[3]
	cevre.fog_density = v[4]

func _su_kur() -> void:
	var mal := ShaderMaterial.new()
	mal.shader = load("res://golge/su.gdshader")
	var nt := NoiseTexture2D.new()
	nt.seamless = true
	nt.as_normal_map = true
	nt.bump_strength = 5.0
	nt.width = 512
	nt.height = 512
	var g := FastNoiseLite.new()
	g.frequency = 0.02
	g.fractal_octaves = 3
	nt.noise = g
	mal.set_shader_parameter("dalga", nt)
	mal.set_shader_parameter("gok", load("res://gok/gunduz.jpg"))
	const AD := 4
	const K := 64
	for cz in 16:
		for cx in 16:
			var v := PackedVector3Array()
			var x0 := Arazi.BAS + cx * K
			var z0 := Arazi.BAS + cz * K
			for qz in K / AD:
				for qx in K / AD:
					var P: Array[Vector3] = []
					var en := -50.0
					var alcak := 1e9
					for o: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
						var x := x0 + (qx + o.x) * AD
						var z := z0 + (qz + o.y) * AD
						var s := A.su_y(x, z)
						P.append(Vector3(x, s, z))
						en = maxf(en, s)
						alcak = minf(alcak, A.y(x, z))
					if en < -40.0 or en < alcak - 0.3:
						continue
					for i in 4:
						if P[i].y < -40.0:
							P[i].y = en
					for i in [0, 1, 2, 0, 2, 3]:
						v.append(P[i])
			if v.is_empty():
				continue
			var d := []
			d.resize(Mesh.ARRAY_MAX)
			d[Mesh.ARRAY_VERTEX] = v
			var n := PackedVector3Array()
			n.resize(v.size())
			n.fill(Vector3.UP)
			d[Mesh.ARRAY_NORMAL] = n
			var ag := ArrayMesh.new()
			ag.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d)
			var m := MeshInstance3D.new()
			m.mesh = ag
			m.material_override = mal
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(m)

func _yuva_kur() -> void:
	# çukur yuva: kazılıp kenara yığılmış toprak halkası, üstünde kuru eğrelti ve dal kırıntıları
	var r := RandomNumberGenerator.new()
	r.seed = 12
	var gur := FastNoiseLite.new()
	gur.frequency = 4.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const M := 72
	const K := 14
	var by := A.yuva_k
	var nokta := func(i: int, j: int) -> void:
		var a := (i % M) * TAU / M
		var t := float(j) / K
		var u := t * 1.23 * by
		if j == K:
			u *= 1.0 + gur.get_noise_2d(cos(a) * 2.2, sin(a) * 2.2) * 0.22
		var x := yuva.x + cos(a) * u
		var z := yuva.z + sin(a) * u
		var tepe := sin(clampf((t * 1.23 - 0.38) / 0.85 * 1.15, 0.0, 1.0) * PI)
		var h := pow(maxf(tepe, 0.0), 1.3) * (0.17 + gur.get_noise_2d(cos(a) * 1.3, sin(a) * 1.3) * 0.08) + gur.get_noise_2d(x * 2.5, z * 2.5) * 0.025 * tepe
		h = maxf(h, 0.009 + gur.get_noise_2d(x * 6.0, z * 6.0) * 0.012) if j < K - 1 else h
		h *= by
		var golge := lerpf(0.7, 1.35, smoothstep(0.15, 0.68, t))
		var benek := 0.88 + gur.get_noise_2d(x * 9.0, z * 9.0) * 0.35
		var saydam := 1.0 - smoothstep(0.82, 1.0, t + gur.get_noise_2d(x * 5.0, z * 5.0) * 0.16) if j < K else 0.0
		st.set_color(Color(golge * benek, golge * benek, golge * benek, saydam))
		st.set_uv(Vector2(x, z) * 0.9)
		st.add_vertex(Vector3(x, A.y(x, z) + h - (0.03 if j == 0 or j == K else 0.0), z))
	for j in K:
		for i in M:
			for c: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i, j + 1), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				nokta.call(c.x, c.y)
	st.generate_normals()
	st.generate_tangents()
	var tm := StandardMaterial3D.new()
	var serit: CompressedTexture2DArray = load("res://doku/zemin_renk.png")
	var nserit: CompressedTexture2DArray = load("res://doku/zemin_normal.png")
	var al := serit.get_layer_data(1)
	al.decompress()
	al.generate_mipmaps()
	tm.albedo_texture = ImageTexture.create_from_image(al)
	tm.albedo_color = Color(0.7, 0.62, 0.52)
	var nr := nserit.get_layer_data(1)
	nr.decompress()
	nr.generate_mipmaps()
	tm.normal_enabled = true
	tm.normal_texture = ImageTexture.create_from_image(nr)
	tm.roughness = 0.95
	tm.vertex_color_use_as_albedo = true
	tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	tm.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(tm)
	var h := MeshInstance3D.new()
	h.mesh = st.commit()
	add_child(h)
	var cubuk := CylinderMesh.new()
	cubuk.top_radius = 0.005
	cubuk.bottom_radius = 0.009
	cubuk.height = 0.17
	cubuk.radial_segments = 5
	cubuk.rings = 1
	var cm := StandardMaterial3D.new()
	cm.albedo_texture = load("res://doku/kabuk_a.png")
	cm.albedo_color = Color(0.62, 0.52, 0.42)
	cm.roughness = 0.95
	cubuk.material = cm
	var yaprak := QuadMesh.new()
	yaprak.size = Vector2(0.04, 0.16)
	yaprak.orientation = PlaneMesh.FACE_Y
	var ym := StandardMaterial3D.new()
	ym.albedo_texture = load("res://doku/yaprak.png")
	ym.albedo_color = Color(0.55, 0.42, 0.3)
	ym.uv1_scale = Vector3(0.25, 0.5, 1)
	ym.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	ym.alpha_scissor_threshold = 0.4
	ym.cull_mode = BaseMaterial3D.CULL_DISABLED
	ym.roughness = 0.9
	yaprak.material = ym
	for tip: Array in [[cubuk, 170, true, 0.84, 0.09], [yaprak, 120, false, 0.82, 0.12], [yaprak, 60, false, 0.2, 0.16], [cubuk, 24, true, 0.3, 0.2]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = tip[0]
		mm.instance_count = tip[1]
		for i in int(tip[1]):
			var a := r.randf() * TAU
			var u := absf(float(tip[3]) + r.randfn(0.0, float(tip[4]))) * by
			var x := yuva.x + cos(a) * u
			var z := yuva.z + sin(a) * u
			var yk := maxf(0.0, 0.16 - absf(u / by - 0.8) * 0.42) * by
			var b := Basis(Vector3.UP, r.randf() * TAU)
			if tip[2]:
				b = b * Basis(Vector3.RIGHT, PI * 0.5 + r.randf_range(-0.45, 0.45))
			else:
				b = b * Basis(Vector3.RIGHT, r.randf_range(-0.25, 0.25))
			b = b * Basis.from_scale(Vector3.ONE * r.randf_range(0.6, 1.3))
			mm.set_instance_transform(i, Transform3D(b, Vector3(x, A.y(x, z) + yk + 0.012, z)))
		var d := MultiMeshInstance3D.new()
		d.multimesh = mm
		add_child(d)

func guncel(k: Vector3, dt: float) -> void:
	A.guncel(k)
	B.guncel(k)
	S.guncel(k)
	RenderingServer.global_shader_parameter_set("oyuncu_yeri", k)
	var su := 99.0
	for i in 12:
		var a := i * TAU / 12.0
		for u in [3.0, 10.0, 22.0]:
			if u < su and A.derinlik(k.x + cos(a) * u, k.z + sin(a) * u) > 0.1:
				su = u
	var o := B.ortu(k.x, k.z)
	_ses("ruzgar", 0.75, dt)
	_ses("su", clampf(1.0 - su / 24.0, 0.0, 1.0), dt)
	_ses("bocek", 0.3 + o * 0.5, dt)

func _ses(ad: String, g: float, dt: float) -> void:
	var p: AudioStreamPlayer = _ortam[ad]
	p.volume_db = lerpf(p.volume_db, linear_to_db(maxf(g, 0.001)), minf(1.0, dt * 1.5))
