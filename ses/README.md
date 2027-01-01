# Sesler

- `turler/<tür>/<davranış>_<1-3>.ogg`: 48 tür x 8 davranış x 3 ses (1.152 dosya). Gerçek kayıt değil, tasarım yorumudur.
- `arac/motor.py`: genel ses motoru. Başka projelerde de kullanılır: temizleme, parça seçme, perde kaydırma, katman, bitirme.
- `arac/dinozor.py`: bu oyunun tarifleri. `python3 arac/dinozor.py ham turler`
- `arac/olc.py`: 3 çeşidin birbirinden farkını ölçer.
- `ham/`: kaynak kayıtlar (bkz. KAYNAKLAR.md).
- `deneme/`: ilk 48 deneme sesi (eski).

Oyunda yapılacak: aynı sesi arka arkaya çalmama, ±%5 perde oynaması, uzaklığa göre boğuklaşma.

## Yazıdan ses denemesi

`arac/yazidan.py` (AudioLDM, cvssp/audioldm-l-full; torch 2.8, diffusers 0.32.2, transformers 4.46.3). Model ticari kullanıma kapalı: `yz-deneme/` sesleri yayımlanacak sürüme girmez.

`katmanli/`: iri türlerin ve Herrerasaurus'un çağrı ve tehdit sesleri, yapay zekâ katmanlı (AZAT onayladı). Oyun önce buraya bakar, yoksa `turler/`. Katman ticari kullanıma kapalı.
