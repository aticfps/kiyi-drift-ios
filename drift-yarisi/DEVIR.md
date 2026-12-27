# APEX: Sideways — oturum devri (25 Aralık 2026)

Bu dosya yalnız `drift-yarisi/` içindeki oyun içindir. Kökteki `DEVIR.md` The Silence'a aittir, karıştırma.

## Şu an
- Oyuncu "MASTER DEVELOPMENT PROMPT V3" belgesini verdi. İstediği sıra: inceleme, karşılaştırma, yol haritası, önizleme, **onay**, sonra aşamalı uygulama.
- İnceleme bitti: `DENETIM_V3.md`. Plan: `YOL_HARITASI.md`. Önizlemeler: `deney/v3/` (oyuna girmez, `.gdignore`).
- Oyuncu 1. aşamayı HUD C ile onayladı, videoyu görünce "Evet güzel maine al" dedi: **1. aşama `main`'de.** Telefonda denenmedi.
- **Build 4 TestFlight'ta** (`2c90d89`, "APEX Dahili", 25 Aralık). Yalnız 1. aşamayı içerir. Telefondaki ölçüm turunun sonucu bekleniyor: Ayarlar > Ölçüm turu > BAŞLAT, üç dakika, sonuç ekranının görüntüsü.
- Oyuncu 2. aşamayı **parça ekranı A** ile onayladı, videoyu görünce "Maine al gönder" dedi: **2. aşama `main`'de**, **build 5 TestFlight'ta** (`ea2b49c`, "APEX Dahili", doğrulandı, geçici sertifika silindi). Telefon sonucu henüz yok.
- 2. aşamanın parçaları: `cars/kit.gd` (yuvalar, kurulum kodu, ayarlar), `cars/smith.gd` (parça çizimi), `race/garage.gd` ve `race/room.gd` (garaj), `ui/workshop.gd` (ekranları), `store.gd` (profiller, sahip olunan parçalar), `race/shop.gd` (üç puan, D–X). İlk taslaklar `deney/v3_garaj/` içinde.
- Oyuncu 3. aşamayı (zemin ve hava) **A göstergesi ve Hava ve Lastik ekranıyla** onayladı: video gösterildi, oyuncu `main` ve build 6 için "Evet" dedi (27 Aralık): **3. aşama `main`'de.**
- 3. aşamanın parçaları: `race/skin.gd` yolun derisi (16 sütunluk ızgara: çukur, aşınma, leke, buz; sürüş ve `world/road.gdshader` aynı ızgaradan okur; tabanı pist başına bir kez kurulur), `race/tyres.gd` (gerçek hava tahmini ve lastik önerisi), `ui/prep.gd` (Hava ve Lastik ekranı; tek başına BAŞLA'dan önce, odada LASTİK düğmesiyle), `ui/dial.gd` `road` parçası (gösterge; kuru ve temiz yolda görünmez), `race/sky.gd` `turn`/`at` (yarış içinde dönen hava, tariften), `game.gd` `weather()` ve `tread()`. Önizlemedeki eski deneme `deney/v3_zemin/`, artık geçersiz.
- Hava dönüşü: rastgele havada her türlü; pistin kendi ikliminde yalnız zaten ıslak ya da karlı başlayan döner (kuru yarış payı düşmesin diye); elle seçilen hava dönmez, orada "Yağmur geliyor" ve "Yağmur dindi" vardır.
- Rakipler: suyu ve buzu görüp çizgi ve hız seçer (`race/brain.gd`). Hava lastiğini oyuncuda da varsa sık, yoksa yalnız en iyisi yarı yarıya takar.
- Oda: haritanın başı tariften çıkar, aşınmayı kuran dilim dilim yollar (`net.gd` dördüncü kanal, sürüm 3; build 5 ile build 6 aynı odaya giremez).
- **Build 6 henüz TestFlight'ta değil.** Onaylı kayıt `7551f69`; 27 Aralık'ta 52102433704 numaralı iş dört kez, "The job was not acquired by Runner" hatasıyla hiç başlamadan düştü. GitHub kapasite darlığı diyor, ama 12:54'te The Silence'ın işi aynı `macos-26` makinesini iki saniyede aldı, bizimki 12:56'da alamadı; kesin sebep bilinmiyor. Apple'a bir şey gitmedi, 6 numarası boşta. Sıradaki yol: aynı işi yinelemek yerine aynı numarayla yeni bir iş açmak (`gonder.txt` değişmeli; yalnız ilk satırı okunur). Oyuncunun onayı bekleniyor.
- Sırada: telefonda ölçüm turu (Ayarlar > Ölçüm turu > BAŞLAT) ve yeni zeminin denemesi; 4. aşama (büyük pist) ayrı onay ister.
- Geri dönüş noktaları: 3. aşamadan önceki `main` `a40adb2`, 2. aşamadan önceki `main` `685faec`, 1. aşamadan önceki `50241f5`.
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
- 25 Aralık'ta 3. aşama koduyla: `tests/skin.gd` 3/3 dilim (100 pist). Aynı virajda 80 km/sa hızdan fren: kuru 11,8 m, ıslak 16,8 m, karlı 19,4 m, buzlu 45,4 m; kuru yolda dört arabanın sürüşü derisiz haliyle bire bir. `net.py` yarış (3 oyun), drift, serbest: harita aynı, aşınma farkı en çok 0,003.
- Takip kamerasında 100 pistin ilk düzlüğü: en çok 474 bin üçgen (Jadeterrace), 327 çizim (Holloway). Yazılım çizici kare hızını söylemez.
- Ekran görüntüsü: `tests/shot.gd`.

## Açık konular
- iPhone XS Max'te kare hızı sayıyla ölçülmedi. Takip kamerası klasikten ağırdır; tutmazsa `race/view.gd` `REACH` ve `CLOSE` kısılır.
- Takip kamerasında bazı yapıların arka yüzü düz (Kingsquay evleri, Palmera blokları).
- Çok oyunculu iki gerçek telefonda denenmedi.
- Sturm GT'nin boya deseni mağazadan önce değişecek.
- Oyuncu adı başkalarına görünüyor; mağaza öncesi süzme, bildirme ve engelleme gerekir.
