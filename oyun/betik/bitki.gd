class_name Bitkiler
extends Node3D
# Bitki ve kaya örtüsü. Döşeme döşeme, yoğunluk haritasından ve sabit tohumdan üretilir.

const KARO := 48.0
const IZ := 256

var A: Arazi
var turler: Array = []
var _karolar := {}      # "tur:i:j" -> {dugumler, yakin}
var _govde := {}        # Vector2i -> PackedVector3Array (x, z, yarıçap)
var _kuyruk: Array = []
var _merkez := Vector2(1e9, 1e9)
var bos_alanlar: Array = []   # Vector3(x, z, r): bitkisiz açıklıklar
var kalite := 1

func kur(arazi: Arazi, liste: Array, dizin: String) -> void:
	A = arazi
	var yaprak := ShaderMaterial.new()
	yaprak.shader = load("res://golge/yaprak.gdshader")
	yaprak.set_shader_parameter("atlas", load("res://doku/yaprak.png"))
	yaprak.set_shader_parameter("atlas_n", load("res://doku/yaprak_n.png"))
	var kabuk := ShaderMaterial.new()
	kabuk.shader = load("res://golge/kabuk.gdshader")
	kabuk.set_shader_parameter("renk", load("res://doku/kabuk_a.png"))
	kabuk.set_shader_parameter("nrm", load("res://doku/kabuk_n.png"))
	var sira := 0
	for t: Dictionary in liste:
		sira += 1
		var k := t.duplicate()
		k.tohum = sira * 7919
		var yog: String = k.get("yogunluk", k.ad)
		k.izgara = FileAccess.get_file_as_bytes(dizin + "y_%s.bin" % yog)
		var ag: Array = []   # [varyant][lod] -> Mesh
		if k.has("model"):
			var ton: Array = k.get("ton", [1, 1, 1])
			for ad: String in k.model:
				var s: Node = (load("res://model/%s.glb" % ad) as PackedScene).instantiate()
				for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
					var ms: Mesh = m.mesh
					for yuz in ms.get_surface_count():
						var mal := ms.surface_get_material(yuz) as BaseMaterial3D
						if mal:
							mal.albedo_color = Color(ton[0], ton[1], ton[2])
							mal.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
					ag.append([ms, ms])
				s.free()
		else:
			for c in int(k.n):
				var lod: Array = []
				for l in 2:
					var s: Node = (load("res://bitki/%s_%d_%d.glb" % [k.get("kaynak", k.ad), c, l]) as PackedScene).instantiate()
					var m: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]
					var ms: Mesh = m.mesh
					for yuz in ms.get_surface_count():
						var om := ms.surface_get_material(yuz)
						ms.surface_set_material(yuz, kabuk if om and om.resource_name.begins_with("kabuk") else yaprak)
					lod.append(ms)
					s.free()
				ag.append(lod)
		k.ag = ag
		turler.append(k)

func _menzil(t: Dictionary) -> float:
	return float(t.menzil) * [0.7, 1.0, 1.3][kalite]

func _uret(t: Dictionary, i: int, j: int) -> Array:
	# döşemedeki örnekler: [Transform3D, varyant]
	var r := RandomNumberGenerator.new()
	r.seed = hash(Vector3i(i, j, t.tohum))
	var adet := int(round(float(t.sik) * KARO * KARO / (float(t.hucre) * float(t.hucre))))
	var izgara: PackedByteArray = t.izgara
	var olc: Array = t.olcek
	var egik := float(t.get("egik", 0.0))
	var gom := float(t.get("gom", 0.0))
	var nv: int = t.ag.size()
	var L: Array = []
	for q in adet:
		var x := (i + r.randf()) * KARO
		var z := (j + r.randf()) * KARO
		var u := r.randf()
		var s := lerpf(olc[0], olc[1], r.randf())
		var a := r.randf() * TAU
		var v := r.randi() % nv
		var boy := 0.9 + r.randf() * 0.2
		var gi := int((x + 512.0) * 0.25)
		var gj := int((z + 512.0) * 0.25)
		if gi < 0 or gj < 0 or gi >= IZ or gj >= IZ:
			continue
		if u * 255.0 >= izgara[gj * IZ + gi]:
			continue
		var bos := false
		var kck: bool = t.ad in ["kucuk", "dokuntu", "ufak"]
		for b: Vector3 in bos_alanlar:
			var br := b.z * (0.42 if kck else 1.0)
			if (x - b.x) * (x - b.x) + (z - b.y) * (z - b.y) < br * br:
				bos = true
		if bos:
			continue
		var y := A.y(x, z)
		var su := A.su_y(x, z)
		var ad: String = t.ad
		if su > -40.0 and su - y > (0.14 if ad == "atkuyrugu" or ad == "neo" else -0.08):
			continue
		var b := Basis(Vector3.UP, a)
		if egik > 0.0:
			var n := Vector3.UP.lerp(A.normal(x, z), egik).normalized()
			b = Basis(Quaternion(Vector3.UP, n)) * b
		b = b * Basis.from_scale(Vector3(s, s * boy, s))
		L.append([Transform3D(b, Vector3(x, y - gom * s, z)), v])
	return L

