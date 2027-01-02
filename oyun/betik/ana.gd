extends Node
# Menü ve oyun arasında geçiş; oyun döngüsü

var oyun: Node
var D: Dunya
var P: Oyuncu
var H: Hikaye
var hud: Hud
var menu: Menu
var son_mal: ShaderMaterial
var _onceki := Basis()
var _yukleniyor := false
var deneme: Node

func _ready() -> void:
	get_tree().quit_on_go_back = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--deneme="):
			deneme = (load(a.substr(9)) as GDScript).new()
			deneme.set("ana", self)
			add_child(deneme)
			return
	menuye()

func menuye() -> void:
	get_tree().paused = false
	if oyun:
		oyun.queue_free()
		oyun = null
		D = null
		H = null
	if menu:
		menu.queue_free()
	menu = Menu.new()
	menu.basla.connect(basla)
	add_child(menu)
	Muzik.cal("menu", 1.5)

func basla(devam: bool) -> void:
	if _yukleniyor:
		return
	_yukleniyor = true
	var kayit: Dictionary = Oyun.oku(Oyun.KAYIT) if devam else {}
	if devam:
		Oyun.tur_id = kayit.get("tur", Oyun.tur_id)
		Oyun.donem_id = kayit.get("donem", Oyun.donem_id)
		Oyun.tek_hayat = kayit.get("tek", false)
	Oyun.devam = kayit
	Oyun.yukle()
	if menu:
		menu.yukleniyor()
		await get_tree().process_frame
		await get_tree().process_frame
	Muzik.cal("", 1.5)
	kur(kayit)
	if menu:
		menu.queue_free()
		menu = null
	_yukleniyor = false

func kur(kayit: Dictionary) -> void:
	if oyun:
		oyun.free()
	oyun = Node.new()
	oyun.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(oyun)
	D = Dunya.new()
	oyun.add_child(D)
	D.kur(Oyun.donem)
	P = Oyuncu.new()
	D.add_child(P)
	var t := Oyun.tur
	P.en = float(t.en)
	P.ucar = t.ucar
	P.ses_kalin = 1.5 if t.ucar else 1.0
	P.kur(D.A, D.B, t.model, t.ses, float(t.olcek.yavru))
	P.yur_hizi = float(t.yuru)
	P.kos_hizi = float(t.kos)
	P.set_process(true)
	P.kamera_kur()
	var k := CanvasLayer.new()
	k.layer = 1
	oyun.add_child(k)
	var kutu := ColorRect.new()
	kutu.set_anchors_preset(Control.PRESET_FULL_RECT)
	kutu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	son_mal = ShaderMaterial.new()
	son_mal.shader = load("res://golge/son.gdshader")
	kutu.material = son_mal
	k.add_child(kutu)
	hud = Hud.new()
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
	hud.oyuncu = P
	oyun.add_child(hud)
	H = Hikaye.new()
	oyun.add_child(H)
	H.kur(D, P, hud, t, kayit)
	hud.isir_basildi.connect(H.isir)
	hud.kokla_basildi.connect(H.kokla)
	hud.dokunuldu.connect(H.kir)
	hud.menuye.connect(menuye)
	hud.goc_istendi.connect(H.goc_sor)
	H.goc.connect(func(_b: String) -> void: basla.call_deferred(true))
	hud.yeniden.connect(func() -> void: basla.call_deferred(true))
	P.oldu.connect(H.olum)
	D.A.guncel(P.position)
	D.B.guncel(P.position, true)
	D.S.guncel(P.position, true)
	P.adim(0.016)
	_onceki = P.kamera.global_basis

func _process(dt: float) -> void:
	if H == null or P == null or not is_instance_valid(P) or get_tree().paused:
		return
	dt = minf(dt, 0.05)
	P.adim(dt)
	H.guncel(dt)
	D.guncel(P.position, dt)
	hud.eylem_adi = H.yakin_eylem()
	var b := P.kamera.global_basis
	var tv := tan(deg_to_rad(P.kamera.fov) * 0.5)
	var s := get_viewport().get_visible_rect().size
	son_mal.set_shader_parameter("tan_yari", Vector2(tv * s.x / s.y, tv))
	son_mal.set_shader_parameter("fark", _onceki.inverse() * b)
	# pozlama süresi: karenin yarısı, 60 karede ölçekli
	son_mal.set_shader_parameter("guc", clampf(0.5 * (1.0 / 60.0) / maxf(dt, 0.001), 0.0, 1.0) if Oyun.ayar.bulaniklik else 0.0)
	_onceki = b
