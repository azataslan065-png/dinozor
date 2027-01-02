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
var yukselt := false
var alcalt := false
var tavan := 20.0     # yavru alçaktan uçar

func _ucus(dt: float) -> void:
	var g := girdi.limit_length(1.0) if not donuk else Vector2.ZERO
	var s := maxf(olcek, 0.25)
	var havada := yukseklik > 0.04
	if yukselt and enerji > 3.0 and not donuk:
		yukseklik = minf(tavan, yukseklik + dt * (1.4 + 1.4 * s))
		enerji -= dt * 7.0
		egilme = lerpf(egilme, -0.28, dt * 4.0)
		anim.speed_scale = 2.2
	elif alcalt:
		yukseklik = maxf(0.0, yukseklik - dt * (2.0 + yukseklik * 0.5))
		egilme = lerpf(egilme, 0.3, dt * 4.0)
		anim.speed_scale = 0.25
	else:
		if havada:
			# süzülüş: yavaş alçalır, güç toplar
			yukseklik = maxf(0.0, yukseklik - dt * (0.18 if enerji > 3.0 else 1.6))
		egilme = lerpf(egilme, 0.04, dt * 3.0)
		anim.speed_scale = 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.0011)
	havada = yukseklik > 0.04
	var hedef := yon
	if g.length() > 0.08:
		hedef = aci + atan2(g.x, g.y)
	if havada:
		var fark := angle_difference(yon, hedef)
		yon = rotate_toward(yon, hedef, 2.1 * dt)
		yatis = lerpf(yatis, clampf(-fark * 0.9, -0.65, 0.65), minf(1.0, dt * 4.0))
		var v := kos_hizi * sqrt(s) * (0.5 + 0.45 * g.length()) * (1.25 if alcalt else 1.0)
		hiz = move_toward(hiz, v, dt * 6.0)
		var nx := position.x + sin(yon) * hiz * dt
		var nz := position.z + cos(yon) * hiz * dt
		position.x = clampf(nx, -500.0, 500.0)
		position.z = clampf(nz, -500.0, 500.0)
		# suyun üstünde konulmaz: sıyırıp geçer
		if A.derinlik(position.x, position.z) > 0.03:
			yukseklik = maxf(yukseklik, 0.12)
		if yukseklik < 4.0:
			for t in B.govdeler(position.x, position.z):
				var f := Vector2(position.x - t.x, position.z - t.y)
				var u := f.length()
				if u < t.z + 0.15 and u > 0.001:
					f *= (t.z + 0.15 - u) / u
					position.x += f.x
					position.z += f.y
	else:
		yatis = 0.0
		egilme = 0.0
		var v := yur_hizi * sqrt(s) * 1.7 * g.length() if g.length() > 0.08 else 0.0
		yurut(hedef, v, dt, 6.0)

func kamera_kur() -> void:
	yuzer = true
	egim_sinir = 0.3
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
	if ucar:
		_ucus(dt)
		_ihtiyac(dt, maxf(olcek, 0.1), false)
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
	_ihtiyac(dt, s, hiz > yur_hizi * sqrt(s) * 2.2)
	_kamera(dt)

func _ihtiyac(dt: float, _s: float, kos: bool) -> void:
	if not ucar:
		enerji = clampf(enerji + dt * (-7.0 if kos else (7.0 if hiz < 0.1 else 3.0)), 0.0, 100.0)
	elif not yukselt:
		enerji = minf(100.0, enerji + dt * (9.0 if yukseklik < 0.04 else 3.5))
	aclik = maxf(0.0, aclik - dt * 0.22 * ihtiyac_hizi * (1.8 if kos else 1.0))
	susuzluk = maxf(0.0, susuzluk - dt * 0.28 * ihtiyac_hizi * (1.6 if kos else 1.0))
	if aclik <= 0.0 or susuzluk <= 0.0:
		hasar(dt * 1.4, "susuzluk" if susuzluk <= 0.0 else "açlık")
	elif aclik > 35.0 and susuzluk > 35.0:
		can = minf(100.0, can + dt * 0.8)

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
	if _elle <= 0.0 and hiz > 0.4 and absf(girdi.x) < (1.01 if ucar else 0.75) and girdi.y < 0.3:
		aci = lerp_angle(aci, yon + PI, minf(1.0, dt * 0.9))
	var boyu := olcek * en
	if ucar:
		boyu = maxf(boyu, 0.22) * (1.0 + minf(yukseklik, 3.0) * 0.22)
	var uz := 0.34 + 3.5 * boyu if not donuk else lerpf(0.74 * A.yuva_k, 1.0 + 1.9 * en, acilis)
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
	# omuz üstü bakış: tam arkadan kuyruk dikey bir çubuk gibi görünmesin
	var yana := Vector3.ZERO if donuk else Vector3(cos(aci), 0, -sin(aci)) * (0.28 * mesafe)
	p += yana
	p.y = maxf(p.y, A.y(p.x, p.z) + 0.07)
	kamera.position = p
	kamera.look_at(_kam + yana + Vector3(0, 0.1 * boyu, 0), Vector3.UP)
