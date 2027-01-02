class_name Uzay
extends CanvasLayer
# Yok oluşun uzaydan görünen bölümleri. Her şey dönem verisindeki "uzay" kaydından gelir;
# görüntü yalnız zamana (an) bağlıdır, böylece her an tek başına denenebilir.

signal bitti

var veri: Dictionary
var bolum: Dictionary
var t := 0.0
var _mal: ShaderMaterial
var _hale: ShaderMaterial
var _kam: Camera3D
var _yazi: Label
var _alt: Label
var _gec: Label
var _perde: ColorRect
var _sesler: Array = []
var _calinan := 0
var _bitiyor := false

static func var_mi(ad: String) -> bool:
	return Oyun.donem.get("uzay", {}).get("bolumler", {}).has(ad)

# Oyunu dondurur, bölümü oynatır, bitince sürdürür.
static func oynat(kok: Node, ad: String, sonra := Callable()) -> Uzay:
	if not var_mi(ad):
		if sonra.is_valid():
			sonra.call()
		return null
	var u := Uzay.new()
	u.veri = Oyun.donem.uzay
	u.bolum = u.veri.bolumler[ad]
	kok.add_child(u)
	kok.get_tree().paused = true
	u.bitti.connect(func() -> void:
		u.get_tree().paused = false
		if sonra.is_valid():
			sonra.call())
	return u

func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("uzay")
	get_viewport().disable_3d = true
	var kap := SubViewportContainer.new()
	kap.set_anchors_preset(Control.PRESET_FULL_RECT)
	kap.stretch = true
	kap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(kap)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_2X
	kap.add_child(vp)
	var ortam := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color.BLACK
	e.glow_enabled = true
	e.glow_intensity = 0.65
	e.glow_bloom = 0.04
	e.glow_hdr_threshold = 1.0
	ortam.environment = e
	vp.add_child(ortam)
	_mal = _malzeme("res://golge/kure.gdshader")
	_mal.set_shader_parameter("doku", load(veri.doku))
	_mal.set_shader_parameter("yarik", load(veri.yarik))
	_mal.set_shader_parameter("odak", Vector2(veri.odak[0], veri.odak[1]))
	_hale = _malzeme("res://golge/hale.gdshader")
	_kure(vp, 1.0, _mal, 160)
	_kure(vp, 1.12, _hale, 96)
	_kure(vp, 60.0, _malzeme("res://golge/yildiz.gdshader"), 24)
	_kam = Camera3D.new()
	_kam.fov = 32.0
	_kam.near = 0.05
	_kam.far = 200.0
	vp.add_child(_kam)
	# yazıların altı koyulaşır: gezegen parlakken de okunur
	var gr := Gradient.new()
	gr.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.82)])
	var gd := GradientTexture2D.new()
	gd.gradient = gr
	gd.fill_from = Vector2(0, 0)
	gd.fill_to = Vector2(0, 1)
	var serit := TextureRect.new()
	serit.texture = gd
	serit.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	serit.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	serit.offset_top = -230
	serit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(serit)
	_yazi = _etiket(28, 150, 56)
	_alt = _etiket(17, 46, 18)
	_alt.modulate = Color(0.9, 0.75, 0.5, 0.9)
	_alt.text = veri.etiket
	_gec = _etiket(22, 0, 0)
	_gec.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_gec.offset_left = -130
	_gec.offset_right = -26
	_gec.offset_top = 22
	_gec.offset_bottom = 60
	_gec.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_gec.text = "Geç  ›"
	_perde = ColorRect.new()
	_perde.color = Color.BLACK
	_perde.set_anchors_preset(Control.PRESET_FULL_RECT)
	_perde.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_perde)
	for s: Array in bolum.get("sesler", []):
		var p := AudioStreamPlayer.new()
		p.stream = load(s[1])
		p.volume_db = s[2]
		add_child(p)
		_sesler.append([s[0], p])
	if bolum.has("muzik"):
		Muzik.cal(bolum.muzik, 1.5)
	an(0.0)

