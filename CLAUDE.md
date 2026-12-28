# Çaylak (Godot)

Dikey ekran, 3D futbol kariyer oyunu. Oyuncu bütün maçı değil, kilit pozisyonları ve idman drillerini oynar. Hedef: iOS App Store. Web sürümü çalışıyor ve denge orada oturdu; bu proje onun Godot'ya taşınmasıdır.
Sahibi Türkçe konuşur, kısa cevap ister. Kod adları Türkçe.

## Durum
- `varlik/oyuncu.glb`: okunup çizdirildi, doğru.
- `kod/kurallar.gd`: formüller web sürümünden ölçülen 238 değerle birebir (Python'a çevrilerek sınandı).
- `sahne/sut.gd`, `kod/oyuncu.gd`, `kod/saha.gd`, shader'lar: **Godot'da hiç çalıştırılmadı.** Yazıldığı yerde Godot yoktu. İlk iş çalıştırıp hataları gidermek.

## Otomatik derleme
Her push GitHub Actions ile derlenir (`.github/workflows/derle.yml`), web sürümü GitHub Pages'e çıkar. Hata kayıtları ve ekran görüntüleri `rapor` dalına yazılır. Web sürümü Compatibility çizimi kullanır; iOS görüntüsü daha iyidir.

## İlk oturum
1. `godot --version` (4.6 ya da üstü kararlı sürüm).
2. `godot --headless --path . --import`
3. `godot --headless --path . -s res://test/kurallar_testi.gd` → 238/238 tutmalı.
4. Sahneyi aç, script ve shader hatalarını düzelt, ekran görüntüsüne bak. Kontrol et: oyuncu topa doğru ayakla değiyor mu, kalecinin eli topla buluşuyor mu, top direkten dönüyor mu, file şişiyor mu.
5. iPhone'a kur. Sahibi web sürümüyle yan yana karşılaştıracak. **Fark belirgin değilse taşımaya devam etme, söyle.**

## Fizik: Jolt mı Rapier mi
Topun uçuşu ve kalecinin kararı fizik motoruna bağlı değil, `kurallar.gd` hesaplar. Motor yalnızca direk, seken top ve file için çalışır. Kod standart düğümler kullanır (`RigidBody3D`), bu yüzden motor Proje Ayarları > Physics > 3D > Physics Engine'den değişir.
- Başlangıç: yerleşik Jolt. iOS paketine ek ikili dosya girmez.
- Rapier (github.com/appsinacup/godot-rapier-physics, MIT): farklı cihazlarda aynı sonucu veren sürümü var. Günlük meydan okuma, tekrar izleme ya da skor doğrulama eklenirse anlamlı.
- Karar vermek için aynı 100 vuruşu ikisinde de oynat: direk sekmesi, topun direğe gömülmesi, iPhone'da kare süresi. Rapier'in iOS çıktısını ve kurulu Godot sürümüyle uyumunu önce doğrula.

## Kurallar
- Denge sayısı sahnede uydurulmaz; `kurallar.gd` ve `veri/denge.json`. Test tutmuyorsa beklenen değeri değil kodu düzelt.
- Birimler: kurallar "oyun birimi" (saha 40 geniş), dünya metre. Çarpan `Kurallar.BIRIM` = 1/1.448. Kale çizgisi z = 0, saha +z.
- Hesap `Kurallar`'da kalsın (saf), görüntü sahnede.
- Kalite çubuğu: gece stadı, lacivert ve sarı, italik dar başlık yazısı, büyük 3B oyuncu, EA oyunları kadar iddialı. Çay bardağı, defter, afiş gibi nostalji istenmiyor. Yuvarlak köşeli gri kart yığını istenmiyor.
- EA ya da başka bir oyundan varlık, logo, ekran kopyalanmaz. Gerçek kulüp ve futbolcu adı kullanılmaz.
- Yazılar ekranı kapatmaz; gol küçük bir yayın bandıyla duyurulur.

## Sahibinin geri bildirimleriyle oturmuş davranışlar (geri alma)
- Vuruş iki aşamalı: önce güç, yeşilde bırak; sonra hedef, zaman yavaşlar.
- Yeşil en iyi vuruş demek, kesin gol değil.
- Top parmağın gösterdiği yere değil, nefes alan nişan halkasının içinde bir yere gider.
- Enerji her şeye işler. 32 altında yeşil çıkmaz. 30 altında yedek başlar, sakatlanabilir.
- Kaleciden, direkten, savunmadan dönen topta atak sürer; ilk yetişen oynar.
- Falso, aşırtma, sert şut vb. yetenektir; açılmadan kullanılamaz.
- Gelişim yavaş: bir sezonda çalışılan özellik 3 ile 5 puan artar.
- Kötü oynayan önce uyarılır, sonra oyundan alınır.
- Kaleci kaleden kısa: 1.80 m, kale 2.44 m.
- Kaleci kolu dirsekten ters bükülmez. IK eklersen buna bak.

## Taşıma sırası
1. Şut sahnesi (var).
2. Dönen top: takım arkadaşı ve savunma topa koşar, oyuncu yetişirse 1.75 sn'lik ikinci şut. Kaynak: `donBas`, `don`, `benAl`.
3. Diğer pozisyonlar: `POZ` nesnesi (vole, pen, frikik, ara, orta, kos, kes, mud).
4. Falso ve havadan top: `yol`, `vurus`, `yer`.
5. Maç akışı, puanlama, oyundan alınma: `macBasla`, `tik`, `hocaBak`, `sonuc`, `macSon`.
6. Kariyer, lig, idman, yetenekler, kayıt (`user://`).
7. 14 dril: `const D`.
8. Menüler, ses, titreşim.
9. App Store: Apple geliştirici hesabı, simge, gizlilik beyanı, TestFlight.

## Dosyalar
- `referans/index.html`: çalışan web sürümünün tamamı, tarayıcıda açılır. Davranışta tereddüt varsa doğru cevap budur. Godot bu klasörü okumaz.
- `veri/denge.json`: klip bilgileri (süre, topa değme anı, el yeri), yetenekler, ligler, hafta ve puan sayıları.
- `veri/metinler.json`: pozisyon, dril, olay metinleri.
- `varlik/oyuncu.glb`: tek gövde, 16 kemik, 21 hareket, 3 saç (`sac0..2`), yüzeyler: ten, kumas, krampon, sac, goz. Forma değiştirmek için `forma_*.png` ile doku değişir. Kaleci klipleri +x yönüne uçar, ters yön için aynala.

## Bilinen eksikler
Herkesin yüzü aynı. Tribün basit. Ses yok. Top düz beyaz.
