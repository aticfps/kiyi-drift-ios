# APEX: Sideways — V3 denetimi (25 Aralık 2026)

Bu rapor yalnız incelemedir. Oyun kodu değişmedi, ücretli hiçbir şey kullanılmadı. Görseller oyunun bir kopyasında,
oyunun kendi motoruyla çekildi. HUD görselleri gerçek kareler üzerine çizilmiş tasarımlardır.
Sıradaki işler `YOL_HARITASI.md` dosyasında.

## Kısa sonuç

1. **Oyunun en büyük eksiği içerik değil, bakış açısı.** 100 pist ve 100 araba kuruldu ama kamera onları küçük ve tepeden gösteriyor.
   Aynı pistler arkadan takip kamerasıyla bambaşka bir oyun gibi duruyor (aşağıdaki görseller).
2. **Modifiye sistemi bugünkü altyapıyla yapılabilir.** Arabalar parça listesinden kuruluyor. Aynı arabanın dört hâlini
   yalnız listeyi değiştirerek çektim; üçgen sayısı en çok %6 oynadı.
3. **Pistler kısa.** Ortalama 1,2 km, en uzunu 1,75 km. Büyük pist için pistin parça parça yüklenmesi gerekiyor.
4. **Armageddon, fotoğraf, tekrar, plaka ve başarımlar hiç yok.** Sınıf, modifiye, garaj, seyirci ve HUD var ama yetersiz.
5. **Telefonda ölçülmüş kare hızı yok.** 60 FPS hedefi bugün bir varsayım. Büyük işlerden önce ölçülmeli.
6. **Three.js gerekmiyor. fal.ai şu an gerekmiyor.** Ücretsiz yollar yetiyor.

## Kamera denemesi

![Aynı an, dört kamera](deney/v3/kamera.jpg)

![Arkadan takip, dört ayrı pist](deney/v3/takip.jpg)

Kopyada yalnız kameranın yeri değişti. Pistlere, arabalara ve piksel filtresine dokunulmadı.

| Pist | Üçgen: bugün → takip | Çizim çağrısı: bugün → takip |
|---|---|---|
| Lumengate, gece yağmur | 103 bin → 192 bin | 34 → 66 |
| Windermoor, kar | 272 bin → 363 bin | 98 → 146 |
| Kagemori, dağ | 192 bin → 353 bin | 188 → 440 |

- **Eksikleri:** gökyüzü yok (düz renk), yakındaki duman topak topak, evlerin yola bakmayan yüzleri sade, uzaktaki ağaçlar azaltılmalı.
- **Risk:** Kagemori'de çizim çağrısı 2,3 katına çıkıyor. Telefonda ölçülmeden varsayılan yapılmamalı.
- **Önerim:** bugünkü kamera kalsın, takip kamerası ikinci ana kamera olsun. Plaka, modifiye ve seyirci işlerinin karşılığı asıl orada görünür.

## Modifiye denemesi

![Aynı arabanın dört hâli](deney/v3/parcalar.jpg)

Dördü de Kite GT. Çamurluk, kanat, jant, ön dudak, desen ve koruma demiri listeye eklenen satırlar.

## HUD seçenekleri

Bugünkü HUD'un sorunu: her öğe ayrı üslupta (yuvarlak köşe, parlak turkuaz, kalın sarı), piksel dünyayla ilgisi yok,
drift bilgisi yolun ortasına yazılıyor.

### A — Sade
Kutu yok. Açı, arabanın çevresindeki yayda okunur. En çok yolu bu gösterir; parlak zeminde yazı zor okunabilir.

![A yarış](deney/v3/hud_a_yaris.jpg)
![A drift](deney/v3/hud_a_drift.jpg)
![A Armageddon](deney/v3/hud_a_arena.jpg)

### B — Yayın
Televizyondaki yarış yayını gibi. En çok bilgi burada, sıralama tam görünür. Piksel dünyadan en uzak olan bu.

![B yarış](deney/v3/hud_b_yaris.jpg)
![B drift](deney/v3/hud_b_drift.jpg)
![B Armageddon](deney/v3/hud_b_arena.jpg)

