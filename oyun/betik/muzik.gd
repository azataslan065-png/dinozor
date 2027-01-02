extends Node
# Müzik ve arayüz sesleri. Döngüler yumuşak geçişle değişir; ara sahne ve ironik ezgiler üstüne biner.

var _a: AudioStreamPlayer
var _b: AudioStreamPlayer
var _vurgu: AudioStreamPlayer
var _ui: Array[AudioStreamPlayer] = []
var _sira := 0
var _simdi := ""
var _kis := 0.0
const SEVIYE := {"menu": -5.0, "kesif": -13.0, "tehlike": -6.0, "muzip": -11.0, "son": -5.0, "olum": -5.0, "cikis": -4.0, "zaman": -5.0}
const TEK := ["cikis", "zaman", "olum", "son"]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	AudioServer.add_bus()
	AudioServer.set_bus_name(AudioServer.bus_count - 1, "Muzik")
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
	var i := AudioServer.get_bus_index("Muzik")
	var v := float(Oyun.ayar.get("muzik", 0.8))
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.0001)))

func cal(ad: String, gecis := 2.5) -> void:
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
