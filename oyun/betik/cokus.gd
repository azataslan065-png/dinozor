class_name Cokus
extends Node3D
# Son mevsim: kül yağışı, kor, sarsıntı, yer çatlakları, ufukta yanardağ. siddet 0..1.

var D: Dunya
var P: Oyuncu
var siddet := 0.0
var hedef_siddet := 0.25
var _kul: GPUParticles3D
var _kor: GPUParticles3D
var _sars := 0.0
var _sars_guc := 0.0
var _bekle := 6.0
var _gurleme: AudioStreamPlayer
var _patlama: AudioStreamPlayer
var _catlaklar: Array = []     # [noktalar: PackedVector3Array, dugum]
var _catlak_mal: ShaderMaterial
var _sis0 := 0.0065
var _gunes0 := 1.9
var t := 0.0

func kur(dunya: Dunya, oyuncu: Oyuncu) -> void:
	D = dunya
	P = oyuncu
	_sis0 = D.cevre.fog_density
	_gunes0 = D.gunes.light_energy
	_kul = _parcacik(2200, 8.0, Vector3(11, 5, 11), 0.03, Color(0.52, 0.49, 0.46, 0.85), Vector3(0.35, -0.6, 0.12), false)
	_kor = _parcacik(90, 6.0, Vector3(14, 2, 14), 0.014, Color(1.0, 0.45, 0.08, 1.0), Vector3(0.2, 0.22, 0.0), true)
	_gurleme = _calar("res://ses/ortam/gurleme.ogg")
	_patlama = _calar("res://ses/ortam/patlama.ogg")
	_catlak_mal = ShaderMaterial.new()
	_catlak_mal.shader = load("res://golge/lav.gdshader")

func _calar(yol: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = load(yol)
	add_child(p)
	return p

func _parcacik(adet: int, omur: float, kutu: Vector3, boy: float, renk: Color, akis: Vector3, isikli: bool) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = adet
	p.lifetime = omur
	p.preprocess = omur
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-40, -20, -40), Vector3(80, 40, 80))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = kutu
	pm.gravity = Vector3.ZERO
	pm.direction = akis.normalized()
	pm.initial_velocity_min = akis.length() * 0.6
	pm.initial_velocity_max = akis.length() * 1.4
	pm.spread = 25.0
	pm.scale_min = 0.4
	pm.scale_max = 1.5
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.35
	pm.turbulence_noise_scale = 1.6
	pm.turbulence_influence_min = 0.05
	pm.turbulence_influence_max = 0.15
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(boy, boy)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = renk
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.8), Color(1, 1, 1, 0)])
	var doku := GradientTexture2D.new()
	doku.gradient = g
	doku.width = 32
	doku.height = 32
	doku.fill = GradientTexture2D.FILL_RADIAL
	doku.fill_from = Vector2(0.5, 0.5)
	doku.fill_to = Vector2(0.5, 0.0)
	m.albedo_texture = doku
	m.disable_receive_shadows = true
	# merceğin dibindeki taneler dev bulanık toplara dönüşmesin
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = 0.7
	m.distance_fade_max_distance = 2.4
	if isikli:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_color = Color(renk.r * 2.5, renk.g * 2.5, renk.b * 2.5)
	q.material = m
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p

func sars(guc: float, sure := 3.5) -> void:
	_sars = sure
	_sars_guc = guc
	_gurleme.volume_db = linear_to_db(clampf(guc, 0.2, 1.0))
	_gurleme.pitch_scale = randf_range(0.85, 1.1)
	_gurleme.play()

func patla() -> void:
	_patlama.pitch_scale = randf_range(0.8, 1.0)
	_patlama.play()
	sars(0.8, 4.0)

