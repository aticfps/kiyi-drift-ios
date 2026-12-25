# APEX: Sideways — çalışma planı (24 Aralık 2026)

Oyuncunun isteği: 100 farklı otomobil, 100 farklı pist, The Silence'ın hava sistemi. Mevcut oyun
korunur, izometrik piksel görünüm değişmez, hedef telefonda sabit 60 FPS. Kalite sayıdan önce gelir.

Kurallar: açık dünya oyununun (deponun kökü) hiçbir dosyası değişmez. `main` ve TestFlight için her
seferinde oyuncunun ayrı onayı gerekir; oyuncu "gönder" demeden derleme gönderilmez.

## İncelemede bulunanlar

- **The Silence ayrı bir depo değil, bu deponun kökündeki açık dünya oyunu.** Hava sistemi doğrudan okunabilir.
- **Gölgelendiriciler neredeyse aynı.** `coast`, `objects`, `shade`, `car`, `light`, `snow` iki oyunda bire bir;
  ıslaklık, yağmur, şimşek ve mevsim girişleri zemin gölgelendiricisinde zaten var. APEX'in kendi
  `road.gdshader` dosyasında ıslaklık, kırağı ve buz yok, eklenecek.
- **Hava takvimi (`world/climate.gd`) zaman ve tohumdan hesaplanır, canlı zar atmaz.** Aynı tohum ve saat her
  cihazda aynı havayı verir. Anlık hava (`world/weather.gd`) adım adım birikir (ıslaklık, sis, buz), bunun
  çok oyunculuda ev sahibinden ara ara eşitlenmesi gerekir.
- **Arabalar kodla çiziliyor.** Üç gövde var, biri 11-16 bin üçgen. 100 model dosya boyutunu az büyütür.
- **Motor eğrisi, vites oranları ve çekiş bütün arabalarda aynı.** Yalnız dört çarpan değişiyor (çekiş, son hız,
  tutuş, puan). 100 araba gerçekten farklı sürülsün diye bunlar araca ait olmalı.
- **Ses:** üç motor kaydı var. Uygulamada yer tutacak asıl şey yeni sesler.
- **Pistler kodla kuruluyor,** bellekte yalnız seçili pist durur. Kurulum bilgisayarda 0,3-0,7 sn, bellek 76-130 MB
  (telefon ölçümü değil). 100 pist belleği büyütmez.
- **Pist çekirdeğinin sınırları:** genişlik değişebilir, kayalık ve basamaklı yamaç kurulabilir (3. aşama). Yol kendi
  üstünden köprüyle geçebilir (`flyover`), başı ve sonu ayrı olabilir (`sprint`); ikisi 6. aşamada yapıldı.
- **Çok oyunculu mod yok.** Ne APEX'te ne The Silence'ta ağ kodu var. Baştan yapılacak bir özellik.
- **Menüler 100 içeriğe hazır** (4. aşama): süzgeçli, parmakla kayan pist ve araba listeleri.

## Aşamalar

| # | İş | Bitti sayılması için |
|---|---|---|
| 1 | Hava sistemi (**yapıldı**, telefonda onay bekliyor) | aşağıdaki hava ölçütleri, telefonda onay |
| 2 | Araç altyapısı ve ilk 10 yeni araba (**onaylandı**) | oyuncunun kalite onayı |
| 3 | Pist altyapısı ve ilk 8 yeni pist (**onaylandı**) | oyuncunun kalite onayı |
| 4 | Garaj, pist seçimi, açılma ve fiyat düzeni (**onaylandı**) | 100 içerikle rahat gezinme |
| 5 | Arabalar 14-100, 15'erlik gruplar (**100 araba hazır**) | her grup kendi denetiminden geçer |
| 6 | Pistler 13-100, 10-12'lik gruplar (**100 pist hazır**) | her grup kendi denetiminden geçer |
| 7 | Çok oyunculu | iki ve daha çok gerçek telefonda deneme |
| 8 | Genel denge, performans, son denetim (bilgisayardaki bölümü yapıldı, telefon bekliyor) | bütün testler, telefonda uzun oturum |

5 ve 6 dönüşümlü gider: her derlemede hem yeni araba hem yeni pist olur. Çok oyunculu en sonda ama
1-3 ona göre yazılır: durum tek yerde tutulur, hava tohumla başlar, araç ve pist sabit kimlikle anılır.

### 1. Hava
- Aktarılacaklar: yağmur, sağanak, gök gürültülü fırtına ve yıldırım, dolu, sis, kuru fırtına ve toz, kar yağışı, tipi,
  sıcak dalgası, kırağı, buzlanma, ıslak yol ve kuruma, rüzgâr, gece-gündüz, dört mevsim, bunların sesleri.
