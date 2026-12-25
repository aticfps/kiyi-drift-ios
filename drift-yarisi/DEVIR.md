# APEX: Sideways — oturum devri (25 Aralık 2026)

Bu dosya yalnız `drift-yarisi/` içindeki oyun içindir. Kökteki `DEVIR.md` The Silence'a aittir, karıştırma.

## Şu an
- Oyuncu "MASTER DEVELOPMENT PROMPT V3" belgesini verdi. İstediği sıra: inceleme, karşılaştırma, yol haritası, önizleme, **onay**, sonra aşamalı uygulama.
- İnceleme bitti: `DENETIM_V3.md`. Plan: `YOL_HARITASI.md`. Önizlemeler: `deney/v3/` (oyuna girmez, `.gdignore`).
- Oyuncu 1. aşamayı HUD C ile onayladı, videoyu görünce "Evet güzel maine al" dedi: **1. aşama `main`'de.** Telefonda denenmedi.
- Oyuncu build 4 için "Gönder" dedi; `gonder 4 deneme` itildi, Actions çalışması 51799354737. Sonucu doğrulanmadan "telefonda" sayılmaz.
- 2. aşamanın önizlemeleri `deney/v3_garaj/` içinde (ekranlar, parça seçimi A/B, 12 gövdede parçalar, plaka ve sınıf). **Oyuna hiçbiri girmedi, oyuncunun onayı bekleniyor.** Deneme kodu da orada: `kit.gd` (yuvalar), `smith.patch` (yeni parça çizimleri), `oda.gd` (garaj odası), `gar.gd` (görüntü aracı). Ekranlardaki puan ve fiyatlar örnek sayılar.
- Sırada: build 4 → telefonda ölçüm turu → 60 FPS sonucu; 2. aşama için görünüş onayı ve parça ekranında A/B seçimi.
- Geri dönüş noktası: 1. aşamadan önceki `main` `50241f5`.
- Telefondaki derleme: build 3. Yeni drift ve duman düzeltmesi telefonda **denenmedi**.

## Kurallar
- Açık dünya oyununun (depo kökü) hiçbir dosyası değişmez. İzinli yerler: `drift-yarisi/` ve `.github/workflows/drift-yarisi-ios.yml`.
- `main` birleştirmesi ve TestFlight için her seferinde ayrı onay. Oyuncu "gönder" demeden `ci/gonder.txt` değişmez; çalışma dalına itilen değişikliği derlemeyi başlatır. Sıradaki satır `gonder 5 deneme`. `deneme` derlemesi mağazaya gitmez.
- `revoke_certificate_expiring` boş kalır.
- Ücretli servis ve harcama ayrı onay ister. Oyuna API anahtarı ve oyuncu cihazından yapay zekâ isteği konmaz.
- Oyunun dili Türkçe; kişi, yer ve marka adları Türkçe değil. Gerçek marka yok.
- Görünen her büyük değişiklik önce önizlemeyle gösterilir. Seçilen HUD: C (Piksel Kadran).

## Onaylanmış kararlar
- Drift yalnız el freniyle başlar, kısa ve kontrollüdür (`PLAN.md` "Sürüş hissi"). Bu his kilitli.
- Çok oyunculu şimdilik aynı Wi-Fi'da.
- Piksel ayarı yok, görünüm kalıcı. Eski kayıttaki `pixel` anahtarı yok sayılır.
- Klasik kamera varsayılan kalır; takip kamerası ancak telefonda 60 FPS tutarsa öne çıkarılır.

## Testler
- `tests/check.gd` (kayıt, fiyat, liste; bir buçuk dakika), `steer.gd` (sürüş hissi), `roster.gd` (100 araba), `tracks.gd`, `shapes.gd`, `race.gd`, `weather.gd`, `menu.gd`, `still.gd` (titreme), `net.py` (çok oyunculu), `long.gd` (bellek), `eye.gd` (takip kamerası), `survey.gd` (ölçüm turu).
- 25 Aralık'ta 1. aşama koduyla: 19 parçanın 19'u, 100 araba, `net.py race 1`, `survey.gd` ve 100 pistte `eye.gd` temiz (Highmoor'da bir gerçek çarpma 17,7 m/s'lik kamera değişimi verdi, sınır 20'ye alındı).
- Takip kamerasında 100 pistin ilk düzlüğü: en çok 474 bin üçgen (Jadeterrace), 327 çizim (Holloway). Yazılım çizici kare hızını söylemez.
- Ekran görüntüsü: `tests/shot.gd`.

## Açık konular
- iPhone XS Max'te kare hızı sayıyla ölçülmedi. Takip kamerası klasikten ağırdır; tutmazsa `race/view.gd` `REACH` ve `CLOSE` kısılır.
- Takip kamerasında bazı yapıların arka yüzü düz (Kingsquay evleri, Palmera blokları).
- Çok oyunculu iki gerçek telefonda denenmedi.
- Sturm GT'nin boya deseni mağazadan önce değişecek.
- Oyuncu adı başkalarına görünüyor; mağaza öncesi süzme, bildirme ve engelleme gerekir.