### C — Piksel Kadran (önerim)
Yazı, harita ve göstergeler oyunun piksel diliyle çizilir. Tek vurgu rengi kehribar.

![C yarış](deney/v3/hud_c_yaris.jpg)
![C drift](deney/v3/hud_c_drift.jpg)
![C Armageddon](deney/v3/hud_c_arena.jpg)

**Önerim:** C ana tasarım olsun. İstediğin üç ayrıntı düzeyi de buradan çıksın: **Sade** düzeyde A'nın yayı ve az öğesi,
**Ayrıntılı** düzeyde B'nin sıralama listesi, ikisi de C'nin çizimiyle. Yer, boyut ve saydamlık ayarı üçünde de olur.

## Sistem sistem durum

Durum adları senin belgendeki altı seçenek. "Risk" teknik risk, "Yük" telefona etkisi.

### Arabalar — Mevcut ve çalışıyor ancak geliştirilebilir
- **Bugün:** 100 özgün araba, 32 motor ailesi. Her birinin ağırlığı, ağırlık dağılımı, çekişi, tork eğrisi, vitesi, tutuşu ve drift açısı ayrı. Sesler araca göre ayrılıyor.
- **Eksik:** gerçek süper araba ve arazi sınıfı zayıf. Diferansiyel, süspansiyon ve direksiyon açısı araca ait değer değil.
- **Öneri:** yeni araba eklemeden önce bu üç değer her arabaya verilsin. En zayıf 10–15 araba yenilensin.
- **Lisans:** marka ve adlar uydurma. Sturm GT'nin boya deseni gerçek bir yarış arabasını fazla andırıyor, mağazadan önce değişmeli. (Hukuki görüş değildir.)
- **Risk:** düşük. **Yük:** yok.

### Sınıflar — Mevcut fakat yetersiz
- **Bugün:** D, C, B, A, S. Yalnız hız tahmininden geliyor; parça takınca değişmiyor. S+ ve X yok.
- **Öneri:** her arabaya üç puan: **Yarış, Drift, Armageddon.** Sınıf, seçili moda göre bu puandan çıkar ve parça taktıkça yükselir. Puanı formül değil, test pistinde ölçülen tur süresi ve drift sonucu belirlesin.
- **Risk:** orta, denge ister. **Yük:** yok.

### Modifiye — Mevcut fakat yetersiz
- **Bugün:** üç yükseltme (motor, lastik, turbo deposu), 16 renk. Görünen parça yok, profil yok.
- **Öneri:** parça tablosu. Her parça bir yuvaya takılır; görünüşü, fizik etkisi, fiyatı ve uyduğu arabalar tek satırdadır. 100 arabaya tek tek parça çizilmez, parça arabanın kendi ölçülerine oturur.
- **İlk dalga:** çamurluk, ön dudak, kanat, jant, lastik, yükseklik, kamber, direksiyon açısı, diferansiyel, turbo, egzoz, boya türü, basit kaplama.
- **Sonraya:** iç mekân. Normal kamerada görünmüyor, yalnız garajda ve fotoğrafta işe yarar.
- **Risk:** orta; iç içe geçme otomatik testle 100 arabada denetlenmeli. **Yük:** düşük (denemede en çok %6 üçgen).

### Plaka — Mevcut değil
- **Bugün:** arabalarda boş plaka yüzeyi var.
- **Dürüst uyarı:** bugünkü kamerada plaka üç dört piksel, yazısı okunmaz. Takip kamerası, garaj, fotoğraf ve tekrarda okunur.
- **Öneri:** Türkiye düzeni, birkaç uydurma ülke düzeni, yarış numarası, plakasız. Plaka önce süzgeçten geçer; çok oyunculuda "bu oyuncunun plakasını gizle" düğmesi olur.
- **Lisans/kural:** Apple, oyuncunun yazdığı içerik başkalarına görünüyorsa süzme, bildirme ve engelleme ister. Aynı kural oyuncu adı için de geçerli.
- **Risk:** düşük. **Yük:** çok düşük.