- Seçim: **Piste özel** (varsayılan, pistin ikliminden), **Rastgele**, **Elle** (hava, saat, mevsim).
- İklim: her piste soğukluk, nem ve açıklık değeri. Çölde kar, karlı geçitte sıcak dalgası çıkmaz.
- Fizik: ıslak yol, suda kayma, buz, dolu, kar; yandan rüzgâr; görüş mesafesi. Rakipler de havaya göre yavaşlar.
- Rekorlar kuru, ıslak ve karlı yol için ayrı tutulur; bugünkü rekorlar korunur.
- Ölçüt: aynı tohum aynı havayı verir; her hava × her pistte yarış biter; en ağır havada kare süresi ölçülür.

### 2 ve 5. Arabalar (toplam 100, bugünkü 3 dahil)

Durum: **100 araba hazır**; 1–72 oyuncuca onaylı, 73–100 oyuncunun görmesini bekliyor (gruplar arası geçiş için toptan onay verildi).
Japon tarzı spor 18 · klasik 14 · sedan 14 · modern spor 16 · profesyonel drift 14 · hatchback ve ralli 8 ·
Amerikan tarzı güçlü 8 · kamyonet, minibüs ve iş araçları 8.
- Her birinin kendi gövdesi, farı, stopu, jantı ve ayrıntısı olur. Hazır parçalar yalnız görünmeyen yerlerde ortaktır.
- Her birine ait: güç, tork eğrisi, devir sınırı, vites oranları, ağırlık ve dağılımı, dingil açıklığı, önden, arkadan ya da
  dört çeker, tutuş, drift açısı ve toparlanma.
- Ses: motor aileleri (dört silindir, turbo, boksör, sıralı altı, V6, V8, V10, V12, döner pistonlu, dizel) ve araca özel egzoz,
  devir, turbo ıslığı, patlama. Yalnız perde değiştirmek yetmez; sesler birbirinden ölçülerek ayrılır.
- **Lisans:** gerçek marka, model adı, amblem ve tanınan tasarımlar izin gerektirebilir. Bütün arabalar özgün tasarım
  ve uydurma ad taşır; bir dönemin ve sınıfın havasını verir, tek bir gerçek modelin kopyası olmaz. (Hukuki görüş değildir.)
- Ölçüt: siluetler ikişer ikişer karşılaştırılır, birbirine fazla benzeyen geçmez; sürüş değerleri ve tur süreleri
  karşılaştırılır; oyun ölçeğinde ve garajda görüntüye tek tek bakılır; üçgen bütçesi aşılmaz.

### 3 ve 6. Pistler (toplam 100, bugünkü 4 dahil)
Dağ 10 · sahil 9 · şehir 10 · orman 9 · drift pisti 10 · liman 8 · endüstri 8 · havalimanı 6 · otopark 7 · çöl 8 ·
karlı dağ 8 · otoyol ve viyadük 7.
- Çekirdek: üst üste geçen yol, değişen genişlik, yokuş ve inişin piste özel çizilmesi, yatık viraj, başlangıcı ve bitişi
  ayrı yol (dağ inişi).
- 12 çevrenin her birinin kendi yapıları, zemini, bitkisi ve ışığı olur. Aynı çevredeki pistler de farklı yer olarak kurulur.
- Durum: **100 pist hazır** (13–24 **onaylandı**): Kingsway Kavşağı (şehir, üst geçit), Fernholt Korusu (orman, kütük köprü),
  Hollowfell İnişi (dağ, tek yön), Saltmere Feneri (sahil), Twin Hollow Sekizi (drift pisti, sekiz çizer), Greysand Tersanesi
  (liman), Redwater Kanyonu (çöl, tek yön, taş kemer), Coldharbour Rafinerisi (endüstri), Frostholm Kayak Merkezi (kar, tek yön),
  Skyline Çatısı (otopark, çift kat), Hawkmoor Uçak Mezarlığı (havalimanı), Highmoor Düğümü (otoyol, üç köprü).
- 37–48 hazır, **onaylandı** (`race/tracks_d.gd`), yine 12 çevrenin her birinden yeni bir yer: Kagemori (dağ tapınağı),
  Solvara (beyaz evli ada), Highcrane (şantiye), Timberfall (bıçkıhane), Ironbowl (stadyum), Pearlgate (marina), Sparrowfield (gar),
  Falconridge (hava üssü), Redline (gece buluşması), Goldhollow (hayalet kasaba), Icefall (kutup), Windermoor (rüzgâr çiftliği).
