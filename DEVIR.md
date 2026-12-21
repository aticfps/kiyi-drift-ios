# Devir notu (21 Aralık 2026)

Sonraki oturum için. Oyuncuyla kısa Türkçe konuş. Her main birleştirmesi ve TestFlight yüklemesi için ayrıca onay al.

## Yapılanlar

- Build 10–12 TestFlight'ta: fizik, sedan motor sesi, kamera titremesi düzeltmesi.
- Oyun **sandbox** oldu (oyuncunun kararı):
  - Hikâye menüden gizli. Kodu ve `user://driver.cfg` içindeki kayıt duruyor. `drive/touch.gd` içindeki ana menü satırı geri eklenince açılır.
  - Araba 2,5 m/s altındayken **İN** düğmesi çıkar. Haritanın her yerinde yürünür, düşman ve silah yoktur (`drive/ambush.gd` içindeki `roam` modu). Arabanın yanında **BİN** ile dönülür. Yürümek hikâye kaydını değiştirmez.
- Yeni modeller `world/flora.gd` içinde: çam, yapraklı ağaç, köşeli kayalar.
  - Kar, sonbahar rengi, kışın yaprak dökme ve yosun `world/objects.gdshader` içinde mevsime göre hesaplanır. Yüzey türü `Batch.tag` ile UV'ye yazılır.
- Yağan kar 3B: `world/snowfall.gd` ve `world/snowfall.gdshader`. HUD'daki kar noktaları kaldırıldı.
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

## Yapılacaklar

1. Build 13'ün sonucuna bak. Hata varsa adım günlüğüne göre düzelt. Riskler:
   - Makinede Xcode 27 olmayabilir.
   - Bulut imzası bu projede ilk kez deneniyor.
   - Uzun süre kuyrukta kalırsa `runs-on` etiketini kontrol et.
2. Bölgeleri tek tek ekle: önce orman ve dağlık alan, sonra göl, terk edilmiş kasaba, mağara. Her bölgeye kırılabilir nesneler koy ve haritayı genişlet.
3. Yeni bir klasör eklenirse `ci/export-ios.sh` içindeki kopyalama listesine de ekle.

## Araçlar

- Godot 4.8 Linux ikilisi GitHub releases'tan indirilebilir.
- Testler: `godot --headless --path . --script res://tests/check.gd`. Parse hatasında takılabildiği için `timeout` ile çalıştır.
- Görsel kontrol için `xvfb-run` ve `--rendering-driver opengl3` kullanılabilir. Çalıştırdıktan sonra `user://driver.cfg` dosyasını sil.
