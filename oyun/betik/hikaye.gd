class_name Hikaye
extends Node
# Bir hayatın akışı: yumurta → yavru → genç. Görev listesi yok; olaylar, yer ve hayvanın deneyimi.

var D: Dunya
var P: Oyuncu
var hud: Hud
var tur: Dictionary
var asama := 0
var t := 0.0               # bu aşamadaki süre
var adimi := 0             # aşama içi olay sırası
var avlar := 0
var toplam_av := 0
var kardes: Array[Canli] = []
var ana_dino: Canli
var yirtici: Yirtici
var suru: Array[Canli] = []
var surude := false
var secim := ""
var bocekler: Array[Node3D] = []
var kucukler: Array[Canli] = []
var ucanlar: Array[Canli] = []
var yumurtalar: Array[Node3D] = []
var benim_yumurta: Node3D
var vurus := 0
var sure := 0.0
var yol := 0.0
var kayip := 0
var bitti := false
var koku_izi: Array[Node3D] = []
var _son := Vector3.ZERO
var _boc_t := 0.0
var _mesaj := {}
var _gordu := false
var _tehlike_t := 0.0
var _muzip_t := 0.0
var _kacan: Canli
var komsular: Array[Canli] = []
var en := 1.0
var ot := false
var hep := false
var bakim := "besler"
var _besle_t := 25.0
var _anne_is := ""        # "", "getir", "savun"
var _savundu := false
var _dovus := 0.0          # annenin avcıyla karşı karşıya kaldığı süre
var secim2 := ""            # erişkinlik ve son mevsimde yapılan
var olgun: Olgun

func kur(dunya: Dunya, oyuncu: Oyuncu, h: Hud, tur_verisi: Dictionary, kayit: Dictionary) -> void:
	D = dunya
	P = oyuncu
	hud = h
	tur = tur_verisi
	var Y := D.yuva
	en = float(tur.en)
	ot = tur.bes == "ot"
	hep = tur.bes == "hep"
	bakim = tur.bakim
	ana_dino = _hayvan(tur.model, tur.ses, float(tur.olcek.eriskin), en)
	ana_dino.koy(Y.x + 2.6 * clampf(en, 1.0, 2.6), Y.z - 1.4 * clampf(en, 1.0, 2.6), -1.1)
	yirtici = Yirtici.new()
	D.add_child(yirtici)
	var yad: String = Oyun.donem.yirtici
	var ymodel := "res://model/postosuchus.glb"
	var yses := "res://ses/postosuchus/"
	var yismi := "Postosuchus"
	if yad != "postosuchus":
		var yt: Dictionary = Oyun.turler[yad]
		ymodel = "res://model/dino/%s.glb" % yad
		yses = "res://ses/tur/%s/" % yad
		yismi = yt.ad
		yirtici.en = float(yt.L) / 2.85
	yirtici.kur(D.A, D.B, ymodel, yses, 1.0)
	yirtici.yaricap = 0.5
	yirtici.yur_hizi = 1.2
	yirtici.kos_hizi = 6.4
	yirtici.hedef = P
	yirtici.gizli = _gorunurluk
	yirtici.gordu.connect(_goruldu)
	yirtici.yakaladi.connect(func(m: float) -> void: P.hasar(m, yismi))
	_yirtici_uzaga()
	for i in (4 if Oyun.donem.bolge.ucan else 0):
		var u := _hayvan("res://model/eudimorphodon.glb", "", 1.6)
		u.set_process(false)
		u.kanat(true)
		u.golge.visible = false
		u.oynat("Kos")
		ucanlar.append(u)
	asama = int(kayit.get("asama", 0))
	toplam_av = int(kayit.get("av", 0))
	sure = float(kayit.get("sure", 0.0))
	yol = float(kayit.get("yol", 0.0))
	kayip = int(kayit.get("kayip", 0))
	surude = bool(kayit.get("surude", false))
	secim = str(kayit.get("secim", ""))
	secim2 = str(kayit.get("secim2", ""))
	olgun = Olgun.new(self)
	# bölgenin diğer sakinleri uzakta kendi hâlinde dolaşır
	var ks: Array = Oyun.donem.komsu
	for i in mini(4, ks.size() * 2):
		var kad: String = ks[i % ks.size()]
		var kt: Dictionary = Oyun.turler[kad]
		var c := _hayvan("res://model/dino/%s.glb" % kad, "res://ses/tur/%s/" % kad, randf_range(0.8, 1.0), float(kt.L) / 2.85)
		c.yur_hizi = float(kt.yuru)
		var m := Vector2(D.suru_yeri.x, D.suru_yeri.z) + Vector2.from_angle(i * 1.9) * randf_range(30.0, 70.0)
		_dagit(c, m, 12.0)
		c.set_meta("ev", m)
		komsular.append(c)
	var yeni := not kayit.has("asama")
	hud.beslenme(tur.bes, Beslenme.kisa(tur))
	_asama_baslat(asama)
	if kayit.has("goc"):
		var g: Dictionary = kayit.goc
		P.can = float(g.can)
		P.aclik = float(g.aclik)
		P.susuzluk = float(g.susuzluk)
		avlar = int(g.avlar)
		var B: Dictionary = Oyun.donem.bolge
		# yeni diyarda çocukluk yazıları tekrarlanmasın
		_mesaj["ayril"] = true
		hud.anlat("Yeni bir diyardasın. Kokular, sesler, komşular başka.")
		hud.hikaye([{"baslik": B.ad, "metin": "Günlerce yürüdün. " + str(B.metin), "etiket": "OYUN YORUMU: tek bir hayvanın diyarlar aşması oyun gereğidir.", "son": "Devam"}], Callable())
	if yeni:
		Muzik.cal("tanisma", 1.0)
		hud.hikaye(Anlati.giris(tur, Oyun.donem.bolge), Callable())

func _hayvan(model: String, ses_dizini: String, boy: float, boy_carpani := 1.0) -> Canli:
	var c := Canli.new()
	c.en = boy_carpani
	if model.ends_with("eudimorphodon.glb"):
		c.ucar = true
		c.ses_kalin = 1.5
	D.add_child(c)
	c.kur(D.A, D.B, model, ses_dizini, boy)
	c.yur_hizi = float(tur.yuru)
	c.kos_hizi = float(tur.kos)
	c.set_meta("t", randf() * 5.0)
	c.set_meta("hedef", Vector2.ZERO)
	return c