func govdeler(x: float, z: float) -> PackedVector3Array:
	var h := Vector2i(floori(x / KARO), floori(z / KARO))
	if not _govde.has(h):
		var P := PackedVector3Array()
		for t: Dictionary in turler:
			if not t.has("govde"):
				continue
			for o: Array in _uret(t, h.x, h.y):
				var tr: Transform3D = o[0]
				var s := tr.basis.x.length()
				if s > 0.5:
					P.append(Vector3(tr.origin.x, tr.origin.z, float(t.govde) * s))
		_govde[h] = P
	return _govde[h]

func ortu(x: float, z: float) -> float:
	# 0..1: küçük bir hayvanı gizleyecek bitki sıklığı
	var gi := clampi(int((x + 512.0) * 0.25), 0, IZ - 1)
	var gj := clampi(int((z + 512.0) * 0.25), 0, IZ - 1)
	var o := 0.0
	for t: Dictionary in turler:
		if t.has("ortu"):
			o += float(t.ortu) * t.izgara[gj * IZ + gi] / 255.0
	return clampf(o * 1.5, 0.0, 1.0)

func guncel(k: Vector3, hepsi := false) -> void:
	var m := Vector2(k.x, k.z)
	if m.distance_to(_merkez) > 6.0:
		_merkez = m
		_planla()
	var son := Time.get_ticks_usec() + 3500
	while not _kuyruk.is_empty() and (hepsi or Time.get_ticks_usec() < son):
		_kur_karo(_kuyruk.pop_front())

func _planla() -> void:
	_kuyruk.clear()
	var gerek := {}
	for ti in turler.size():
		var t: Dictionary = turler[ti]
		var mx := _menzil(t)
		var i0 := floori((_merkez.x - mx) / KARO)
		var i1 := floori((_merkez.x + mx) / KARO)
		var j0 := floori((_merkez.y - mx) / KARO)
		var j1 := floori((_merkez.y + mx) / KARO)
		for i in range(i0, i1 + 1):
			for j in range(j0, j1 + 1):
				var c := Vector2((i + 0.5) * KARO, (j + 0.5) * KARO)
				var dx := maxf(absf(_merkez.x - c.x) - KARO * 0.5, 0.0)
				var dz := maxf(absf(_merkez.y - c.y) - KARO * 0.5, 0.0)
				var u := sqrt(dx * dx + dz * dz)
				if u > mx:
					continue
				var yakin: bool = u < float(t.yakin) * [0.55, 1.0, 1.25][kalite] - 10.0
				var ad := Vector3i(ti, i, j)
				gerek[ad] = true
				if not _karolar.has(ad) or _karolar[ad].yakin != yakin:
					_kuyruk.append([ad, yakin, u])
	_kuyruk.sort_custom(func(a: Array, b: Array) -> bool: return a[2] < b[2])
	for ad: Vector3i in _karolar.keys():
		if not gerek.has(ad):
			for d: Node in _karolar[ad].dugumler:
				d.queue_free()
			_karolar.erase(ad)

func _kur_karo(is_: Array) -> void:
	var ad: Vector3i = is_[0]
	var yakin: bool = is_[1]
	var t: Dictionary = turler[ad.x]
	if _karolar.has(ad):
		for d: Node in _karolar[ad].dugumler:
			d.queue_free()
	var L := _uret(t, ad.y, ad.z)
	var dugumler: Array = []
	var nv: int = t.ag.size()
	var kova: Array = []
	for v in nv:
		kova.append([])
	# uzak döşemede tek çeşit: çizim çağrısı azalır
	var tek := posmod(ad.y * 7 + ad.z * 13, nv)
	for o: Array in L:
		kova[o[1] if yakin else tek].append(o[0])
	for v in nv:
		var K: Array = kova[v]
		if K.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = t.ag[v][0 if yakin else 1]
		mm.instance_count = K.size()
		for n in K.size():
			mm.set_instance_transform(n, K[n])
		var d := MultiMeshInstance3D.new()
		d.multimesh = mm
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if (yakin and t.get("golge", false)) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(d)
		dugumler.append(d)
	_karolar[ad] = {"dugumler": dugumler, "yakin": yakin}
