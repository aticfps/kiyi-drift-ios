# APEX: Sideways — oturum devri (25 Aralık 2026)

Bu dosya yalnız `drift-yarisi/` içindeki oyun içindir. Kökteki `DEVIR.md` The Silence'a aittir, karıştırma.

## Şu an
- Oyuncu "MASTER DEVELOPMENT PROMPT V3" belgesini verdi. İstediği sıra: inceleme, karşılaştırma, yol haritası, önizleme, **onay**, sonra aşamalı uygulama.
- İnceleme bitti: `DENETIM_V3.md`. Plan: `YOL_HARITASI.md`. Önizlemeler: `deney/v3/` (oyuna girmez, `.gdignore`).
- **1. aşama onay bekliyor.** V3'ten oyuna hiçbir kod girmedi.
- Son onaylı oyun ve geri dönüş noktası: `main` `50241f5` (yeni drift hissi).
- Telefondaki derleme: build 3. Yeni drift ve duman düzeltmesi telefonda **denenmedi**.

## Kurallar
- Açık dünya oyununun (depo kökü) hiçbir dosyası değişmez. İzinli yerler: `drift-yarisi/` ve `.github/workflows/drift-yarisi-ios.yml`.
- `main` birleştirmesi ve TestFlight için her seferinde ayrı onay. Oyuncu "gönder" demeden `ci/gonder.txt` değişmez; çalışma dalına itilen değişikliği derlemeyi başlatır. Sıradaki satır `gonder 4 deneme`. `deneme` derlemesi mağazaya gitmez.
- `revoke_certificate_expiring` boş kalır.
- Ücretli servis ve harcama ayrı onay ister. Oyuna API anahtarı ve oyuncu cihazından yapay zekâ isteği konmaz.
- Oyunun dili Türkçe; kişi, yer ve marka adları Türkçe değil. Gerçek marka yok.
- Görünen her büyük değişiklik önce önizlemeyle gösterilir. HUD seçilmeden değişmez.

## Onaylanmış kararlar
- Drift yalnız el freniyle başlar, kısa ve kontrollüdür (`PLAN.md` "Sürüş hissi"). Bu his kilitli.
- Çok oyunculu şimdilik aynı Wi-Fi'da.
- Piksel açma/kapama ayarı kalkacak (V3, madde 22); 1. aşamada yapılır.

## Testler
- `tests/check.gd` (kayıt, fiyat, liste; bir buçuk dakika), `steer.gd` (sürüş hissi), `roster.gd` (100 araba), `tracks.gd`, `shapes.gd`, `race.gd`, `weather.gd`, `menu.gd`, `still.gd` (titreme), `net.py` (çok oyunculu), `long.gd` (bellek).
- 25 Aralık'ta 19 parçanın 19'u temiz. Ekran görüntüsü: `tests/shot.gd`.

## Açık konular
- iPhone XS Max'te kare hızı sayıyla ölçülmedi.
- Çok oyunculu iki gerçek telefonda denenmedi.
- Sturm GT'nin boya deseni mağazadan önce değişecek.
- Oyuncu adı başkalarına görünüyor; mağaza öncesi süzme, bildirme ve engelleme gerekir.
