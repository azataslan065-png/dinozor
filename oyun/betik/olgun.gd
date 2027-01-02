class_name Olgun
extends RefCounted
# Erişkinlik ve son mevsim. Olaylar sırayla gelir; görev listesi yok.

var H: Hikaye
var es: Canli               # eş
var rakip: Canli
var yavrular: Array[Canli] = []
var yumurta: Array[Node3D] = []
var C: Cokus
var yol_ayrimi := ""        # "kal" | "goc"
var hedef := Vector2.ZERO
var tasinan := 0
var _isiriklar := 0
var _vur := 0.0
var _bekle := 0.0
var _isik: Node3D
var _son_bitti := false

func _init(h: Hikaye) -> void:
	H = h

func temizle() -> void:
	for c: Node in [es, rakip, C, _isik]:
		if c and is_instance_valid(c):
			c.queue_free()
	es = null
	rakip = null
	C = null
	_isik = null
	for L: Array in [yavrular, yumurta]:
		for c: Node in L:
			c.queue_free()
		L.clear()

func _kendi(boy: float) -> Canli:
	return H._hayvan(H.tur.model, H.tur.ses, boy, H.en)

func _uzaga(m: Vector2, r: float) -> Vector2:
	var a := randf() * TAU
	for i in 24:
		var p := m + Vector2.from_angle(a) * r
		if H.D.A.derinlik(p.x, p.y) < -0.3 and absf(p.x) < 490.0 and absf(p.y) < 490.0 and H.D.A.normal(p.x, p.y, 1.0).y > 0.85:
			return p
		a += 0.53
	return m

func baslat(n: int) -> void:
	var P := H.P
	var Y := H.D.yuva
	var D := H.D
	_isiriklar = 0
	_son_bitti = false
	P.koy(D.suru_yeri.x, D.suru_yeri.z, atan2(Y.x - D.suru_yeri.x, Y.z - D.suru_yeri.z))
	P.aci = P.yon + PI + 0.75
	P.egim = 0.3
	H.ana_dino.visible = false
	H.ana_dino.golge.visible = false
	H.ana_dino.set_process(false)
	H.ana_dino.position.y = -100.0
	H.yirtici.uyku = true
	H._yirtici_uzaga()
	for i in (0 if H.ot else 7):
		var m := H._hayvan("res://model/morganucodon.glb", "", 1.3)
		m.yur_hizi = 0.4
		m.kos_hizi = 3.0
		var c := Vector2(P.position.x, P.position.z) if i < 4 else Vector2(Y.x, Y.z)
		H._dagit(m, c, 22.0)
		H.kucukler.append(m)
	if n == 4:
		C = Cokus.new()
		D.add_child(C)
		C.kur(D, P)
		C.siddet = 0.12
		Uzay.oynat(H.D.get_parent(), "acilis", func() -> void: H.hud.anlat(H.tur.asamalar[n].giris))
		yol_ayrimi = str(H.secim2)
		_bekle = 7.0
		C.sars(0.7, 5.0)
		es = _kendi(0.96)
		es.koy(P.position.x + 2.0 * maxf(1.0, H.en), P.position.z + 1.0, P.yon)
		for i in 3:
			var k := _kendi(float(H.tur.olcek.genc) * 0.6)
			k.koy(Y.x + cos(i * 2.1) * 1.4, Y.z + sin(i * 2.1) * 1.4, randf() * TAU)
			yavrular.append(k)

# ---------- düğme ----------
func eylem() -> String:
	var P := H.P
	if rakip and is_instance_valid(rakip) and P.position.distance_to(rakip.position) < _erim(rakip):
		return "Saldır"
	if H.asama == 3 and H.adimi == 6 and P.position.distance_to(H.yirtici.position) < _erim(H.yirtici) + 0.6:
		return "Saldır"
	if H.asama == 3 and H.adimi == 3 and es and P.position.distance_to(es.position) < 3.0 * maxf(1.0, H.en) + 2.0:
		return "Seslen"
	if H.asama == 3 and H.adimi == 4 and Vector2(P.position.x - H.D.yuva.x, P.position.z - H.D.yuva.z).length() < 2.2 * maxf(1.0, H.en):
		return "Yuva yap"
	return ""

func _erim(c: Canli) -> float:
	return 1.5 * H.P.olcek * H.en + 0.9 * c.olcek * c.en + 0.4