- 49–60 hazır, **onaylandı** (`race/tracks_e.gd`), 12 çevrenin her birinden yeni bir yer: Drakenfell (dağ kalesi), Palmera (plaj),
  Lumengate (neon semti), Verdania (cangıl), Briarcrest (otodrom), Kingsquay (yelkenli rıhtımı), Emberforge (çelik fabrikası),
  Cloudmere (balon şenliği), Volterra (şarj parkı), Zahara (vaha), Frostlight (buz şehri), Cinderpeak (yanardağ).
- 61–74 hazır (`race/tracks_f.gd`), hepsi yeni bir yer: Edelmoor (alp yaylası), Ravnsund (fiyort), Lanternfall (fener mahallesi),
  Glowmere (mantar ormanı), Playworth (dev oyuncaklar), Deepwatch (denizaltı üssü), Gearford (otomobil fabrikası), Zephyrhall (zeplin alanı),
  Oceancrest (yolcu gemisi güvertesi), Bonewind (fosil çölü), Hollywick (yılbaşı köyü), Halcyon (gece otoyolu), Starpeak (gözlemevi),
  Amberwater (kanal şehri).
- 75–88 hazır (`race/tracks_g.gd`), hepsi yeni bir yer: Gemhollow (kristal madeni), Coralspire (akvaryum), Brickhaven (yüksek tren mahallesi),
  Hexwood (balkabağı çiftliği), Mudhammer (canavar kamyon arenası), Willowbend (çarklı vapur iskelesi), Sugarloft (şeker fabrikası),
  Sunstrip (neon yol lokantaları), Steamholt (kar kaplıcası), Stormrig (petrol platformu), Jadeterrace (çay terasları),
  Wavecrest (sörf kasabası), Elderwood (ağaç evleri), Highscore (atari salonu). Yeni zeminler: salon halısı, çelik güverte.
- 89–100 hazır (`race/tracks_h.gd`), hepsi yeni bir yer: Skyrest (kaya sütunlarında manastırlar), Beaconhead (fenerler burnu),
  Whitespire (havaraylı beyaz şehir), Bloomwood (dev bahçe), Grindhaven (kaykay parkı), Redsail (yüzen pazar), Brassgear (saat fabrikası),
  Aresfield (kızıl gezegen üssü), Snowcrest (kış oyunları), Masquerade (karnaval), Silverlot (film stüdyosu), Grandfinale (zafer yolu, tek yön).
  Yeni zeminler: beyaz şehir plakası, kaykay betonu, karnaval dalgası, zafer meydanı, film platosu; çölde `"rust"` kızıl gezegen kumu verir.
- 25–36 hazır, **onaylandı** (`race/tracks_c.gd`), 12 çevrenin her birinden yeni bir yer: Oldgate Çarşısı (surlu eski kent),
  Mirewood Bataklığı, Merrydown Lunaparkı, Gullwick Balıkçı Limanı, Brackwater Barajı, Moonrise Sineması (arabalı sinema),
  Coralhaven Adası, Blackthorn Taş Ocağı, Amberdune Harabeleri, Wintermere Köyü, Starfall Fırlatma Üssü, Longspan Köprüsü.
- Yeni araçlar: göller (`"lakes"`), altında yol olmayan köprüler (`"spans"`), büyük yapıları tura eşit yayan `circuit.beside()`.
- İlk 8 pist, henüz olmayan sekiz çevreden birer örnektir: dağ, şehir, drift pisti, endüstri, havalimanı, otopark, çöl, otoyol.
- Köprü, çatı ve ağaç arabayı örterse araba görünmez; asıl oyundaki saydamlaşma burada yoktur. Bu yüzden yolu örten
  şeyler az tutulur ve `tests/tracks.gd` örtülen payı ölçer.
- Ölçüt: pistlerin viraj dizisi döndürülerek, aynalanarak ve kaydırılarak karşılaştırılır, benzeyen geçmez; sürücü her havada
  üç turu takılmadan bitirir; her pistin birkaç yerinden görüntüye bakılır; kare ve kurulum süresi ölçülür.

### 4. Garaj, seçim ve açılma
- **Pistler yıldızla açılır:** her pistte yarıştan 3 (birincilik 3, ikincilik 2, üçüncülük 1), drift puanından 3 yıldız.
  İlk dört pist baştan açık; sürülmüş pist hiç kapanmaz. Yeni pistin `need` değeri, ondan önce açılanların her birinden
  iki yıldızla karşılanabilmeli (`tests/check.gd` denetler).
- **Arabalar parayla alınır:** belirgin biçimde hızlı olan daha ucuz olamaz (`tests/check.gd`). Almadan denenebilir. Parça
  fiyatı arabanın fiyatıyla artar; alınan parça o arabada kalır, sökülüp takılır. Yeni yıldız bir kerelik para verir.
