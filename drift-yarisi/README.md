# APEX: Sideways

Açık dünya oyunu Kıyı Drift'in yarış sürümü. Bu klasör kendi başına bir Godot 4.8 projesidir: `project.godot` dosyasını Godot'ta aç ve çalıştır. Üst klasördeki oyunun hiçbir dosyasını kullanmaz ve değiştirmez. Godot, içinde `project.godot` olan alt klasörü atladığı için o oyunun derlemesine de girmez.

## Ne var

- **100 pist:** Ashford Kıyısı, Holloway Ormanı (toprak), Blackmoor Limanı, Ravenhill Geçidi (kar), Thornwick Dağı, Westbridge Merkezi (şehir), Crosswind Drift Parkı, Irongate Fabrikası, Larkmoor Havaalanı, Northgate Otoparkı (çatı katı), Dustwater Çölü, Midland Otoyolu, Kingsway Kavşağı, Fernholt Korusu, Hollowfell İnişi, Saltmere Feneri, Twin Hollow Sekizi, Greysand Tersanesi, Redwater Kanyonu, Coldharbour Rafinerisi, Frostholm Kayak Merkezi, Skyline Çatısı, Hawkmoor Uçak Mezarlığı, Highmoor Düğümü. Altısında yol kendi üstünden köprüyle geçer; üçü tek yönlü, başı ve sonu ayrı, Oldgate Çarşısı (surlu eski kent, Arnavut kaldırımı), Mirewood Bataklığı, Merrydown Lunaparkı, Gullwick Balıkçı Limanı, Brackwater Barajı, Moonrise Sineması (arabalı sinema), Coralhaven Adası (tropik), Blackthorn Taş Ocağı, Amberdune Harabeleri, Wintermere Köyü (kar), Starfall Fırlatma Üssü, Longspan Köprüsü (asma köprü, tek yön), Kagemori Tapınağı (kırmızı kapılar, kirazlar), Solvara (beyaz evli ada), Highcrane Şantiyesi, Timberfall Bıçkıhanesi (toprak), Ironbowl Stadyumu (gece), Pearlgate Marinası, Sparrowfield Garı (karlı), Falconridge Hava Üssü, Redline Buluşması (gece), Goldhollow Kasabası (toprak), Icefall Kutup İstasyonu (kar), Windermoor Ovası (lale tarlaları), Drakenfell Kalesi, Palmera Plajı, Lumengate Neon Semti (gece), Verdania Cangılı (toprak), Briarcrest Otodromu, Kingsquay Eski Rıhtımı (yelkenliler), Emberforge Çelik Fabrikası (üst geçit), Cloudmere Balon Şenliği (toprak), Volterra Şarj Parkı, Zahara Vahası, Frostlight Buz Şehri (kar), Cinderpeak Otoyolu (yanardağ, tek yön), Edelmoor Yaylası (alp köyü), Ravnsund Fiyordu, Lanternfall Fener Şenliği (gece), Glowmere Mantar Ormanı (toprak, gece), Playworth Oyuncak Parkı, Deepwatch Denizaltı Üssü, Gearford Otomobil Fabrikası, Zephyrhall Zeplin Limanı, Oceancrest Gemisi (yolcu gemisinin güvertesi), Bonewind Fosil Vadisi (toprak), Hollywick Kış Pazarı (kar), Halcyon Gece Otoyolu (tek yön), Starpeak Gözlemevi (kar), Amberwater Kanalları, Gemhollow Kristal Madeni (toprak), Coralspire Okyanus Parkı, Brickhaven Yüksek Tren, Hexwood Balkabağı Çiftliği (toprak), Mudhammer Canavar Arenası (toprak, gece), Willowbend Nehir İskelesi, Sugarloft Şeker Fabrikası, Sunstrip Yol Lokantası, Steamholt Kaplıcaları (kar, gece), Stormrig Petrol Platformu (açık deniz), Jadeterrace Çay Terasları, Wavecrest Sörf Kasabası, Elderwood Ağaç Evleri (toprak), Highscore Atari Salonu (gece), Skyrest Kaya Manastırları, Beaconhead Fenerleri, Whitespire Havaray Şehri, Bloomwood Dev Bahçesi (toprak), Grindhaven Kaykay Parkı, Redsail Yüzen Pazarı, Brassgear Saat Fabrikası, Aresfield Kızıl Üs (toprak), Snowcrest Kış Oyunları (kar), Masquerade Karnavalı (gece), Silverlot Film Stüdyosu, Grandfinale Zafer Yolu (gece, tek yön)
- **3 kip:** Yarış (piste göre 2-3 tur, 3 rakip), Drift Puanı (aynı tur, zincir ve katsayı, 3 yıldız), Serbest
- **Birlikte oyna:** aynı Wi-Fi'da 4 kişiye kadar, sunucusuz. Biri oda kurar, ötekiler listeden katılır. Yarış, ortak drift puanı ve serbest; boş yerlere isteğe bağlı bot gelir. Odada para ve tur rekoru kazanılır, yıldız kazanılmaz; açılmamış pist odada sürülür ama rekoru yazılmaz.
- **Garaj:** 100 araba, sınıfa göre süzülen ve fiyat, hız ya da drifte göre sıralanan galeri, almadan deneme sürüşü. Garaj odasında araba parmakla döner, iki parmakla yaklaşılır; farı yakılır, motoruna gaz verilir, fabrika hâliyle yan yana bakılır
- **Parçalar:** 23 yuva (çamurluk, kanat, jant, lastik, turbo, egzoz, zırh...), altı bedava ayar (yükseklik, kamber, açı, diferansiyel, el freni, fren dengesi), 16 hazır renk ve serbest ton, altı yüzey, çıkartma, kapı numarası, plaka. Yarış, drift ve arena puanı ayrı; sınıflar D–X. Araba başına beş profil
- **Açılma:** ilk dört pist açık, ötekiler yıldızla; arabalar parayla
- **Hava:** 16 hava (açık, bulutlu, sis, sıcak dalgası, toz fırtınası, hafif yağmur, yağmur, yarışta başlayan yağmur, kuruyan yol, sağanak, fırtına, dolu, ayaz, buzlu yol, kar, tipi), 5 saat, 4 mevsim. Pist seçimindeki HAVA düğmesinden: piste özel (varsayılan), rastgele ya da elle. Kuru, ıslak, buzlu ve karlı yolun rekorları ayrıdır.
- **Piksel görünüm:** asıl oyundaki 80 renkli piksel resim. Hep açıktır.
- **Kamera:** klasik (yukarıdan, çapraz), yakın, takip (arkadan; gökyüzü ve uzak ufuk görünür) ve tepeden. Sürerken kamera düğmesiyle, Ayarlar'dan ya da duraklatma ekranından değişir.
- **Sürüş ekranı (Piksel Kadran):** Sade, Standart ve Ayrıntılı. Ayarlar > Ekran düzeni'nde her düğme ve gösterge sürüklenir, büyür, küçülür; sürüş düğmeleri ve duraklat dışındakiler gizlenir; levhaların koyuluğu değişir.