### Garaj — Mevcut fakat yetersiz
- **Bugün:** araba sabit açıdan görünüyor, dört çubuk, renk, üç yükseltme, deneme sürüşü, süzgeçli liste.
- **Eksik:** döndürme, yakınlaştırma, önce/sonra farkı, motor sesi dinleme, far denemesi, favori, profil. Ayrı bir garaj mekânı yok, araba pistte duruyor.
- **Öneri:** gerçek bir garaj sahnesi. Parmakla döndürülür, parçaya dokununca kamera oraya gider, değişen değer yanında artı eksi olarak yazar.
- **Risk:** düşük. **Yük:** yarışı etkilemez.

### Pistler — Mevcut ve çalışıyor ancak geliştirilebilir
- **Bugün:** 100 pist, hepsi ayrı bir yer. 19'unda üst geçit, 7'si tek yön. 72 asfalt, 16 toprak, 12 çakıl. Birbirine benzeyen pist testle eleniyor.
- **Eksik:** alternatif yol ve gizli kestirme yok. Zorluk ve eğlence elle derecelendirilmedi.
- **Risk:** düşük.

### Büyük pistler — Mevcut fakat yetersiz
- **Bugün:** ortalama 1.190 m. 1,5 km'yi geçen yalnız 8 pist var. Bütün pist belleğe tek parça kuruluyor (bilgisayarda 76–163 MB).
- **Görüşüm:** 15–20 dakikalık bir sürüş, saatte 80–90 km ile 20–30 km yol demek. 100 pisti böyle uzatmak boş ve tekrarlı yol üretir. Doğrusu: 100 kısa pist kalır, 10–12 büyük pist (3–8 km) eklenir, 2–3 tanesi **uzun yol** (15 dakika ve üstü, ara kayıtlı) olur.
- **Önce:** pistin parça parça yüklenmesi ve 5 km'lik tek deneme pisti.
- **Risk:** yüksek, en zor teknik iş bu. **Yük:** doğru yapılırsa bugünkü bellek aşılmaz.

### Hava — Mevcut ve çalışıyor ancak geliştirilebilir
- **Bugün:** The Silence'ın hava dosyaları bire bir burada. 16 hava, 5 saat, 4 mevsim; rastgele, piste özel, elle. Odadaki herkes aynı havayı görüyor.
- **Eksik:** yarış içinde değişim yalnız "Yağmur geliyor" seçeneğinde belirgin. Takip kamerası için gökyüzü yok.
- **Risk:** düşük.

### Yağmur, kar ve zemin — Kısmen mevcut
- **Bugün:** ıslak yolda ve yüksek hızda tutuş düşüyor, buz ve dolu etkili, karda iz kalıyor, arabada kar birikiyor.
- **Eksik:** ıslaklık bütün yolda aynı. Su birikintisi yalnız görüntü. Yarış çizgisi kurumuyor, yağmur ve kar lastiği yok, çamur, kum ve yağ zemini yok.
- **Öneri:** yol boyunca küçük bir **yüzey haritası** (su, kar, yağ, lastik izi). Arabalar geçtikçe değişir; kuruyan çizgi, ezilmiş kar ve yağ lekesi aynı sistemden çıkar.
- **Risk:** orta. **Yük:** düşük-orta.

### Sürüş ve drift — Mevcut ve çalışıyor ancak geliştirilebilir
- **Bugün:** son hâli sen onayladın ("Şimdi güzel olmuş"). Drift el freniyle başlıyor, 30° dolayında, yumuşak giriyor.
- **Eksik:** lastik sıcaklığı ve aşınması yok, diferansiyel yok, rampa ve sıçrama yok.
- **Görüşüm:** bu his kilitlenmeli. Modifiye bu hissi bozmaz, sınırlarını genişletir (açı, giriş süresi, toparlanma). Lastik aşınması yalnız Dayanıklılık modunda açık olsun.
- **Risk:** orta. Her değişiklikten sonra `tests/steer.gd` ve 100 araba denetimi koşar.