func _asama_baslat(n: int) -> void:
	asama = n
	t = 0.0
	adimi = 0
	avlar = 0
	_mesaj.clear()
	var a: Dictionary = tur.asamalar[n]
	D.hava(a.hava)
	P.boyutla(float(a.olcek))
	P.can = 100.0
	P.aclik = 72.0 if n > 0 else 100.0
	P.susuzluk = 75.0 if n > 0 else 100.0
	P.enerji = 100.0
	P.comeldi = false
	P.olu = false
	_temizle()
	olgun.temizle()
	var Y := D.yuva
	Oyun.kaydet({"tur": Oyun.tur_id, "donem": Oyun.donem_id, "tek": Oyun.tek_hayat, "asama": n, "av": toplam_av, "sure": sure, "yol": yol, "kayip": kayip, "surude": surude, "secim": secim, "secim2": secim2, "bolge": Oyun.bolge_id})
	hud.asama_adi(a.ad)
	_kacan = null
	if n == 0:
		Muzik.cal("", 1.0)
	if n == 0:
		_yumurta_kur()
		P.visible = false
		P.golge.visible = false
		P.donuk = true
		P.koy(Y.x, Y.z, 0.6)
		P.aci = 2.4
		P.egim = 0.72
		hud.oyun_dugmeleri(false)
		hud.anlat(a.giris)
		ana_dino.koy(Y.x + 1.9 * clampf(en, 1.0, 2.6), Y.z - 1.2 * clampf(en, 1.0, 2.6), -1.0)
		return
	P.visible = true
	P.golge.visible = true
	P.donuk = false
	yirtici.hasar = 45.0 if n < 3 else 20.0
	P.ihtiyac_hizi = 0.7 if n == 1 else 1.0
	P.acilis = 0.0
	_besle_t = 25.0
	_savundu = false
	hud.oyun_dugmeleri(true)
	hud.anlat(a.giris)
	P.tavan = 2.5 if n == 1 else 20.0
	if P.ucar:
		hud.ipucu("Yüksel düğmesini basılı tut: kanat çırp. Alçal: pike yap" if n < 2 else "Göle uç, sıçrayan balığın üstünden alçaktan geç ve Yakala. Kokla yolu gösterir")
	if n == 1:
		P.koy(Y.x + 0.2 * D.A.yuva_k, Y.z + 0.6 * D.A.yuva_k, 0.4)
		P.aci = 0.4 + PI + 0.85
		P.egim = 0.5
		ana_dino.koy(Y.x + 2.6 * clampf(en, 1.0, 2.6), Y.z - 1.4 * clampf(en, 1.0, 2.6), -1.1)
		for i in 3:
			var k := _hayvan(tur.model, tur.ses, float(tur.olcek.yavru) * (0.9 + i * 0.05), en)
			k.koy(Y.x + cos(i * 2.1) * 0.9, Y.z + sin(i * 2.1) * 0.9, randf() * TAU)
			kardes.append(k)
		yirtici.uyku = true
		_yirtici_uzaga()
	elif n >= 3:
		olgun.baslat(n)
	else:
		_anne_is = ""
		P.koy(Y.x + 1.0, Y.z + 2.0, atan2(D.suru_yeri.x - Y.x, D.suru_yeri.z - Y.z))
		P.aci = P.yon + PI + 0.7
		ana_dino.koy(Y.x + 3.0 * clampf(en, 1.0, 2.6), Y.z - 2.0 * clampf(en, 1.0, 2.6), -1.1)
		for i in 3:
			var k := _hayvan(tur.model, tur.ses, float(tur.olcek.genc) * (0.85 + i * 0.05), en)
			k.koy(D.suru_yeri.x + cos(i * 2.1) * 2.5 * maxf(1.0, en), D.suru_yeri.z + sin(i * 2.1) * 2.5 * maxf(1.0, en), randf() * TAU)
			suru.append(k)
		for i in (0 if ot or tur.ucar else 6):
			var m := _hayvan("res://model/morganucodon.glb", "", 1.2)
			m.yur_hizi = 0.4
			m.kos_hizi = 3.0
			var c := D.av_yeri if i < 3 else D.su_kiyi
			_dagit(m, Vector2(c.x, c.z), 14.0)
			kucukler.append(m)
		yirtici.uyku = false
		yirtici.olcek = 1.0
		_yirtici_uzaga()

func _temizle() -> void:
	for L: Array in [kardes, suru, kucukler]:
		for c: Node in L:
			c.queue_free()
		L.clear()
	for c in bocekler:
		c.queue_free()
	bocekler.clear()
	for c in yumurtalar:
		c.queue_free()
	yumurtalar.clear()
	benim_yumurta = null
	vurus = 0

func _yirtici_uzaga() -> void:
	var x := D.yuva.x - 70.0
	var z := D.yuva.z - 90.0
	var q := 0
	while D.A.derinlik(x, z) > -0.3 and q < 60:
		x += 7.0
		q += 1
	yirtici.koy(x, z, 0.0)
	yirtici.ev = Vector2(x, z)
	yirtici.durum = "gez"

func _dagit(c: Canli, m: Vector2, r: float) -> void:
	for q in 30:
		var x := m.x + randf_range(-r, r)
		var z := m.y + randf_range(-r, r)
		if D.A.derinlik(x, z) < -0.2:
			c.koy(x, z, randf() * TAU)
			c.set_meta("hedef", Vector2(x, z))
			return
	c.koy(m.x, m.y, 0.0)

# ---------- yumurta ----------
func _kabuk_mal() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.74, 0.65, 0.5)
	m.roughness = 0.82
	var nt := NoiseTexture2D.new()
	nt.seamless = true
	var g := FastNoiseLite.new()
	g.noise_type = FastNoiseLite.TYPE_CELLULAR
	g.frequency = 0.06
	nt.noise = g
	var rampa := Gradient.new()
	rampa.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	rampa.colors = PackedColorArray([Color(0.34, 0.24, 0.15), Color(0.86, 0.8, 0.68), Color(1, 0.96, 0.86)])
	nt.color_ramp = rampa
	m.albedo_texture = nt
	m.uv1_scale = Vector3(3, 2, 1)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func _yumurta_mesh() -> ArrayMesh:
	# tek ucu sivri yumurta; iki yüzey: alt ve üst kabuk, kırık çizgisi testere dişli
	var ag := ArrayMesh.new()
	var mal := _kabuk_mal()
	const M := 32
	const K := 20
	for parca in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var nokta := func(i: int, j: int) -> void:
			var a := i * TAU / M
			var kir := 0.56 + (0.07 if i % 4 < 2 else -0.05) + sin(i * 2.7) * 0.025
			var v := (float(j) / K) * kir if parca == 0 else kir + (float(j) / K) * (1.0 - kir)
			var th := v * PI
			var r := sin(th) * 0.075 * (1.0 + cos(th) * 0.09)
			var yk := (1.0 - cos(th)) * 0.105
			st.set_uv(Vector2(float(i) / M, v))
			st.add_vertex(Vector3(cos(a) * r, yk, sin(a) * r))
		for j in K:
			for i in M:
				for c: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i, j + 1), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
					nokta.call(c.x % M, c.y)
		st.generate_normals()
		st.commit(ag)
		ag.surface_set_material(parca, mal)
	return ag

func _yumurta_kur() -> void:
	var tam := _yumurta_mesh()
	var Y := D.yuva
	var yer := [Vector3(0, 0, 0), Vector3(0.22, 0, 0.09), Vector3(-0.17, 0, 0.17), Vector3(-0.08, 0, -0.22), Vector3(0.17, 0, -0.17)]
	for i in yer.size():
		var kok := Node3D.new()
		var x: float = Y.x + yer[i].x * D.A.yuva_k
		var z: float = Y.z + yer[i].z * D.A.yuva_k
		kok.position = Vector3(x, D.A.y(x, z) - 0.028 * D.A.yuva_k, z)
		kok.scale = Vector3.ONE * D.A.yuva_k * (1.0 if i == 0 else randf_range(0.86, 1.06))
		kok.rotation = Vector3(randf_range(-0.25, 0.25), randf() * TAU, randf_range(-0.25, 0.25))
		for p in 2:
			var tek := ArrayMesh.new()
			tek.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tam.surface_get_arrays(p))
			tek.surface_set_material(0, tam.surface_get_material(p))
			var m := MeshInstance3D.new()
			m.mesh = tek
			m.name = "p%d" % p
			kok.add_child(m)
		D.add_child(kok)
		yumurtalar.append(kok)
	benim_yumurta = yumurtalar[0]