Drift turboyu doldurur. Drift bitince 1,5 saniye içinde yenisine başlarsan zincir sürer. Her tur sonunda zincir kasaya girer. Sert çarpma zinciri koparır, yarısı gider. Yönü değiştirerek driftten drifte geçmek katsayıyı 0,25 artırır.

**Drift nasıl sürülür:** araba normalde yola yapışıktır, tam direksiyonda bile savrulmaz. Kaymayı yalnız el freni başlatır: virajda yöne basarken el frenine dokun. Yön basılıyken arka birden kopmaz, bir saniye içinde yavaş yavaş açılır; araba orta bir açıda (yaklaşık 30°) kayar, bırakınca bir saniyeden kısa sürede yumuşakça toplanır. Ters kırmak daha çabuk toplar; öbür yana geçmek için yeniden el freni gerekir.

## Kumandalar

| | Telefon | Klavye |
|---|---|---|
| Direksiyon | oklar | A D / ← → |
| Gaz | GAZ | W / ↑ |
| Fren, geri | FREN | S / ↓ |
| El freni | EL FRENİ | Boşluk |
| Turbo | TURBO (gazı da basar) | Shift / E |
| Kamera | duraklatın altındaki düğme | |
| Yola dön | sıkışınca çıkan düğme | R |
| Duraklat | sağ üst | Esc / P |

## Asıl oyundan gelenler

Arabaların gövdeleri, süspansiyon, vites, ezilme, far ve stoplar, motor sesleri, toz ve kar, kar izleri, bitkiler, zemin ve piksel görüntü oradan kopyalandı. Yarış için değişenler:

- `drive/handling.gd`: açısı direksiyonla tutulan drift, turbo, pist duvarı. Hasar daha hafif, son hız daha yüksek.
- `drive/trail.gd`: asfaltta lastik izi
- `world/land.gd`: açık dünya yerine tek pist

## Nerede ne var

- `game.gd`: kipler, kamera, ışık, akış
- `race/net.gd`: aynı Wi-Fi'da oda. ENet kapı 47811, oda arama UDP 47812 (kendi /24 ağını tek tek sorar; yayın paketi iPhone'da ayrı izin ister). Her telefon kendi arabasını hesaplar ve saniyede 30 kez yerini yollar; kuran pisti, havayı, botları, ortak saati ve sonucu yönetir. Gelen her veri denetlenir. Pist ya da araba listesi farklı olan sürümler birbirine giremez.
- `race/far.gd`: başka telefondaki arabanın aradaki karelerde yumuşatılmış yeri.
- `race/sky.gd`: pistin havası. `plan()` aynı tohumdan her cihazda aynı tarifi, `begin()` aynı tariften aynı havayı verir; `state()` ve `take()` çok oyunculuda eşitlemek içindir. Altındaki `world/climate.gd`, `weather.gd`, `lightning.gd`, `bolt.gd` ve `skysound.gd` asıl oyundandır.
- `race/day.gd`: güneş, gölge, sis perdesi, yıldırım, malzemelere giden mevsim, su ve kar
- `ui/fall.gd`: yağmur, kar, dolu, toz çizimi
- `race/tracks.gd` (1–12), `race/tracks_b.gd` (13–24), `race/tracks_c.gd` (25–36), `race/tracks_d.gd` (37–48), `race/tracks_e.gd` (49–60), `race/tracks_f.gd` (61–74), `race/tracks_g.gd` (75–88), `race/tracks_h.gd` (89–100): pistlerin köşeleri, ödülleri, yıldız sınırları, rakip düzeyi
- `race/track.gd`: pistin geometrisi
- `race/circuit.gd`: pistin görünen hali; `race/sites/` her çevrenin kendi yapıları, `world/kit.gd` ortak parçalar
- `race/brain.gd`: rakip sürücü
- `race/racer.gd`: pistteki bir araba, arabaların birbirine çarpması
- `race/score.gd`: drift puanı
- `race/shop.gd`: fiyatlar, renkler, üç puan ve sınıflar
- `cars/kit.gd`: parça yuvaları. Bir kurulum `araba#kod` biçiminde tek yazıdır: kayıtta, ağda ve çizimde aynısı kullanılır. Yeni parça buraya bir satır, `cars/smith.gd` içine çizimi olarak eklenir
- `race/garage.gd`: garajın bakışı ve emirleri, `race/room.gd` odası, `ui/workshop.gd` ekranları
- `race/view.gd`: dört kamera ve takip kamerasının ufku; `race/sky.gdshader` gökyüzü, `race/drops.gd` takipte yağış
- `race/survey.gd`: deneme sürümünün ölçüm turu
- `ui/hud.gd`: menüler; `ui/dial.gd`: sürüş ekranı; `ui/layout.gd`: ekran düzeni sayfası

## Sağlama

```
godot --headless --path . --import
godot --headless --path . --script tests/check.gd
godot --headless --path . --script tests/race.gd -- 0 race .6
godot --headless --path . --script tests/weather.gd
godot --headless --path . --script tests/skin.gd -- 1/3
godot --headless --path . --script tests/parts.gd -- 1/12
godot --headless --path . --script tests/tune.gd -- coupe
godot --headless --path . --script tests/garage.gd -- 1/8
```

`check.gd` pistleri, puanı, kaydı ve menüden bitişe kadar dokunuşla akışı dener. `race.gd` bir yarışı bir sürücüyle baştan sona koşar. `tests/shot.gd` ekran görüntüsü alır. `weather.gd` havanın iki cihazda aynı olduğunu, pistlerin iklimini ve tutuşu dener; `race.gd` sonuna `sky=storm` gibi bir hava alır. `tracks.gd` yolun üstünde bir şey kalmadığını ve kameranın önünün kapanmadığını, `tour.gd` bir pistin bir turdan karelerini tek görüntüde verir. `still.gd` pist boyunca duran arabanın kaymadığını ve havada kalmadığını, `menu.gd` ana menünün arkasındaki geçişleri, `steer.gd` direksiyon bırakılınca arabanın toparlanmasını ölçer. `eye.gd` takip kamerasının sıçramadığını, arabayı kadrajda tuttuğunu ve yapıların içine girmediğini, `survey.gd` ölçüm turunu dener.

