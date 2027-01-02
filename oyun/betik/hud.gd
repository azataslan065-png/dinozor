class_name Hud
extends CanvasLayer
# Dokunmatik kontroller, göstergeler, anlatı yazıları, seçim ve özet ekranları

signal isir_basildi
signal kokla_basildi
signal dokunuldu
signal menuye
signal goc_istendi
signal yeniden

var oyuncu: Oyuncu
var girdi := Vector2.ZERO
var eylem_adi := ""
var _kat: Control
var _yazi: Label
var _ipucu: Label
var _asama: Label
var _perde: ColorRect
var _pencere: Control
var _joy_id := -1
var _joy_merkez := Vector2.ZERO
var _joy_uc := Vector2.ZERO
var _bak_id := -1
var _basili := {}
var _dugmeli := true
var _buyume := 0.0
var _yazi_t: Tween
var _bes: Label
var _ipucu_t: Tween
var _ipuclari := {}
var _fare := false
var _olcum: Label
var _ol_t := 0.0
var _ol_kare := 0
var _ol_en := 0.0
var _hizli := 0

# kare hızını ölçer; düşükse 3B çözünürlüğü kısar, yer açılınca geri verir
func _olc(dt: float) -> void:
	var vp := get_viewport()
	if not Oyun.ayar.oto:
		vp.scaling_3d_scale = 1.0
	if get_tree().paused or dt <= 0.0 or dt > 0.5:
		_ol_t = 0.0
		_ol_kare = 0
		_ol_en = 0.0
	else:
		_ol_t += dt
		_ol_kare += 1
		_ol_en = maxf(_ol_en, dt)
	if _ol_t < 2.0:
		return
	var fps := _ol_kare / _ol_t
	if Oyun.ayar.oto:
		if fps < 27.0:
			vp.scaling_3d_scale = maxf(0.6, vp.scaling_3d_scale - 0.1)
			_hizli = 0
		elif fps > 52.0:
			_hizli += 1
			if _hizli >= 3:
				_hizli = 0
				vp.scaling_3d_scale = minf(1.0, vp.scaling_3d_scale + 0.05)
	if Oyun.ayar.olcum:
		if _olcum == null:
			_olcum = _etiket(14, HORIZONTAL_ALIGNMENT_LEFT)
			_olcum.position = Vector2(22, 142)
		_olcum.text = "%d FPS · en uzun kare %d ms\nçözünürlük %%%d · %d bin üçgen · %d çizim" % [
			roundi(fps), roundi(_ol_en * 1000.0), roundi(vp.scaling_3d_scale * 100.0),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)]
	if _olcum:
		_olcum.visible = Oyun.ayar.olcum
	_ol_t = 0.0
	_ol_kare = 0
	_ol_en = 0.0

func _ready() -> void:
	layer = 2
	_kat = Control.new()
	_kat.set_anchors_preset(Control.PRESET_FULL_RECT)
	_kat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kat.draw.connect(_ciz)
	add_child(_kat)
	_yazi = _etiket(23, HORIZONTAL_ALIGNMENT_CENTER)
	_yazi.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_yazi.offset_top = -170
	_yazi.offset_bottom = -66
	_yazi.offset_left = 270
	_yazi.offset_right = -320
	_yazi.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_yazi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_yazi.modulate.a = 0.0
	_ipucu = _etiket(19, HORIZONTAL_ALIGNMENT_CENTER)
	_ipucu.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_ipucu.offset_top = -52
	_ipucu.offset_left = 260
	_ipucu.offset_right = -260
	_ipucu.modulate = Color(1, 0.92, 0.75, 0)
	_asama = _etiket(20, HORIZONTAL_ALIGNMENT_CENTER)
	_asama.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_asama.offset_top = 18
	_asama.modulate = Color(1, 0.95, 0.85, 0.85)
	_perde = ColorRect.new()
	_perde.color = Color(0, 0, 0, 1)
	_perde.set_anchors_preset(Control.PRESET_FULL_RECT)
	_perde.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_perde)
	move_child(_perde, 0)
	create_tween().tween_property(_perde, "color:a", 0.0, 2.2).set_delay(0.4)