# yakınlarda yeni bir yarık açılır
func yarik(merkez: Vector2, yon: float) -> void:
	var r := RandomNumberGenerator.new()
	r.randomize()
	var N := PackedVector3Array()
	var p := merkez - Vector2.from_angle(yon) * 7.0
	var a := yon
	for i in 28:
		var y := D.A.y(p.x, p.y)
		if D.A.derinlik(p.x, p.y) < -0.1:
			N.append(Vector3(p.x, y, p.y))
		a = lerp_angle(a, yon + r.randf_range(-0.9, 0.9), 0.6)
		p += Vector2.from_angle(a) * 0.65
	if N.size() < 4:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var kenar: Array = []
	for i in N.size():
		var t0 := float(i) / (N.size() - 1)
		var d := (N[mini(i + 1, N.size() - 1)] - N[maxi(i - 1, 0)])
		var yan := Vector3(-d.z, 0, d.x).normalized()
		var g := (0.1 + 0.62 * sin(t0 * PI)) * r.randf_range(0.65, 1.25)
		var sat: Array = []
		for k in 5:
			var u := (k / 4.0 - 0.5) * 2.0
			var q := N[i] + yan * u * g
			q.y = D.A.y(q.x, q.z) + 0.025 + (0.035 if k == 1 or k == 3 else 0.0)
			sat.append([q, Vector2(u, t0 * N.size() * 0.5), Vector2(clampf(minf(t0, 1.0 - t0) * 4.0, 0.0, 1.0), 0.0)])
		kenar.append(sat)
	for i in N.size() - 1:
		for k in 4:
			for c: Array in [kenar[i][k], kenar[i + 1][k], kenar[i][k + 1], kenar[i][k + 1], kenar[i + 1][k], kenar[i + 1][k + 1]]:
				st.set_uv(c[1])
				st.set_uv2(c[2])
				st.set_normal(Vector3.UP)
				st.add_vertex(c[0])
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = _catlak_mal
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.add_child(_dudak(N, r))
	var isik := OmniLight3D.new()
	isik.light_specular = 0.08
	isik.light_color = Color(1.0, 0.38, 0.08)
	isik.light_energy = 2.2
	isik.omni_range = 5.0
	isik.position = N[N.size() / 2] + Vector3(0, 0.6, 0)
	m.add_child(isik)
	var duman := _parcacik(26, 4.5, Vector3(2.5, 0.05, 2.5), 0.9, Color(0.16, 0.13, 0.12, 0.22), Vector3(0.15, 0.7, 0.05), false)
	duman.position = N[N.size() / 2] + Vector3(0, 0.3, 0)
	var kivilcim := _parcacik(30, 2.0, Vector3(2.0, 0.05, 2.0), 0.02, Color(1.0, 0.5, 0.1), Vector3(0.1, 0.9, 0.0), true)
	kivilcim.position = N[N.size() / 2]
	_catlaklar.append([N, m, [duman, kivilcim]])
	if _catlaklar.size() > 4:
		var eski: Array = _catlaklar.pop_front()
		eski[1].queue_free()
		for d: Node in eski[2]:
			d.queue_free()

# yarığın iki yanında kabaran, kararmış kaya parçaları
func _dudak(N: PackedVector3Array, r: RandomNumberGenerator) -> MultiMeshInstance3D:
	var tas := SphereMesh.new()
	tas.radius = 0.5
	tas.height = 1.0
	tas.radial_segments = 5
	tas.rings = 2
	var mal := StandardMaterial3D.new()
	mal.albedo_color = Color(0.055, 0.04, 0.032)
	mal.roughness = 1.0
	tas.material = mal
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = tas
	mm.instance_count = N.size() * 4
	for i in mm.instance_count:
		var j := i / 4
		var d := N[mini(j + 1, N.size() - 1)] - N[maxi(j - 1, 0)]
		var yan := Vector3(-d.z, 0, d.x).normalized()
		var t0 := float(j) / (N.size() - 1)
		var gen := 0.08 + 0.48 * sin(t0 * PI)
		var q := N[j] + yan * (1.0 if i % 2 == 0 else -1.0) * gen * r.randf_range(0.65, 1.2) + d.normalized() * r.randf_range(-0.3, 0.3)
		var boy := r.randf_range(0.04, 0.17) * (0.45 + 0.55 * sin(t0 * PI))
		q.y = D.A.y(q.x, q.z) + boy * 0.08
		var b := Basis.from_euler(Vector3(r.randf_range(-0.4, 0.4), r.randf() * TAU, r.randf_range(-0.4, 0.4)))
		mm.set_instance_transform(i, Transform3D(b.scaled(Vector3(boy * r.randf_range(0.9, 1.8), boy * r.randf_range(0.35, 0.8), boy)), q))
	var k := MultiMeshInstance3D.new()
	k.multimesh = mm
	return k

func yanik() -> bool:
	for c: Array in _catlaklar:
		for q: Vector3 in c[0]:
			if Vector2(q.x - P.position.x, q.z - P.position.z).length() < 0.35 + 0.15 * P.olcek * P.en:
				return true
	return false

func guncel(dt: float) -> void:
	t += dt
	siddet = move_toward(siddet, hedef_siddet, dt * 0.03)
	RenderingServer.global_shader_parameter_set("kul", siddet)
	var k := P.kamera
	var m := k.global_position
	_kul.position = m + Vector3(-1.5, 2.0, 0.0) - k.global_basis.z * 6.0
	_kor.position = Vector3(P.position.x, D.A.y(P.position.x, P.position.z) + 0.8, P.position.z)
	_kul.amount_ratio = clampf(0.25 + siddet * 0.75, 0.0, 1.0)
	D.cevre.fog_density = _sis0 * (1.0 + siddet * 0.9)
	D.gunes.light_energy = _gunes0 * (1.0 - siddet * 0.35)
	D.gok_mal.set_shader_parameter("kor", siddet)
	_bekle -= dt
	if _bekle <= 0.0:
		_bekle = randf_range(9.0, 18.0) - siddet * 6.0
		if randf() < siddet * 0.6:
			patla()
		else:
			sars(0.25 + siddet * 0.6)
	if _sars > 0.0:
		_sars -= dt
		var g := _sars_guc * clampf(_sars, 0.0, 1.0) * 0.045
		k.h_offset = (sin(t * 37.0) + sin(t * 61.0) * 0.5) * g
		k.v_offset = (sin(t * 43.0 + 1.7) + sin(t * 71.0) * 0.5) * g
	else:
		k.h_offset = 0.0
		k.v_offset = 0.0

func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set("kul", 0.0)