`python3 tests/net.py <godot> <race|drift|free> <konuk> [gecikme ms] [kayıp %]` birkaç oyunu aynı bilgisayarda birbirine bağlar, araya gecikme ve kayıp koyar; dizilişi, başlama anını, havayı, sonucu ve arabaların ötekilerde göründüğü yeri karşılaştırır. Sonuna `kop=14` konuğu, `kur_kop=14` kuranı yarış ortasında çıkarır, `ani=1` bunu haber vermeden yapar.

## iOS

Uygulama kimliği `com.aticfps.apexsideways`, açık dünya oyununkinden ayrıdır; telefonda yan yana dururlar. Derleme `.github/workflows/drift-yarisi-ios.yml` ile GitHub'ın Mac'inde yapılır. `ci/gonder.txt` dosyasına yazılan istek gönderilince başlar:

- `dene` derler ve denetler, hiçbir yere göndermez.
- `kimlik` uygulama kimliğini Apple hesabına kaydeder.
- `ekle 1` yüklenmiş derlemeyi iç test grubuna bağlar.
- `gonder 2 deneme` aynı işi yapar, ama ayarlara "Her şey açık" düğmesini koyar. **Bu derleme App Store'a verilmez;** mağaza için sonunda `deneme` olmayan bir derleme gönderilir.
- `gonder 2` 2 numaralı derlemeyi TestFlight'a gönderir. Her gönderim için oyuncunun ayrı onayı gerekir; numara her seferinde artar.

App Store Connect'teki uygulama kaydını yalnız oyuncu açabilir. İç test grubunun adı `APEX Dahili`; yoksa ilk gönderimde kurulur. İmza ve yükleme ortak `ci/` betikleriyle yapılır.

## Tarayıcı sürümü

`python3 web/yap.py <godot>` oyunu `build/web` içine tek iş parçacıklı bir web sayfası olarak kurar (Godot 4.8 dışa aktarma şablonları gerekir). Sayfa `web/index.html`; telefon dik tutulursa sahneyi ve dokunuşu çeyrek tur çevirir. Telefonda hızlı deneme içindir, asıl hedef iOS uygulamasıdır.

## Sesler

Müzik asıl oyunun müziğidir. Kayıtlar Freesound'dan, [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/); işlenişleri asıl README'de anlatılır.

