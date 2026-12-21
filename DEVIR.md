# Devir notu (21 Aralık 2026, son durum)

**Hızlı özet (buradan başla):**
- Çalışma dalı `claude/eloquent-shannon-ous3ss`, main'in 3 commit önünde (şehirler, çökmüş dünya). Main'e birleştirilmedi; birleştirmek için oyuncudan onay al.
- TestFlight'ta son derleme build 13. Build 14 başlatılmadı; oyuncu "şimdi başlatma" dedi. Onay gelirse: `macos-26`, `build_number=14`.
- Oyunun teması: **çökmüş, ıssız bir dünya**. Oyuncu "dünyayı bu temelde kuracağız" dedi. Yeni her şey bu temaya uymalı: insan yok, ışık yok, yıkıntı, yosun, ot.
- Oyuncuya önerilen ve bekleyen fikirler: bakımsız tarlalar (yabani ot), devrilmiş elektrik direkleri, yıkık köprüler.
- Testler: `FAILURES=0` (TESTS.txt).

Sonraki oturum için. Oyuncuyla kısa Türkçe konuş. Her main birleştirmesi ve TestFlight yüklemesi için ayrıca onay al.

## Yapılanlar

- Build 10–12 TestFlight'ta: fizik, sedan motor sesi, kamera titremesi düzeltmesi.
- Oyun **sandbox** oldu (oyuncunun kararı):
    - Araba 2,5 m/s altındayken **İN** düğmesi çıkar. Her yerde yürünür, düşman ve silah yoktur. Arabanın yanında **BİN** ile dönülür.
- Yeni modeller `world/flora.gd` içinde: çam, yapraklı ağaç, köşeli kayalar.
  - Kar, sonbahar rengi, kışın yaprak dökme ve yosun `world/objects.gdshader` içinde mevsime göre hesaplanır. Yüzey türü `Batch.tag` ile UV'ye yazılır.
- Yağan kar yeniden 2B oldu (oyuncunun isteği). 3B `world/snowfall.*` silindi. `drive/touch.gd` `draw_snow()` üç katmanlı tanelerle çizer.
- Biriken kar (oyuncunun isteği): `world/weather.gd` fırtına (`storm`) ve taze kar (`fresh`, 0..1) tutar. `L.snow(p,winter,fresh)` kar çizgisini `fresh*75` aşağı indirir; aynı terim `fresh` uniform'u ile zemin ve nesne shader'larında var. `snowpack.fill` izleri karo karo doldurur. `game.car_snow` araba shader'ında `snow_on`.
- Testler: 90 PASS, `FAILURES=0`.

## Derleme durumu

- Codemagic `BILLING_NOT_ENABLED` verdi, ücretsiz kota bitti. Oyuncunun Mac'i yok.
- Oyuncu depoyu herkese açık yaptı. GitHub'ın standart Mac makineleri açık depoda ücretsiz.
- `.github/workflows/ios-testflight.yml` eklendi. Adımları:
  - macos-26 makinesinde Xcode 27 seçer.
  - Godot ile dışa aktarır, testleri çalıştırır.
  - `-allowProvisioningUpdates` ile Apple'ın bulut sertifikasıyla imzalar.
  - `exportArchive` ile doğrudan App Store Connect'e yükler.
  - `ci/testflight_status.py` ile derlemeyi "Kıyı Drift Dahili" iç test grubuna ekler.
- Oyuncu üç repository secret girdi: `APP_STORE_CONNECT_ISSUER_ID`, `APP_STORE_CONNECT_KEY_IDENTIFIER`, `APP_STORE_CONNECT_PRIVATE_KEY`. Anahtarın Admin rolünde olması gerekiyor.
- Run #1 `build_number=13` ile başlatıldı. 11:57 UTC'den beri kuyrukta bekliyordu.
- Oturumdaki `gh` proxy'si Actions API'sine ve depo ayarlarına erişemiyor. Sonucu oyuncudan ekran görüntüsüyle öğren.

## Bu oturumda (21 Aralık, ikinci oturum)

