# Devir notu (21 Aralık 2026)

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

## Yapılacaklar

1. Build 13'ü yeniden çalıştır (gerekirse `runner: macos-latest`). Hata varsa adım günlüğüne göre düzelt. Riskler:
   - Makinede Xcode 27 olmayabilir.
   - Bulut imzası bu projede ilk kez deneniyor.
   - Uzun süre kuyrukta kalırsa `runs-on` etiketini kontrol et.
2. Cihazda kare hızını ve parça üretim süresini ölç. Gerekirse `LOAD` ve `PER_FRAME` değerlerini düşür.
3. Sıradaki fikirler: sokak ızgaralı büyük şehirler, orijin kaydırma, köprüler, elektrik telleri, harita ekranı.
4. Yeni bir klasör eklenirse `ci/export-ios.sh` içindeki kopyalama listesine de ekle.

## Araçlar

- Godot 4.8 Linux ikilisi GitHub releases'tan indirilebilir.
- Testler: `godot --headless --path . --script res://tests/check.gd`. Parse hatasında takılabildiği için `timeout` ile çalıştır.
- Görsel kontrol için `xvfb-run` ve `--rendering-driver opengl3` kullanılabilir. Çalıştırdıktan sonra `user://driver.cfg` dosyasını sil.