func kir() -> void:
	# yumurtadayken dokunuş
	if asama != 0 or benim_yumurta == null or vurus >= 6:
		return
	vurus += 1
	P.ses.stream = load("res://ses/ortam/catlak%d.ogg" % (vurus % 3))
	P.ses.play()
	var tw := create_tween()
	var r0 := benim_yumurta.rotation
	tw.tween_property(benim_yumurta, "rotation", r0 + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3)), 0.08)
	tw.tween_property(benim_yumurta, "rotation", r0, 0.25).set_trans(Tween.TRANS_BOUNCE)
	var ust: Node3D = benim_yumurta.get_node("p1")
	ust.position.y = vurus * 0.0022
	ust.rotation.z = vurus * 0.025
	if vurus == 2:
		hud.anlat("Kabuk çatlıyor.")
	if vurus == 4:
		hud.anlat("Dışarıdan bir ses: sana sesleniyor." if bakim != "yok" else "Dışarıdan yalnız rüzgârın sesi geliyor.")
		if bakim != "yok":
			ana_dino.seslen("yavru", 1.0)
			ana_dino.eylem("Ic", 2.5)
	if vurus == 6:
		Muzik.cal("cikis", 0.3)
		var t2 := create_tween().set_parallel()
		t2.tween_property(ust, "position", Vector3(0.13, -0.02, 0.06), 0.5).set_trans(Tween.TRANS_BACK)
		t2.tween_property(ust, "rotation", Vector3(0.4, 0.5, 2.2), 0.5)
		P.visible = true
		P.golge.visible = true
		P.seslen("yavru", 1.35)
		if bakim != "yok":
			# anne kameranın gördüğü yere, başı yavruya uzanacak uzaklıkta
			var f := Vector2(-sin(P.aci), -cos(P.aci))
			var sag := Vector2(-f.y, f.x)
			var pp := Vector2(P.position.x, P.position.z)
			var m := pp + (f * 0.55 + sag * 0.84).normalized() * (1.3 * en + 0.15)
			ana_dino.koy(m.x, m.y, atan2(pp.x - m.x, pp.y - m.y))
			create_tween().tween_property(P, "acilis", 1.0, 2.0).set_trans(Tween.TRANS_SINE)
			ana_dino.eylem("Ic", 3.0)
			ana_dino.seslen("yavru" if randf() < 0.5 else "kur", 0.9)
			hud.anlat("Annen başını eğdi. Sıcak soluğu üstünde; burnuyla seni usulca dürtüyor.")
		else:
			hud.anlat("Kimse beklemiyor. Bu dünyada ilk andan beri kendi başınasın.")
		# yavru kabuğun içinden doğrulur
		create_tween().tween_method(P.boyutla, float(tur.olcek.yavru) * 0.4, float(tur.olcek.yavru), 2.2).set_trans(Tween.TRANS_SINE)
		P.eylem("Yaralan", 1.2)
		t = 0.0
		adimi = 10

# ---------- her kare ----------
signal goc(bolge: String)
var _goc_soruldu := false

const KENAR := 470.0

func goc_sor() -> void:
	if bitti or P.olu:
		return
	if asama < 1:
		_bir("goc_erken", "Önce yumurtandan çık.")
		return
	var B: Dictionary = Oyun.oku("res://veri/bolge.json")
	var idler: Array = []
	var adlar: Array = []
	for k: String in B:
		if k != Oyun.bolge_id:
			idler.append(k)
			adlar.append(B[k].ad)
	adlar.append("Burada kal")
	var soru := "Ufkun ötesinde başka diyarlar var. Nereye gideceksin?"
	if asama >= 3:
		soru += " Bu mevsimin olayları yeni diyarda baştan başlar."
	hud.secim_sor(soru, adlar, func(i: int) -> void:
		if i >= idler.size():
			return
		Oyun.kaydet({"tur": Oyun.tur_id, "donem": Oyun.donem_id, "tek": Oyun.tek_hayat, "asama": asama, "av": toplam_av, "sure": sure, "yol": yol, "kayip": kayip, "surude": surude, "secim": secim, "secim2": secim2,
			"bolge": idler[i], "goc": {"can": P.can, "aclik": P.aclik, "susuzluk": P.susuzluk, "avlar": avlar}})
		goc.emit(idler[i]))

func _kenar() -> void:
	var u := maxf(absf(P.position.x), absf(P.position.z))
	if u < KENAR - 25.0:
		_goc_soruldu = false
	elif u > KENAR and not _goc_soruldu and asama >= 1:
		_goc_soruldu = true
		goc_sor()

func guncel(dt: float) -> void:
	_kenar()
	if bitti:
		return
	t += dt
	sure += dt
	yol += Vector2(P.position.x - _son.x, P.position.z - _son.z).length() if _son != Vector3.ZERO and P.position.distance_to(_son) < 2.0 else 0.0
	_son = P.position
	yirtici.yonet(dt)
	_ucanlar(dt)
	if asama < 3:
		_ana(dt)
	_komsu(dt)
	if asama == 0:
		if adimi == 10 and t > 5.5:
			_asama_baslat(1)
		elif adimi == 0 and t > 2.5:
			hud.ipucu("Kabuğu kırmak için ekrana dokun")
		return
	_kardesler(dt)
	_surusu(dt)
	_kucukler(dt)
	_bocekler(dt)
	_uyari()
	if asama < 3:
		_muzik(dt)
	else:
		_muzik_olgun()
	if asama == 1:
		_yavru(dt)
	elif asama == 2:
		_genc(dt)
	else:
		olgun.yuvaya_bak()
		olgun.guncel(dt)

func _muzik(dt: float) -> void:
	if P.olu:
		return
	_tehlike_t = maxf(0.0, _tehlike_t - dt)
	if yirtici.durum == "kova" or yirtici.durum == "tehdit":
		_tehlike_t = 3.0
	# avcı yakında ama henüz görmedi: pusu gerilimi
	var pusu := (asama == 1 and adimi >= 1 and adimi <= 2) or (asama == 2 and adimi == 4 and P.position.distance_to(yirtici.position) < 32.0)
	var sinsi := false
	if P.comeldi:
		for k in bocekler + kucukler:
			if P.position.distance_to(k.position) < 9.0:
				sinsi = true
	# yavrunun böcek kovalaması muzip bir sahne
	var komik := false
	if asama == 1:
		for b in bocekler:
			if P.position.distance_to(b.position) < 2.2 and P.hiz > 0.3:
				komik = true
	_muzip_t = 5.0 if komik else maxf(0.0, _muzip_t - dt)
	if _tehlike_t > 0.0:
		Muzik.cal("tehlike", 0.8)
	elif pusu:
		Muzik.cal("pusu", 1.2)
	elif not Muzik.mesgul():
		var ad := "yuva" if asama == 1 else "kesif"
		if P.can < 35.0:
			ad = "bitkin"
		elif P.susuzluk < 22.0:
			ad = "susuz"
		elif P.aclik < 22.0:
			ad = "aclik"
		elif sinsi:
			ad = "av"
		elif _muzip_t > 0.0:
			ad = "muzip"
		Muzik.cal(ad, 2.0)
	# burnunun dibinden kaçan av
	var yakin: Canli = null
	for k in kucukler:
		if P.position.distance_to(k.position) < 2.0:
			yakin = k
	if yakin:
		_kacan = yakin
	elif _kacan and is_instance_valid(_kacan) and P.position.distance_to(_kacan.position) > 5.0:
		_kacan = null
		Muzik.vurgu("kacti")

func _muzik_olgun() -> void:
	if P.olu or Muzik.mesgul() or (asama == 4 and adimi >= 5):
		return
	var ad := "kesif_kul" if asama == 4 else "kesif2"
	if yirtici.durum == "kova" or yirtici.durum == "tehdit":
		ad = "tehlike"
	elif P.can < 35.0:
		ad = "bitkin"
	elif P.susuzluk < 22.0:
		ad = "susuz"
	elif P.aclik < 22.0:
		ad = "aclik"
	Muzik.cal(ad, 2.0)

