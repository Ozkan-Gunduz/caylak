extends SceneTree
## godot --headless --path . -s res://test/kurallar_testi.gd
## Beklenen değerler web sürümünden ölçüldü. Biri tutmuyorsa çeviri hatalıdır; değeri değil kodu düzelt.
const K := preload("res://kod/kurallar.gd")

func _init() -> void:
	var b: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://test/beklenen.json"))
	var hata := 0
	var sayi := 0
	for ad: String in b:
		var fark := 0.0
		for s: Dictionary in b[ad]:
			var v := 0.0
			match ad:
				"yor": v = K.yor(s.en)
				"pencere": v = K.pencere(s.oz, s.kl, s.en)
				"halka": v = K.halka(s.oz, s.kl, int(s.kal), s.en, s.uzak, s.u * K.halka_suresi(s.kl, s.en))
				"hiz": v = K.sut_hizi(s.oz, s.v, int(s.kal), s.en)
				"kaleci": v = K.kaleci_menzili(s.q, int(s.kal), s.tc, s.z)
				"donen": v = K.kaleci_menzili(s.q, int(s.kal), s.tc, s.z, true)
				"gelisim": v = K.gelisim(s.p, int(s.l), s.es, s.en)
			var d := absf(v - float(s.c))
			fark = maxf(fark, d)
			sayi += 1
			if d > 0.001:
				hata += 1
				print("  TUTMADI ", ad, " ", s, " çıkan ", v)
		print(ad, ": ", (b[ad] as Array).size(), " değer, en büyük fark ", fark)
	print("SONUÇ: ", sayi - hata, "/", sayi, " tuttu")
	quit(1 if hata else 0)
