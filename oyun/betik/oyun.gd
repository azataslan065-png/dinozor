extends Node
# Seçimler, ayarlar ve kayıt

const KAYIT := "user://kayit.json"
const AYAR := "user://ayar.json"

var donem_id := "gec_triyas"
var tur_id := "coelophysis"
var donem: Dictionary = {}
var tur: Dictionary = {}
var turler: Dictionary = {}
var tek_hayat := false
var devam: Dictionary = {}
var ayar := {"kalite": 1, "ses": 1.0, "muzik": 0.8, "arka": 0.8, "bulaniklik": true, "duyarlik": 1.0, "olcum": false, "oto": true}

func _ready() -> void:
	var a := oku(AYAR)
	for k in a:
		ayar[k] = a[k]
	AudioServer.set_bus_volume_db(0, linear_to_db(float(ayar.ses)))

var bolge_id := ""          # oyuncunun şu an yaşadığı diyar (göçle değişir)

func yukle() -> void:
	turler = oku("res://veri/turler.json")
	if not turler.has(tur_id):
		tur_id = "coelophysis"
	var bolgeler: Dictionary = oku("res://veri/bolge.json")
	bolge_id = str(devam.get("bolge", ""))
	if not bolgeler.has(bolge_id):
		bolge_id = str(turler[tur_id].bolge)
	tur = tur_kur(tur_id)
	var bolge: Dictionary = bolgeler[bolge_id]
	donem = oku("res://veri/donem/%s.json" % donem_id)
	donem.bolge = bolge
	donem.harita = "res://veri/harita/%s/" % bolge_id
	donem.yirtici = bolge.yirtici if bolge.yirtici != tur_id else bolge.yirtici2
	donem.komsu = bolge.komsu.filter(func(k: String) -> bool: return k != tur_id)
	for b: Dictionary in donem.bitkiler:
		b.sik = float(b.sik) * float(bolge.bitki.get(b.ad, 1.0))

func tur_kur(id: String) -> Dictionary:
	var t: Dictionary = turler[id].duplicate()
	var en := float(t.L) / 2.85                      # boy çarpanı (Coelophysis = 1)
	var ot: bool = t.bes == "ot"
	var yavru := 0.22 / maxf(1.0, sqrt(en)) * maxf(1.0, 0.75 / maxf(en, 0.3))
	var genc := 0.62 / maxf(1.0, pow(en, 0.15))
	t.kimlik = id
	t.en = en
	t.model = "res://model/dino/%s.glb" % id
	t.ses = "res://ses/tur/%s/" % id
	t.ucar = bool(t.get("ucar", false))
	if t.ucar:
		t.model = "res://model/eudimorphodon.glb"
		t.ses = "res://ses/tur/eoraptor/"   # pterozor sesi bilinmiyor: ince perdeden kullanılır
	t.olcek = {"yavru": yavru, "genc": genc, "eriskin": 1.0}
	var h: Dictionary = oku("res://veri/bolge.json")[bolge_id if bolge_id != "" else t.bolge].hava
	var av_yavru := "taze sürgün" if ot else "böcek"
	if t.ucar:
		genc = 0.75
	t.asamalar = [
		{"id": "yumurta", "ad": "Yumurta", "hava": h.yumurta, "olcek": yavru, "giris": "Karanlık. Sıcak. Dışarıdan boğuk bir ses geliyor."},
		{"id": "yavru", "ad": "Yavru", "hava": h.yavru, "olcek": yavru, "olcek_son": yavru * 1.55, "av": av_yavru, "av_hedef": 3,
			"giris": "Işık. İlk kez ayaktasın. Kardeşlerin yanında kıpırdanıyor."},
		{"id": "genc", "ad": "Genç", "hava": h.genc, "olcek": genc * 0.8, "olcek_son": genc * 1.08, "av": "kucuk", "av_hedef": 3,
			"giris": "Yağmurlar geçti. Artık yuva sana dar geliyor."},
		{"id": "eriskin", "ad": "Erişkin", "hava": h.get("eriskin", "gunduz"), "olcek": 0.92, "olcek_son": 1.0,
			"giris": "Bedenin tamamlandı. Bu toprakta artık sen de bir güçsün."},
		{"id": "cokus", "ad": "Son Mevsim", "hava": "kul", "olcek": 1.0, "olcek_son": 1.0,
			"giris": "Gök günlerdir açılmıyor. Kül yağıyor."}]
	var bakim: String = {"besler": "Yetişkinin yuvaya yiyecek getirmesi ve yavruyu savunması", "korur": "Yetişkinin yuva başında beklemesi ve yavruyu savunması", "yok": "Yavrunun tek başına büyümesi"}[t.bakim]
	var bk := Beslenme.kanit(t)
	t.bilgiler = [
		{"tur": "fosil", "baslik": t.ad, "metin": t.kanit},
		{"tur": "fosil" if bk[0] == "FOSİL KANITI" else "yorum", "baslik": "Beslenme: " + Beslenme.AD[t.bes], "metin": Beslenme.ne(t) + " " + bk[1]},
		{"tur": "fosil", "baslik": "Yeri ve zamanı", "metin": "%s, %s (myö: milyon yıl önce). Yaklaşık %s m boy, %s kg." % [t.yer, t.zaman, str(t.L).replace(".", ","), _kilo(t.kg)]},
		{"tur": "yorum", "baslik": "Görünüş ve davranış", "metin": t.yorum},
		{"tur": "yorum", "baslik": "Anne bakımı", "metin": bakim + " bu oyunda tasarım yorumudur; bu tür için doğrudan fosil kanıtı gösterilmiyor."},
		{"tur": "yorum", "baslik": "Sesler", "metin": "Hiçbir dinozorun sesi bilinmiyor. Duyduğun sesler yaşayan hayvanlardan türetilmiş tahminlerdir."},
		{"tur": "fosil", "baslik": "Bitki örtüsü", "metin": "Triyas'ta ot ve çiçek yoktu: eğreltiler, atkuyrukları, sikasa benzeyen bitkiler ve kozalaklılar vardı."}]
	return t

static func _kilo(k: float) -> String:
	return str(int(k)) if k >= 1.0 else str(k).replace(".", ",")

static func oku(yol: String) -> Dictionary:
	if not FileAccess.file_exists(yol):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(yol))
	return d if d is Dictionary else {}

static func yaz(yol: String, d: Dictionary) -> void:
	var f := FileAccess.open(yol, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))

func kayit_var() -> bool:
	return not oku(KAYIT).is_empty()

func kaydet(d: Dictionary) -> void:
	yaz(KAYIT, d)

func kayit_sil() -> void:
	if FileAccess.file_exists(KAYIT):
		DirAccess.remove_absolute(KAYIT)

func ayar_kaydet() -> void:
	yaz(AYAR, ayar)
	AudioServer.set_bus_volume_db(0, linear_to_db(float(ayar.ses)))
