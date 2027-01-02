class_name Canli
extends Node3D
# Modelli hayvan: yürür, zemine oturur, hareket ve ses oynatır

var A: Arazi
var B: Bitkiler
var govde: Node3D
var anim: AnimationPlayer
var ses: AudioStreamPlayer3D
var golge: MeshInstance3D
var olcek := 1.0
var en := 1.0          # türün boy çarpanı (2,85 m = 1)
var yon := 0.0
var hiz := 0.0
var yur_hizi := 1.3
var kos_hizi := 7.0
var ses_dizini := ""
var can := 100.0
var olu := false
var yaricap := 0.4      # ölçek 1 için
var ses_kalin := 1.0
var ucar := false       # pterozor: uçar, yerde kanatlarını katlar
var yukseklik := 0.0    # zeminden yükseklik
var yatis := 0.0
var egilme := 0.0
var _iskelet: Skeleton3D
var _katli := false

# kanat kemikleri: dinlenme yönleri model eksenlerinde, katlı duruş için hedef yönler
const KATLI := [
	["Gogus", "Boyun1", Vector3(0, 0.0056, 0.067), Vector3(0, 0.0056, 0.067)],
	["Boyun1", "Boyun2", Vector3(0, 0.0078, 0.03), Vector3(0, 0.75, 0.66)],
	["Boyun2", "Bas", Vector3(0, 0.0054, 0.018), Vector3(0, 0.5, 0.85)],
	["Bas", "", Vector3(0, 0, 1), Vector3(0, -0.12, 1)],
	["SolKol", "SolOnkol", Vector3(0.056, -0.004, -0.032), Vector3(0.45, -0.55, -0.6)],
	["SolOnkol", "SolEl", Vector3(0.07, -0.002, 0.048), Vector3(0.12, -0.74, 0.66)],
	["SolEl", "SolPar1", Vector3(0.1, -0.002, -0.008), Vector3(0.28, 0.06, -0.96)],
	["SolPar1", "SolPar2", Vector3(0.1, -0.001, -0.035), Vector3(0.05, 0.22, -0.97)],
	["SolPar2", "", Vector3(0.14, -0.001, -0.05), Vector3(-0.06, 0.12, -0.99)],
	["SolUyluk", "SolBaldir", Vector3(0.018, -0.008, -0.04), Vector3(0.4, -0.75, -0.35)],
	["SolBaldir", "", Vector3(0.005, -0.005, -0.05), Vector3(0.05, -0.93, 0.36)]]

func kanat(acik: bool) -> void:
	if _iskelet == null or _katli == (not acik):
		return
	_katli = not acik
	if acik:
		_iskelet.reset_bone_poses()
		anim.play("Kos")
		return
	anim.stop()
	_iskelet.reset_bone_poses()
	var G := {}   # kemik adı -> model eksenlerinde toplam dönüş
	for s: String in ["", "Sag"]:
		for k: Array in KATLI:
			var ad: String = k[0]
			var a: Vector3 = k[2]
			var b: Vector3 = k[3]
			if s == "Sag":
				if not ad.begins_with("Sol"):
					continue
				ad = ad.replace("Sol", "Sag")
				a.x = -a.x
				b.x = -b.x
			var i := _iskelet.find_bone(ad)
			if i < 0:
				continue
			var ust := _iskelet.get_bone_parent(i)
			var uq: Quaternion = G.get(_iskelet.get_bone_name(ust), Quaternion.IDENTITY) if ust >= 0 else Quaternion.IDENTITY
			var q := Quaternion(a.normalized(), b.normalized())
			G[ad] = q
			_iskelet.set_bone_pose_rotation(i, uq.inverse() * q)
var _eylem := ""
var _eylem_sure := 0.0
var _son_ses := {}
var _egim := Vector3.UP
var adim_ses: AudioStreamPlayer3D
var _adim := 0.0

const DONGU := ["Bekle", "Yuru", "Kos", "Ye", "Ic", "Dinlen"]

