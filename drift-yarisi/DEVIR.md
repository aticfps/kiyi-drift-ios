# APEX: Sideways — oturum devri (25 Aralık 2026)

Bu dosya yalnız `drift-yarisi/` içindeki oyun içindir. Kökteki `DEVIR.md` The Silence'a aittir, karıştırma.

## Şu an
- Oyuncu "MASTER DEVELOPMENT PROMPT V3" belgesini verdi. İstediği sıra: inceleme, karşılaştırma, yol haritası, önizleme, **onay**, sonra aşamalı uygulama.
- İnceleme bitti: `DENETIM_V3.md`. Plan: `YOL_HARITASI.md`. Önizlemeler: `deney/v3/` (oyuna girmez, `.gdignore`).
- Oyuncu 1. aşamayı HUD C ile onayladı, videoyu görünce "Evet güzel maine al" dedi: **1. aşama `main`'de.** Telefonda denenmedi.
- **Build 4 TestFlight'ta** (`2c90d89`, "APEX Dahili", 25 Aralık). Yalnız 1. aşamayı içerir. Telefondaki ölçüm turunun sonucu bekleniyor: Ayarlar > Ölçüm turu > BAŞLAT, üç dakika, sonuç ekranının görüntüsü.
- Oyuncu 2. aşamayı **parça ekranı A** ile onayladı, videoyu görünce "Maine al gönder" dedi: **2. aşama `main`'de**, **build 5 TestFlight'ta** (`ea2b49c`, "APEX Dahili", doğrulandı, geçici sertifika silindi). Telefon sonucu henüz yok.
- 2. aşamanın parçaları: `cars/kit.gd` (yuvalar, kurulum kodu, ayarlar), `cars/smith.gd` (parça çizimi), `race/garage.gd` ve `race/room.gd` (garaj), `ui/workshop.gd` (ekranları), `store.gd` (profiller, sahip olunan parçalar), `race/shop.gd` (üç puan, D–X). İlk taslaklar `deney/v3_garaj/` içinde.
- 3. aşamanın (zemin ve hava) **önizlemesi hazırlandı, kodu oyunda değil**: `deney/v3_zemin/`. `skin.gd` yol boyunca 16 sütunluk bir ızgaradır (çukur, aşınma, leke, buz); sürüş ve yol gölgelendiricisi aynı ızgaradan okur. `deneme.patch` bağlantıları, `zemin.gd` üç gösterge seçeneğini (A önündeki yol, B dört lastik, C tabela ve harita) ve yarış öncesi lastik ekranını, `olcum.gd` zemin × lastik ölçümünü taşır. Oyuncu bir seçeneği onaylamadan oyuna alınmaz.
- Denemede bilinen eksikler: odadaki aşınma ve leke eşitlenmiyor, botlar yeni zemini okumuyor (`brain.gd` hâlâ `slick`e bakar), telefonda kare hızı ölçülmedi, lastik ekranındaki çubuklar ve hava tahmini örnektir.
- Sırada: build 5 ile telefonda ölçüm turu ve garaj denemesi → 60 FPS sonucu; 3. aşama (zemin ve hava) ayrı onay ister.
- Geri dönüş noktaları: 2. aşamadan önceki `main` `685faec`, 1. aşamadan önceki `50241f5`.
- Yeni drift ve duman düzeltmesi build 4 ve 5 ile ilk kez telefona gidiyor; sonucu henüz bilinmiyor.

## Kurallar
- Açık dünya oyununun (depo kökü) hiçbir dosyası değişmez. İzinli yerler: `drift-yarisi/` ve `.github/workflows/drift-yarisi-ios.yml`.
- `main` birleştirmesi ve TestFlight için her seferinde ayrı onay. Oyuncu "gönder" demeden `ci/gonder.txt` değişmez; çalışma dalına itilen değişikliği derlemeyi başlatır. Sıradaki satır `gonder 6 deneme`. `deneme` derlemesi mağazaya gitmez.
- `revoke_certificate_expiring` boş kalır.
- Ücretli servis ve harcama ayrı onay ister. Oyuna API anahtarı ve oyuncu cihazından yapay zekâ isteği konmaz.
- Oyunun dili Türkçe; kişi, yer ve marka adları Türkçe değil. Gerçek marka yok.
- Görünen her büyük değişiklik önce önizlemeyle gösterilir. Seçilen HUD: C (Piksel Kadran).

## Onaylanmış kararlar
- Garaj ve parça ekranı: A düzeni (alttan resimli kartlar). Fabrika çıkışı araba 2. aşamadan önceki gibi sürülür, his yalnız parçayla değişir.
- Drift yalnız el freniyle başlar, kısa ve kontrollüdür (`PLAN.md` "Sürüş hissi"). Bu his kilitli.
- Çok oyunculu şimdilik aynı Wi-Fi'da.
- Piksel ayarı yok, görünüm kalıcı. Eski kayıttaki `pixel` anahtarı yok sayılır.
- Klasik kamera varsayılan kalır; takip kamerası ancak telefonda 60 FPS tutarsa öne çıkarılır.

## Testler
- `tests/check.gd` (kayıt, fiyat, liste; bir buçuk dakika), `steer.gd` (sürüş hissi), `roster.gd` (100 araba), `tracks.gd`, `shapes.gd`, `race.gd`, `weather.gd`, `menu.gd`, `still.gd` (titreme), `net.py` (çok oyunculu), `long.gd` (bellek), `eye.gd` (takip kamerası), `survey.gd` (ölçüm turu), `parts.gd -- k/12` (parça çakışması, dilim dilim), `tune.gd -- <araba>` (mekanik parçaların ölçülen farkı), `garage.gd -- k/8 [genişlik]` (garaj ekranları).
- 25 Aralık'ta 1. aşama koduyla: 19 parçanın 19'u, 100 araba, `net.py race 1`, `survey.gd` ve 100 pistte `eye.gd` temiz (Highmoor'da bir gerçek çarpma 17,7 m/s'lik kamera değişimi verdi, sınır 20'ye alındı).
- 25 Aralık'ta 2. aşama koduyla: 19 eski test satırı, `parts.gd` 12/12 dilim (bütün arabalar × 6 tarif), `garage.gd` 8/8 dilim (100 araba, 9 bin takma), `tune.gd` (coupe, sturm), parçalı arabalarla `net.py race 1`: 0 hata. Fabrika arabalarının sabit girdiyle izi önceki sürümle birebir aynı. Telefonda denenmedi.
- Takip kamerasında 100 pistin ilk düzlüğü: en çok 474 bin üçgen (Jadeterrace), 327 çizim (Holloway). Yazılım çizici kare hızını söylemez.
- Ekran görüntüsü: `tests/shot.gd`.

## Açık konular
- iPhone XS Max'te kare hızı sayıyla ölçülmedi. Takip kamerası klasikten ağırdır; tutmazsa `race/view.gd` `REACH` ve `CLOSE` kısılır.
- Takip kamerasında bazı yapıların arka yüzü düz (Kingsquay evleri, Palmera blokları).
- Çok oyunculu iki gerçek telefonda denenmedi.
- Sturm GT'nin boya deseni mağazadan önce değişecek.
- Oyuncu adı başkalarına görünüyor; mağaza öncesi süzme, bildirme ve engelleme gerekir.
