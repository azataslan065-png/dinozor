class_name Oyuncu
extends Canli
# Oynanan hayvan: ihtiyaçlar, koşma, çömelme, ısırma ve üçüncü kişi kamerası

var kamera: Camera3D
var aci := 0.0
var egim := 0.28
var aclik := 100.0
var susuzluk := 100.0
var enerji := 100.0
var kosuyor := false
var comeldi := false
var girdi := Vector2.ZERO
var ihtiyac_hizi := 1.0
var donuk := false
var _elle := 0.0
var _kam := Vector3.ZERO
var _yaw_hizi := 0.0
signal oldu(neden: String)

func kamera_kur() -> void:
	kamera = Camera3D.new()
	kamera.fov = 60.0
	kamera.near = 0.04
	kamera.far = 1800.0
	kamera.current = true
	get_parent().add_child(kamera)

func bak(d: Vector2) -> void:
	aci -= d.x * 0.0052 * float(Oyun.ayar.duyarlik)
	egim = clampf(egim + d.y * 0.004 * float(Oyun.ayar.duyarlik), -0.08, 1.15)
	_elle = 1.6

func adim(dt: float) -> void:
	if olu:
		_kamera(dt)
		return
	var g := girdi.limit_length(1.0)
	var s := maxf(olcek, 0.1)
	var v := 0.0
	var hedef := yon
	if g.length() > 0.08 and not donuk:
		hedef = aci + atan2(g.x, g.y)
		var tam := kos_hizi * sqrt(s) if (kosuyor and enerji > 2.0 and not comeldi) else yur_hizi * sqrt(s) * (1.7 if not comeldi else 0.75)
		v = tam * g.length()
		if comeldi:
			oynat("Yuru")
	if not mesgul():
		yurut(hedef, v, dt, 7.0)
	else:
		yurut(yon, 0.0, dt)
	# çömelme: gövde yere yaklaşır
	govde.position.y = lerpf(govde.position.y, -0.34 * olcek if comeldi else 0.0, minf(1.0, dt * 8.0))
	var kos := hiz > yur_hizi * sqrt(s) * 2.2
	enerji = clampf(enerji + dt * (-7.0 if kos else (7.0 if hiz < 0.1 else 3.0)), 0.0, 100.0)
	aclik = maxf(0.0, aclik - dt * 0.22 * ihtiyac_hizi * (1.8 if kos else 1.0))
	susuzluk = maxf(0.0, susuzluk - dt * 0.28 * ihtiyac_hizi * (1.6 if kos else 1.0))
	if aclik <= 0.0 or susuzluk <= 0.0:
		hasar(dt * 1.4, "susuzluk" if susuzluk <= 0.0 else "açlık")
	elif aclik > 35.0 and susuzluk > 35.0:
		can = minf(100.0, can + dt * 0.8)
	_kamera(dt)

func hasar(m: float, neden: String) -> void:
	if olu:
		return
	can -= m
	if m > 5.0:
		eylem("Yaralan", 0.6, 1.8)
		seslen("aci", _kalinlik())
	if can <= 0.0:
		can = 0.0
		ol()
		oldu.emit(neden)

var acilis := 0.0      # doğum anında kamera geri çekilir

func _kalinlik() -> float:
	return clampf(1.35 - olcek * 0.4, 0.95, 1.35)

func _kamera(dt: float) -> void:
	_elle -= dt
	if _elle <= 0.0 and hiz > 0.4 and absf(girdi.x) < 0.75 and girdi.y < 0.3:
		aci = lerp_angle(aci, yon + PI, minf(1.0, dt * 0.9))
	var boyu := olcek * en
	var uz := 0.42 + 3.9 * boyu if not donuk else lerpf(0.74 * A.yuva_k, 1.0 + 1.9 * en, acilis)
	var odak := position + Vector3(0, 0.09 + 0.9 * boyu + (0.35 * en * acilis if donuk else 0.0), 0)
	_kam = odak if _kam.distance_to(odak) > 8.0 + boyu * 4.0 else _kam.lerp(odak, minf(1.0, dt * 12.0))
	var y := Vector3(sin(aci) * cos(egim), sin(egim), cos(aci) * cos(egim))
	var t := 0.25
	var mesafe := uz
	# yamaçların içine girme
	while t <= uz:
		var p := _kam + y * t
		if p.y < A.y(p.x, p.z) + 0.12:
			mesafe = maxf(0.4, t - 0.25)
			break
		t += 0.25
	var p := _kam + y * mesafe
	p.y = maxf(p.y, maxf(A.y(p.x, p.z), A.su_y(p.x, p.z)) + 0.07 + 0.18 * boyu)
	kamera.position = p
	kamera.look_at(_kam + Vector3(0, 0.1 * boyu, 0), Vector3.UP)