func _etiket(boy: int, h: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", boy)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	l.add_theme_constant_override("outline_size", 7)
	l.horizontal_alignment = h
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l

func anlat(m: String) -> void:
	_yazi.text = m
	if _yazi_t:
		_yazi_t.kill()
	_yazi_t = create_tween()
	_yazi_t.tween_property(_yazi, "modulate:a", 1.0, 0.5)
	_yazi_t.tween_interval(3.0 + m.length() * 0.05)
	_yazi_t.tween_property(_yazi, "modulate:a", 0.0, 1.2)

func ipucu(m: String) -> void:
	if _ipucu.text == m and _ipucu.modulate.a > 0.5:
		return
	_ipucu.text = m
	if _ipucu_t:
		_ipucu_t.kill()
	_ipucu_t = create_tween()
	_ipucu_t.tween_property(_ipucu, "modulate:a", 1.0, 0.4)
	_ipucu_t.tween_interval(5.0)
	_ipucu_t.tween_property(_ipucu, "modulate:a", 0.0, 1.0)

func ipucu_bir(m: String) -> void:
	if not _ipuclari.has(m):
		_ipuclari[m] = true
		ipucu(m)

func beslenme(bes: String, kisa := "") -> void:
	if _bes == null:
		_bes = _etiket(16, HORIZONTAL_ALIGNMENT_CENTER)
		_bes.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		_bes.offset_top = 46
	_bes.text = "%s · %s" % [Beslenme.AD[bes], kisa if kisa != "" else Beslenme.KISA[bes]]
	_bes.modulate = Beslenme.RENK[bes].lightened(0.25)

func asama_adi(m: String) -> void:
	_asama.text = m
	_ipucu.text = ""
	if _ipucu_t:
		_ipucu_t.kill()
	_ipucu.modulate.a = 0.0

func buyume(v: float) -> void:
	_buyume = v

func oyun_dugmeleri(v: bool) -> void:
	_dugmeli = v
	_basili.clear()
	_joy_id = -1
	girdi = Vector2.ZERO

func gecis(m: String, sonra: Callable) -> void:
	Muzik.cal("zaman", 0.5)
	var tw := create_tween()
	tw.tween_property(_perde, "color:a", 1.0, 1.2)
	tw.tween_callback(func() -> void:
		anlat(m))
	tw.tween_interval(2.6)
	tw.tween_callback(sonra)
	tw.tween_property(_perde, "color:a", 0.0, 1.6)

# ---------- düğmeler ----------
func _dugmeler() -> Array:
	var s := _kat.size
	var L := [["dur", Vector2(s.x - 46, 44), 30.0, "II"]]
	if _dugmeli:
		L.append(["isir", Vector2(s.x - 112, s.y - 130), 68.0, eylem_adi if eylem_adi != "" else "Isır"])
		var ucar := oyuncu != null and oyuncu.ucar
		L.append(["kos", Vector2(s.x - 262, s.y - 86), 52.0, "Yüksel" if ucar else "Koş"])
		L.append(["comel", Vector2(s.x - 92, s.y - 276), 46.0, "Alçal" if ucar else "Çömel"])
		L.append(["kokla", Vector2(s.x - 226, s.y - 214), 44.0, "Kokla"])
	return L

func _ciz() -> void:
	var f := ThemeDB.fallback_font
	for d: Array in _dugmeler():
		var ad: String = d[0]
		var acik: bool = _basili.values().has(ad) or (ad == "kos" and oyuncu and oyuncu.kosuyor) or (ad == "comel" and oyuncu and oyuncu.comeldi)
		var c: Vector2 = d[1]
		var r: float = d[2]
		_kat.draw_circle(c, r, Color(0.95, 0.82, 0.55, 0.45) if acik else Color(0.08, 0.06, 0.04, 0.38), true, -1.0, true)
		_kat.draw_arc(c, r, 0, TAU, 48, Color(1, 0.94, 0.82, 0.55), 2.0, true)
		var boy := 21 if r > 50 else 17
		var w := f.get_string_size(d[3], HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
		_kat.draw_string(f, c + Vector2(-w * 0.5, boy * 0.35), d[3], HORIZONTAL_ALIGNMENT_LEFT, -1, boy, Color(1, 0.96, 0.88, 0.95))
	if not _dugmeli or oyuncu == null:
		return
	var jm := _joy_merkez if _joy_id != -1 else Vector2(160, _kat.size.y - 150)
	var ju := _joy_uc if _joy_id != -1 else jm
	_kat.draw_circle(jm, 86, Color(0.08, 0.06, 0.04, 0.25), true, -1.0, true)
	_kat.draw_arc(jm, 86, 0, TAU, 64, Color(1, 0.94, 0.82, 0.35), 2.0, true)
	_kat.draw_circle(ju, 36, Color(1, 0.94, 0.82, 0.45), true, -1.0, true)
	# göstergeler
	var G := [["Can", oyuncu.can, Color(0.86, 0.33, 0.27)], ["Tokluk", oyuncu.aclik, Color(0.88, 0.62, 0.22)], ["Su", oyuncu.susuzluk, Color(0.32, 0.66, 0.86)], ["Güç", oyuncu.enerji, Color(0.56, 0.78, 0.34)]]
	for i in G.size():
		var y := 22.0 + i * 24.0
		_kat.draw_string_outline(f, Vector2(22, y + 11), G[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color(0, 0, 0, 0.7))
		_kat.draw_string(f, Vector2(22, y + 11), G[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 0.95, 0.86))
		_kat.draw_rect(Rect2(82, y, 150, 11), Color(0, 0, 0, 0.45))
		var v: float = G[i][1] / 100.0
		var c: Color = G[i][2]
		if v < 0.25:
			c = c.lerp(Color.WHITE, 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008))
		_kat.draw_rect(Rect2(82, y, 150 * v, 11), c)
	_kat.draw_string_outline(f, Vector2(22, 130), "Büyüme", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color(0, 0, 0, 0.7))
	_kat.draw_string(f, Vector2(22, 130), "Büyüme", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 0.95, 0.86))
	_kat.draw_rect(Rect2(82, 121, 150, 5), Color(0, 0, 0, 0.45))
	_kat.draw_rect(Rect2(82, 121, 150 * _buyume, 5), Color(0.95, 0.88, 0.65))

func _process(dt: float) -> void:
	_olc(dt)
	_kat.queue_redraw()
	if oyuncu:
		var k := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
		if Input.is_physical_key_pressed(KEY_A): k.x -= 1
		if Input.is_physical_key_pressed(KEY_D): k.x += 1
		if Input.is_physical_key_pressed(KEY_W): k.y -= 1
		if Input.is_physical_key_pressed(KEY_S): k.y += 1
		oyuncu.girdi = girdi if _joy_id != -1 else (k if k != Vector2.ZERO else girdi)
		if oyuncu.ucar:
			oyuncu.yukselt = _basili.values().has("kos") or Input.is_physical_key_pressed(KEY_SHIFT)
			oyuncu.alcalt = _basili.values().has("comel") or Input.is_physical_key_pressed(KEY_C)

func _bas(id: int, p: Vector2) -> void:
	if _pencere:
		return
	for d: Array in _dugmeler():
		if p.distance_to(d[1]) < d[2] + 12.0:
			_basili[id] = d[0]
			match d[0]:
				"dur":
					Muzik.ui("dokun")
					duraklat()
				"isir":
					Muzik.ui("dokun", 0.8)
					isir_basildi.emit()
				"kokla":
					Muzik.ui("kokla")
					kokla_basildi.emit()
				"kos":
					Muzik.ui("dokun", 1.3)
					if not oyuncu.ucar:
						oyuncu.kosuyor = not oyuncu.kosuyor
				"comel":
					Muzik.ui("comel")
					if not oyuncu.ucar:
						oyuncu.comeldi = not oyuncu.comeldi
			return
	if not _dugmeli:
		dokunuldu.emit()
		_bak_id = id
		return
	if p.x < _kat.size.x * 0.42 and p.y > _kat.size.y * 0.3 and _joy_id == -1:
		_joy_id = id
		_joy_merkez = p
		_joy_uc = p
	else:
		_bak_id = id

func _birak(id: int) -> void:
	_basili.erase(id)
	if id == _joy_id:
		_joy_id = -1
		girdi = Vector2.ZERO
	if id == _bak_id:
		_bak_id = -1

func _surukle(id: int, p: Vector2, d: Vector2) -> void:
	if id == _joy_id:
		var f := (p - _joy_merkez).limit_length(86.0)
		_joy_uc = _joy_merkez + f
		girdi = f / 86.0
	elif id == _bak_id and oyuncu:
		oyuncu.bak(d)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			_bas(e.index, e.position)
		else:
			_birak(e.index)
	elif e is InputEventScreenDrag:
		_surukle(e.index, e.position, e.relative)
	elif e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION and e.button_index == MOUSE_BUTTON_LEFT:
		_fare = e.pressed
		if e.pressed:
			_bas(99, e.position)
		else:
			_birak(99)
	elif e is InputEventMouseMotion and _fare and e.device != InputEvent.DEVICE_ID_EMULATION:
		_surukle(99, e.position, e.relative)
	elif e is InputEventKey and e.pressed and not e.echo and oyuncu:
		match e.physical_keycode:
			KEY_E, KEY_SPACE: isir_basildi.emit()
			KEY_Q: kokla_basildi.emit()
			KEY_C: oyuncu.comeldi = not oyuncu.comeldi and not oyuncu.ucar
			KEY_SHIFT: oyuncu.kosuyor = not oyuncu.kosuyor
			KEY_ESCAPE: duraklat()

func _notification(n: int) -> void:
	if n == NOTIFICATION_WM_GO_BACK_REQUEST:
		duraklat()

# ---------- pencereler ----------
func _pencere_ac(baslik: String) -> VBoxContainer:
	pencere_kapat()
	girdi = Vector2.ZERO
	_joy_id = -1
	_basili.clear()
	var kok := ColorRect.new()
	kok.color = Color(0.03, 0.02, 0.01, 0.72)
	kok.set_anchors_preset(Control.PRESET_FULL_RECT)
	kok.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(kok)
	var orta := CenterContainer.new()
	orta.set_anchors_preset(Control.PRESET_FULL_RECT)
	kok.add_child(orta)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.custom_minimum_size = Vector2(620, 0)
	orta.add_child(v)
	var b := Label.new()
	b.text = baslik
	b.add_theme_font_size_override("font_size", 34)
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(b)
	_pencere = kok
	return v

func pencere_kapat() -> void:
	if _pencere:
		_pencere.queue_free()
		_pencere = null

func _metin(v: VBoxContainer, m: String, boy := 20) -> void:
	var l := Label.new()
	l.text = m
	l.add_theme_font_size_override("font_size", boy)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = 620
	v.add_child(l)

func _dugme(v: Container, m: String, is_: Callable) -> void:
	var b := Button.new()
	b.text = m
	b.custom_minimum_size = Vector2(380, 56)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 22)
	b.pressed.connect(func() -> void:
		Muzik.ui("geri" if m == "Geri" else "dokun")
		is_.call())
	v.add_child(b)

