class_name Menu
extends CanvasLayer
# Ana menü: dönem, tür, hayat biçimi

signal basla(devam: bool)

var _v: VBoxContainer

func _ready() -> void:
	layer = 5
	var zemin := TextureRect.new()
	zemin.set_anchors_preset(Control.PRESET_FULL_RECT)
	zemin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	zemin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if ResourceLoader.exists("res://menu.jpg"):
		zemin.texture = load("res://menu.jpg")
	add_child(zemin)
	var ort := ColorRect.new()
	ort.color = Color(0.04, 0.025, 0.01, 0.45)
	ort.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(ort)
	var kenar := MarginContainer.new()
	kenar.set_anchors_preset(Control.PRESET_FULL_RECT)
	for y in ["left", "right"]:
		kenar.add_theme_constant_override("margin_" + y, 80)
	kenar.add_theme_constant_override("margin_top", 44)
	add_child(kenar)
	_v = VBoxContainer.new()
	_v.add_theme_constant_override("separation", 12)
	kenar.add_child(_v)
	_ana()

func _bos() -> void:
	for c in _v.get_children():
		c.queue_free()

func _yazi(m: String, boy: int, renk := Color(1, 0.96, 0.88)) -> void:
	var l := Label.new()
	l.text = m
	l.add_theme_font_size_override("font_size", boy)
	l.add_theme_color_override("font_color", renk)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("outline_size", 5)
	_v.add_child(l)

func _dugme(m: String, is_: Callable, acik := true) -> void:
	var b := Button.new()
	b.text = m
	b.disabled = not acik
	b.custom_minimum_size = Vector2(460, 58)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 22)
	b.pressed.connect(func() -> void:
		Muzik.ui("geri" if m.begins_with("‹") else "onay")
		is_.call())
	_v.add_child(b)

func _baslik() -> void:
	_yazi("Dinozor", 72)
	_yazi("Bir Türün Son Tanığı", 30, Color(0.96, 0.82, 0.56))

func _ana() -> void:
	_bos()
	_baslik()
	if Oyun.kayit_var():
		_dugme("Devam et", func() -> void: basla.emit(true))
	_dugme("Yeni hayat", _donem)
	for c: Array in [["Arka plan müziği", "arka"], ["Sahne müzikleri", "muzik"]]:
		_dugme("%s: %s" % [c[0], ["kapalı", "az", "açık"][_kademe(c[1])]], func() -> void:
			Oyun.ayar[c[1]] = [0.0, 0.4, 0.8][(_kademe(c[1]) + 1) % 3]
			Oyun.ayar_kaydet()
			Muzik.seviye()
			_ana())
	_dugme("Çıkış", func() -> void: get_tree().quit())

func _kademe(anahtar: String) -> int:
	var v := float(Oyun.ayar[anahtar])
	return 0 if v < 0.1 else (1 if v < 0.6 else 2)

func _donem() -> void:
	_bos()
	_yazi("Bir dönem seç", 34)
	_dugme("Geç Triyas · İlk Dinozorlar", _tur)
	_dugme("Jura · yakında", func() -> void: pass, false)
	_dugme("Geç Kretase · yakında", func() -> void: pass, false)
	_dugme("‹ Geri", _ana)

func _tur() -> void:
	_bos()
	_yazi("Kim olarak doğacaksın?", 34)
	var turler: Dictionary = Oyun.oku("res://veri/turler.json")
	var bolgeler: Dictionary = Oyun.oku("res://veri/bolge.json")
	_yazi("%d tür · seçimin bu hayat boyunca değişmez" % turler.size(), 18)
	var kay := ScrollContainer.new()
	kay.custom_minimum_size = Vector2(1100, 430)
	kay.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	kay.scroll_deadzone = 12
	_v.add_child(kay)
	var ic := VBoxContainer.new()
	ic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ic.add_theme_constant_override("separation", 10)
	kay.add_child(ic)
	for g: String in bolgeler:
		var l := Label.new()
		l.text = bolgeler[g].ad
		l.add_theme_font_size_override("font_size", 24)
		l.add_theme_color_override("font_color", Color(0.96, 0.82, 0.56))
		ic.add_child(l)
		var iz := GridContainer.new()
		iz.columns = 3
		iz.add_theme_constant_override("h_separation", 10)
		iz.add_theme_constant_override("v_separation", 10)
		ic.add_child(iz)
		for id: String in turler:
			var t: Dictionary = turler[id]
			if t.bolge != g:
				continue
			var d := Button.new()
			d.text = "%s\n%s · %s m" % [t.ad, Beslenme.AD[t.bes], str(t.L).replace(".", ",")]
			for r in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
				d.add_theme_color_override(r, Beslenme.RENK[t.bes].lightened(0.35))
			d.custom_minimum_size = Vector2(354, 72)
			d.add_theme_font_size_override("font_size", 19)
			d.mouse_filter = Control.MOUSE_FILTER_PASS
			d.pressed.connect(func() -> void:
				Muzik.ui("onay")
				Oyun.tur_id = id
				_kart())
			iz.add_child(d)
	_dugme("‹ Geri", _donem)

func _kart() -> void:
	_bos()
	var t: Dictionary = Oyun.oku("res://veri/turler.json")[Oyun.tur_id]
	_yazi(t.ad, 44)
	_yazi("%s · %s" % [t.yer, t.zaman], 22, Color(0.96, 0.82, 0.56))
	_yazi("Yaklaşık %s m · %s kg" % [str(t.L).replace(".", ","), Oyun._kilo(t.kg)], 20)
	_yazi("%s  —  %s" % [{"et": "ETÇİL", "ot": "OTÇUL", "hep": "HEPÇİL"}[t.bes], Beslenme.KISA[t.bes]], 24, Beslenme.RENK[t.bes])
	_yazi(t.kanit, 19)
	var l: Label = _v.get_child(_v.get_child_count() - 1)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 900
	l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_dugme("Bu türle yaşa", _hayat)
	_dugme("‹ Geri", _tur)

func _hayat() -> void:
	_bos()
	_yazi("Nasıl yaşayacaksın?", 34)
	_dugme("Hikâye · ölürsen aşamanın başına dönersin", func() -> void:
		Oyun.tek_hayat = false
		Oyun.kayit_sil()
		basla.emit(false))
	_dugme("Tek Hayat · ölüm kalıcıdır", func() -> void:
		Oyun.tek_hayat = true
		Oyun.kayit_sil()
		basla.emit(false))
	_dugme("‹ Geri", _kart)

func yukleniyor() -> void:
	_bos()
	_baslik()
	_yazi("Pangea hazırlanıyor...", 24)