func yap(e: String) -> void:
	var P := H.P
	match e:
		"Saldır":
			P.eylem("Saldir", 0.7, 2.0)
			P.seslen("saldiri", P._kalinlik())
			var k: Canli = rakip if rakip and is_instance_valid(rakip) and P.position.distance_to(rakip.position) < _erim(rakip) else H.yirtici
			k.eylem("Yaralan", 0.8, 1.5)
			k.seslen("aci", 0.9)
			Muzik.vurgu("aferin")
			_isiriklar += 1
		"Seslen":
			P.eylem("Tehdit", 1.6)
			P.seslen("cagri")
			es.seslen("cagri", 1.08)
			es.eylem("Tehdit", 1.6)
			Muzik.cal("tanisma", 1.0)
			H.adimi = 4
			H.t = 0.0
			H.hud.anlat("Çağrına karşılık verdi. Artık yan yanasınız. Yuva zamanı: doğduğun yeri bul.")
		"Yuva yap":
			P.eylem("Ye", 3.0)
			H.adimi = 5
			H.t = 0.0
			_yumurtla()
			Muzik.cal("yuva", 1.0)
			H.hud.anlat("Toprağı kazdın, yumurtaları bıraktın. Doğduğun yer şimdi onların.")

func _yumurtla() -> void:
	var tam := H._yumurta_mesh()
	var A := H.D.A
	var Y := H.D.yuva
	for i in 5:
		var kok := Node3D.new()
		var x := Y.x + cos(i * 1.26) * 0.17 * A.yuva_k
		var z := Y.z + sin(i * 1.26) * 0.17 * A.yuva_k
		kok.position = Vector3(x, A.y(x, z) - 0.028 * A.yuva_k, z)
		kok.scale = Vector3.ONE * A.yuva_k * randf_range(0.9, 1.05)
		kok.rotation = Vector3(randf_range(-0.25, 0.25), randf() * TAU, randf_range(-0.25, 0.25))
		var m := MeshInstance3D.new()
		m.mesh = tam
		kok.add_child(m)
		H.D.add_child(kok)
		yumurta.append(kok)

# ---------- her kare ----------
func guncel(dt: float) -> void:
	_es_yuru(dt)
	_yavru_yuru(dt)
	_ayir()
	if H.asama == 3:
		_eriskin(dt)
	else:
		_cokus(dt)

# hayvanlar birbirinin içinden geçmesin: yakınlaşan ikiliden oyuncu olmayanı itilir
func _ayir() -> void:
	if H.tur.ucar:
		return
	var L: Array = [H.P]
	if es and is_instance_valid(es):
		L.append(es)
	if rakip and is_instance_valid(rakip) and H.adimi != 2:
		L.append(rakip)
	L.append_array(yavrular)
	for i in range(1, L.size()):
		var a: Canli = L[i]
		for j in i:
			var b: Canli = L[j]
			var d := Vector2(a.position.x - b.position.x, a.position.z - b.position.z)
			var en_az := 0.6 * (a.olcek * a.en + b.olcek * b.en)
			var u := d.length()
			if u < en_az:
				var it := (d / u if u > 0.01 else Vector2.from_angle(i * 2.4)) * (en_az - u) * 0.5
				a.koy(a.position.x + it.x, a.position.z + it.y, a.yon)

func _es_yuru(dt: float) -> void:
	if es == null or (H.asama == 3 and H.adimi < 4):
		return
	var P := H.P
	var p := Vector2(es.position.x, es.position.z)
	var m := Vector2(P.position.x, P.position.z) + Vector2.from_angle(-P.yon + PI * 0.9) * (1.8 * maxf(1.0, H.en) + 0.8)
	if H.asama == 3 and H.adimi >= 5:
		m = Vector2(H.D.yuva.x + 2.4 * maxf(1.0, H.en), H.D.yuva.z - 1.6)
	var u := p.distance_to(m)
	var v := 0.0
	if u > 1.0:
		v = es.yur_hizi * 1.5 if u < 7.0 else es.kos_hizi * 0.7
	es.yurut(atan2(m.x - p.x, m.y - p.y), v, dt, 4.0)

func _yavru_yuru(dt: float) -> void:
	var Y := H.D.yuva
	for i in yavrular.size():
		var k := yavrular[i]
		var p := Vector2(k.position.x, k.position.z)
		var m := Vector2(Y.x, Y.z) + Vector2.from_angle(i * 2.1 + H.sure * 0.13) * (1.0 + 0.4 * sin(H.sure * 0.7 + i)) * maxf(1.0, H.en * 0.7)
		if yol_ayrimi == "goc" and H.asama == 4:
			m = Vector2(H.P.position.x, H.P.position.z) + Vector2.from_angle(-H.P.yon + PI * 0.7 + i) * (1.2 + i * 0.5) * maxf(1.0, H.en)
		var u := p.distance_to(m)
		var v := 0.0
		if u > 0.4:
			v = k.yur_hizi * sqrt(k.olcek) * (1.2 if u < 3.0 else 3.0)
		k.yurut(atan2(m.x - p.x, m.y - p.y), v, dt, 5.0)