func hikaye(kartlar: Array, sonra: Callable, sira := 0) -> void:
	get_tree().paused = true
	var k: Dictionary = kartlar[sira]
	var v := _pencere_ac(k.baslik)
	(_pencere as ColorRect).color = Color(0.03, 0.02, 0.01, 0.8)
	v.custom_minimum_size.x = 900
	_metin(v, k.metin, 24)
	if k.has("etiket"):
		_metin(v, k.etiket, 16)
		v.get_child(v.get_child_count() - 1).add_theme_color_override("font_color", Color(0.9, 0.72, 0.42))
	_dugme(v, "Devam" if sira < kartlar.size() - 1 else k.get("son", "Yaşamaya başla"), func() -> void:
		pencere_kapat()
		if sira < kartlar.size() - 1:
			hikaye(kartlar, sonra, sira + 1)
		else:
			get_tree().paused = false
			if sonra.is_valid():
				sonra.call())

func secim_sor(soru: String, secenekler: Array, sonra: Callable) -> void:
	get_tree().paused = true
	Muzik.ui("ac")
	var v := _pencere_ac("Seçim")
	_metin(v, soru)
	for i in secenekler.size():
		_dugme(v, secenekler[i], func() -> void:
			get_tree().paused = false
			pencere_kapat()
			sonra.call(i))