### Armageddon — Mevcut değil
- **Hazır temel:** çarpışma ağırlığa göre çalışıyor, hasar bölgelere yazılıyor, far kırılıyor, motor tekliyor.
- **Eksik:** can, ekipman, arena, savaşan yapay zekâ, kurallar. Ayrıntısı aşağıda, 2. ve 7. soruda.
- **Risk:** yüksek, asıl zorluk denge. **Yük:** orta (8 araba, kıvılcım, parça).

### Arenalar — Mevcut değil
- **Hazır temel:** Mudhammer, Ironbowl, Grindhaven gibi pistlerin yapıları arenaya dönüştürülebilir.
- **Risk:** orta; açık alanda yol bulan yapay zekâ gerekir.

### Modlar — Kısmen mevcut
- **Bugün:** Yarış, Drift Puanı, Serbest; bunların birlikte oynananı.
- **Öneri:** önce altyapı istemeyenler: Tek Hak, Hava Ruleti, Rastgele Araba, Hayalet, Dağ İnişi, Hassas Sürüş.
- **Risk:** düşük.

### Çok oyunculu — Kısmen mevcut
- **Bugün:** aynı Wi-Fi'da 4 kişi, oda, ortak hava, botlar. Bilgisayarda 0 hata. **İki gerçek telefonda hiç denenmedi.**
- **Eksik:** internet, davet, takım, tandem puanı, yeniden bağlanma, modifiye ve plaka eşitleme.
- **Öneri:** internet için Apple Game Center: ücretsiz, sunucu istemez, davet arkadaş listesinden gelir. Godot eklentisi var (GodotApplePlugins). Kişi sınırı kaynaklarda çelişkili (4 ile 16), telefonda okunmalı.
- **Risk:** yüksek; özellikle Armageddon'da gecikmeli çarpışma. **Maliyet:** Apple geliştirici üyeliği dışında yok.

### Kameralar — Mevcut fakat yetersiz
- **Bugün:** tek kamera, hıza göre biraz uzaklaşıyor.
- **Öneri:** Klasik, Yakın, Takip, Tepeden, Yayın (tekrar için). Kokpit yapılmasın: 100 iç mekân ister ve piksel görünümde okunmaz.
- **Risk:** orta. **Yük:** takip kamerası için yukarıdaki tablo.

### Fotoğraf ve tekrar — Mevcut değil
- **Hazır temel:** ağ kodu bir arabanın durumunu 52 bayta sığdırıyor. Saniyede 30 kayıtla 4 araba, 5 dakika yaklaşık 1,9 MB tutar.
- **Risk:** düşük-orta. **Yük:** çok düşük.

### Seyirciler — Mevcut fakat yetersiz
- **Bugün:** kutulardan yapılmış insanlar, üç grup hâlinde zıplıyor.
- **Öneri:** 12 gövde × renk × kıyafet, tek seferde çizilen kalabalık, gölgelendiricide hareket. Alkış, telefon ışığı, şemsiye, yaklaşan arabadan kaçınma. Uzakta iki üç kareli resim.
- **Risk:** orta. **Yük:** doğru yapılırsa düşük.

### HUD — Mevcut fakat yetersiz
- Yukarıda. Yer, boyut ve saydamlık ayarı, gizleme ve ayrıntı düzeyi yok. **Risk:** düşük. **Yük:** yok.

### Başarımlar — Mevcut değil
- **Bugün:** APEX'te yok. The Silence'ta çalışan 50 başarımlık sistem ve üstten inen bildirim var; kopyalanıp uyarlanabilir.
- **Görüşüm:** 300 hedefi olur, ama modlar geldikçe. Yalnız sayısı değişen kopyalar ("10 yarış", "20 yarış", "30 yarış") yapılmasın.
- **Risk:** düşük. İstatistikler erkenden kaydedilmeli ki geçmişin boşa gitmesin.

### Piksel ayarı — Kaldırılacak
- Üç yerde: ayarlar, duraklatma, kayıt. Eski kayıttaki alan yok sayılır. **Risk:** çok düşük.

