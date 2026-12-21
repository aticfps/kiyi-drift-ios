# Kıyı Drift · R02

Tek oyunculu, çevrimdışı sahil sürüşü. Godot 4.8 Standard ile çalışır. İlk sürümde bir otomobil, tek bir kıyı haritası ve en uzun drift mesafesi kaydı var. Oyun yatay ekran için tasarlandı.

## Hemen dene

Arşivi bir klasöre çıkar. Godot proje yöneticisinde `project.godot` dosyasını içe aktar. İlk kaynak aktarımı bitince F5 ile başlat. Etapta sekiz hedefi sırayla 90 saniye içinde geç. Her kapı 250 puan, her drift metresi 5 puan kazandırır. Finişte kalan süre ve araç sağlığı ek puan getirir. Tam hasar etabı bitirir. Serbest sürüşte süre sınırı yoktur.

| Hareket | iPhone | Bilgisayar |
| --- | --- | --- |
| Gaz | GAZ düğmesine basılı tut | W veya yukarı ok |
| Direksiyon | Sol ve sağ oklar | A ve D veya oklar |
| Boşa al | Parmağı kaldır | Gazı bırak |
| El freni | EL FRENİ | Boşluk |
| Geri | FREN düğmesine basılı tut | S veya aşağı ok |
| Duraklat | Sol üstteki simge | Esc |

Bilgisayarda fareyi basılı tutarak da sürebilirsin. Dar dönüş için direksiyonu kırıp el frenine kısaca dokun. Arka taraf kaymaya başladığında ters yöne hafifçe düzelt. En uzun drift ve ses tercihi cihazda saklanır.

## iPhone için derleme

Bu paket Godot kaynak projesidir. iOS dışa aktarma ayarı ARM64, yatay ekran ve iOS 16.0 veya üstü için hazırlandı. Örnek uygulama kimliği `com.aticfps.kiyidrift` olarak ayarlandı. Apple ekibinde kayıtlı kimliğe göre değiştir. Bu projeye herhangi bir Apple sertifikası, profil veya özel anahtar eklenmedi.

### Mac ve Xcode

1. Godot 4.8 Standard, aynı sürümün dışa aktarma şablonları ve Xcode kurulu olmalı.
2. Godot'ta **Project → Export → iOS** ekranında kendi **App Store Team ID** ve **Bundle Identifier** değerlerini gir. **Export Project Only** açık kalsın. Boş bir hedef klasör seç ve dosya adını `KiyiDrift` yap.
3. Oluşan `KiyiDrift.xcodeproj` dosyasını Xcode'da aç. **Signing & Capabilities** bölümünden ekibini ve imza ayarlarını seç. Bağlı iPhone'u hedef gösterip çalıştır.

Terminalden aynı dışa aktarma için proje kökünde şu komutu kendi bilgilerinle kullanabilirsin.

```bash
APPLE_TEAM_ID=XXXXXXXXXX BUNDLE_ID=com.aticfps.kiyidrift BUILD_NUMBER=1 bash ci/export-ios.sh
```

Godot farklı bir konumdaysa `GODOT` değişkenini çalıştırılabilir dosyanın tam yoluna ayarla. Yeni derlemede BUILD_NUMBER değerini artır. Betik testleri çalıştırır ve çıktıyı `build/ios-1` gibi yeni bir klasöre yazar.

### Codemagic

Kıyı Drift için App Store Connect kaydı 6849995745 ve Bundle ID `com.aticfps.kiyidrift`. Apple uygulama kaydı [TestFlight](https://appstoreconnect.apple.com/apps/6849995745/testflight) üzerinden kontrol edilebilir.

- **Kiyi Drift TestFlight** iş akışını elle başlat. Depoya her gönderim otomatik yükleme yapmaz. İmzalama için Codemagic ekibindeki `skorlab` App Store Connect bağlantısı, `last_human_distribution` dağıtım sertifikası ve yalnızca Kıyı Drift'e ait `kiyi_drift_app_store` profili kullanılır. Gizli anahtarlar depoya konmaz.
- Testler başarılı olursa Xcode arşivi ve imzalı IPA üretilir. Uygulama kimliği ve dağıtım imzası doğrulandıktan sonra Codemagic bu paketi Apple’a yükler. Yapı yalnızca dahili test içindir. Harici beta incelemesi ve App Store yayını kapalıdır.
- **Kiyi Drift iPhone build check** ayrı bir imzasız derleme kontrolüdür ve yükleme yapmaz.

## Test ve kapsam

```bash
godot --headless --path . --import
godot --headless --path . --script res://tests/check.gd
godot --path . -- demo
```

Son komut yaklaşık 14 saniyelik otomatik sürüşü açar. Normal açılışta sürücü oyuncudur. Demo aynı hareket modelini önceden ayarlanmış gaz ve direksiyon girdileriyle kullanır. Demoda arayüz gizlenir. Cihazdaki kare hızı henüz ölçülmedi.

- `drive/panels.gd` darbe konumu ve hızın normal bileşeniyle kaportayı büker. Ön darbe motoru, yanal darbe rot ayarını etkiler. Yeniden başlatmak aracı onarır.
- `drive/handling.gd` saniyede 120 sabit adımla yatay hız, yanal tutuş, kayma, fren, eğim ve çarpışmayı hesaplar. Motor ve lastik değerleri görüntüye göre yaklaşık ayarlandı. Tekerlek yükseklikleri ve gövde eğimi araziyi görsel olarak takip eder. Zıplama ve takla fiziği yok.
- `world/land.gd` ile `world/scenery.gd` kıyı, kum tepeleri, kayalar ve kulübeyi üretir. Derin suya doğru yaklaşık 2,5 metrelik sınır ve düşük hızda kıyıya dönüş yardımı bulunur. Haritanın dış kenarlarında sürüş sınırı vardır.
- `drive/cloud.gd` ön ve arka teker izleri ile iki ayrı toz kaynağını yönetir. Bellek kullanımı için eski izler sırayla silinir. Kum yüzeyi kalıcı olarak oyulmaz.
- `tests/check.gd` 23 kontrol içerir. Linux üzerinde Godot ile çalıştırıldı. Dokunma olayları yazılımla üretildi. Bu testler gerçek iPhone performansını ölçmez.

## Bağlantılar

[Godot 4.8 ve şablonlar](https://godotengine.org/download/archive/4.8-stable/) · [iOS dışa aktarma](https://docs.godotengine.org/en/4.8/tutorials/export/exporting_for_ios.html) · [Godot lisansı](https://godotengine.org/license/)
