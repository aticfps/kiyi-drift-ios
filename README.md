# Kıyı Drift · R05 · Dereköy Pususu

Godot 4.8 Standard ile çalışan, çevrimdışı ve tek oyunculu bir yol hikâyesi. Ekran yönü önceki sürümün tersine çevrildi. Projeyi içe aktarıp F5 ile başlat.

Oyun artık bir kum havuzu. Menüde yalnızca **Serbest sürüş** ve **Karda sürüş** var. Araba neredeyse durduğunda sağ üstte **İN** düğmesi çıkar, arabadan inip haritanın her yerinde yürüyebilirsin. Yürürken çatışma ve düşman yoktur. Ekran kenarındaki ok arabayı gösterir, arabanın yanına gelince **BİN** düğmesi çıkar. Duraklatma menüsündeki **Araca dön** seni doğrudan arabaya bindirir. Yürüyüş hikâye kaydını değiştirmez.

Hikâye modu şimdilik menüde gizli. Kodu ve `user://driver.cfg` içindeki bölüm kaydı korunuyor, `drive/touch.gd` içindeki ana menü satırı geri eklenince yeniden açılır. Aşağıdaki hikâye notları o mod için geçerli.

**Son Frekans** seçeneğiyle Ece’nin mesajlarını takip et. Ekrandaki ok sonraki konumu gösterir. Dereköy, Çam Vadisi, Akçam Geçidi ve Karakaya aynı haritada. Her not bulunduğunda bölüm kaydedilir. Son mesajdan sonra serbestçe gezebilirsin. Menüde hikâyeyi tekrar seçmek tamamlanmış hikâyeyi başa alır.

**Serbest sürüş** kıyıda başlar. Dağ yolu için arkanı dönüp çelik kemerin altından geç ve güneye devam et. **Aracı toparla** bulunduğun bölümü baştan açar, aracı ve çevreyi onarır. Kaza izleri oturumlar arasında kaydedilmez.

Yarış ve geri sayım kaldırıldı. Bir tam gün beş dakikadır. Her gün mevsim değişir, kışın kar vadinin aşağılarına iner. Farlar hava kararınca belirginleşir. Evlerde darbe noktasına yakın yüzey parçaları kırılır. Elektrik direklerinin eğilme ve devrilme yönü çarpışmaya bağlıdır. Kablo kopuşu görünürlükle modellenir. Evlerin taşıyıcı çekirdeği sabit kalır.

## Dereköy pususu

Son Frekans’ta ilk durak Dereköy. **Araçtan İn** ile karşılaşmaya başla. Soldaki çubukla hareket et. Sağdaki **Ateş** düğmesini basılı tutunca sürücü görüş alanındaki en yakın yağmacıya nişan alır. Araba, ağaçlar ve evler ateşi keser. İki yağmacıyı durdurduktan sonra sarı işaretli telsize yaklaş, araca dön ve **Bin** seçeneğine dokun. Aracın hasarı korunur. Başarısız olursan karşılaşmayı tekrarlayabilirsin. Bilgisayarda WASD, boşluk ve E kullanılır.

Sağ üstteki **Piksel** seçeneği piksel görünümünü ve odak efektini açıp kapatır. Piksel görünümünde sahne 80 renklik sabit bir paletle, yere sabitlenmiş hafif bir titreşim deseniyle çizilir. Palet, oyunun bölge, gün saati ve mevsim görüntülerinden OKLab uzayında kümelenerek çıkarıldı ve `art/palette_lut.png` içinde 32×32×32 arama tablosu olarak durur. Kamera piksel ızgarasına oturtulur; kalan kesir filtrede kaydırılır, böylece duran nesneler kayarken titremez. Güneş ışığı sıcak, gölge dolgusu serindir; görüşün uzak kenarı hafif pusa karışır. Ekran düğmeleri her iki görünümde de tam çözünürlükte kalır.

## Karaçam Ormanı ve Boztepe Dağları