- Oyuncunun telefon denemesi için ayarlarda "Her şey açık" düğmesi: yalnız `gonder N deneme` derlemesinde bulunur, normal
  kullanıcıda hiç yoktur.
- Galeri resimleri `tests/thumbs.gd` ile oyundaki modelden alınır; her yeni ya da değişen arabadan sonra çalıştırılır.

### 7. Çok oyunculu — bilgisayarda bitti, iki telefonda denenecek
- Önce aynı Wi-Fi'da 4 kişiye kadar, sunucusuz. Her telefon kendi arabasını hesaplar, diğerlerini yumuşatarak gösterir;
  havayı, rakipleri ve sonucu odayı kuran yönetir.
- İnternetten oynamak ayrı bir karardır: ya Apple Game Center eklentisi ya da aylık ücretli bir sunucu gerekir.
- Kipler: birlikte yarış, ortak drift puanı, serbest sürüş.
- Bu bölüm bilgisayarda birden çok oyunla denenir (`tests/net.py`), ama gerçek sonuç için en az iki telefon şarttır: yerel ağ izni,
  gerçek Wi-Fi gecikmesi ve uygulamanın arkaya alınması yalnız orada görülür.

## Sürüş hissi
Oyuncunun seçtiği tarz: kayma **yalnız el freniyle** başlar, **kısa ve kontrollü** olur. Denenip beğenilmeyen iki uç: açıya kilitlenip
birden düzelen araba (ilk sürüm) ve gazda durmadan kayan, sağa sola savrulan araba. `drive/handling.gd`:
- El freni yokken araba yapışıktır (`glue`): tam direksiyonda bile gövde yoldan 14°'den çok sapmaz.
- Arka birden kopmaz ("bi anda kayıyor"): el freni arkaya tekme atmaz, istenen açı gittikçe hızlanarak büyür (`ease`, `OPEN`) ve
  30°'ye yaklaşık bir saniyede, hedefi aşmadan varır.
- Kayarken direksiyon açıyı yönetir (`want`): basılıyken 30° dolayında kalır, bırakılınca bir saniyeden kısa sürede yumuşakça söner.
  Ters kırmak toplar, öbür yana savurmaz; yan değiştirmek yeniden el freni ister (`lean`).
- Yolun bükülmesi ayrı tutulur (`pull`): direksiyon bırakılınca hemen biter, araba eski dönüş yönüne çekmez.
- Puan zinciri her tur sonunda kasaya girer; sert çarpma yarısını götürür. Yıldız sınırları, düğmeye basan bir sürücünün
  her pistte aldığı puana göre ayarlandı.
- `tests/steer.gd` bu kuralları asfalt, toprak ve karda denetler; `tests/roster.gd` her arabada.

## Performans sınırları
- Her grupta karşılaştırılır: kare işi, çizim çağrısı, üçgen, bellek, uygulama boyutu, açılış ve pist yükleme.
- Bellek pist ve araba sayısıyla büyümemeli: yalnız seçili pist ve sahnedeki arabalar yüklenir.
- Duman ve toz (`drive/cloud.gd`) yola göre eşit aralıkla çıkar, yumuşak belirir, saati kare arasına yumuşatılır; havuz dolarken seyrelir.
  Piksel görünümde bütün duman paletin tek bir rengidir: `drive/dust.gdshader` filtrenin yaptığı her şeyi (`drive/pixel.gdshader`: gölge,
  pus, kenar karartması, nokta deseni) tersinden geri alır. Filtre değişirse `unfiltered()` de değişmeli, yoksa duman noktalanıp titrer.
- Piksel ızgarası kameranın gittiği yolla ilerler (`game.gd place_camera`). Konumu her karede kamera boyutuna bölmek, hız
  değişirken bütün görüntüyü titretir.
- 100 pistin taraması (bilgisayarda): karede en çok 407 bin üçgen ve 221 çizim; 100 pist gezildiğinde
  bellek en çok 3 MB oynar, düğüm artmaz.
- En yüksek durağan bellek Sugarloft'ta 229 MB (1. aşamadan önce 222 MB); çoğu pist 150–190 MB. Daha eski 163 MB ölçümü geçersiz.
- 60 FPS ancak telefonda doğrulanır. 1. aşamada duraklatma ekranına kare süresi göstergesi eklenir.

## Oyuncunun kararları
1. **Verildi:** arabalar gerçekte olan arabaların tasarımlarından esinlenir, gerçek marka konmaz; marka ve model adlarını biz belirleriz.
2. **Verildi:** çok oyunculu şimdilik aynı Wi-Fi'da.
