class_name Kurallar
extends RefCounted
## Oyunun dengesi. Yalnızca saf fonksiyon: sahneye, zamana, rastgeleliğe dokunmaz.
## Birim "oyun birimi"dir (saha 40 geniş, kale yarı genişliği 5.3). Metre için BIRIM ile çarp.
## Her fonksiyon test/beklenen.json ile web sürümüne karşı sınanır: test/kurallar_testi.gd

const BIRIM := 1.0 / 1.448
const KIRMIZI := 0
const SARI := 1
const YESIL := 2
const BAR_HEDEF := 0.8
const BITIK_SINIR := 32.0

## Yorgunluk çarpanı: 1 (dinç) .. 1.62 (tükenmiş)
static func yor(enerji: float) -> float:
	return 1.0 + 0.62 * pow(1.0 - enerji / 100.0, 1.25)

## Güç barında yeşilin yarı genişliği. kl: rakip/lig zorluğu 0..1, gecen: süre oranı 0..1
static func pencere(oz: float, kl: float, enerji: float, gecen := 0.0, carpan := 1.0) -> float:
	return (0.0235 + oz * 0.00056) * carpan / yor(enerji) * (1.0 - 0.18 * kl) * (1.0 - 0.25 * clampf(gecen, 0.0, 1.0))

## Bar değerinden vuruş kalitesi. Bitikken yeşil çıkmaz.
static func kalite(deger: float, h: float, enerji: float) -> int:
	var e := absf(deger - BAR_HEDEF) / h
	if e <= 1.0:
		return SARI if enerji < BITIK_SINIR else YESIL
	return SARI if e <= 2.5 else KIRMIZI

## Nişan halkasının bir nefeslik süresi (sn)
static func halka_suresi(kl: float, enerji: float) -> float:
	return 1.35 - 0.35 * kl - (yor(enerji) - 1.0) * 0.35

## Nişan halkasının yarıçapı. Top bu dairenin içinde bir yere gider. t: parmak basılı süre
static func halka(oz: float, kl: float, kal: int, enerji: float, uzaklik: float, t: float, baskida := false, plase := 0) -> float:
	var nefes := 0.5 + 0.5 * cos(t / halka_suresi(kl, enerji) * 6.283)
	return lerpf(1.65, 0.62, oz / 100.0) * clampf(uzaklik / 17.0, 0.7, 1.3) * (1.0 - 0.12 * plase) \
		* [1.75, 1.3, 1.0][kal] * (1.0 + (yor(enerji) - 1.0) * 1.5) * (1.18 if baskida else 1.0) * (0.42 + 0.95 * nefes)

## Hedefin parmak çevresinde titremesi (x, yükseklik)
static func titreme(oz: float, kal: int, enerji: float, t: float, faz: float) -> Vector2:
	var a: float = lerpf(0.6, 0.15, oz / 100.0) * (1.0 + (yor(enerji) - 1.0) * 2.4) * [1.4, 1.15, 1.0][kal]
	return Vector2(a * (sin(t * 3.1 + faz) * 0.7 + sin(t * 5.3 + faz * 2.0) * 0.4),
		a * 0.49 * (sin(t * 3.9 + faz * 3.0) * 0.7 + cos(t * 2.3 + faz) * 0.4))

## Yerden/düz şutun hızı (oyun birimi/sn). deger: barın bırakıldığı yer
static func sut_hizi(oz: float, deger: float, kal: int, enerji: float, sert := 0) -> float:
	var g := 0.93
	if kal == YESIL:
		g = 0.97
	elif deger < BAR_HEDEF:
		g = clampf(0.22 + 0.62 * clampf(deger / BAR_HEDEF, 0.1, 1.25), 0.2, 0.86)
	return 13.0 + g * (17.5 + oz * 0.115) * (1.0 + 0.06 * sert) / pow(yor(enerji), 0.95)

## Kalecinin, topun geleceği ana kadar uzanabildiği mesafe.
## q: kaleci gücü 0..1, varis: topun çizgiye varış süresi, yukseklik: topun yüksekliği
## donen: dönen topa ikinci vuruş; kaleci yakında ve uyanık
static func kaleci_menzili(q: float, kal: int, varis: float, yukseklik: float, donen := false) -> float:
	var tepki: float = 0.27 - q * 0.13 + [-0.05, 0.0, 0.07][kal] + (0.02 if donen else 0.0)
	return ([1.3, 1.3, 1.22][kal] if donen else [1.22, 1.18, 1.12][kal]) * minf(3.45 + q * 0.75, 1.05 + (6.4 + q * 2.2) * maxf(0.0, varis - tepki)) \
		- maxf(0.0, yukseklik - 1.7) * 0.7

## Dönen topa koşu hızı (oyun birimi/sn)
static func kosu_hizi(hiz_oz: float, enerji: float, firsat := 0) -> float:
	return (8.2 + hiz_oz * 0.035) * (1.0 + 0.1 * firsat) / sqrt(yor(enerji))

static func rakip_kosu_hizi(zorluk: float) -> float:
	return 6.6 + zorluk * 2.4

const ARKADAS_KOSU := 7.4

## Dönen topta vuruş için süre (sn)
static func donen_sure(zorluk: float, firsat := 0) -> float:
	return 1.75 + 0.35 * firsat - zorluk * 0.35

## Dönen topu takım arkadaşı vurursa gol olma ihtimali. uzaklik ve savunma: oyun birimi
static func arkadas_gol(uzaklik: float, savunma: float, q: float) -> float:
	return clampf(0.62 - uzaklik * 0.02 - (0.22 if savunma < 3.0 else 0.0) - q * 0.12, 0.08, 0.6)

## İdmandan gelen artış. sonuc 0..1, seviye 1..5, ozellik: şimdiki değer
static func gelisim(sonuc: float, seviye: int, ozellik: float, enerji: float) -> float:
	return clampf((sonuc - 0.3) / 0.7, 0.0, 1.0) * (0.26 + 0.11 * seviye) * pow((100.0 - ozellik) / 70.0, 1.25) \
		* (0.2 if ozellik > 30.0 + seviye * 13.0 else 1.0) * (0.72 + 0.28 * enerji / 100.0)

## Oyun yüksekliğini metreye çevirir (topun merkezi)
static func yukseklik_metre(z: float) -> float:
	return (z * 1.2 + 0.22) * BIRIM
