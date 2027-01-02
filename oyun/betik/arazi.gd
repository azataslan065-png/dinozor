class_name Arazi
extends Node3D
# 1 x 1 km arazi: yükseklik haritası + uzaklığa göre ayrıntılanan parçalar

const N := 1024
const PARCA := 64
const ADET := 16
const BAS := -511.5

var h := PackedFloat32Array()
var su := PackedFloat32Array()
var nehir: Array = []
var gol: Array = []
var mal: ShaderMaterial
var golge_mal: ShaderMaterial   # hayvanların temas gölgesi (araziye oturur)
var _agler: Array[ArrayMesh] = []
var _parcalar: Array[MeshInstance3D] = []
var _lod := PackedInt32Array()
var _son := Vector3(1e9, 0, 0)

func kur(dizin: String, olcekler: Array) -> void:
	h = _oku16(dizin + "yukseklik.bin")
	su = _oku16(dizin + "su.bin")
	var b := Oyun.oku(dizin + "bilgi.json")
	nehir = b.nehir
	gol = b.gol
	var ht := ImageTexture.create_from_image(Image.create_from_data(N, N, false, Image.FORMAT_RF, h.to_byte_array()))
	var st := ImageTexture.create_from_image(Image.create_from_data(N, N, false, Image.FORMAT_RF, su.to_byte_array()))
	mal = ShaderMaterial.new()
	mal.shader = load("res://golge/arazi.gdshader")
	mal.set_shader_parameter("yuk", ht)
	mal.set_shader_parameter("suy", st)
	mal.set_shader_parameter("kontrol", load(dizin + "kontrol.png"))
	mal.set_shader_parameter("renkler", load("res://doku/zemin_renk.png"))
	mal.set_shader_parameter("normaller", load("res://doku/zemin_normal.png"))
	mal.set_shader_parameter("olcek", PackedFloat32Array(olcekler))
	golge_mal = ShaderMaterial.new()
	golge_mal.shader = load("res://golge/temas.gdshader")
	golge_mal.set_shader_parameter("yuk", ht)
	golge_mal.render_priority = -2
	mal.set_shader_parameter("egimler", _egim_dokusu())
	var nt := NoiseTexture2D.new()
	nt.seamless = true
	nt.width = 512
	nt.height = 512
	var g := FastNoiseLite.new()
	g.frequency = 0.012
	g.fractal_octaves = 4
	nt.noise = g
	mal.set_shader_parameter("gurultu", nt)
	for adim in [1, 2, 4, 8]:
		_agler.append(_izgara(adim))
	for cz in ADET:
		for cx in ADET:
			var m := MeshInstance3D.new()
			m.mesh = _agler[3]
			m.material_override = mal
			m.position = Vector3(BAS + cx * PARCA, 0, BAS + cz * PARCA)
			m.custom_aabb = AABB(Vector3(0, -10, 0), Vector3(PARCA, 90, PARCA))
			add_child(m)
			_parcalar.append(m)
			_lod.append(3)

# zemin normalleri doku olarak: doğrusal süzülür, dik yamaçta 1 m'lik kare basamaklar görünmez
func _egim_dokusu() -> ImageTexture:
	var b := PackedByteArray()
	b.resize(N * N * 3)
	for j in N:
		var ust := maxi(j - 1, 0) * N
		var alt := mini(j + 1, N - 1) * N
		var sira := j * N
		for i in N:
			var x := h[sira + maxi(i - 1, 0)] - h[sira + mini(i + 1, N - 1)]
			var z := h[ust + i] - h[alt + i]
			var u := 1.0 / sqrt(x * x + z * z + 4.0)
			var o := (sira + i) * 3
			b[o] = int(x * u * 127.5 + 128.0)
			b[o + 1] = int(2.0 * u * 127.5 + 128.0)
			b[o + 2] = int(z * u * 127.5 + 128.0)
	var im := Image.create_from_data(N, N, false, Image.FORMAT_RGB8, b)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