func _eriskin(dt: float) -> void:
	var P := H.P
	var hud := H.hud
	var a: Dictionary = H.tur.asamalar[3]
	P.boyutla(move_toward(P.olcek, lerpf(a.olcek, a.olcek_son, clampf(H.avlar / 2.0, 0.0, 1.0)), dt * 0.02))
	hud.buyume(clampf(H.adimi / 7.0, 0.0, 1.0))
	match H.adimi:
		0:
			if H.avlar >= 2 or H.t > 90.0:
				H.adimi = 1
				H.t = 0.0
		1:
			if H.t > 5.0:
				H.adimi = 2
				H.t = 0.0
				_isiriklar = 0
				var q := _uzaga(Vector2(P.position.x, P.position.z), 13.0 + 3.0 * H.en)
				rakip = _kendi(1.02)
				rakip.koy(q.x, q.y, atan2(P.position.x - q.x, P.position.z - q.y))
				rakip.seslen("tehdit", 0.85)
				rakip.eylem("Tehdit", 2.0)
				Muzik.cal("pusu", 0.8)
				H._sec("Senin türünden iri bir erişkin yolunu kesti. Başını indirmiş, burada hak iddia ediyor.", ["Karşısında dur", "Geri çekil"], _rakip_secimi)
		2:
			_kavga(dt)
		3:
			if es == null:
				var q := _uzaga(Vector2(P.position.x, P.position.z), 45.0)
				es = _kendi(0.97)
				es.koy(q.x, q.y, randf() * TAU)
				es.seslen("cagri", 1.1)
				hud.anlat("Uzaktan farklı bir çağrı. Seni arayan biri var; kokla ve yanına git.")
			elif fmod(H.t, 9.0) < dt:
				es.seslen("cagri", 1.1)
		4:
			if H.t > 40.0:
				H.t = 0.0
				hud.anlat("Yuva yeri, doğduğun çukurun yanında. Kokla, yolunu bul.")
		5:
			if H.t > 14.0:
				H.adimi = 6
				H.t = 0.0
				_isiriklar = 0
				var q := _uzaga(Vector2(H.D.yuva.x, H.D.yuva.z), 24.0)
				H.yirtici.koy(q.x, q.y, atan2(H.D.yuva.x - q.x, H.D.yuva.z - q.y))
				H.yirtici.ev = q
				H.yirtici.git(H.D.yuva.x, H.D.yuva.z)
				H.yirtici.uyku = false
				H.yirtici.seslen("tehdit", 0.75)
				Muzik.ui("uyari")
				hud.anlat("Avcı yumurtaların kokusunu aldı. Yuva ile arasına gir ve saldır!")
		6:
			_savunma(dt)
		7:
			if H.t > 9.0 and yavrular.is_empty():
				_yumurtadan_cik()
			if H.t > 20.0 and not _son_bitti:
				_son_bitti = true
				hud.hikaye(Anlati.kusaklar(H.tur, H.secim2), func() -> void:
					hud.gecis("Binlerce kuşak sonra...", func() -> void: H._asama_baslat(4)))

func _rakip_secimi(i: int) -> void:
	if i == 0:
		H.hud.anlat("Dişlerini gösterdin. Yaklaş ve Isır düğmesiyle saldır.")
		Muzik.cal("tehlike", 0.6)
		_vur = 1.5
	else:
		H.hud.anlat("Başını eğip uzaklaştın. Yaşamak bazen geri adım atmaktır.")
		_rakip_gider()

func _rakip_gider() -> void:
	H.adimi = 3
	H.t = 0.0
	if rakip == null:
		return
	var r := rakip
	rakip = null
	var p := Vector2(r.position.x, r.position.z)
	var q := p + (p - Vector2(H.P.position.x, H.P.position.z)).normalized() * 30.0
	var tw := r.create_tween()
	tw.tween_method(func(_x: float) -> void:
		var s := Vector2(r.position.x, r.position.z)
		r.yurut(atan2(q.x - s.x, q.y - s.y), r.kos_hizi * 0.7, r.get_process_delta_time(), 4.0), 0.0, 1.0, 5.0)
	tw.tween_callback(r.queue_free)

