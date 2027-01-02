extends Node
# Müzik ve arayüz sesleri. Döngüler yumuşak geçişle değişir; ara sahne ve ironik ezgiler üstüne biner.

var _a: AudioStreamPlayer
var _b: AudioStreamPlayer
var _vurgu: AudioStreamPlayer
var _ui: Array[AudioStreamPlayer] = []
var _sira := 0
var _simdi := ""
var _sira_k := 0
var _kesif_t := 0.0
const ARKA := ["menu", "kesif", "kesif2", "kesif3", "kesif_kul", "yuva"]
const SEVIYE := {"aclik": -8.0, "susuz": -8.0, "olum_aclik": -4.0, "olum_susuz": -4.0, "olum_avci": -4.0, "yokolus": -3.0, "yokolus_son": -4.0, "kesif_kul": -10.0, "kesif2": -10.0, "kesif3": -12.0, "yuva": -11.0, "pusu": -6.0, "av": -6.0, "bitkin": -6.0, "yas": -5.0, "kurtulus": -5.0, "goc": -5.0, "tanisma": -6.0, "katil": -5.0, "yalniz": -5.0, "menu": -5.0, "kesif": -11.0, "tehlike": -6.0, "muzip": -11.0, "son": -5.0, "olum": -5.0, "cikis": -4.0, "zaman": -5.0}
const TEK := ["olum_aclik", "olum_susuz", "olum_avci", "yokolus", "yokolus_son", "cikis", "zaman", "olum", "son", "yas", "kurtulus", "goc", "tanisma", "katil", "yalniz"]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for ad in ["Muzik", "Arka"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, ad)
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	seviye()
	_a = _calar("Muzik")
	_b = _calar("Muzik")
	_vurgu = _calar("Muzik")
	for i in 4:
		_ui.append(_calar("Master"))

func _calar(yol: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = yol
	add_child(p)
	return p

func seviye() -> void:
	for c: Array in [["Muzik", "muzik"], ["Arka", "arka"]]:
		var v := float(Oyun.ayar.get(c[1], 0.8))
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(c[0]), linear_to_db(maxf(v, 0.0001)))

func _process(dt: float) -> void:
	# arka plan parçası bir süre sonra sıradakine geçer
	if _simdi.begins_with("kesif") and not get_tree().paused:
		_kesif_t += dt
		if _kesif_t > 130.0:
			cal("kesif", 6.0)

func cal(ad: String, gecis := 2.5) -> void:
	if ad == "kesif":
		if _simdi.begins_with("kesif") and _kesif_t <= 130.0:
			return
		_kesif_t = 0.0
		_sira_k += 1
		var kul: bool = Oyun.donem.get("bolge", {}).get("ad", "") == "Yarılan Kıta"
		ad = (["kesif_kul", "kesif", "kesif_kul"] if kul else ["kesif", "kesif2", "kesif3"])[_sira_k % 3]
	if ad == _simdi:
		return
	_simdi = ad
	var eski := _a
	_a = _b
	_b = eski
	var tw := create_tween().set_parallel()
	if eski.playing:
		tw.tween_property(eski, "volume_db", -60.0, gecis)
	if ad == "":
		tw.tween_interval(gecis)
		return
	var s: AudioStreamOggVorbis = load("res://ses/muzik/%s.ogg" % ad)
	s.loop = not ad in TEK
	_a.stream = s
	_a.bus = "Arka" if ad in ARKA else "Muzik"
	_a.volume_db = -40.0
	_a.play()
	tw.tween_property(_a, "volume_db", SEVIYE.get(ad, -8.0), minf(gecis, 0.6) if ad in TEK or ad == "tehlike" else gecis)

func simdi() -> String:
	return _simdi

func mesgul() -> bool:
	# tek seferlik bir ara sahne ezgisi hâlâ çalıyor mu
	return _simdi in TEK and _a.playing

func vurgu(ad: String) -> void:
	if _vurgu.playing:
		return
	_vurgu.stream = load("res://ses/muzik/%s.ogg" % ad)
	_vurgu.volume_db = -6.0
	_vurgu.play()

func ui(ad: String, ton := 1.0) -> void:
	var p := _ui[_sira]
	_sira = (_sira + 1) % _ui.size()
	p.stream = load("res://ses/arayuz/%s.ogg" % ad)
	p.pitch_scale = ton
	p.volume_db = -4.0
	p.play()