func _izgara(adim: int) -> ArrayMesh:
	var n := PARCA / adim
	var v := PackedVector3Array()
	var i := PackedInt32Array()
	for z in n + 1:
		for x in n + 1:
			v.append(Vector3(x * adim, 0, z * adim))
	for z in n:
		for x in n:
			var a := z * (n + 1) + x
			i.append_array([a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1])
	# kenar etekleri: farklı ayrıntı düzeyleri arasında çatlak kalmasın
	var kenar: Array = []
	for x in n:
		kenar.append([x, x + 1])
		kenar.append([n * (n + 1) + x + 1, n * (n + 1) + x])
		kenar.append([(x + 1) * (n + 1), x * (n + 1)])
		kenar.append([x * (n + 1) + n, (x + 1) * (n + 1) + n])
	for k in kenar:
		var a: int = k[0]
		var b: int = k[1]
		var o := v.size()
		v.append(v[a] + Vector3(0, -1, 0))
		v.append(v[b] + Vector3(0, -1, 0))
		i.append_array([a, o, b, b, o, o + 1])
	var d := []
	d.resize(Mesh.ARRAY_MAX)
	d[Mesh.ARRAY_VERTEX] = v
	d[Mesh.ARRAY_INDEX] = i
	var ag := ArrayMesh.new()
	ag.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d)
	return ag

func guncel(k: Vector3) -> void:
	if k.distance_squared_to(_son) < 64.0:
		return
	_son = k
	for i in _parcalar.size():
		var m := _parcalar[i]
		var dx := maxf(maxf(m.position.x - k.x, k.x - m.position.x - PARCA), 0.0)
		var dz := maxf(maxf(m.position.z - k.z, k.z - m.position.z - PARCA), 0.0)
		var u := sqrt(dx * dx + dz * dz)
		var l := 0 if u < 48.0 else (1 if u < 130.0 else (2 if u < 280.0 else 3))
		if l != _lod[i]:
			_lod[i] = l
			m.mesh = _agler[l]

func _ornek(a: PackedFloat32Array, x: float, z: float) -> float:
	var u := clampf(x - BAS, 0.0, N - 1.001)
	var v := clampf(z - BAS, 0.0, N - 1.001)
	var i := int(u)
	var j := int(v)
	var f := u - i
	var g := v - j
	var o := j * N + i
	# ağdaki üçgenle aynı ara değer: ayaklar yere tam bassın
	if f + g <= 1.0:
		return a[o] + (a[o + 1] - a[o]) * f + (a[o + N] - a[o]) * g
	return a[o + N + 1] + (a[o + N] - a[o + N + 1]) * (1.0 - f) + (a[o + 1] - a[o + N + 1]) * (1.0 - g)

var yuva_p := Vector2(INF, INF)
var yuva_k := 1.0

func y(x: float, z: float) -> float:
	return _zemin_y(x, z) + _tumsek(x, z)

func _tumsek(x: float, z: float) -> float:
	# yuva halkasının yüksekliği: hayvanlar toprağın içine gömülmesin
	var t := (Vector2(x, z).distance_to(yuva_p) / yuva_k - 0.38) / 0.85
	if t <= 0.0 or t >= 1.0:
		return 0.0
	return pow(maxf(sin(clampf(t * 1.15, 0.0, 1.0) * PI), 0.0), 1.3) * 0.15 * yuva_k

func _zemin_y(x: float, z: float) -> float:
	return _ornek(h, x, z)

func su_y(x: float, z: float) -> float:
	var i := clampi(int(x - BAS + 0.5), 0, N - 1)
	var j := clampi(int(z - BAS + 0.5), 0, N - 1)
	return su[j * N + i]

func derinlik(x: float, z: float) -> float:
	return su_y(x, z) - y(x, z)

func normal(x: float, z: float, e := 0.6) -> Vector3:
	return Vector3(y(x - e, z) - y(x + e, z), 2.0 * e, y(x, z - e) - y(x, z + e)).normalized()

# 1024 sütunlu harita: satır içi fark kodlu int16, 1/64 m
static func _oku16(yol: String) -> PackedFloat32Array:
	var b := FileAccess.get_file_as_bytes(yol)
	var n := b.size() / 2
	var c := PackedFloat32Array()
	c.resize(n)
	var t := 0
	for i in n:
		if i % 1024 == 0:
			t = 0
		t += b.decode_s16(i * 2)
		c[i] = t / 64.0
	return c