func _sec(soru: String, secenekler: Array, sonra: Callable) -> void:
	hud.secim_sor(soru, secenekler, sonra)

func son_mevsim_bitti() -> void:
	bitti = true
	var metin := ozet_metni("")
	hud.gecis("", func() -> void:
		Muzik.cal("yokolus_son", 2.0)
		hud.hikaye(Anlati.yok_olus(), func() -> void:
			hud.hikaye(Anlati.sonrasi(tur), func() -> void:
				get_tree().paused = true
				Oyun.kayit_sil()
				hud.ozet("Bir türün son tanığı", metin, false))))

func _bir(anahtar: String, metin: String) -> void:
	if not _mesaj.has(anahtar):
		_mesaj[anahtar] = true
		hud.anlat(metin)

func _uyari() -> void:
	if P.susuzluk < 45.0:
		_bir("su", "Boğazın kuruyor. Havada su kokusu var." if asama == 2 else "Susadın. Kardeşlerin suya doğru bakıyor.")
	if P.aclik < 45.0:
		_bir("ac", "Karnın kazınıyor. Burnun yeşil sürgün arıyor." if ot else "Karnın kazınıyor. Burnun av arıyor.")
	if P.enerji < 20.0:
		_bir("yorgun", "Bacakların ağırlaştı. Biraz durmalısın.")

func _yavru(dt: float) -> void:
	var a: Dictionary = tur.asamalar[1]
	var oran := clampf(avlar / float(a.av_hedef), 0.0, 1.0)
	P.boyutla(move_toward(P.olcek, lerpf(a.olcek, a.olcek_son, oran), dt * 0.02))
	hud.buyume(oran * 0.75 + (0.25 if adimi >= 3 else 0.0))
	if t > 9.0:
		_bir("bocek", "Açık yeşil parlayan taze sürgünler yenir. Yanına git, dene." if ot else "Eğreltilerin arasında bir şey kıpırdıyor. Yenecek bir şey mi?")
		hud.ipucu_bir("Kokla düğmesi çevredeki av ve suyun izini gösterir")
	# ilk baskın
	if adimi == 0 and (avlar >= 2 or t > 100.0):
		adimi = 1
		t = 0.0
		Muzik.ui("uyari")
		hud.anlat("Yer titriyor: ağır adımlar. Yetişkin alarm veriyor!")
		hud.ipucu("Bitkilerin arasına gir ve Çömel")
		ana_dino.seslen("alarm")
		var a2 := randf() * TAU
		var x := D.yuva.x + cos(a2) * 30.0
		var z := D.yuva.z + sin(a2) * 30.0
		for i in 12:
			if D.A.derinlik(x, z) < -0.3:
				break
			a2 += 0.55
			x = D.yuva.x + cos(a2) * 30.0
			z = D.yuva.z + sin(a2) * 30.0
		yirtici.koy(x, z, atan2(D.yuva.x - x, D.yuva.z - z))
		yirtici.git(D.yuva.x + cos(a2) * 5.0, D.yuva.z + sin(a2) * 5.0)
		yirtici.seslen("cagri", 0.7)
	elif adimi == 1 and t > 11.0:
		# artık avlanıyor: açıkta kalanı görür
		adimi = 2
		t = 0.0
		yirtici.uyku = false
		yirtici.ev = Vector2(D.yuva.x - 60, D.yuva.z - 70)
		yirtici.seslen("tehdit", 0.75)
	elif adimi == 2 and (t > 22.0):
		adimi = 3
		yirtici.uyku = true
		yirtici.git(D.yuva.x - 75.0, D.yuva.z - 80.0)
		if kardes.size() > 2:
			var k: Canli = kardes.pop_back()
			k.queue_free()
			kayip += 1
			Muzik.cal("yas", 1.0)
			hud.anlat("Adımlar uzaklaştı. Yuvada bir kardeşin eksik.")
		else:
			Muzik.cal("kurtulus", 1.0)
			hud.anlat("Adımlar uzaklaştı. Saklanmayı öğrendin.")
		ana_dino.seslen("cagri")
	if adimi == 3 and avlar >= int(a.av_hedef):
		adimi = 4
		t = 0.0
		Muzik.ui("buyume")
		hud.anlat("Güçlendin. Bacakların artık daha uzağa gitmek istiyor.")
	if adimi == 4 and t > 6.0:
		adimi = 5
		hud.hikaye(Anlati.genclik(tur, Oyun.donem.bolge, kayip, _savundu), func() -> void:
			hud.gecis("Haftalar geçti...", func() -> void: _asama_baslat(2)))

func _genc(dt: float) -> void:
	var a: Dictionary = tur.asamalar[2]
	var oran := clampf(avlar / float(a.av_hedef), 0.0, 1.0)
	P.boyutla(move_toward(P.olcek, lerpf(a.olcek, a.olcek_son, oran), dt * 0.02))
	hud.buyume(oran * 0.6 + (0.4 if adimi >= 4 else (0.2 if adimi >= 2 else 0.0)))
	var uzak := Vector2(P.position.x - D.yuva.x, P.position.z - D.yuva.z).length()
	if ot and t > 20.0 and avlar < 2:
		_bir("filiz", "Açık yeşil parlayan sürgünlerden beslen; büyümen için gerekli. Bulamazsan kokla.")
	if t > 8.0:
		_bir("cagri", "Uzaktan tanıdık çağrılar geliyor: senin türün. Kokla, yönünü bul.")
	if uzak > 35.0:
		if not _mesaj.has("ayril"):
			Muzik.cal("goc", 1.0)
		_bir("ayril", "Yuvayı arkanda bıraktın. Bu ilk göçün.")
		if adimi == 0:
			adimi = 1
	var sy := D.suru_yeri
	if adimi <= 1 and suru.size() > 0 and P.position.distance_to(suru[0].position) < 7.0 * maxf(1.0, en * 0.8):
		adimi = 2
		suru[0].seslen("cagri", 1.1)
		Muzik.cal("tanisma", 1.0)
		hud.secim_sor("Genç bir sürü seni kokluyor. Yanlarında yer açıyorlar.", ["Sürüye katıl", "Yalnız devam et"], _suru_secimi)
	if adimi == 2 and secim != "" and avlar >= 2:
		adimi = 3
		t = 0.0
	if adimi == 3 and t > 12.0:
		adimi = 4
		_gordu = false
		var yon := randf() * TAU
		var x := P.position.x
		var z := P.position.z
		for i in 14:
			x = P.position.x + cos(yon) * 26.0
			z = P.position.z + sin(yon) * 26.0
			if D.A.derinlik(x, z) < -0.3:
				break
			yon += 0.45
		yirtici.koy(x, z, atan2(P.position.x - x, P.position.z - z))
		yirtici.ev = Vector2(x, z)
		yirtici.git(P.position.x, P.position.z)
		yirtici.seslen("cagri", 0.7)
		hud.anlat("Kuşkulu bir sessizlik. Rüzgâr ağır bir koku getiriyor." if not surude else "Sürüden keskin bir alarm sesi: büyük bir avcı!")
		if surude and suru.size() > 0:
			suru[0].seslen("alarm", 1.1)
	if adimi == 4:
		var u := P.position.distance_to(yirtici.position)
		if yirtici.durum == "kova" or yirtici.durum == "tehdit":
			_gordu = true
		if (u > 55.0 or (_gordu and yirtici.durum == "gez" and u > 18.0)) and not P.olu:
			adimi = 5
			t = 0.0
			Muzik.ui("buyume")
			yirtici.uyku = true
			yirtici.git(yirtici.position.x * 2.0 - P.position.x, yirtici.position.z * 2.0 - P.position.z)
			Muzik.cal("kurtulus", 0.8)
			hud.anlat("Büyük avcıdan kurtuldun.")
	if adimi == 5:
		if avlar >= int(a.av_hedef) and t > 7.0:
			adimi = 6
			Muzik.cal("son", 1.0)
			hud.anlat("Artık genç değilsin.")
			hud.hikaye(Anlati.olgunluk(tur, surude), func() -> void:
				hud.gecis("Yıllar geçti...", func() -> void: _asama_baslat(3)))
		elif t > 6.0:
			_bir("son", "Daha güçlü olman gerek. Avlan." if not ot else "Daha güçlü olman gerek. Beslen.")