### Efekt ve ses — Mevcut ve çalışıyor ancak geliştirilebilir
- **Hatalı olabilir:** lastik dumanının titremesi bilgisayarda düzeldi, **telefonda doğrulanmadı.**
- **Eksik:** kıvılcım, kopan parça, su perdesi, lastik sesinin zemine göre değişmesi, tünel yankısı, kalabalık sesi.
- **Risk:** düşük.

### İlerleme ve ekonomi — Mevcut fakat yetersiz
- **Bugün:** yarıştan para, yıldızla açılan pistler. Uzun vadeli amaç yok.
- **Öneri:** 9. ve 10. soruda. **Risk:** orta.

### Rakipler — Mevcut fakat yetersiz
- **Bugün:** tek sürüş aklı; beceri ve şerit değişiyor, havaya göre yavaşlıyor, hile yok. Ölçümlerde pist başına ortalama 1'den az çarpıyor. Kişilikleri yok.
- **Öneri:** 12 kalıcı rakip; adı, arabası, huyu ve hatası belli (sabırsız, temiz, gösterişçi, yağmurda usta).
- **Risk:** düşük-orta.

### Performans — Doğrulanmadı
- **Bilgisayarda:** en ağır karede 407 bin üçgen, 221 çizim çağrısı, en çok 163 MB. 100 pist gezilince bellek büyümüyor.
- **Eksik:** iPhone XS Max'te sayıyla ölçüm yok. Duraklatma ekranında gösterge var, sonucunu bana hiç göndermedin (istemedim de).
- **Öneri:** ilk aşamada oyunun kendi ölçüm turu: beş ağır pisti sürer, sonucu tek ekranda yazar, ekran görüntüsünü atarsın.

### Görsel kimlik ve lisans — Mevcut ve çalışıyor ancak geliştirilebilir
- Dış model yok, her şey kodla çizildi. Sesler CC0. Bu, "yapay zekâ çöpü" riskine karşı en güçlü yanımız.
- "Profesyonel kalite seviyesinde" dediğim sistem yok. En yakını pist çeşitliliği ve hava.

## 20 soruya yanıtlar