Çam Vadisi’nde, yeşil tabelanın olduğu kavşaktan ana yoldan batıya, toprak orman yoluna sap. Yol sık çam ve yapraklı ağaçların arasından Boztepe Dağları’na tırmanır ve kereste kampında biter. Yolun iki yanındaki dağlar yükselir, yüksek tepelerde yazın da kar kalır. Bölgenin güneyini ve batısını sırtlar kapatır.

Yol kenarındaki fidanlar ve turuncu bantlı işaret direkleri çarpınca devrilir. Odun yığınları sert darbede dağılır. Yola bakan yamaçtaki ahşap yangın gözetleme kulesi birkaç sert darbeden sonra yıkılır. Kampta bir kulübe, bir hızar sundurması ve odun yığınları vardır. Devrik kütükler ve büyük kayalar arabayı durdurur. **Aracı toparla** her şeyi eski haline getirir.

## Karda sürüş

**Karda Sürüş** ile Akçam Geçidi’ne doğrudan gidebilirsin. Hikâyedeki konumun korunur. Yolun sıkışmış karında hızlanmak açıklıktaki derin kara göre daha kolaydır. Gaz verirken dönüşe gir, kısa süre el frenine dokun ve arka aks kayarken ters yöne kısa bir düzeltme yap.

Ön ve arka aksın yanal kayması, gazla patinaj, fren yükü ve zemin tutuşu ayrı hesaplanır. Kum, toprak, çakıl, parke ve çim zeminleri farklı tutuş, yuvarlanma direnci ve çekiş verir. Beş vitesli otomatik şanzıman binek araç gibi uzun viteslidir: sert hızlanmada yaklaşık 5200 devirde, sabit seyirde 3300 devirde vites büyütür; düz yolda son hızda motor 4000 devir civarındadır. Virajda ve kayarken vites tutulur. Panelde vites ve devir çubuğu görünür. Kum tepelerinin sırtlarında hızlı giden araba kısa süre havalanır; havadayken tutuş, iz ve toz kesilir, inişte süspansiyon çöker. Kumsal hattı düz kalır. Çarpışmada gövde, köşeleri hafif yuvarlatılmış bir dikdörtgendir; köşeden sürtünme arabayı döndürür. Dijital kontroller için dönüş desteği bulunur. Kar sıkışması 12,5 cm aralıklı hücrelere işlenir. Derinlik, teker direncini, süspansiyonu ve savrulan kar miktarını etkiler. Oluklar zeminde gölgelendirmeyle çizilir. Yakındaki 9 alan ekrana aktarılır, son 40 alan bellekte kalır. Yeniden başlatma veya ana menüye dönüş izleri temizler.

## Saha kayıtları

Aşağıdaki Freesound kayıtları [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) ile paylaşılmıştır. Dağıtılan Ogg Vorbis dosyaları yüksek kaliteli önizlemelerden dönüştürüldü. Rüzgâr kaydının ses düzeyi ve döngü uçları düzenlendi.