func duraklat() -> void:
	if not get_tree().get_nodes_in_group("uzay").is_empty():
		return
	if _pencere:
		return
	get_tree().paused = true
	var ust := _pencere_ac("Duraklatıldı")
	var v := GridContainer.new()
	v.columns = 2
	v.add_theme_constant_override("h_separation", 16)
	v.add_theme_constant_override("v_separation", 14)
	v.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ust.add_child(v)
	_dugme(v, "Devam et", func() -> void:
		get_tree().paused = false
		pencere_kapat())
	_dugme(v, "Bilgiler: fosil mi, yorum mu?", bilgiler)
	_dugme(v, "Başka diyara göç et", func() -> void:
		get_tree().paused = false
		pencere_kapat()
		goc_istendi.emit())
	_dugme(v, "Hareket bulanıklığı: %s" % ("açık" if Oyun.ayar.bulaniklik else "kapalı"), func() -> void:
		Oyun.ayar.bulaniklik = not Oyun.ayar.bulaniklik
		Oyun.ayar_kaydet()
		pencere_kapat()
		duraklat())
	_dugme(v, "Görüntü: %s (yeniden girişte)" % ["akıcı", "dengeli", "yüksek"][int(Oyun.ayar.kalite)], func() -> void:
		Oyun.ayar.kalite = (int(Oyun.ayar.kalite) + 1) % 3
		Oyun.ayar_kaydet()
		pencere_kapat()
		duraklat())
	for c: Array in [["Akıcılık için otomatik çözünürlük", "oto"], ["Ölçüm göstergesi", "olcum"]]:
		_dugme(v, "%s: %s" % [c[0], "açık" if Oyun.ayar[c[1]] else "kapalı"], func() -> void:
			Oyun.ayar[c[1]] = not Oyun.ayar[c[1]]
			Oyun.ayar_kaydet()
			pencere_kapat()
			duraklat())
	for c: Array in [["Arka plan müziği", "arka"], ["Sahne müzikleri", "muzik"]]:
		_dugme(v, "%s: %s" % [c[0], "açık" if float(Oyun.ayar[c[1]]) > 0.1 else "kapalı"], func() -> void:
			Oyun.ayar[c[1]] = 0.0 if float(Oyun.ayar[c[1]]) > 0.1 else 0.8
			Oyun.ayar_kaydet()
			Muzik.seviye()
			pencere_kapat()
			duraklat())
	_dugme(v, "Ana menü", func() -> void:
		get_tree().paused = false
		menuye.emit())

