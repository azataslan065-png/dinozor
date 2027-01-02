extends Node
# Seçimler, ayarlar ve kayıt

const KAYIT := "user://kayit.json"
const AYAR := "user://ayar.json"

var donem_id := "gec_triyas"
var tur_id := "coelophysis"
var donem: Dictionary = {}
var tur: Dictionary = {}
var tek_hayat := false
var devam: Dictionary = {}
var ayar := {"kalite": 1, "ses": 1.0, "muzik": 0.8, "arka": 0.8, "bulaniklik": true, "duyarlik": 1.0}

func _ready() -> void:
	var a := oku(AYAR)
	for k in a:
		ayar[k] = a[k]
	AudioServer.set_bus_volume_db(0, linear_to_db(float(ayar.ses)))

func yukle() -> void:
	donem = oku("res://veri/donem/%s.json" % donem_id)
	tur = oku("res://veri/tur/%s.json" % tur_id)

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