func _malzeme(yol: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(yol)
	return m

func _kure(ust: Node, r: float, m: Material, dilim: int) -> void:
	var k := SphereMesh.new()
	k.radius = r
	k.height = r * 2.0
	k.radial_segments = dilim
	k.rings = dilim / 2
	k.material = m
	var d := MeshInstance3D.new()
	d.mesh = k
	ust.add_child(d)

func _etiket(boy: int, alttan: int, yukseklik: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", boy)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	l.offset_left = 150
	l.offset_right = -150
	l.offset_top = -alttan
	l.offset_bottom = -alttan + yukseklik
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	add_child(l)
	return l

# [baş, son] aralığını bölüm boyunca yumuşak geçişle okur
func _ara(ad: String, o: float, yoksa := 0.0) -> float:
	if not bolum.has(ad):
		return yoksa
	var d: Array = bolum[ad]
	var a := float(d[2]) if d.size() > 2 else 0.0
	var b := float(d[3]) if d.size() > 3 else 1.0
	return lerpf(d[0], d[1], smoothstep(a, b, o))

func an(zaman: float) -> void:
	t = zaman
	var sure := float(bolum.sure)
	var o := clampf(t / sure, 0.0, 1.0)
	# kamera anahtarları: [oran, boylam, enlem, uzaklık]
	var K: Array = bolum.kamera
	var i := 0
	while i < K.size() - 2 and o > K[i + 1][0]:
		i += 1
	var a: Array = K[i]
	var b: Array = K[i + 1]
	var f := smoothstep(a[0], b[0], o)
	var boylam := deg_to_rad(lerpf(a[1], b[1], f))
	var enlem := deg_to_rad(lerpf(a[2], b[2], f))
	var yon := Vector3(cos(enlem) * cos(boylam), sin(enlem), -cos(enlem) * sin(boylam))
	var boyut: Vector2 = get_viewport().get_visible_rect().size
	var uzak: float = lerpf(a[3], b[3], f) * maxf(1.0, 1.5 * boyut.y / maxf(boyut.x, 1.0))
	_kam.position = yon * uzak
	_kam.look_at(Vector3.ZERO)
	_kam.v_offset = -0.07
	# güneş kameranın sağ üstünde: solda gece çizgisi görünür
	var gunes := (yon + _kam.global_basis.x * 1.25 + Vector3.UP * 0.35).normalized()
	for m: ShaderMaterial in [_mal, _hale]:
		m.set_shader_parameter("gunes", gunes)
		m.set_shader_parameter("sari", _ara("sari", o))
	_mal.set_shader_parameter("acilma", _ara("yarik", o))
	_mal.set_shader_parameter("kul", _ara("kul", o))
	_mal.set_shader_parameter("sure", t + float(bolum.get("ofset", 0.0)))
	var metin := ""
	var alfa := 0.0
	for y: Array in bolum.yazilar:
		if t >= y[0] and t < y[1]:
			metin = y[2]
			alfa = minf(minf((t - y[0]) / 0.6, (y[1] - t) / 0.6), 1.0)
	_yazi.text = metin
	_yazi.modulate.a = alfa
	_perde.color.a = 1.0 - minf(minf(t / 1.4, (sure - t) / 1.1), 1.0)
	_gec.modulate.a = 0.7 if t > 1.5 else 0.0

func _process(dt: float) -> void:
	if _bitiyor:
		return
	an(t + minf(dt, 0.1))
	while _calinan < _sesler.size() and t >= _sesler[_calinan][0]:
		_sesler[_calinan][1].play()
		_calinan += 1
	if t >= float(bolum.sure):
		atla()

func atla() -> void:
	if _bitiyor:
		return
	_bitiyor = true
	get_viewport().disable_3d = false
	remove_from_group("uzay")
	bitti.emit()
	queue_free()

func _input(e: InputEvent) -> void:
	# sahne sırasında oyun düğmeleri çalışmaz; yalnız "Geç" dinlenir
	var p := Vector2(-1, -1)
	if e is InputEventScreenTouch and e.pressed:
		p = e.position
	elif e is InputEventMouseButton and e.pressed:
		p = e.position
	if p.x >= 0.0 and t > 1.5 and _gec.get_global_rect().grow(30).has_point(p):
		atla()
	if e is InputEventKey and e.pressed and e.physical_keycode == KEY_ESCAPE and t > 1.5:
		atla()
	get_viewport().set_input_as_handled()

func _exit_tree() -> void:
	get_viewport().disable_3d = false