func _suru_secimi(i: int) -> void:
	surude = i == 0
	Muzik.cal("katil" if surude else "yalniz", 1.0)
	secim = "Sürüye katıldı" if surude else "Yalnız yaşadı"
	hud.anlat(("Artık bir sürünün parçasısın. Birlikte gezeceksiniz." if ot else "Artık bir sürünün parçasısın. Birlikte avlanacaksınız.") if surude else "Kendi yoluna gittin. Daha sessiz, daha dikkatli olmalısın.")

func _gorunurluk() -> float:
	if P.ucar and P.yukseklik > 1.2:
		return 0.0
	var ortu := D.B.ortu(P.position.x, P.position.z)
	var f := 1.0
	if P.comeldi:
		f *= 0.55
		f *= 1.0 - ortu * 0.85
		if P.hiz < 0.1 and ortu > 0.35:
			f = 0.0
	else:
		f *= 1.0 - ortu * 0.3
	if P.hiz > 3.0:
		f *= 1.5
	f *= 0.55 + minf(P.olcek * en, 1.6) * 0.7
	if not surude and secim != "":
		f *= 0.75
	return f

func _goruldu() -> void:
	if asama > 0 and not (asama == 3 and adimi == 6):
		Muzik.ui("uyari")
		hud.anlat("Seni gördü. KAÇ!")

func _ana(dt: float) -> void:
	if asama == 0:
		return
	var Y := D.yuva
	var p := Vector2(ana_dino.position.x, ana_dino.position.z)
	var pp := Vector2(P.position.x, P.position.z)
	var yp := Vector2(yirtici.position.x, yirtici.position.z)
	var bakiyor := asama == 1 and bakim != "yok"
	# savunma: avcı yuvaya yaklaşırsa anne önüne atılır
	if bakiyor and _anne_is != "savun" and not _savundu and adimi == 2 and yp.distance_to(pp) < 14.0 + 3.0 * en and (yirtici.durum == "kova" or yirtici.durum == "tehdit"):
		_anne_is = "savun"
		_besle_t = 0.0
		_dovus = 0.0
		yirtici.uyku = true
		ana_dino.seslen("tehdit", 0.9)
		Muzik.ui("uyari")
		hud.anlat("Annen avcıyla arana girdi!")
	if _anne_is == "savun":
		var hedef := yp.lerp(pp, 0.25)
		var u := p.distance_to(yp)
		var erim := 1.3 * (en + yirtici.en) + 0.3
		_besle_t += dt
		var anneye := atan2(p.x - yp.x, p.y - yp.y)
		yirtici.durum = "git"
		yirtici._nokta = yp
		# kamera kavgaya döner
		var orta := p.lerp(yp, 0.5)
		P.aci = lerp_angle(P.aci, atan2(pp.x - orta.x, pp.y - orta.y), minf(1.0, dt * 1.8))
		P.egim = move_toward(P.egim, 0.2, dt * 0.2)
		yirtici.yon = rotate_toward(yirtici.yon, anneye, 4.0 * dt)
		if u > erim:
			ana_dino.yurut(atan2(hedef.x - p.x, hedef.y - p.y), ana_dino.kos_hizi, dt, 7.0)
		else:
			_dovus += dt
			ana_dino.yurut(atan2(yp.x - p.x, yp.y - p.y), 0.0, dt, 7.0)
			ana_dino.yon = rotate_toward(ana_dino.yon, atan2(yp.x - p.x, yp.y - p.y), 6.0 * dt)
			if not ana_dino.mesgul():
				ana_dino.eylem("Saldir" if randf() < 0.5 else "Tehdit", 1.2, 1.4)
				ana_dino.seslen("saldiri", 0.9)
			if not yirtici.mesgul() and randf() < dt * 1.2:
				yirtici.eylem("Saldir" if randf() < 0.5 else "Tehdit", 1.1, 1.4)
				yirtici.seslen("tehdit", 0.72)
		if _dovus > 4.5 or _besle_t > 11.0:
			_savundu = true
			_anne_is = ""
			_besle_t = 30.0
			yirtici._eylem = ""
			yirtici.eylem("Yaralan", 0.8)
			yirtici.seslen("aci", 0.8)
			yirtici.git(Y.x - 75.0, Y.z - 80.0)
			hud.anlat("Avcı geri çekildi. Annen hâlâ hırlayarak ardından bakıyor.")
		return
	# besleme: avlanan türlerde yetişkin yuvaya yiyecek getirir
	if bakiyor and bakim == "besler" and adimi != 1 and adimi != 2:
		_besle_t -= dt
		if _anne_is == "" and _besle_t <= 0.0:
			_anne_is = "getir"
			ana_dino.set_meta("hedef", Vector2(Y.x, Y.z) + Vector2.from_angle(randf() * TAU) * 14.0)
			ana_dino.set_meta("gitti", false)
		if _anne_is == "getir":
			var gitti: bool = ana_dino.get_meta("gitti", false)
			var hedef: Vector2 = ana_dino.get_meta("hedef")
			if gitti:
				hedef = pp
			var u := p.distance_to(hedef)
			if not gitti and u < 1.0:
				ana_dino.set_meta("gitti", true)
				ana_dino.eylem("Ye", 1.5)
			elif gitti and u < 0.9 * en + 0.5:
				_anne_is = ""
				_besle_t = 45.0
				ana_dino.eylem("Ic", 2.0)
				ana_dino.seslen("yavru", 0.95)
				P.aclik = minf(100.0, P.aclik + 22.0)
				_mesaj.erase("ac")
				hud.anlat("Annen ağzında bir lokma getirdi ve önüne bıraktı.")
			else:
				ana_dino.yurut(atan2(hedef.x - p.x, hedef.y - p.y), ana_dino.yur_hizi * 1.6, dt, 3.0)
			return
	var m: float = ana_dino.get_meta("t") - dt
	var h2: Vector2 = ana_dino.get_meta("hedef")
	if m < 0.0:
		m = randf_range(5.0, 11.0)
		var merkez := Vector2(Y.x, Y.z)
		var r := randf_range(2.0, 5.0)
		if bakiyor and bakim == "korur":
			merkez = merkez.lerp(pp, 0.6)
			r = randf_range(1.2, 3.0)
		h2 = merkez + Vector2.from_angle(randf() * TAU) * r * maxf(1.0, en * 0.8)
		if randf() < 0.25:
			ana_dino.seslen("cagri")
	ana_dino.set_meta("t", m)
	ana_dino.set_meta("hedef", h2)
	var v := ana_dino.yur_hizi if p.distance_to(h2) > 0.8 else 0.0
	if v == 0.0 and ot and not ana_dino.mesgul() and randf() < dt * 0.25:
		ana_dino.eylem("Ye", 3.0)
	ana_dino.yurut(atan2(h2.x - p.x, h2.y - p.y), v, dt, 3.0)