1. **Benzerlerinden nasıl ayrılır?** Gerçek mevsim ve havayı yaşayan piksel dünyada drift. Takip kamerasıyla bu ilk bakışta anlaşılır. İkinci ayırt edici: driftle beslenen arena savaşı.
2. **Armageddon nasıl daha eğlenceli olur?** Tek kural: **kaymayan ateş edemez.** Ekipmanın enerjisi yalnız driftle dolar. Böylece duran, kaçan ya da düz çarpan kazanamaz. Maçlar kısa olur (2–4 dakika).
3. **Düşünmediğimiz modifiyeler:** safra ağırlığının yeri, gaz pedalı tepkisi, el freni ayarı (kısa ya da uzun kayma), lastiğe yağmur kanalı açmak, egzoz alevi rengi, silecekli ve çamur izli "yıkanmamış" görünüm.
4. **Özgün arenalar:** eriyen buz gölü (süre geçtikçe küçülür), dönen plak, araba presi olan hurdalık, gelgitle su basan liman, feribot güvertesi (dalgayla yatar), çatıları köprüyle bağlı otoparklar.
5. **Yaratıcı pistler:** barajın içinden geçen yol, tren gelince kapanan geçit, sis çökünce yalnız fenerlerin gösterdiği dağ yolu, dükkânların içinden geçen çarşı, her turda bir bölümü çöken eski yol.
6. **Başka modlar:** Fotoğraf Avı (istenen açıda kay, fotoğrafı oyun çeker), Teslimat (yükü devirmeden kay), Tek Damla (sınırlı yakıt), Ayna (rakibin çizgisini tekrar et).
7. **Drift ile savaş dengesi:** 2. yanıttaki enerji kuralı, ayrı Armageddon puanı ve ayrı ekipman. Normal modlarda ekipman hiç görünmez.
8. **100 arabaya verimli modifiye:** parça değil **yuva** çizilir. Parça arabanın ölçüsünden kendini uydurur. 40 parça × 100 araba tek tabloda durur, iç içe geçmeyi test arar.
9. **Uzun süre oynatmak:** sezon takvimi (mevsim değişir, pistler değişir), rakiplerin hikâyesi, haftalık tek deneme hakkı olan pist (tohumla, internetsiz), araba günlüğü.
10. **Ekonomi:** para yalnız arabaya ve parçaya gider, tamir ücreti olmaz. Yeni pistte ilk başarı çok, tekrarı az kazandırır. Bir araba ortalama 4–6 yarışta alınabilmeli. Gerçek parayla satış önermiyorum.
11. **Seyirciler yük bindirmeden:** hepsi tek çizim çağrısında, hareket gölgelendiricide, uzakta resim, görünmeyen tribün hiç çizilmez.
12. **En iyi kameralar:** Klasik (yarış, pisti okumak), Takip (drift ve gösteri), Yayın (tekrar). Diğerleri ikinci planda.
13. **Çok oyunculu nasıl eğlenceli olur?** Tandem: iki arabanın yakınlığı ortak puanı çoğaltır, çarpınca ikisi de kaybeder. İkinci fikir: biri yol açar, öteki aynı çizgiyi izler.
14. **Three.js ve fal.ai gerekli mi?** Hayır. Aşağıda.
15. **Ücretsiz seçeneklerle daha iyisi olur mu?** Arabalarda ve pistlerde evet, bugün de öyle. İnsan hareketinde Mixamo ya da CC0 kayıtlar yeterli.
16. **En büyük zayıflıklar:** uzak kamera, kısa pist, yüzeysel modifiye, kişiliksiz rakip, telefonda ölçülmemiş performans.
17. **Daha çok geliştirilmesi gerekenler:** garaj, HUD, seyirciler, sınıflar, yüzey fiziği.
18. **Gereksiz, pahalı ya da riskli bulduklarım:** kokpit kamerası, 100 arabaya tam iç mekân, 100 pistin hepsini uzatmak, 15 arenayı baştan yapmak, bütün modlarda lastik aşınması, sekizden kalabalık çevrim içi arena.
19. **Görsel kaliteyi yükseltmek:** önce takip kamerası, gökyüzü ve uzak silüet. Sonra ışık (ıslak yolda yansıma, far huzmesi), kıvılcım ve su perdesi. Çokgen sayısı en son.
20. **Kimsenin düşünmediği özellikler:**
    - **Yankı:** en iyi turun sana tandem ortağı olur; internetsiz, kendinle yan yana kayarsın.
    - **İz hafızası:** lastik izlerin pistte kalır. Çok sürdüğün yer gerçekten kararır ve tutuşu artar.
    - **Araba günlüğü:** her arabanın kilometresi, en iyi drifti ve kazaları yazılır. Armageddon yarasını istersen boyatmaz, taşırsın.
    - **Hava bekçisi:** oyun pistin yarınki havasını söyler; lastiğini ona göre seçersin.

## Three.js, fal.ai ve ücretsiz araçlar

**Three.js:** web sayfasında 3B çizen açık kaynak bir kütüphane. Godot'un işini yapar, Godot'un içinde çalışmaz.
Oyuna katkısı yok. Kullanılmasın.

**fal.ai:** yapay zekâ modellerini kullandıkça ücretle çalıştıran bir servis. Site bu çalışma ortamından açılmadı; fiyatlar 25 Aralık 2026'da
arama sonuçlarındaki fal.ai sayfalarından alındı, bazıları birbiriyle çelişiyor. **Harcamadan önce sitede yeniden bakılmalı.**

| Model | Ne verir | Bir üretim |
|---|---|---|
| Trellis | resimden 3B | 0,02 $ (eski sayfa) |
| Trellis 2 | resimden 3B | 0,30 $ |
| Hunyuan3D 3.1 hızlı | resim/yazıdan 3B | 0,23–0,30 $ (çelişkili) |
| Hunyuan3D 3.1 pro | resim/yazıdan 3B | 0,50 $, malzeme +0,20 $ |
| Meshy 7.5 | resimden 3B | 0,80 $, dokulu 1,20–1,40 $ |
| Idol Max | resimden 3B, iskeletli olabilir | 0,20–0,25 $ |
| Hunyuan Motion | yazıdan hareket (FBX) | 0,06–0,08 $ |

