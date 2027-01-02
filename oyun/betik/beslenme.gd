class_name Beslenme
extends RefCounted
# Türün ne yediği: seçim ekranı, hikâye kartı, oyun içi gösterge

const AD := {"et": "Etçil", "ot": "Otçul", "hep": "Hepçil"}
const RENK := {"et": Color(0.93, 0.47, 0.36), "ot": Color(0.6, 0.83, 0.42), "hep": Color(0.95, 0.76, 0.35)}
const NE := {
	"et": "Et yer. Yavruyken böcek ve küçük sürüngen; büyüdükçe daha büyük av.",
	"ot": "Bitki yer. Eğrelti, atkuyruğu ve kozalaklı sürgünleri. Triyas'ta henüz ot ve çiçek yoktu.",
	"hep": "Hem et hem bitki yer. Yavruyken böcek; büyüdükçe yumuşak sürgün ve küçük hayvan."}
const KISA := {"et": "böcek · küçük av", "ot": "eğrelti · atkuyruğu · sürgün", "hep": "böcek · sürgün · küçük av"}

static func kisa(t: Dictionary) -> String:
	return "balık · böcek" if t.get("ucar", false) else KISA[t.bes]

static func ne(t: Dictionary) -> String:
	return "Balık ve böcek yer. Yavruyken böcek; büyüdükçe su yüzeyinden balık." if t.get("ucar", false) else NE[t.bes]

static func kanit(t: Dictionary) -> Array:      # [etiket, metin]
	if t.get("ucar", false):
		return ["FOSİL KANITI", "Bir Eudimorphodon iskeletinin karın bölgesinde balık pulları bulundu."]
	if t.get("kimlik", "") == "coelophysis":
		return ["FOSİL KANITI", "Bir Coelophysis iskeletinin karın bölgesinde küçük bir timsah akrabasının kemikleri bulundu."]
	var dis: String = {"et": "sivri, testere kenarlı dişler", "ot": "yaprak biçimli, küçük dişler", "hep": "karışık yapılı dişler"}[t.bes]
	if int(t.guven) >= 3:
		return ["YORUM", "Beslenme şekli diş ve çene yapısından çıkarılır: " + dis + "."]
	return ["YORUM", "Kalıntılar eksik; beslenme şekli yakın akrabalarına bakılarak tahmin ediliyor."]