func kur(arazi: Arazi, bitki: Bitkiler, model: String, dizin: String, boy: float) -> void:
	A = arazi
	B = bitki
	ses_dizini = dizin
	govde = (load(model) as PackedScene).instantiate()
	add_child(govde)
	anim = govde.find_children("*", "AnimationPlayer", true, false)[0]
	if ucar:
		_iskelet = govde.find_children("*", "Skeleton3D", true, false)[0]
	for ad in anim.get_animation_list():
		anim.get_animation(ad).loop_mode = Animation.LOOP_LINEAR if ad in DONGU else Animation.LOOP_NONE
	for m: MeshInstance3D in govde.find_children("*", "MeshInstance3D", true, false):
		m.extra_cull_margin = 2.0
		for yuz in m.mesh.get_surface_count():
			var mal := m.mesh.surface_get_material(yuz) as BaseMaterial3D
			if mal:
				mal.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				mal.ao_enabled = false  # modelin ORM kırmızısı örtme değil: açıkken hayvan simsiyah görünüyor
				mal.rim_enabled = true
				mal.rim = 0.18
				mal.rim_tint = 0.6
				# merceğin dibine giren gövde ekranı kapatmasın
				mal.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
				mal.distance_fade_min_distance = 0.22
				mal.distance_fade_max_distance = 0.7
				if ucar:
					# ince kanat zarı: arkadan ışık geçirir, simsiyah kalmaz
					mal.cull_mode = BaseMaterial3D.CULL_DISABLED
					mal.backlight_enabled = true
					mal.backlight = Color(0.55, 0.3, 0.16)
	ses = AudioStreamPlayer3D.new()
	ses.unit_size = 5.0
	ses.max_distance = 120.0
	ses.attenuation_filter_cutoff_hz = 6000.0
	add_child(ses)
	adim_ses = AudioStreamPlayer3D.new()
	adim_ses.unit_size = 2.0
	adim_ses.max_distance = 40.0
	add_child(adim_ses)
	golge = MeshInstance3D.new()
	var duzlem := PlaneMesh.new()
	duzlem.size = Vector2.ONE
	duzlem.subdivide_width = 5
	duzlem.subdivide_depth = 9
	golge.mesh = duzlem
	golge.material_override = A.golge_mal
	golge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	golge.extra_cull_margin = 8.0
	add_child(golge)
	boyutla(boy)
	if ucar:
		kanat(false)
	else:
		oynat("Bekle")

func boyutla(s: float) -> void:
	olcek = s
	govde.scale = Vector3.ONE * s
	golge.scale = Vector3(0.85 * s * en, 1.0, 2.3 * s * en)

func koy(x: float, z: float, a: float) -> void:
	position = Vector3(x, A.y(x, z), z)
	yukseklik = 0.0
	yon = a
	rotation.y = a

func oynat(ad: String, hizi := 1.0) -> void:
	if not anim.has_animation(ad):
		return
	if anim.current_animation != ad:
		anim.play(ad, 0.22)
	anim.speed_scale = hizi

func eylem(ad: String, sure := -1.0, hizi := 1.0) -> void:
	# tek seferlik hareket: bitene kadar yürüme hareketini ezer
	if not anim.has_animation(ad):
		if ucar:
			_eylem = ad
			_eylem_sure = sure if sure > 0.0 else 0.6
		return
	_eylem = ad
	_eylem_sure = sure if sure > 0.0 else anim.get_animation(ad).length / hizi
	anim.play(ad, 0.15)
	anim.speed_scale = hizi

func mesgul() -> bool:
	return _eylem != ""

func seslen(davranis: String, kalin := 1.0) -> void:
	var n := 1 + randi() % 3
	if _son_ses.get(davranis, 0) == n:
		n = 1 + n % 3
	_son_ses[davranis] = n
	var yol := "%s%s_%d.ogg" % [ses_dizini, davranis, n]
	if not ResourceLoader.exists(yol):
		return
	ses.stream = load(yol)
	ses.pitch_scale = kalin * ses_kalin * randf_range(0.95, 1.05)
	ses.play()

var yuzer := false          # derin suda yüzebilir (oyuncu)
var yuzuyor := false
var egim_sinir := 0.68      # çıkılabilen en dik yamaç (normalin y'si)

var _halka: Array[MeshInstance3D] = []

func _halkalar() -> void:
	# yüzerken gövdenin çevresine yayılan su halkaları
	if not yuzer:
		return
	if _halka.is_empty():
		if not yuzuyor:
			return
		var ag := TorusMesh.new()
		ag.inner_radius = 0.955
		ag.outer_radius = 1.0
		ag.rings = 40
		ag.ring_segments = 3
		for i in 2:
			var m := StandardMaterial3D.new()
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color = Color(0.9, 0.85, 0.75, 0.0)
			m.roughness = 0.1
			var h := MeshInstance3D.new()
			h.mesh = ag
			h.material_override = m
			h.top_level = true
			h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(h)
			_halka.append(h)
	var t := Time.get_ticks_msec() * 0.001
	var su := A.su_y(position.x, position.z)
	for i in _halka.size():
		var f := fposmod(t * 0.55 + i / 2.0, 1.0)
		var h := _halka[i]
		h.visible = yuzuyor
		var r := (0.18 + f * 0.75) * maxf(0.35, olcek * en)
		h.global_transform = Transform3D(Basis(Vector3.UP, yon) * Basis.from_scale(Vector3(r * 0.72, 0.05, r * 1.25)), Vector3(position.x, su + 0.012, position.z))
		(h.material_override as StandardMaterial3D).albedo_color.a = 0.11 * (1.0 - f) * smoothstep(0.0, 0.15, f)

func _batma() -> float:
	return 0.55 * olcek * en + 0.08

func gecilir(x: float, z: float) -> bool:
	if absf(x) > 505.0 or absf(z) > 505.0:
		return false
	if A.derinlik(x, z) > _batma():
		return yuzer
	return A.normal(x, z, 0.5).y > egim_sinir