- [AndrewAlexander – car_idle_loop.wav](https://freesound.org/people/AndrewAlexander/sounds/369053/) rölanti döngüsü (`engine_idle`)
- [Dmitry_mansurev64 – Sedan engine loop](https://freesound.org/people/Dmitry_mansurev64/sounds/748027/) sürüş döngüsü (`engine_drive`)
- [OBXJohn – Tires on Gravel Road 2](https://freesound.org/people/OBXJohn/sounds/251662/) zemine göre perdelenen lastik yuvarlanması (`tyre_gravel`)
- [audible-edge – Chrysler LHS tire squeal 04](https://freesound.org/people/audible-edge/sounds/71739/) parkede kayma ciyaklaması (`tyre_squeal`)
- [Therancher01 – Crown Victoria Startup and idle](https://freesound.org/people/Therancher01/sounds/610774/) kamyonet rölantisi (`pickup_idle`)
- [deleted_user_1995570 – Jeep-CJ5-1965-final](https://freesound.org/people/deleted_user_1995570/sounds/234902/) kamyonet sürüş döngüsü (`pickup_drive`)
- [C-V – Diesel idle 1](https://freesound.org/people/C-V/sounds/565598/) minibüs rölantisi (`van_idle`)
- [Evilmikie – vw diesel engine](https://freesound.org/people/Evilmikie/sounds/448217/) minibüs sürüş döngüsü (`van_drive`)
- [craigsmith – Car gear shift lever](https://freesound.org/people/craigsmith/sounds/675264/) vites (`gear0`–`gear2`)
- [MPierluissi – VEHCar_NISSAN SENTRA-TURNING SIGNAL](https://freesound.org/people/MPierluissi/sounds/446322/) sinyal rölesi ve kolu (`relay_tick`, `relay_tock`, `stalk`)
- [craigsmith – Car with Squeaky Brakes](https://freesound.org/people/craigsmith/sounds/481702/) fren gıcırtısı (`brake_squeak`)
- [greatsoundstube – handbrake on](https://freesound.org/people/greatsoundstube/sounds/629323/) el freni (`handbrake`)
- [soundman9826 – car stop muffler 2](https://freesound.org/people/soundman9826/sounds/410142/) kontak kapanması (`engine_off`)
- [robotjay – Small Waves Lapping on Lake Ontario](https://freesound.org/people/robotjay/sounds/518467/) göl kıyısı (`amb_lap`)
- [monotraum – car door close.wav](https://freesound.org/people/monotraum/sounds/208695/) her darbedeki tok kaporta sesi (`panel`)
- [craigsmith – S37-14 Two cars crash foley](https://freesound.org/people/craigsmith/sounds/675466/) orta darbede ezilme (`dent`)
- [PauliusI – Car Crash_EXT.wav](https://freesound.org/people/PauliusI/sounds/346299/) gerçek bir Peugeot 406 ile Ford KA çarpışması, sert darbede (`buckling`)
- [craigsmith – S36-09](https://freesound.org/people/craigsmith/sounds/675475/) sürtünme (`grind`)
- [magnuswaker – Car Crash (with Glass)](https://freesound.org/people/magnuswaker/sounds/592388/) ve [squareal – Car Crash](https://freesound.org/people/squareal/sounds/237375/) ağır çarpma ve cam
- [jpnien – Wind strong JPN.wav](https://freesound.org/people/jpnien/sounds/97397/) (`wind_storm`)
- [silencyo – Wind Mistral_Strong_pine trees.aif](https://freesound.org/people/silencyo/sounds/81797/) (`wind_trees`)
- [YannSauvin – Strong wind in courtyard](https://freesound.org/people/YannSauvin/sounds/377153/) (`wind_town`)

Geri sayım, tık ve kazanç sesleri kodda hesaplanır (`ui/tones.gd`).

Tüm hakları saklıdır; ayrıntı üst klasördeki `LICENSE` dosyasında.

Yapılacaklar ve aşamalar: `PLAN.md`.

## Arabalar

`cars/list.gd` katalogdur: her arabanın gövde ölçüleri, parçaları, ağırlığı, gücü, vitesleri ve huyu
orada yazar. `cars/smith.gd` gövdeyi bu ölçülerden kurar, `cars/engines.gd` motor ailelerini tutar,
`cars/motor.py` motor seslerini hesaplayıp `art/motor_*.ogg` olarak yazar (kayıt kullanılmaz).
Markalar ve adlar uydurmadır; gerçek amblem, ad ve desen kullanılmaz.

- `tests/skin.gd -- [k/n]`: yolun derisi; aynı virajda kuru, ıslak, karlı ve buzlu fren, lastiklerin yeri, her pistte haritanın aynılığı ve birikintiler arasındaki geçit, değişen hava.
- `tests/shapes.gd`: üçgen bütçesi, lambalar, tekerleklerin yeri, siluetlerin birbirinden farkı.
- `tests/roster.gd -- 0/3`: hızlanma, drift açısı, toplama ve dört pistte tur süresi (üçe bölünmüş).
- `tests/thumbs.gd -- [id ...]`: galerideki küçük resimleri (`art/cars/`) yeniden alır; `check.gd` eskiyeni söyler.
- 14–28 `cars/list_b.gd`, 29–43 `cars/list_c.gd`, 44–58 `cars/list_d.gd`, 59–72 `cars/list_e.gd`, 73–86 `cars/list_f.gd`, 87–100 `cars/list_g.gd` dosyasında. `voice` aynı motor ailesini kullanan iki arabanın egzozunu ayırır; `check.gd` iki arabanın sesinin aynı kalmadığını denetler.
- Yeni motor ailesi: `cars/motor.py`, `cars/engines.gd` ve `drive/engine_audio.gd` içine eklenir; `python3 cars/motor.py art <aile>` sesini üretir.
- `tests/long.gd -- [k/n]`: uzun oturum; tek açılışta pistten piste geçer, başa dönünce bellek ve düğüm sayısı aynı kalmalı.
- `tests/cars.gd -- <png> <açılar> [pixel] [id ...]`: arabaların görüntüleri.
