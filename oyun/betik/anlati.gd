class_name Anlati
extends RefCounted
# Hikâye kartları: tür, bölge ve yaşanan olaylara göre

static func giris(t: Dictionary, b: Dictionary) -> Array:
	var bes: String = {"et": "etçil", "ot": "otçul", "hep": "hem et hem bitki yiyen"}[t.bes]
	var hayat: String = {
		"besler": "Bir yumurtanın içindesin. Dışarıda seni bekleyen biri var: yiyecek getirecek, gerektiğinde senin için dişlerini gösterecek. Ama her zaman yetişemeyecek.",
		"korur": "Bir yumurtanın içindesin. Dışarıda dev bir gölge yuvanın başında bekliyor. Onun yanında güvendesin; ondan uzaklaştığın gün değil.",
		"yok": "Bir yumurtanın içindesin. Kabuğu kırdığında seni bekleyen kimse olmayacak. Saklanmayı, bulmayı, kaçmayı tek başına öğreneceksin."}[t.bakim]
	return [
		{"baslik": "Bundan %s milyon yıl önce" % str(t.zaman).replace(" myö", "").replace("~", "yaklaşık "),
			"metin": "%s\n\n%s" % [t.yer, b.metin]},
		{"baslik": t.ad,
			"metin": "%s · yaklaşık %s m · %s kg\n\n%s" % [bes.substr(0, 1).to_upper() + bes.substr(1), str(t.L).replace(".", ","), Oyun._kilo(t.kg), t.kanit],
			"etiket": "FOSİL KANITI"},
		{"baslik": "Beslenme: " + Beslenme.AD[t.bes],
			"metin": Beslenme.ne(t) + "\n\n" + Beslenme.kanit(t)[1],
			"etiket": Beslenme.kanit(t)[0]},
		{"baslik": "Bu hayat",
			"metin": hayat,
			"etiket": "OYUN YORUMU · " + str(t.yorum)}]

static func genclik(t: Dictionary, b: Dictionary, kayip: int, savundu: bool) -> Array:
	var m := ""
	if kayip > 0:
		m = "Yuvada bir yer boş kaldı. O gece kardeşlerin birbirine daha sokuldu; sen uzun süre karanlığı dinledin."
	else:
		m = "Yuvadaki herkes o günü atlattı. Bu dünyada bu, az rastlanan bir şans."
	if savundu:
		m += "\n\nAnnenin avcının önüne atılışını unutmadın. Bir gün senin de birinin önünde durman gerekecek."
	var son := "Yağmurlar geldi, geçti. Bedenin uzadı, adımların sıklaştı. Yuva artık dar."
	if str(t.zaman).contains("20"):
		son += " Uzak dağlardan zaman zaman boğuk bir gürleme geliyor. Toprak bazı geceler titriyor."
	return [{"baslik": "Yuvanın son günleri", "metin": m}, {"baslik": "Büyüme", "metin": son}]

static func yok_olus() -> Array:
	return [
		{"baslik": "Yaklaşık 201 milyon yıl önce", "son": "Devam",
			"metin": "Pangea yarıldı. Yer yer kilometrelerce uzanan çatlaklardan lav fışkırdı; bu püskürmeler yüz binlerce yıl boyunca aralıklarla sürdü.", "etiket": "BİLİMSEL BULGU"},
		{"baslik": "Kararan gök", "son": "Devam",
			"metin": "Gazlar iklimi sarstı, denizler asitlendi. Karadaki ve denizdeki canlı türlerinin büyük bir bölümü yok oldu.", "etiket": "BİLİMSEL BULGU"}]

static func sonrasi(t: Dictionary) -> Array:
	return [{"baslik": "Sonrası", "son": "Bitir",
		"metin": "Dinozorlar bu yıkımdan geçmeyi başardı ve Jura'da yeryüzüne yayıldı. Senin türün %s ise bugün yalnız taşlarda kalan izlerle biliniyor." % t.ad, "etiket": "BİLİMSEL BULGU"}]

static func olgunluk(t: Dictionary, surude: bool) -> Array:
	var m := "Sürünle geçen mevsimler sana beklemeyi ve birlikte hareket etmeyi öğretti." if surude else "Yalnız geçen mevsimler sana her sesi iki kez dinlemeyi öğretti."
	return [{"baslik": "Yıllar", "son": "Devam", "metin": m + "\n\nŞimdi kendi toprağın, kendi eşin, kendi yuvan olacak.", "etiket": "OYUN YORUMU"}]

static func kusaklar(t: Dictionary, olan: String) -> Array:
	return [
		{"baslik": "Kuşaklar", "son": "Devam",
			"metin": "Yavrular büyüdü, onların da yavruları oldu. Senin soyun bu ovalarda sayısız mevsim boyunca sürdü."},
		{"baslik": "Bu senin son torunlarından biri", "son": "Devam",
			"metin": "Bundan sonra yaşayacağın hayat, o soyun en sonuncularından birinin. Triyas kapanıyor.",
			"etiket": "OYUN YORUMU · Volkanik dönem yüz binlerce yıl sürdü; tek bir hayvan hepsini görmedi."}]