func yurut(hedef_yon: float, v: float, dt: float, donus := 6.0) -> void:
	if olu:
		return
	if v > 0.01:
		yon = rotate_toward(yon, hedef_yon, donus * dt)
		v *= maxf(0.15, cos(angle_difference(yon, hedef_yon)))
	if yuzer:
		if A.derinlik(position.x, position.z) > _batma():
			v *= 0.55
		elif v > 0.01:
			v *= clampf(remap(A.normal(position.x, position.z, 0.5).y, 0.45, 0.75, 0.5, 1.0), 0.5, 1.0)
	hiz = move_toward(hiz, v, dt * (10.0 + 10.0 * olcek))
	if hiz > 0.01:
		var d := Vector2(sin(yon), cos(yon)) * hiz * dt
		var nx := position.x + d.x
		var nz := position.z + d.y
		if A.derinlik(nx, nz) > 0.05:
			nx = position.x + d.x * 0.6
			nz = position.z + d.y * 0.6
		if gecilir(nx, nz):
			position.x = nx
			position.z = nz
		elif gecilir(nx, position.z):
			position.x = nx
			hiz *= 0.9
		elif gecilir(position.x, nz):
			position.z = nz
			hiz *= 0.9
		else:
			hiz = 0.0
	# ağaç ve kayaların içinden geçilmez
	var r := yaricap * olcek * en
	for g in B.govdeler(position.x, position.z):
		var f := Vector2(position.x - g.x, position.z - g.y)
		var u := f.length()
		if u < g.z + r and u > 0.001:
			f *= (g.z + r - u) / u
			position.x += f.x
			position.z += f.y

func _process(dt: float) -> void:
	if A == null:
		return
	if ucar:
		_ucan_durus(dt)
		return
	position.y = A.y(position.x, position.z)
	var n := A.normal(position.x, position.z, maxf(0.3, olcek * en))
	yuzuyor = yuzer and A.derinlik(position.x, position.z) > _batma()
	if yuzuyor:
		# gövde suya gömülür, baş üstte kalır; dipteki eğim etkilemez
		position.y = A.su_y(position.x, position.z) - maxf(_batma(), 0.7 * olcek * en) + sin(Time.get_ticks_msec() * 0.004) * 0.015 * olcek
		n = Vector3.UP
	_halkalar()
	_egim = _egim.lerp(Vector3.UP.lerp(n, 0.6).normalized(), minf(1.0, dt * 8.0)).normalized()
	basis = Basis(Quaternion(Vector3.UP, _egim)) * Basis(Vector3.UP, yon)
	if olu:
		return
	if _eylem != "":
		_eylem_sure -= dt
		if _eylem_sure <= 0.0:
			_eylem = ""
		else:
			return
	if hiz < 0.06:
		oynat("Bekle")
		return
	var s := maxf(olcek, 0.08)
	var kosuyor := hiz > yur_hizi * sqrt(s) * 2.2
	if kosuyor:
		oynat("Kos", clampf(hiz / (kos_hizi * 0.8 * sqrt(s)), 0.6, 1.8))
	else:
		oynat("Yuru", clampf(hiz / (yur_hizi * sqrt(s)), 0.5, 2.6))
	_adim += dt * anim.speed_scale * (2.0 / maxf(0.25, anim.current_animation_length))
	if _adim >= 1.0:
		_adim -= 1.0
		if yuzuyor:
			return
		adim_ses.stream = load("res://ses/ortam/ayak%d.ogg" % (randi() % 4))
		adim_ses.pitch_scale = clampf(1.5 - olcek * en * 0.7, 0.55, 1.7) * randf_range(0.9, 1.1)
		adim_ses.volume_db = linear_to_db(clampf(olcek * en, 0.15, 1.6) * (0.9 if kosuyor else 0.5))
		adim_ses.play()

func ol() -> void:
	if olu:
		return
	olu = true
	hiz = 0.0
	_eylem = ""
	if anim.has_animation("Ol"):
		anim.play("Ol", 0.15)
		anim.speed_scale = 1.0
	else:
		yukseklik = 0.0
		kanat(false)
	seslen("olum")

func _ucan_durus(dt: float) -> void:
	var havada := yukseklik > 0.04
	var zemin := A.y(position.x, position.z)
	if havada:
		position.y = maxf(zemin, A.su_y(position.x, position.z)) + yukseklik
		basis = Basis(Vector3.UP, yon) * Basis(Vector3.RIGHT, egilme) * Basis(Vector3.BACK, yatis)
	else:
		position.y = zemin + 0.088 * olcek
		var sallan := sin(_adim * TAU) * 0.07 if hiz > 0.05 else 0.0
		basis = Basis(Vector3.UP, yon) * Basis(Vector3.BACK, sallan + (1.35 if olu else 0.0))
		_adim = fmod(_adim + dt * hiz * 3.5 / maxf(olcek, 0.3), 1.0)
	if not olu:
		kanat(havada)
	if _eylem != "":
		_eylem_sure -= dt
		if _eylem_sure <= 0.0:
			_eylem = ""
