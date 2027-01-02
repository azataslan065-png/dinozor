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
	_yazi("Bir tür seç", 34)
	_yazi("Seçimin bu hayat boyunca değişmez.", 18)
	_dugme("Coelophysis · küçük, hızlı avcı", _hayat)
	_dugme("Plateosaurus · yakında", func() -> void: pass, false)
	_dugme("‹ Geri", _donem)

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
	_dugme("‹ Geri", _tur)

func yukleniyor() -> void:
	_bos()
	_baslik()
	_yazi("Pangea hazırlanıyor...", 24)