func _kavga(dt: float) -> void:
	if rakip == null:
		return
	var P := H.P
	var p := Vector2(rakip.position.x, rakip.position.z)
	var h := Vector2(P.position.x, P.position.z)
	var a := atan2(h.x - p.x, h.y - p.y)
	var u := p.distance_to(h)
	var yakin := _erim(rakip) * 0.85
	rakip.yurut(a, rakip.kos_hizi * 0.45 if u > yakin and not rakip.mesgul() else 0.0, dt, 3.5)
	rakip.yon = rotate_toward(rakip.yon, a, 3.0 * dt)
	_vur -= dt
	if u < yakin + 0.5 and _vur <= 0.0 and not rakip.mesgul():
		_vur = 2.4
		rakip.eylem("Saldir", 0.9, 1.6)
		rakip.seslen("saldiri", 0.9)
		P.hasar(9.0, "rakip")
	if _isiriklar >= 3:
		H.hud.anlat("Rakibin çığlık atıp geri çekildi. Bu toprak artık senin.")
		H.secim2 = "Toprağını savundu"
		Muzik.cal("kurtulus", 0.8)
		_rakip_gider()

func _savunma(dt: float) -> void:
	var y := H.yirtici
	var Y := Vector2(H.D.yuva.x, H.D.yuva.z)
	var p := Vector2(y.position.x, y.position.z)
	if _isiriklar >= 3:
		H.adimi = 7
		H.t = 0.0
		y.uyku = true
		y.git(Y.x - 75.0, Y.y - 80.0)
		H.secim2 = "Yuvasını savundu"
		Muzik.cal("kurtulus", 0.8)
		H.hud.anlat("Avcı yaralı halde kaçtı. Yumurtalar güvende.")
		return
	# avcı yuvaya ulaşırsa bir yumurta gider
	if p.distance_to(Y) < 1.2 * maxf(1.0, y.en) + 0.6 and H.P.position.distance_to(y.position) > _erim(y) + 1.0:
		_vur -= dt
		if _vur <= 0.0:
			_vur = 3.5
			y.eylem("Ye", 2.0)
			if yumurta.size() > 1:
				yumurta.pop_back().queue_free()
				H.kayip += 1
				Muzik.vurgu("iska")
				H.hud.anlat("Bir yumurta gitti. Saldır!")
			else:
				H.adimi = 7
				H.t = 0.0
				y.uyku = true
				y.git(Y.x - 75.0, Y.y - 80.0)
				H.secim2 = "Yuvasından tek yumurta kaldı"
				Muzik.cal("yas", 0.8)
	elif y.durum == "gez" and p.distance_to(Y) > 2.0:
		y.git(Y.x, Y.y)

func _yumurtadan_cik() -> void:
	var Y := H.D.yuva
	for i in mini(3, yumurta.size()):
		var k := _kendi(float(H.tur.olcek.yavru))
		k.koy(Y.x + cos(i * 2.1) * 0.5, Y.z + sin(i * 2.1) * 0.5, randf() * TAU)
		k.seslen("yavru", 1.35)
		yavrular.append(k)
	for c in yumurta:
		c.queue_free()
	yumurta.clear()
	Muzik.cal("cikis", 0.5)
	H.hud.anlat("Kabuklar çatlıyor. Bu kez ince sesleri duyan sensin.")

