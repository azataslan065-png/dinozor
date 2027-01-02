class_name Canli
extends Node3D
# Modelli hayvan: yürür, zemine oturur, hareket ve ses oynatır

var A: Arazi
var B: Bitkiler
var govde: Node3D
var anim: AnimationPlayer
var ses: AudioStreamPlayer3D
var golge: Decal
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
var _eylem := ""
var _eylem_sure := 0.0
var _son_ses := {}
var _egim := Vector3.UP
var adim_ses: AudioStreamPlayer3D
var _adim := 0.0
static var _golge_doku: GradientTexture2D

const DONGU := ["Bekle", "Yuru", "Kos", "Ye", "Ic", "Dinlen"]

func kur(arazi: Arazi, bitki: Bitkiler, model: String, dizin: String, boy: float) -> void:
	A = arazi
	B = bitki
	ses_dizini = dizin
	govde = (load(model) as PackedScene).instantiate()
	add_child(govde)
	anim = govde.find_children("*", "AnimationPlayer", true, false)[0]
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
	ses = AudioStreamPlayer3D.new()
	ses.unit_size = 5.0
	ses.max_distance = 120.0
	ses.attenuation_filter_cutoff_hz = 6000.0
	add_child(ses)
	adim_ses = AudioStreamPlayer3D.new()
	adim_ses.unit_size = 2.0
	adim_ses.max_distance = 40.0
	add_child(adim_ses)
	if _golge_doku == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		g.colors = PackedColorArray([Color(0, 0, 0, 0.75), Color(0, 0, 0, 0.42), Color(0, 0, 0, 0.0)])
		_golge_doku = GradientTexture2D.new()
		_golge_doku.gradient = g
		_golge_doku.width = 128
		_golge_doku.height = 128
		_golge_doku.fill = GradientTexture2D.FILL_RADIAL
		_golge_doku.fill_from = Vector2(0.5, 0.5)
		_golge_doku.fill_to = Vector2(0.5, 0.0)
	golge = Decal.new()
	golge.texture_albedo = _golge_doku
	golge.upper_fade = 0.4
	golge.lower_fade = 0.4
	golge.cull_mask = 1
	add_child(golge)
	boyutla(boy)
	oynat("Bekle")

func boyutla(s: float) -> void:
	olcek = s
	govde.scale = Vector3.ONE * s
	golge.size = Vector3(0.85 * s * en, 0.7 * s * en + 0.1, 2.3 * s * en)
	golge.position.y = 0.05

func koy(x: float, z: float, a: float) -> void:
	position = Vector3(x, A.y(x, z), z)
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
	ses.pitch_scale = kalin * randf_range(0.95, 1.05)
	ses.play()

func gecilir(x: float, z: float) -> bool:
	if absf(x) > 505.0 or absf(z) > 505.0:
		return false
	if A.derinlik(x, z) > 0.55 * olcek * en + 0.08:
		return false
	return A.normal(x, z, 0.5).y > 0.68

func yurut(hedef_yon: float, v: float, dt: float, donus := 6.0) -> void:
	if olu:
		return
	if v > 0.01:
		yon = rotate_toward(yon, hedef_yon, donus * dt)
		v *= maxf(0.15, cos(angle_difference(yon, hedef_yon)))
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
	position.y = A.y(position.x, position.z)
	var n := A.normal(position.x, position.z, maxf(0.3, olcek * en))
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
	anim.play("Ol", 0.15)
	anim.speed_scale = 1.0
	seslen("olum")
