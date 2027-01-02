class_name Yirtici
extends Canli
# Postosuchus: dolaşır, görür, sinsice yaklaşır, kovalar, vazgeçer

var hedef: Canli
var durum := "gez"
var ev := Vector2.ZERO
var _nokta := Vector2.ZERO
var _bekle := 0.0
var _kova := 0.0
var _vurus := 0.0
var gizli: Callable            # hedefin gizlenme çarpanı (0..1)
var uyku := false              # hikâye sırasında saldırmaz
var hasar := 45.0
signal yakaladi(hasar: float)
signal gordu

func git(x: float, z: float) -> void:
	durum = "git"
	_nokta = Vector2(x, z)

func yonet(dt: float) -> void:
	if olu:
		return
	var p := Vector2(position.x, position.z)
	var h := Vector2(hedef.position.x, hedef.position.z) if hedef else p
	var uz := p.distance_to(h)
	_vurus = maxf(0.0, _vurus - dt)
	var fark := 0.0
	if hedef and not hedef.olu and not uyku:
		fark = float(gizli.call()) if gizli.is_valid() else 1.0
	var gorus := 30.0 * fark
	var on := absf(angle_difference(yon, atan2(h.x - p.x, h.y - p.y)))
	var goruyor := fark > 0.0 and (uz < gorus and (on < 1.7 or uz < 7.0 * fark))
	match durum:
		"gez", "git":
			_bekle -= dt
			if durum == "gez" and (p.distance_to(_nokta) < 2.0 or _nokta == Vector2.ZERO):
				if _bekle < -4.0:
					_bekle = randf_range(3.0, 7.0)
					_nokta = ev + Vector2(randf_range(-28, 28), randf_range(-28, 28))
					if randf() < 0.4:
						seslen("cagri", 0.72)
			var yuru_v := yur_hizi * (1.0 if _bekle <= 0.0 or durum == "git" else 0.0)
			if p.distance_to(_nokta) < 1.5:
				yuru_v = 0.0
				if durum == "git":
					durum = "gez"
					_bekle = 5.0
			yurut(atan2(_nokta.x - p.x, _nokta.y - p.y), yuru_v, dt, 1.8)
			if goruyor:
				durum = "tehdit"
				_kova = 0.0
				eylem("Tehdit", 1.4, 1.6)
				seslen("tehdit", 0.72)
				gordu.emit()
		"tehdit":
			yurut(atan2(h.x - p.x, h.y - p.y), 0.0, dt, 2.5)
			yon = rotate_toward(yon, atan2(h.x - p.x, h.y - p.y), 2.5 * dt)
			if not mesgul():
				durum = "kova"
		"kova":
			_kova += dt
			yurut(atan2(h.x - p.x, h.y - p.y), kos_hizi if not mesgul() else 0.5, dt, 2.2)
			if uz < 1.6 * olcek * en + 0.35 + (hedef.olcek * hedef.en) * 0.6 and _vurus <= 0.0 and not hedef.olu and hedef.yukseklik < 0.9:
				_vurus = 2.2
				eylem("Saldir", 1.0, 1.8)
				seslen("saldiri", 0.72)
				yakaladi.emit(hasar)
			if _kova > 14.0 or hedef.olu or (uz > 12.0 and fark < 0.35) or uz > 45.0:
				durum = "gez"
				_nokta = ev
				_bekle = 2.0