func bilgiler() -> void:
	var v := _pencere_ac("Bilgiler")
	var kay := ScrollContainer.new()
	kay.custom_minimum_size = Vector2(760, 460)
	kay.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(kay)
	var ic := VBoxContainer.new()
	ic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ic.add_theme_constant_override("separation", 12)
	kay.add_child(ic)
	for b: Dictionary in Oyun.tur.bilgiler:
		var r := RichTextLabel.new()
		r.bbcode_enabled = true
		r.fit_content = true
		r.scroll_active = false
		r.mouse_filter = Control.MOUSE_FILTER_PASS
		r.custom_minimum_size.x = 740
		var fosil: bool = b.tur == "fosil"
		r.text = "[color=%s]%s[/color]  [b]%s[/b]\n%s" % ["#9fd18b" if fosil else "#e6b566", "FOSİL KANITI" if fosil else "OYUN YORUMU", b.baslik, b.metin]
		ic.add_child(r)
	_dugme(v, "Geri", func() -> void:
		pencere_kapat()
		duraklat())

func ozet(baslik: String, metin: String, tekrar: bool, cag_sonu := Callable()) -> void:
	var v := _pencere_ac(baslik)
	_metin(v, metin, 22)
	if tekrar:
		_dugme(v, "Bu aşamayı yeniden yaşa", func() -> void: yeniden.emit())
	if cag_sonu.is_valid():
		_dugme(v, "Triyas'ın sonunu gör", cag_sonu)
	_dugme(v, "Ana menü", func() -> void: menuye.emit())