func _komsu(dt: float) -> void:
	for k in komsular:
		var p := Vector2(k.position.x, k.position.z)
		var m: float = k.get_meta("t") - dt
		var hedef: Vector2 = k.get_meta("hedef")
		if m < 0.0:
			m = randf_range(6.0, 16.0)
			hedef = Vector2(k.get_meta("ev")) + Vector2.from_angle(randf() * TAU) * randf_range(0.0, 14.0)
			if randf() < 0.2:
				k.seslen("cagri")
			elif randf() < 0.5:
				k.eylem("Ye", randf_range(2.0, 5.0))
		k.set_meta("t", m)
		k.set_meta("hedef", hedef)
		k.yurut(atan2(hedef.x - p.x, hedef.y - p.y), k.yur_hizi if p.distance_to(hedef) > 1.0 else 0.0, dt, 2.0)

func _kardesler(dt: float) -> void:
	var korku := yirtici.position.distance_to(D.yuva) < 24.0
	for i in kardes.size():
		var k := kardes[i]
		var p := Vector2(k.position.x, k.position.z)
		var m: float = k.get_meta("t") - dt
		var hedef: Vector2 = k.get_meta("hedef")
		if korku:
			hedef = Vector2(D.yuva.x, D.yuva.z) + Vector2.from_angle(i * 2.2) * 0.35
			m = 1.0
		elif m < 0.0:
			m = randf_range(2.0, 6.0)
			var merkez := Vector2(D.yuva.x, D.yuva.z)
			if P.susuzluk < 60.0 and P.susuzluk > 10.0:
				merkez = Vector2(D.su_kiyi.x, D.su_kiyi.z)
			elif randf() < 0.5:
				merkez = Vector2(P.position.x, P.position.z)
			hedef = merkez + Vector2.from_angle(randf() * TAU) * randf_range(0.4, 2.2)
			if randf() < 0.3:
				k.seslen("yavru", 1.3)
		k.set_meta("t", m)
		k.set_meta("hedef", hedef)
		var u := p.distance_to(hedef)
		var v := 0.0
		if u > 0.35:
			v = k.yur_hizi * sqrt(k.olcek) * (1.6 if u > 4.0 or korku else 0.9)
		if korku and u <= 0.35:
			k.govde.position.y = -0.3 * k.olcek
		else:
			k.govde.position.y = 0.0
		k.yurut(atan2(hedef.x - p.x, hedef.y - p.y), v, dt, 5.0)

func _surusu(dt: float) -> void:
	for i in suru.size():
		var k := suru[i]
		var p := Vector2(k.position.x, k.position.z)
		var m: float = k.get_meta("t") - dt
		var hedef: Vector2 = k.get_meta("hedef")
		var pp := Vector2(P.position.x, P.position.z)
		if surude:
			hedef = pp + Vector2.from_angle(P.yon * -1.0 + PI * 0.7 + i * 1.3) * (2.2 + i * 0.7) * maxf(1.0, en)
		elif m < 0.0 or hedef == Vector2.ZERO:
			m = randf_range(3.0, 8.0)
			hedef = Vector2(D.suru_yeri.x, D.suru_yeri.z) + Vector2.from_angle(randf() * TAU) * randf_range(1.0, 5.0)
			if randf() < 0.3:
				k.seslen("cagri", 1.15)
		k.set_meta("t", m)
		k.set_meta("hedef", hedef)
		var u := p.distance_to(hedef)
		var v := 0.0
		if u > (1.2 if surude else 0.6):
			v = k.yur_hizi if u < 5.0 else k.kos_hizi * 0.75
		if yirtici.durum == "kova" and k.position.distance_to(yirtici.position) < 18.0:
			hedef = p + (p - Vector2(yirtici.position.x, yirtici.position.z)).normalized() * 8.0
			v = k.kos_hizi * 0.8
		if k.ucar:
			# oyuncu havadaysa sürü de havalanır
			var h_hedef := 0.0
			if surude and P.yukseklik > 0.5:
				h_hedef = P.yukseklik + sin(sure * 1.3 + i * 2.0) * 0.4 - 0.2
			elif not surude and fmod(sure + i * 7.0, 26.0) < 12.0:
				h_hedef = 3.5 + i
				hedef = Vector2(D.suru_yeri.x, D.suru_yeri.z) + Vector2.from_angle(sure * 0.5 + i * 2.1) * (7.0 + i * 2.0)
			k.yukseklik = move_toward(k.yukseklik, h_hedef, dt * 1.8)
			if k.yukseklik > 0.04:
				var a := atan2(hedef.x - p.x, hedef.y - p.y)
				k.yatis = lerpf(k.yatis, clampf(-angle_difference(k.yon, a) * 0.8, -0.6, 0.6), minf(1.0, dt * 3.0))
				k.yon = rotate_toward(k.yon, a, 2.2 * dt)
				var hz := clampf(u * 1.2, 2.0, k.kos_hizi)
				k.position.x += sin(k.yon) * hz * dt
				k.position.z += cos(k.yon) * hz * dt
				continue
		k.yurut(atan2(hedef.x - p.x, hedef.y - p.y), v, dt, 5.0)

func _kucukler(dt: float) -> void:
	for k in kucukler:
		if k.olu:
			continue
		var p := Vector2(k.position.x, k.position.z)
		var pp := Vector2(P.position.x, P.position.z)
		var urk := p.distance_to(pp) < (2.0 if P.comeldi else 6.0)
		var m: float = k.get_meta("t") - dt
		var hedef: Vector2 = k.get_meta("hedef")
		if urk:
			hedef = p + (p - pp).normalized() * 5.0
			m = 1.0
		elif m < 0.0:
			m = randf_range(1.0, 4.0)
			hedef = p + Vector2.from_angle(randf() * TAU) * randf_range(0.0, 3.0)
		k.set_meta("t", m)
		k.set_meta("hedef", hedef)
		var v := 0.0
		if p.distance_to(hedef) > 0.3:
			v = k.kos_hizi if urk else k.yur_hizi
		# yorulur: bir süre kaçınca yavaşlar, yakalanabilir
		var yorgun: float = k.get_meta("yorgun", 0.0)
		yorgun = clampf(yorgun + (dt if urk else -dt), 0.0, 6.0)
		k.set_meta("yorgun", yorgun)
		if yorgun > 2.5:
			v *= 0.45
		k.yurut(atan2(hedef.x - p.x, hedef.y - p.y), v, dt, 7.0)