- [Rmutt – oceanwaves-1.wav](https://freesound.org/people/Rmutt/sounds/145213/)
- [Lydmakeren – Seagulls_short.wav](https://freesound.org/people/Lydmakeren/sounds/510917/)
- [se2001 – ES Seagulls from Window 01.wav](https://freesound.org/people/se2001/sounds/510204/)
- [kyles – forest light wind through bare trees winter](https://freesound.org/people/kyles/sounds/637566/)
- [modusmogulus – Wooden Structure Breaking](https://freesound.org/people/modusmogulus/sounds/794523/)

### Motor, lastik ve gece kayıtları

Aşağıdaki Freesound kayıtları [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) ile paylaşılmıştır. Yüksek kaliteli önizlemelerden kesitler alındı, döngü uçları çapraz geçişle birleştirildi, ses düzeyleri eşitlendi ve Ogg Vorbis olarak paketlendi. Motor sesi sakin bir binek araç sesidir: uzun bir rölanti döngüsü ve uzun bir sürüş döngüsü devre göre yumuşak perdelenip karıştırılır, gaz açıldıkça alçak geçiren süzgeç açılır.

- [AndrewAlexander – car_idle_loop.wav](https://freesound.org/people/AndrewAlexander/sounds/369053/) rölanti döngüsü (`engine_idle`)
- [Dmitry_mansurev64 – Sedan engine loop](https://freesound.org/people/Dmitry_mansurev64/sounds/748027/) sürüş döngüsü (`engine_drive`)
- [OBXJohn – Tires on Gravel Road 2](https://freesound.org/people/OBXJohn/sounds/251662/) zemine göre perdelenen lastik yuvarlanması (`tyre_gravel`)
- [audible-edge – Chrysler LHS tire squeal 04](https://freesound.org/people/audible-edge/sounds/71739/) parkede kayma ciyaklaması (`tyre_squeal`)
- [sengjinn – AMBIENCE NIGHT FIELD CRICKET 01](https://freesound.org/people/sengjinn/sounds/175020/) gece cırcır böcekleri (`night_crickets`)

### Darbe ve çatışma kayıtları

Aşağıdaki CC0 seslerin bölümleri seçildi, ses seviyeleri düzenlendi ve Ogg Vorbis olarak paketlendi. Araç sesi için darbe açısına, şiddetine ve malzemeye göre farklı kayıtlar çalınır. Cam kırılması onarıma kadar yalnızca bir defa tetiklenir.

- [monotraum – car door close.wav](https://freesound.org/people/monotraum/sounds/208695/) her darbedeki tok kaporta sesi (`panel`)
- [craigsmith – S37-14 Two cars crash foley](https://freesound.org/people/craigsmith/sounds/675466/) orta darbede ezilme (`dent`)
- [PauliusI – Car Crash_EXT.wav](https://freesound.org/people/PauliusI/sounds/346299/) gerçek bir Peugeot 406 ile Ford KA çarpışması, sert darbede (`buckling`)
- [craigsmith – S36-09](https://freesound.org/people/craigsmith/sounds/675475/) sürtünme (`grind`)
- [magnuswaker – Car Crash (with Glass)](https://freesound.org/people/magnuswaker/sounds/592388/) ve [squareal – Car Crash](https://freesound.org/people/squareal/sounds/237375/) ağır çarpma ve cam
- [The Free Firearm Sound Library](https://opengameart.org/content/the-free-firearm-sound-library) kayıtları Ben Jaszczak, Brian Nelson, Kevin Heras ve Matthew Nanney. [Kaynak kesit listesi](https://github.com/yegors/hard-lines/blob/main/public/audio/README.md) içindeki PPQ ve M45 yakın sesleri, açık hava yankılarıyla eşleştirildi.
- [Joseph Sardin / BigSoundBank – Footsteps](https://bigsoundbank.com/footsteps-shoe-on-concrete-s0514.html) aynı listedeki ilk iki adım kesiti.

## Kontroller

| Hareket | iPhone | Bilgisayar |
| --- | --- | --- |
| Gaz | GAZ düğmesine basılı tut | W veya yukarı ok |
| Direksiyon | Sol ve sağ oklar | A ve D veya oklar |
| Boşa al | Parmağı kaldır | Gazı bırak |
| El freni | EL FRENİ | Boşluk |
| Geri | FREN düğmesine basılı tut | S veya aşağı ok |
| Arabadan in | İN (araba dururken) | E |
| Yürü | Sol yarıda sürükle | WASD veya oklar |
| Arabaya bin | BİN | E veya Enter |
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

### GitHub Actions

`.github/workflows/ios-testflight.yml` Codemagic olmadan GitHub'ın Mac makinesinde derler ve TestFlight'a yükler. Depo ayarlarındaki **Secrets and variables → Actions** bölümüne üç gizli değer girilmeli: `APP_STORE_CONNECT_ISSUER_ID`, `APP_STORE_CONNECT_KEY_IDENTIFIER` ve `.p8` dosyasının içeriğiyle `APP_STORE_CONNECT_PRIVATE_KEY`. Anahtarın App Store Connect'te **Admin** rolü olmalı, çünkü imza Apple'ın bulut dağıtım sertifikasıyla yapılır. **Actions → iOS TestFlight → Run workflow** ile TestFlight'taki son sürümden büyük bir derleme numarası verip başlat. Derleme bitince iç test grubuna eklenir.

### Codemagic

Kıyı Drift için App Store Connect kaydı 6849995745 ve Bundle ID `com.aticfps.kiyidrift`. Apple uygulama kaydı [TestFlight](https://appstoreconnect.apple.com/apps/6849995745/testflight) üzerinden kontrol edilebilir.

- **Kiyi Drift TestFlight** iş akışını elle başlat. Depoya her gönderim otomatik yükleme yapmaz. İmzalama için Codemagic ekibindeki `skorlab` App Store Connect bağlantısı, `last_human_distribution` dağıtım sertifikası ve yalnızca Kıyı Drift'e ait `kiyi_drift_app_store` profili kullanılır. Gizli anahtarlar depoya konmaz.
- Testler başarılı olursa Xcode arşivi ve imzalı IPA üretilir. Uygulama kimliği ve dağıtım imzası doğrulandıktan sonra Codemagic bu paketi Apple’a yükler. Yapı yalnızca dahili test içindir. Harici beta incelemesi ve App Store yayını kapalıdır.
- **Kiyi Drift iPhone build check** ayrı bir imzasız derleme kontrolüdür ve yükleme yapmaz.
- İki derleme akışı Xcode 27 ile çalışır. İlk adım iOS SDK sürümü 27’nin altındaysa derlemeyi durdurur. Apple Nisan 2027’den itibaren yüklemelerde iOS 27 SDK istiyor.
- **Kiyi Drift TestFlight status** aynı App Store Connect bağlantısıyla bir derlemenin işlenmesini bekler, durumunu yazar ve derlemeyi dahili `Kıyı Drift Dahili` grubuna ekler. `TF_BUILD` ile derleme numarası seçilebilir, boşsa en son yüklenen derleme kullanılır. Harici incelemeye göndermez ve şifreleme beyanını değiştirmez.

## Test ve kapsam

```bash
godot --headless --path . --import
godot --headless --path . --script res://tests/check.gd
godot --path . -- demo
```

Son komut yaklaşık 14 saniyelik otomatik sürüşü açar. Normal açılışta sürücü oyuncudur. Demo aynı hareket modelini önceden ayarlanmış gaz ve direksiyon girdileriyle kullanır. Demoda arayüz gizlenir. Cihazdaki kare hızı henüz ölçülmedi.

- `drive/panels.gd` darbe konumu ve hızın normal bileşeniyle kaportayı büker. Ön darbe motoru, yanal darbe rot ayarını etkiler. Darbe hangi köşeye geldiyse o köşenin süspansiyonu eğilir: eğik ön aks daha az döner ve tutar, eğik arka aks kuyruğu gevşetir. Hasarlı motor gaz altında tekler, son hızı düşer, kaputtan duman çıkar ve sesi titrer. Sert inişler süspansiyonu her köşede biraz eğer. Yeniden başlatmak aracı onarır.
- `drive/handling.gd` saniyede 120 sabit adımla yatay hız, yanal tutuş, kayma, fren, eğim ve çarpışmayı hesaplar. Motor ve lastik değerleri görüntüye göre yaklaşık ayarlandı. Tekerlek yükseklikleri ve gövde eğimi araziyi takip eder. Gövde yüksekliği yerçekimiyle hesaplanır, sırtlarda araba havalanabilir. Takla fiziği yok.
- `drive/engine_audio.gd` motor döngülerini devir ve gaza, lastik sesini zemin türü, kayma ve kara göre karıştırır. Havadayken lastik sesi kesilir. Gece cırcır böcekleri duyulur.
- `world/land.gd` ile `world/scenery.gd` kıyı, kum tepeleri, kayalar ve kulübeyi üretir. Derin suya doğru yaklaşık 2,5 metrelik sınır ve düşük hızda kıyıya dönüş yardımı bulunur. Haritanın dış kenarlarında sürüş sınırı vardır.
- `world/flora.gd` çam, yapraklı ağaç ve kaya modellerini düz yüzlü olarak üretir. Kar örtüsü, sonbahar rengi, kışın yaprağını döken ağaçlar ve kayalardaki yosun `world/objects.gdshader` içinde mevsime ve yüzeyin yukarı bakışına göre hesaplanır. Kış vadiye indiğinde ağaçlar da karlanır.
- Yağan kar `drive/touch.gd` içinde ekrana düz taneler olarak çizilir. Taneler üç derinlikte düşer, rüzgârla salınır ve kamera kayınca dünyada yerinde kalır. Piksel görünümünde piksel ızgarasına oturur, gece sönükleşir.
- `world/weather.gd` kar fırtınalarını yönetir. Fırtınalar birkaç dakikada bir gelip geçer. Yağan kar biriktikçe kar çizgisi vadiye iner, yazın Çam Vadisi bile beyazlaşır. Teker izleri dolar, park halindeki arabanın tavanı ve kaputu kar tutar, araba hızlanınca kar savrulur. Fırtına dinince taze kar erir, kışın daha yavaş. Biriken kar tutuşu ve izleri fizikte de değiştirir.
- `drive/cloud.gd` ön ve arka teker izleri ile iki ayrı toz kaynağını yönetir. Bellek kullanımı için eski izler sırayla silinir. Kum yüzeyi kalıcı olarak oyulmaz.
- `tests/check.gd` 90 kontrol içerir. Linux üzerinde Godot ile çalıştırıldı. Dokunma olayları yazılımla üretildi. Bu testler gerçek iPhone performansını ölçmez.

## Performans

- Piksel görünümü açıkken 3D sahne tam olarak filtrenin satır sayısında çizilir; her çizim pikseli bir palet pikselidir. iPhone XS Max’te bu ekran yüksekliğinin yaklaşık dörtte biridir. Arayüz tam çözünürlükte kalır. Bu görünümde MSAA kapanır ve deniz parıltısı eşiği düşük çözünürlüğe göre ayarlanır. Piksel görünümü kapalıyken sahne tam çözünürlükte, 2x MSAA ile çizilir.
- Kaporta ezikleri `drive/car.gdshader` içinde hesaplanır. Bir darbe yalnızca ezik listesini günceller, araç modeli yeniden kurulmaz.
- Ev duvarı hasarı `world/house.gdshader` içinde hesaplanır. Hasarsız evler ortak bir malzeme kullanır, böylece shader açılışta derlenir. Bir darbe yalnızca o evin iz listesini günceller.
- Pusudaki görüş hattı 25 cm aralıklı örneklemeyi korur. Hattın yakınından geçmeyen engeller örneklemeden önce elenir.
- Lastik izlerinin her parçası tek çizim çağrısıdır. Açık iz karede en fazla bir kez kurulur. Toz ve kar parçacıkları tek arabellekle güncellenir. En fazla 352 toz bulutu tutulur.
- Ot öbekleri, küçük taşlar ve yol kenarı süsleri gölge düşürmez. Kamera 20 m’den başlar ve gölge alanı 76 m’de biter.
- Işık ve mevsim değerleri fizik adımında ilerler. Shader değerleri her çizilen karede bir kez gönderilir.

## Bağlantılar

[Godot 4.8 ve şablonlar](https://godotengine.org/download/archive/4.8-stable/) · [iOS dışa aktarma](https://docs.godotengine.org/en/4.8/tutorials/export/exporting_for_ios.html) · [Godot lisansı](https://godotengine.org/license/)