- **Arabalar için uygun değil.** Çıkan model tek parça ve düzensizdir: kapısı, camı, çamurluğu ayrı değildir, parça takılamaz, renk paletimize uymaz. Bizim arabalar parça listesinden kurulduğu için modifiyeye hazır.
- **Haklar:** fal.ai çıktı için kendi hakkı olmadığını söylüyor, ama özgünlük güvencesi vermiyor. Her modelin ayrıca kendi lisansı var.
- **Olası tek kullanım:** seyirci hareketi. 20 hareket yaklaşık 1,60 $ eder. Önce ücretsiz yol denenir; yine de gerekirse tutarı yazıp ayrı onay isterim.

| Ücretsiz seçenek | Durum |
|---|---|
| Godot ve kendi kodumuz | Bugünkü yol. Arabalar, pistler, efektler için en iyisi. |
| Blender | Ücretsiz. Evdeki bilgisayarında seyirci modeli ve hareket düzeltme için işe yarar. |
| Mixamo | Adobe'ye göre oyunda ticari kullanım ücretsiz; ham dosya dağıtılamaz. Seyirci hareketi için ilk aday. |
| Quaternius (CC0) | The Silence'ta kullanıldı, lisansı temiz. |
| TRELLIS.2 yerelde | MIT lisanslı, en az 24 GB bellekli NVIDIA kart ister. |
| Hunyuan3D 2.1 ve HY-Motion yerelde | Lisansı AB, Birleşik Krallık ve Güney Kore'yi kapsamıyor. Oyun oralarda da satılacaksa uzak durulmalı. |
| Meshy ücretsiz plan | Ayda 100 kredi, çıktı CC BY 4.0: oyunda adı yazılmak zorunda. |
| ComfyUI | Ücretsiz ama güçlü ekran kartı ister. Görsel fikir denemesi dışında gerek yok. |

**Kural:** yapay zekâ yalnız geliştirirken kullanılır. Oyun, oyuncunun telefonundan hiçbir servise istek yollamaz; oyuna anahtar konmaz.

## Maliyet

| Kalem | Tutar |
|---|---|
| Yol haritasının tamamı (Godot, kendi kodumuz, CC0 sesler) | 0 $ |
| Game Center ile internetten oynama | 0 $ (mevcut Apple üyeliği) |
| İsteğe bağlı fal.ai denemesi | en çok 5 $, ayrı onayla |
| Kendi sunucumuz | önermiyorum; aylık gider ve bakım ister |

## Kaynaklar

- fal.ai: [fiyatlar](https://fal.ai/pricing), [Hunyuan 3D](https://fal.ai/hunyuan-3d), [Trellis](https://fal.ai/models/fal-ai/trellis), [Meshy 7.5](https://fal.ai/models/meshy/v7.5/image-to-3d/api), [Idol Max](https://fal.ai/idol-max), [Hunyuan Motion](https://fal.ai/models/fal-ai/hunyuan-motion/api), [şartlar](https://fal.ai/legal/terms-of-service)
- Lisanslar: [TRELLIS.2](https://github.com/microsoft/TRELLIS.2), [Hunyuan3D 2.1](https://raw.githubusercontent.com/Tencent-Hunyuan/Hunyuan3D-2.1/main/LICENSE), [HY-Motion 1.0](https://github.com/Tencent-Hunyuan/HY-Motion-1.0/blob/master/License.txt)
- [Meshy fiyatları](https://docs.meshy.ai/en/webapp/pricing), [Mixamo soruları](https://helpx.adobe.com/au/creative-cloud/faq/mixamo-faq.html)
- Apple: [oyuncu sınırı](https://developer.apple.com/documentation/gamekit/gkmatchrequest/maxplayersallowedformatch(of:)), [inceleme kuralları 1.2](https://developer.apple.com/app-store/review/guidelines/), [GodotApplePlugins](https://migueldeicaza.github.io/GodotApplePlugins/gamecenter_gamecenterguide.html)
- HUD denemesindeki yazı tipleri: Barlow Condensed, Jersey 10 (SIL Open Font License 1.1)