- Build 13 (run #1) kodda hata yüzünden düşmedi. macOS arm64 kapasitesi yetmedi, iş makine alamadan iptal edildi ("job was not acquired by Runner"). İş akışına `runner` seçeneği eklendi (`macos-26` / `macos-latest`). Yeniden çalıştırılması gerekiyor, build 13 hâlâ kullanılmadı.
- Orman ve dağlık alan eklendi (`world/forest.gd`, `world/land.gd` sonundaki bölüm):
  - Orman yolu `L.trail(x)`. (-2, 226)'da ana yoldan ayrılır, x=-366'da kereste kampında (`L.camp()`) biter. `L.track_gap` yol ya da kamp mesafesini verir. Zemin shader'ı işaretli mesafeyi UV.y'den okur.
  - `L.mountain` batıda (x<-150) sırtlar çizer. Yolun 10 m yakınında alçak kalır, böylece kamera kırpılmaz. `L.alpine` yüksek zeminde kar çizgisini aşağı indirir; aynı terim iki shader'da da var.
  - Harita batıya x=-418'e kadar genişledi. z<176'da batı sınırı hâlâ -179 (`L.outside`, `L.keep_in`).
  - Kırılabilir nesneler: fidanlar, işaret direkleri, kavşak tabelası ve yangın kulesi `settlement.topple` ile devrilir (`strength` alanı). Odun yığınları yeni `pile` türüyle dağılır.
- Testler: 109 PASS, `FAILURES=0`. Sahne yükleme süresi bu makinede yaklaşık 1,6 sn'den 2,4 sn'ye çıktı.

## Bu oturumda (21 Aralık, üçüncü bölüm): sınırsız üretilen dünya

Oyuncu "Sınırsız olsun, her şey üretilsin" dedi. Elle çizilmiş harita tamamen kaldırıldı.

- Silinenler: `world/forest.gd`, `world/scenery.gd`, `world/depot.gd`, `drive/ambush.gd`. Hikâye modu ve Dereköy çatışması da gitti, çünkü sabit haritaya bağlıydılar. Eski hâli `b22cfa8` commit'inde.
- `world/land.gd` baştan yazıldı:
  - Gürültü katmanları: kıta, göl, tepe, dağ, sırt, sıcaklık, nem, havuz. `natural(p)` yükseklik, kıyı mesafesi, dağ, bataklık ve nem döndürür.
  - Yerleşim: `CELL=1100` ızgarasında `node(i,j)`. Boyut 0 kavşak, 1 mezra, 2 köy, 3 kasaba. Adlar ön ek ve son ekten üretilir.
  - Yollar: `edges_of(i,j)` doğu, kuzey ve bazen kuzeydoğu komşuya kıvrımlı yol üretir (önbellekli). `road_at(p)` 32 m'lik kovalarla en yakın yol parçasını bulur.
  - `sample(p)` zemin ağının bütün değerlerini tek çağrıda verir. `biome(p)` yedi türden birini döndürür. `region(p)` HUD'daki adı verir.
  - Zemin türlerine çamur (MUD=5) eklendi.
- `world/chunk.gd`: 64 m'lik parça, iş parçacığında üretilir, aynı anahtar her zaman aynı sonucu verir. `world/props.gd` evleri, direkleri, fenerleri, fidanları ve odun yığınlarını tarif olarak üretir. `world/settlement.gd` `place` ve `forget` ile bunları sahneye ekler ve çıkarır.
- `world/world.gd` (`game.scene`): yükleme 150 m, silme 215 m. `update(p, now)` yakındaki parçaları hemen kurar, kalanları `WorkerThreadPool`'a verir.
- `drive/walker.gd` yalnızca yürüyüş yapar (silahsız).
- Testler baştan yazıldı: 107 PASS, `FAILURES=0`. Sahne açılışı yaklaşık 0,3 sn, parça başına yaklaşık 50 ms.

Bilinen sınırlar:
- Koordinatlar float. Yaklaşık 30 km'den sonra titreme başlayabilir. Çözüm olarak ileride orijin kaydırma gerekir.
- Kırılan nesneler, parçaları silinip yeniden yüklenince sağlam döner.
- "Şehir" şimdilik yol kenarına dizilmiş köy ve kasaba evleri. Gerçek sokak ızgaralı şehir yok.
- Elektrik telleri yok, yalnızca direkler var.
- Demo (`-- demo`) eski kumsala göre ayarlı direksiyon girdileri kullanıyor, yeni dünyada bir yere çarpabilir.

## Build 13 TestFlight'ta (21 Aralık)

- Build 13 (sınırsız dünya) yüklendi ve "Kıyı Drift Dahili" grubuna eklendi. Yükleme daldan yapıldı (`claude/eloquent-shannon-ous3ss`), oyun kodu main ile aynı.
- Önce karşılaşılan sorunlar:
  - GitHub makinelerinde Xcode 27 yok, en yenisi 26.6. İş akışı Nisan 2027'ye kadar iOS 26 SDK'ya izin veriyor (Apple uyarı veriyor ama kabul ediyor).
  - Apple'ın imzası takım adındaki "ö", "ç" yüzünden geçersiz oluyordu: tasarlanan gereksinim (designated requirement) adı ayrıştırılmış Unicode ile yazıyor, sertifikadaki adla eşleşmiyor. Apple hatası, FB24633162.
- Çözüm: `ci/resign_upload.sh` ve `ci/temp_signing.py`. Her derlemede API ile geçici dağıtım sertifikası ve App Store profili oluşturulur, uygulama adı sertifikadaki baytlarla yazılmış açık bir gereksinimle imzalanır, `altool` ile yüklenir. "Remove the temporary certificate and keychain" adımı ikisini de her durumda siler.
- Takımın dağıtım sertifikası sınırı 2. Oyuncunun onayıyla 14 Aralık 2027 tarihli eski (muhtemelen Codemagic) sertifika silindi. Kalan: 20 Aralık 2027 tarihli. Sınır dolarsa iş akışındaki `revoke_certificate_expiring` girdisi bir tanesini tarihle siler, yalnızca oyuncu onaylarsa kullan.

## Bu oturumda (21 Aralık, dördüncü bölüm): büyük şehirler ve build 13 geri bildirimi

- Büyük şehirler: `world/land.gd` içinde `city()`, `settle()`, sokak ızgarası (`to_city`, `from_city`, `street_reach`, `city_gate`). Blok içerikleri `world/city.gd`. En yakın şehir Akkale (3768, -2844).
- Oyuncunun build 13 notları ve yapılanlar:
  - Yollar bozuktu: zemin işaretli yol mesafesini iki yol arasında karıştırıyordu, işaretsize çevrildi.
  - Biyomlar çok küçüktü: gürültü ölçekleri yaklaşık 3 kat büyütüldü, tarla ve bozkır kenarları yumuşadı.
  - Kar arabayı takip ediyordu: kar taneleri piksel yerine metrede, dünyaya sabit çiziliyor.
  - Yazın alçakta kar yağıyordu: `snowing()` artık yalnızca yüksek soğuklukta.
  - Binalar düzensizdi: şehir ve kasabalarda gerçek şehir gibi blok ızgarası.
- Oyunun teması: çökmüş, ıssız bir dünya. Oyuncu bunu temel alacağımızı söyledi. Şimdiye kadar yapılanlar:
  - Gece pencereler ve lambalar yanmıyor.
  - Şehir binalarının %30'u kabuk, %50'si yarı yıkık (`city.gd` `building()`, `ruin`).
  - `objects.gdshader` içinde etiket 5 için yağmur izi, sarmaşık ve çatı yosunu.
  - Çatlak, otlu asfalt ve silik çizgiler (`coast.gdshader`, `crack()`), eksik kaldırım taşları.
  - Yol kenarında terk edilmiş arabalar (`chunk.gd` 57 m aralık, `Props.wreck`).
  - Kasaba evleri: %30 boş ama ayakta, gerisi çatısı çökmüş ya da çatısız (`Props.house`, `ruin`).
  - Sonraki fikirler: bakımsız tarlalar (yabani ot), devrilmiş direkler, yıkık köprüler.
- Build 14 başlatılmayacak; oyuncu istemedi, onay bekle.
- Testler 0 hata (TESTS.txt). Kar alanı testi her yönü dener, şehir testi eklendi.

## Yapılacaklar

1. İş akışı düzeltmeleri main'de. Dalda bekleyen oyun değişiklikleri için main onayı al. Sonraki derleme numarası 14. `macos-latest` makinesinde Xcode 26 da yok, `macos-26` kullan. Makine bulunamazsa ("not acquired") yeniden başlat.
2. Cihazda kare hızını ve parça üretim süresini ölç. Gerekirse `LOAD` ve `PER_FRAME` değerlerini düşür.
3. Sıradaki fikirler (çökmüş dünya temasına uygun): bakımsız tarlalar, devrilmiş direkler, yıkık köprüler, paslı tabelalar, orijin kaydırma, harita ekranı.
4. Yeni bir klasör eklenirse `ci/export-ios.sh` içindeki kopyalama listesine de ekle.

## Araçlar

- Godot 4.8 Linux ikilisi GitHub releases'tan indirilebilir.
- Testler: `godot --headless --path . --script res://tests/check.gd`. Parse hatasında takılabildiği için `timeout` ile çalıştır.
- Görsel kontrol için `xvfb-run` ve `--rendering-driver opengl3` kullanılabilir. Çalıştırdıktan sonra `user://driver.cfg` dosyasını sil.