# ---------- son mevsim ----------
func _cokus(dt: float) -> void:
	var P := H.P
	var hud := H.hud
	var Y := Vector2(H.D.yuva.x, H.D.yuva.z)
	var pp := Vector2(P.position.x, P.position.z)
	C.guncel(dt)
	P.ihtiyac_hizi = 1.0 + C.siddet * 0.8
	if C.yanik():
		P.hasar(dt * 6.0, "lav")
		H._bir("yanik", "Yer yanıyor! Yarıktan uzak dur.")
	_bekle -= dt
	match H.adimi:
		0:
			C.hedef_siddet = 0.3
			if _bekle <= 0.0:
				H.adimi = 1
				H.t = 0.0
				C.patla()
				C.yarik(pp + Vector2.from_angle(PI * 0.5 - P.yon) * 11.0, randf() * TAU)
				H._sec("Gök karardı, yer yarıldı. Su acı bir tat veriyor. Yavruların sana bakıyor.", ["Yuvada kal, onları besle", "Temiz su için göç et"], _ayrim)
		1:
			pass
		2:
			C.hedef_siddet = 0.65
			if yol_ayrimi == "kal":
				if tasinan >= 3:
					_son_yol()
			else:
				var u := pp.distance_to(hedef)
				hud.buyume(clampf(1.0 - u / 130.0, 0.0, 1.0))
				if u < 6.0:
					_son_yol()
			if _bekle <= 0.0:
				_bekle = 16.0
				var ileri := Vector2(sin(P.yon), cos(P.yon))
				C.yarik(pp + ileri * randf_range(9.0, 15.0), ileri.angle() + PI * 0.5 + randf_range(-0.6, 0.6))
		3:
			C.hedef_siddet = 1.0
			P.enerji = maxf(0.0, P.enerji - dt * 6.0)
			P.can = maxf(8.0, P.can - dt * 1.6)
			if H.t > 14.0:
				hud.anlat("Adımların ağırlaşıyor. Kül her şeyin üstünü örtüyor. Bir yer bul ve dinlen: Çömel.")
				H.t = -30.0
				H.adimi = 4
		4:
			C.hedef_siddet = 1.0
			P.can = maxf(6.0, P.can - dt * 0.8)
			if P.comeldi or H.t > 0.0:
				H.adimi = 5
				H.t = 0.0
				P.donuk = true
				P.acilis = 1.0
				P.comeldi = false
				hud.oyun_dugmeleri(false)
				P.eylem("Dinlen", 30.0)
				Muzik.cal("yokolus_son", 3.0)
				P.seslen("cagri", 0.85)
				hud.anlat("Son bir çağrı. Uzakta bir yerden, çok ince bir ses karşılık veriyor.")
		5:
			# alçaktan, yandan: kıvrılan beden ve yuva birlikte görünsün
			P.egim = move_toward(P.egim, 0.34, dt * 0.08)
			P.aci = lerp_angle(P.aci, P.yon + PI * 0.55 + H.t * 0.05, minf(1.0, dt * 0.5))
			if H.t > 11.0:
				H.adimi = 6
				Uzay.oynat(H.D.get_parent(), "sari", H.son_mevsim_bitti)

func _ayrim(i: int) -> void:
	yol_ayrimi = "kal" if i == 0 else "goc"
	H.secim2 = "Son mevsimde yavrularının yanında kaldı" if i == 0 else "Son mevsimde yavrularıyla göç etti"
	H.adimi = 2
	H.t = 0.0
	_bekle = 9.0
	tasinan = 0
	Muzik.cal("goc" if i == 1 else "yas", 1.0)
	if i == 0:
		H.hud.anlat("Yiyecek azalıyor. Üç kez beslen ve yuvaya dön; her dönüşte onlara götür.")
	else:
		var Y := Vector2(H.D.yuva.x, H.D.yuva.z)
		hedef = _uzaga(Y, 130.0)
		H.hud.anlat("Rüzgârın temiz geldiği yöne yürü. Kokla düğmesi yolu gösterir.")

func beslendi() -> void:
	# kalan yol: yiyecek bulup yuvaya dönmek
	if H.asama == 4 and H.adimi == 2 and yol_ayrimi == "kal":
		H.hud.anlat("Ağzında bir lokma var. Yuvaya götür.")
		set_meta("lokma", true)

func yuvaya_bak() -> void:
	if H.asama == 4 and H.adimi == 2 and yol_ayrimi == "kal" and get_meta("lokma", false):
		var P := H.P
		if Vector2(P.position.x - H.D.yuva.x, P.position.z - H.D.yuva.z).length() < 2.5 * maxf(1.0, H.en):
			set_meta("lokma", false)
			tasinan += 1
			P.eylem("Ic", 2.0)
			if yavrular.size() > 0:
				yavrular[0].seslen("yavru", 1.3)
			H.hud.anlat(["İlk lokmayı paylaştılar.", "İkinci lokma. Sesleri biraz güçlendi.", "Üçüncü lokma. Yakında bulunacak bir şey kalmadı."][tasinan - 1])
			H.hud.buyume(tasinan / 3.0)

func _son_yol() -> void:
	H.adimi = 3
	H.t = 0.0
	Uzay.oynat(H.D.get_parent(), "kul", func() -> void:
		C.patla()
		Muzik.cal("yokolus", 1.0)
		H.hud.anlat("Uzakta bütün ufuk kızardı." if yol_ayrimi == "kal" else "Vardığın yerde de gök kül rengi. Kaçılacak yer kalmadı."))

func koku() -> Array:
	# kokla düğmesinin göstereceği ek hedefler
	var L: Array = []
	if H.asama == 3:
		if es and H.adimi == 3:
			L.append([es.position, Color(1.0, 0.6, 0.85)])
		if H.adimi == 4 or H.adimi == 6:
			L.append([H.D.yuva, Color(0.75, 1.0, 0.55)])
	elif H.asama == 4 and H.adimi == 2:
		var p := H.D.yuva
		if yol_ayrimi == "goc":
			p = Vector3(hedef.x, H.D.A.y(hedef.x, hedef.y), hedef.y)
		L.append([p, Color(0.75, 1.0, 0.55)])
	return L