func _filiz(boy: float) -> Node3D:
	var kok := Node3D.new()
	var s: Node3D = (load("res://model/fern_02.glb") as PackedScene).instantiate()
	s.scale = Vector3.ONE * boy
	kok.add_child(s)
	# yenebilen taze sürgün süs bitkisinden ayırt edilsin: açık yeşil, hafif nabız.
	# yaprağın kendi malzemesi kopyalanır: saydam kısımlar parlayıp beyaz leke olmasın
	var tw := kok.create_tween().set_loops()
	tw.set_parallel(false)
	var mallar: Array = []
	for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		for yuz in m.mesh.get_surface_count():
			var om := m.mesh.surface_get_material(yuz) as BaseMaterial3D
			if om == null:
				continue
			var y := om.duplicate() as BaseMaterial3D
			y.albedo_color = Color(1.25, 1.55, 0.6)
			y.emission_enabled = true
			y.emission = Color(0.10, 0.22, 0.02)
			m.set_surface_override_material(yuz, y)
			mallar.append(y)
	var nabiz := func(v: float) -> void:
		for y: BaseMaterial3D in mallar:
			y.emission_energy_multiplier = v
	tw.tween_method(nabiz, 1.0, 0.25, 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_method(nabiz, 0.25, 1.0, 0.9).set_trans(Tween.TRANS_SINE)
	return kok

# su yüzeyinde sıçrayan küçük balık
func _balik() -> Node3D:
	var kok := Node3D.new()
	var pul := StandardMaterial3D.new()
	pul.albedo_color = Color(0.55, 0.6, 0.62)
	pul.metallic = 0.75
	pul.roughness = 0.25
	var govde := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	s.radial_segments = 14
	s.rings = 7
	s.material = pul
	govde.mesh = s
	govde.scale = Vector3(0.05, 0.085, 0.24)
	kok.add_child(govde)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v: Vector3 in [Vector3(0, 0, -0.1), Vector3(0, 0.055, -0.18), Vector3(0, 0, -0.15), Vector3(0, 0, -0.1), Vector3(0, 0, -0.15), Vector3(0, -0.055, -0.18)]:
		st.set_normal(Vector3.RIGHT)
		st.add_vertex(v)
	var kp := pul.duplicate() as StandardMaterial3D
	kp.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(kp)
	var kuyruk := MeshInstance3D.new()
	kuyruk.mesh = st.commit()
	kok.add_child(kuyruk)
	# halkalar: balığın yerini uzaktan belli eder
	var halka := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.92
	t.outer_radius = 1.0
	t.rings = 24
	t.ring_segments = 3
	var hm := StandardMaterial3D.new()
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hm.albedo_color = Color(0.85, 0.82, 0.74, 0.2)
	t.material = hm
	halka.mesh = t
	halka.name = "halka"
	halka.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kok.add_child(halka)
	var tw := halka.create_tween().set_loops()
	tw.tween_property(halka, "scale", Vector3(0.9, 0.05, 0.9), 1.6).from(Vector3(0.1, 0.05, 0.1))
	tw.parallel().tween_property(hm, "albedo_color:a", 0.0, 1.6).from(0.24)
	kok.set_meta("balik", true)
	return kok

func _bocek() -> Node3D:
	if ot or (hep and asama >= 2):
		return _filiz(0.28 * maxf(1.0, sqrt(en)) if asama == 1 else 0.6 * maxf(1.0, sqrt(en)))
	var kok := Node3D.new()
	var koyu := StandardMaterial3D.new()
	koyu.albedo_color = Color(0.09, 0.055, 0.03)
	koyu.roughness = 0.28
	koyu.metallic = 0.3
	for parca: Array in [[Vector3(0, 0.014, -0.012), Vector3(0.024, 0.018, 0.036)], [Vector3(0, 0.015, 0.012), Vector3(0.018, 0.015, 0.018)], [Vector3(0, 0.014, 0.027), Vector3(0.012, 0.011, 0.012)]]:
		var m := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.5
		s.height = 1.0
		s.radial_segments = 10
		s.rings = 5
		s.material = koyu
		m.mesh = s
		m.position = parca[0]
		m.scale = parca[1]
		kok.add_child(m)
	var bacak := CylinderMesh.new()
	bacak.top_radius = 0.0012
	bacak.bottom_radius = 0.0018
	bacak.height = 0.028
	bacak.radial_segments = 4
	bacak.material = koyu
	for i in 6:
		var m := MeshInstance3D.new()
		m.mesh = bacak
		var yan := -1.0 if i < 3 else 1.0
		m.position = Vector3(yan * 0.017, 0.009, (i % 3) * 0.014 - 0.012)
		m.rotation.z = yan * 1.0
		kok.add_child(m)
	return kok

func _bocekler(dt: float) -> void:
	if asama != 1 and not (ot or hep or tur.ucar):
		return
	_boc_t -= dt
	if bocekler.size() < 6 and _boc_t <= 0.0:
		_boc_t = 2.0
		var a := randf() * TAU
		var merkez := Vector2(D.yuva.x, D.yuva.z) if asama == 1 else Vector2(P.position.x, P.position.z)
		var uzak := randf_range(2.0, 8.0) * maxf(1.0, en * 0.8) if asama == 1 else randf_range(7.0, 20.0)
		var x := merkez.x + cos(a) * uzak
		var z := merkez.y + sin(a) * uzak
		if tur.ucar and asama >= 2:
			_balik_ekle()
		elif D.A.derinlik(x, z) < -0.1:
			var b := _bocek()
			b.position = Vector3(x, D.A.y(x, z), z)
			b.set_meta("yon", randf() * TAU)
			b.set_meta("t", 0.0)
			D.add_child(b)
			bocekler.append(b)
	for b in bocekler:
		if ot or (hep and asama >= 2):
			continue
		if b.has_meta("balik"):
			# arada bir sudan sıçrar
			var f := fposmod(t * 0.45 + float(b.get_meta("t")), 1.0)
			var sicrama := sin(f / 0.3 * PI) if f < 0.3 else 0.0
			var su := D.A.su_y(b.position.x, b.position.z)
			b.position.y = su + 0.02 + sicrama * 0.22
			var govde: Node3D = b.get_child(0)
			var kuyruk: Node3D = b.get_child(1)
			govde.rotation.x = cos(f / 0.3 * PI) * -0.9 if f < 0.3 else 0.0
			kuyruk.rotation.x = govde.rotation.x
			(b.get_node("halka") as Node3D).global_position.y = su + 0.012
			continue
		var m: float = b.get_meta("t") - dt
		var yon: float = b.get_meta("yon")
		if m < -randf_range(0.5, 2.0):
			m = randf_range(0.15, 0.6)
			yon = randf() * TAU
		var yakin := b.position.distance_to(P.position) < 0.9 and not P.comeldi and P.hiz > 0.7
		if yakin:
			yon = atan2(b.position.x - P.position.x, b.position.z - P.position.z)
			m = 0.4
		if m > 0.0:
			var v := 0.75 if yakin else 0.22
			b.position.x += sin(yon) * v * dt
			b.position.z += cos(yon) * v * dt
		b.position.y = D.A.y(b.position.x, b.position.z)
		b.rotation.y = yon
		b.set_meta("t", m)
		b.set_meta("yon", yon)

func _balik_ekle() -> void:
	# oyuncunun yakınında derin olmayan bir su noktası
	for q in 60:
		# yakında su yoksa yuvaya yakın kıyıda
		var m := Vector2(P.position.x, P.position.z) if q < 30 else Vector2(D.su_kiyi.x, D.su_kiyi.z)
		var p := m + Vector2.from_angle(randf() * TAU) * randf_range(4.0, 10.0 + q % 30)
		if D.A.derinlik(p.x, p.y) > 0.1:
			var b := _balik()
			b.position = Vector3(p.x, D.A.su_y(p.x, p.y), p.y)
			b.set_meta("t", randf())
			b.rotation.y = randf() * TAU
			D.add_child(b)
			bocekler.append(b)
			return

func _ucanlar(dt: float) -> void:
	for i in ucanlar.size():
		var u := ucanlar[i]
		var aci := t * (0.16 + i * 0.015) + i * 1.7 + sure * 0.02
		var r := 22.0 + i * 7.0
		var c := D.su_kiyi
		var yeni := Vector3(c.x + cos(aci) * r, c.y + 9.0 + i * 1.8 + sin(t * 0.7 + i) * 1.5, c.z + sin(aci) * r)
		u.position = yeni
		u.rotation = Vector3(0, -aci, sin(t * 0.5 + i) * 0.25)

# ---------- eylemler ----------
func yakin_eylem() -> String:
	if asama == 0 or P.olu:
		return ""
	if asama >= 3:
		var e := olgun.eylem()
		if e != "":
			return e
	var on := Vector3(sin(P.yon), 0, cos(P.yon))
	var agiz := P.position + on * (1.35 * P.olcek * en)
	var erim := 0.25 + P.olcek * en * 0.75
	for b in bocekler:
		if agiz.distance_to(b.position) < (erim + 0.9 if b.has_meta("balik") else erim):
			return "Otla" if ot or (hep and asama >= 2) else "Yakala"
	for k in kucukler:
		if agiz.distance_to(k.position) < erim + 0.25:
			return "Avlan"
	if D.A.derinlik(agiz.x, agiz.z) > -0.06 or D.A.derinlik(P.position.x, P.position.z) > 0.01:
		return "Su iç"
	return "Isır"

func isir() -> void:
	if asama == 0:
		kir()
		return
	if P.olu or P.mesgul():
		return
	var e := yakin_eylem()
	var on := Vector3(sin(P.yon), 0, cos(P.yon))
	var agiz := P.position + on * (1.35 * P.olcek * en)
	var erim := 0.25 + P.olcek * en * 0.75
	if e in ["Saldır", "Seslen", "Yuva yap"]:
		olgun.yap(e)
	elif e == "Yakala" or e == "Otla":
		for b in bocekler:
			if agiz.distance_to(b.position) < (erim + 0.9 if b.has_meta("balik") else erim):
				bocekler.erase(b)
				b.queue_free()
				break
		_yedi(18.0 if e == "Yakala" else 24.0)
		if e == "Yakala":
			P.eylem("Saldir", 0.55, 2.4)
		else:
			P.eylem("Ye", 1.4, 1.5)
	elif e == "Avlan":
		for k in kucukler:
			if agiz.distance_to(k.position) < erim + 0.25:
				kucukler.erase(k)
				_kacan = null
				k.queue_free()
				break
		_yedi(34.0)
		P.eylem("Ye", 1.8, 1.6)
	elif e == "Su iç":
		P.eylem("Ic", 2.2, 2.0)
		P.susuzluk = minf(100.0, P.susuzluk + (18.0 if asama == 4 else 34.0))
		P.ses.stream = load("res://ses/ortam/ic.ogg")
		P.ses.pitch_scale = 1.0
		P.ses.play()
		_mesaj.erase("su")
	else:
		P.eylem("Saldir", 0.6, 2.2)
		P.seslen("saldiri", P._kalinlik())
		# av yakındayken boşa giden ısırık
		for b: Node3D in (kucukler if ot else bocekler + kucukler):
			if P.position.distance_to(b.position) < 2.5:
				Muzik.vurgu("iska")
				break

func _yedi(m: float) -> void:
	P.aclik = minf(100.0, P.aclik + m)
	avlar += 1
	toplam_av += 1
	_mesaj.erase("ac")
	olgun.beslendi()
	P.ses.stream = load("res://ses/ortam/ye%d.ogg" % (randi() % 3))
	P.ses.pitch_scale = 1.0
	P.ses.play()
	if avlar == 1:
		Muzik.vurgu("aferin")
		if ot:
			hud.anlat("İlk lokman: taze, sulu bir yaprak.")
		else:
			hud.anlat("İlk avın." if asama == 1 else ("Balığı tek hamlede yuttun. Güçleniyorsun." if tur.get("ucar", false) else "Avın sıcak. Güçleniyorsun."))

func kokla() -> void:
	if asama == 0 or P.olu:
		return
	for n in koku_izi:
		if is_instance_valid(n):
			n.queue_free()
	koku_izi.clear()
	var hedefler: Array = [[D.su_kiyi, Color(0.35, 0.7, 1.0)]]
	var en := 1e9
	var av := Vector3.ZERO
	for b in bocekler + kucukler:
		var u := P.position.distance_to(b.position)
		if u < en:
			en = u
			av = b.position
	if en < 1e8:
		hedefler.append([av, Color(1.0, 0.72, 0.25)])
	if asama == 2 and not surude and suru.size() > 0:
		hedefler.append([suru[0].position, Color(0.75, 1.0, 0.55)])
	if asama >= 3:
		hedefler.append_array(olgun.koku())
	if yirtici.position.distance_to(P.position) < 60.0:
		hedefler.append([yirtici.position, Color(1.0, 0.25, 0.2)])
	var disk := QuadMesh.new()
	disk.size = Vector2(1, 1)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
	var doku := GradientTexture2D.new()
	doku.gradient = g
	doku.fill = GradientTexture2D.FILL_RADIAL
	doku.fill_from = Vector2(0.5, 0.5)
	doku.fill_to = Vector2(0.5, 0.0)
	for h: Array in hedefler:
		var mal := StandardMaterial3D.new()
		mal.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mal.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mal.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mal.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mal.billboard_keep_scale = true
		mal.albedo_texture = doku
		mal.albedo_color = h[1]
		var a: Vector3 = P.position
		var fark: Vector3 = h[0] - a
		fark.y = 0.0
		var uz := minf(fark.length(), 26.0)
		var y := fark.normalized()
		var yan := Vector3(y.z, 0, -y.x)
		var n := int(uz / 0.55)
		for i in range(2, n):
			var s := i * 0.55
			var q := a + y * s + yan * sin(s * 1.1) * 0.22
			q.y = maxf(D.A.y(q.x, q.z), D.A.su_y(q.x, q.z)) + 0.12 + P.olcek * 0.4 + sin(s * 2.3) * 0.06
			var m := MeshInstance3D.new()
			m.mesh = disk
			m.material_override = mal
			m.position = q
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.scale = Vector3.ONE * 0.001
			D.add_child(m)
			koku_izi.append(m)
			var tw := m.create_tween()
			tw.tween_interval(i * 0.035)
			tw.tween_property(m, "scale", Vector3.ONE * (0.05 + P.olcek * 0.1), 0.3)
			tw.tween_interval(3.5)
			tw.tween_property(m, "scale", Vector3.ONE * 0.001, 0.8)
			tw.tween_callback(m.queue_free)

func ozet_metni(neden: String) -> String:
	var a: Dictionary = tur.asamalar[asama]
	var s := "%s · %s aşaması\n" % [tur.ad, a.ad]
	if neden != "":
		s += "Ölüm nedeni: %s\n" % neden
	s += "Yaşam süresi: %d dk %d sn\n" % [int(sure) / 60, int(sure) % 60]
	s += "%s: %d\nGidilen yol: %d m\nKaybedilen kardeş: %d" % ["Otlama" if ot else "Av sayısı", toplam_av, int(yol), kayip]
	if secim != "":
		s += "\nSeçim: " + secim
	if secim2 != "":
		s += "\n" + secim2
	return s

func olum(neden: String) -> void:
	var ezgi: String = {"açlık": "olum_aclik", "susuzluk": "olum_susuz", "deneme": "olum", "lav": "olum"}.get(neden, "olum_avci")
	Muzik.cal(ezgi, 0.5)
	await get_tree().create_timer(3.0).timeout
	bitti = true
	if Oyun.tek_hayat:
		Oyun.kayit_sil()
	_son_ozet("Hayat sona erdi", ozet_metni(neden), not Oyun.tek_hayat)

# özet ekranı; buradan "çağın sonu" anlatısı açılabilir
func _son_ozet(baslik: String, metin: String, tekrar: bool) -> void:
	hud.ozet(baslik, metin, tekrar, func() -> void: _cagin_sonu(func() -> void: _son_ozet(baslik, metin, tekrar)))

func _cagin_sonu(sonra: Callable) -> void:
	hud.pencere_kapat()
	Muzik.cal("yokolus", 1.0)
	hud.hikaye(Anlati.yok_olus(), func() -> void:
		Muzik.cal("yokolus_son", 3.0)
		hud.hikaye(Anlati.sonrasi(tur), func() -> void:
			get_tree().paused = true
			sonra.call()))
