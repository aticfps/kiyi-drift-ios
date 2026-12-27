# The Silence (eski adı Kıyı Drift) · Claude için oturum devri · 25 Aralık 2026

## ŞU ANKİ DURUM (en güncel; önce bunu oku)

- **Oyunun yeni adı: The Silence: The Last Broadcast.** Hikâyenin ana referansı `STORY_BIBLE.md` (oyuncunun kendi belgesi, 24 Aralık 2026). Dokuz aşama sırayla yapılır, `YOL_HARITASI.md` "Hikâye" bölümü. Oyuncunun kararı: kişi ve yer adları Türkçe olmayacak, oyunun dili Türkçe.
- **Build 25 yorumunun düzeltmeleri main'de** (`335aa42`, 25 Aralık 2026, oyuncunun onayıyla: "Maine al"): karışan simgeler, çevredeki daire, gece noktaları, gereksiz çizim. ARM testleri ve macos-26 işi yeşil. TestFlight'a gönderilmedi; Build 26 için ayrı onay gerekir. Gece noktaları, ısınma ve FPS yalnız telefonda kanıtlanır.
- **Silah hissi ve tutuşu main'de** (25 Aralık belgesinin birinci adımı, 25 Aralık 2026, önizlemeden sonra oyuncunun onayıyla: "Maine al"). Aşağıda "Silah hissi" bölümü. TestFlight'a gönderilmedi; Build 26 için ayrı onay gerekir. Titreşim ve kare hızı telefonda denenmedi.
- **Build 26 TestFlight'ta aktif.** 25 Aralık 2026 saat 21.06'da (Türkiye) `VALID` ve Kıyı Drift Dahili grubu için `IN_BETA_TESTING` doğrulandı (kaynak main `28c6b0e`, `KIYI_SEALED 1112 files`), [Actions](https://github.com/aticfps/kiyi-drift-ios/actions/runs/51820009378). Telefonda henüz denenmedi: gece noktaları, FPS, ısınma, silah tutuşu, yakın dövüş ve bina içi görüş sorulacak.
- **Build 27 TestFlight'ta aktif.** 27 Aralık 2026 saat 10.16'da (Türkiye) `VALID` ve Kıyı Drift Dahili grubu için `IN_BETA_TESTING` doğrulandı (kaynak main `e869c9d`, `KIYI_SEALED 1210 files`), [Actions çalıştırması](https://github.com/aticfps/kiyi-drift-ios/actions/runs/52068543648). İçinde: ateş edince donmanın düzeltmesi, hızlı düzeltmeler, yeni sis ve 25 Aralık belgesi 2'nin 3–7. aşamaları. Oyuncunun onayı, main ve gönderim için birlikte: "Gönder". Telefon yorumu bekleniyor. Sonraki main birleştirmesi ve Build 28 için yine ayrı ayrı onay al.
- **Build 26'da her atışta donma: sebebi bulundu, düzeltme Build 27'de** (25 Aralık 2026). Aşağıda "Ateş edince donma" bölümü. Main'e alındı (25 Aralık 2026, oyuncunun onayıyla: "Evet onaylıyorum ama gönderme geliştirmelere devam et"); telefonda henüz denenmedi.
- **Hasar alma hareketleri Build 27'de** (25 Aralık belgesi 2, 3. aşama; önizlemeden sonra oyuncunun onayıyla: "Beğendim"). Aşağıda "Hasar alma hareketleri" bölümü. Telefonda denenmedi.
- **Kapılar ve araca binme Build 27'de** (25 Aralık belgesi 2, 4. aşama; üç önizlemeden sonra oyuncunun onayıyla, 26 Aralık 2026: "Tamam güzel olmuş"). Aşağıda "Kapılar ve araca binme" bölümü. Telefonda denenmedi.
- **Elektriğin kısa süre geri gelmesi Build 27'de** (25 Aralık belgesi 2, 7. aşamanın ilk yarısı; önizlemeden sonra, 26 Aralık 2026: "Elektriğin gelme sesi vs her şeyine bayıldım"). Aşağıda "Elektriğin kısa süre geri gelmesi" bölümü. Telefonda denenmedi, FPS ölçülmedi.
- **"Sessizlikten Önce" (salgının ilk günleri) çalışma dalında, main'de ve TestFlight'ta değil** (25 Aralık belgesi 2, 8. ve son aşama; önizlemeden sonra oyuncunun onayıyla, 27 Aralık 2026: "Evet"). Onay yalnız çalışma dalı içindi: main ve Build 28 için ayrı ayrı onay al. Aşağıda "Sessizlikten Önce" bölümü. Telefonda denenmedi, FPS ölçülmedi, sesler yalnız ölçüldü.
- Elektrik geldiğinde kapı basamaklarının tabela gibi parlaması düzeltildi (`world/house.gdshader`, tabela ışığı yalnız 1,7 m'nin üstünde). Build 27'de yok.
- **Kement Build 27'de** (25 Aralık belgesi 2, 7. aşamanın ikinci yarısı; üç önizlemeden sonra oyuncunun onayıyla, 26 Aralık 2026: "Evet ekle"). Aşağıda "Kement" bölümü. Telefonda denenmedi, FPS ölçülmedi. Sıradaki: 8. aşama, salgının ilk günü (önce önizleme).
- **Bölgesel hasar ve nişan Build 27'de** (25 Aralık belgesi 2, 6. aşama; önizlemeden sonra oyuncunun onayıyla, 26 Aralık 2026: "Evet"). Aşağıda "Bölgesel hasar ve nişan" bölümü. Telefonda denenmedi, FPS ölçülmedi.
- **Zombiye çarpma, kan ve araç kiri Build 27'de** (25 Aralık belgesi 2, 5. aşama; iki önizlemeden sonra oyuncunun onayıyla, 26 Aralık 2026: "Şimdi güzel"). Aşağıda "Zombiye çarpma, kan ve araç kiri" bölümü. Telefonda denenmedi, FPS ölçülmedi.
- **Yeni sis Build 27'de** (25 Aralık belgesi 2, 2. aşama; oyuncunun onayıyla: "Evet, yeni sisi hafifletip oyuna ekle"). Aşağıda "Yeni sis" bölümü. Telefonda denenmedi.
- **Main'e alındı ve Build 26 gönderimi başlatıldı** (25 Aralık 2026, oyuncunun onayıyla: "Evet gönderelim"): yakın dövüş hissi, bina içi görüş, kalıcı piksel görünüm, açılıştaki nadir çökmenin önlemi; ayrıca daha önce main'e giren silah hissi ve Build 25 düzeltmeleri. Hiçbiri telefonda denenmedi. Aşağıdaki üç maddede geçen "yalnız çalışma dalında" bununla geçersiz.
- **Yeni belge (animasyon, fizik, salgın, atmosfer; 16 madde) onaylandı** (25 Aralık 2026: "Evet, düzeltmelere ve yeni sisin önizlemesine başla"). Sıra `YOL_HARITASI.md` sonunda. 1. ve 2. aşama main'de ("Hızlı düzeltmeler" bölümü), Build 26'nın içinde **değil**; main ve sonraki build için ayrı onay gerekir. 3., 4., 5. ve 6. aşama çalışma dalında. 7. aşama (elektrik ve kement) da çalışma dalında.
- **Yakın dövüş hissi Build 26'da** (25 Aralık belgesinin ikinci adımı, 25 Aralık 2026, iki önizlemeden sonra oyuncunun onayıyla: "Şu an daha iyi olmuş beğendim"). Aşağıda "Yakın dövüş hissi" bölümü.
- **Bina içi görüş Build 26'da** (25 Aralık belgesinin üçüncü adımı, 25 Aralık 2026, önizlemelerden sonra oyuncunun onayıyla: "Beğendim ben bunu"). Aşağıda "Bina içi görüş" bölümü. 
- **Piksel görünüm kalıcı, Build 26'da** (25 Aralık belgesinin dördüncü adımı, 25 Aralık 2026). Aşağıda "Piksel görünüm kalıcı" bölümü.
- **Ücretsiz model denemesi kapandı** (beşinci adım, 25 Aralık 2026). Oyuncu eski ve yeni mobilyayı yan yana gördü: "Biz şu ankini kullanalim". Oyuna hiçbir dış model eklenmedi. Aşağıda "Ücretsiz model denemesi" bölümü.
- **Build 25 TestFlight'ta aktif** (V3'ün altı adımı ve kaldırım düzeltmesi; kaynak main `60d23c7`, oyuncunun onayıyla: "gönder", düzeltmeden sonra "Evet"). 25 Aralık 2026 saat 10.25'te (Türkiye) `VALID` ve Kıyı Drift Dahili grubu için `IN_BETA_TESTING` doğrulandı, [Actions](https://github.com/aticfps/kiyi-drift-ios/actions/runs/51741105980). Oyuncu denedi: HUD simgeleri karışıyor, gece kenarlarda noktalar, takılma ve ısınma (aşağıda "Build 25 yorumu"; düzeltmeler çalışma dalında, Build 26 için onay bekler). Eski kayıtlarda yollar değişti, yerleşimler yerinde. İlk gönderim Mac'teki testte durmuştu: dibe vurmuş yayla kaldırıma çarpan araba 6,36 m/s ile yukarı gidiyordu (sınır 6; kavşak 108). Aynı test Linux'ta x86 ve ARM işlemcide 5,69 ile geçer, yalnız macOS'ta kalır. Düzeltme `drive/springs.gd` `TYRE` (darbenin çoğunu lastik alır): Mac'te 5,14.
- **ARM ve Mac testleri:** `.github/workflows/arm-tests.yml`, çalışma dalına oyun kodu gidince kendiliğinden koşar, ücretsiz: 45 parça 13 ARM makinesinde birkaç dakikada, `world` parçası Mac'te. Mac bulunmazsa yalnız o iş `cancelled` olur, yeniden başlat. Mac'e göndermeden önce ikisinin de yeşil olmasına bak.
- **Sıradaki iş (oyuncunun 25 Aralık belgesi):** silah ve yakın dövüş hissi, bina içi görünüm, piksel ayarının kaldırılması, Three.js ve fal.ai araştırması, maliyet tablosu. İlk aşama yalnız inceleme ve rapor; uygulama ve ücretli her şey onay ister.
- **Build 24** (önceki) (hikâyenin dokuz aşaması, kaynak main `f4a68a9`, oyuncunun onayıyla: "Al"). 24 Aralık 2026 saat 11.27'de (Türkiye) `VALID` ve Kıyı Drift Dahili grubu için `IN_BETA_TESTING` doğrulandı, [Actions](https://github.com/aticfps/kiyi-drift-ios/actions/runs/51538829370). Telefonda henüz denenmedi: radyo sesleri, film müzikleri ve kare süreleri sorulacak. Sonraki main ve Build 25 için ayrı onay al. Build almadan önce bütün testleri temiz bir kopyada **tek süreçte** bir kez koş (2706 denetim, ~35 dk).
- **Build 23** (önceki) (Güncelleme 53–69, kaynak main `7e37f50`, oyuncunun onayıyla: "maine al ve build al"). 24 Aralık 2026 saat 04.49'da (Türkiye) `VALID` ve Kıyı Drift Dahili grubu için `IN_BETA_TESTING` doğrulandı, [Actions](https://github.com/aticfps/kiyi-drift-ios/actions/runs/51480341341). Telefonda henüz denenmedi. İlk deneme Mac'teki testte durmuştu: yerleşim düzeni ARM'da yuvarlama yüzünden başka çıkabiliyor (`hash(roundi(p))`). Yerleşim testini değişik düzenlerle dene (`rng.seed=s.seed+...`). İkinci denemede GitHub 15 dakika boş Mac bulamadı ("not acquired by Runner"), o zaman yalnız yeniden başlat.
- Depo 24 Aralık'ta yeniden herkese açık (oyuncu, derleme ücretsiz olsun diye).
- **Build 22** (önceki) (Güncelleme 52, genel optimizasyon; kaynak main `5041e45`, oyuncunun onayıyla: "Denetimler temiz çıkınca maine alıp build al"). 23 Aralık 2026 saat 13.18'de (Türkiye) Kıyı Drift Dahili grubu için `IN_BETA_TESTING` doğrulandı, [Actions](https://github.com/aticfps/kiyi-drift-ios/actions/runs/51300063561). iOS simülatöründe 169 çizim programının hepsi bağlandı (`BAD=0`). Oyuncu telefonda yarım saat denedi: "Yarım saattir deniyorum herhangi bir sorun yok". Kare süreleri sayıyla gelmedi.
- **Build 21** (önceki) (Güncelleme 48–51, kaynak main `d56b547`). 23 Aralık 2026 saat 10.38'de (Türkiye) Kıyı Drift Dahili grubu için `IN_BETA_TESTING` doğrulandı, [Actions](https://github.com/aticfps/kiyi-drift-ios/actions/runs/51273276435). Oyuncu telefonda denedi, görünmez binalar için "Düzelmiş" dedi. Kare süreleri ve ses düzeyi yorumu bekleniyor.
- **Build 20** (Güncelleme 37–47, kaynak **çalışma dalı** `19800d6`). 23 Aralık 2026 saat 08.03'te (Türkiye) Kıyı Drift Dahili grubu için `IN_BETA_TESTING` doğrulandı, [Actions](https://github.com/aticfps/kiyi-drift-ios/actions/runs/51248342230). Oyun dosyaları ilk kez şifreli: `KIYI_SEALED 560 files`, uygulamadaki anahtarla açıldı. Oyuncu denedi: birçok bina görünmüyordu (Güncelleme 48).
- **Güncelleme 53–57 main'de** (`0446bec`, 23 Aralık 2026, oyuncu onayıyla: "Maine al"). TestFlight'a gönderilmedi; Build 23 için ayrı onay gerekir. Telefonda denenmedi. Sonraki birleştirme için de yine ayrı onay al.
- **Yeni hedef: hayatta kalma oyunu.** Ne yapılacağı ve sırası `YOL_HARITASI.md` içinde. Aşağıdaki eski bölümlerde geçen "zombi, silah, açlık, envanter yok" kuralı kalktı; her biri kendi güncellemesinde gelir.
- **Build 18.** 22 Aralık 2026 saat 14.50’de (Türkiye) Apple `VALID` ve Kıyı Drift Dahili grubu için `IN_BETA_TESTING` doğrulandı. [Actions #17](https://github.com/aticfps/kiyi-drift-ios/actions/runs/51046365749), `macos-26`; kaynak `main` dalındaki `800f13b`. İçinde Güncelleme 1–11 var. Önceki: Build 17, `1c5d461`.
- Sonraki main birleştirmesi ve TestFlight gönderimi için ayrı ayrı oyuncunun onayını al.
- **Godot 4.8** ile 3372 kontrol geçti (Build 18'de 752), `FAILURES=0`. Hızlı koşmak için parçaları aynı anda çalıştır: `PART=fog`, `PART=ranks`, `PART=feats`, `PART=world`, `PART=places`, `PART=doors`, `PART=over`, `PART=worlds`, `PART=shelf`, `PART=flyover`, `PART=streets`, `PART=army`, `PART=tools`, `PART=stead`, `PART=haven`, `PART=skies`, `PART=bodies`, `PART=homes`, `PART=sight`, `PART=free`, `PART=tale`, `PART=title`, `PART=arrival`, `PART=radio`, `PART=papers`, `PART=people`, `PART=eden`, `PART=ends`, `PART=journey` (80 sn), `PART=soak`, `PART=game`, `PART=sky`, `PART=life`, `PART=wild`, `PART=undead`, `PART=farm`, `PART=craft`, `PART=map`, `PART=person`, `PART=folk`, `PART=events`, `PART=lasso`, `PART=garage`, `PART=arsenal`, `PART=living`, `PART=creative`, `PART=breakage` (hepsi ~70 sn; dört çekirdekte `wild` ile `sky`, `game` ile `undead` art arda gitsin, dörtten çoğu birden koşunca "ground is ready ahead of the car" yükten düşebiliyor). `PART` verilmezse hepsi art arda koşar (~70 sn).
- **8. aşama telefonda doğrulandı (Build 16, oyuncunun ekran görüntüsü, yaklaşık 7 dakika sürüş).** İlk dakika: 60 FPS, p95 23,2, p99 24,8, en uzun 231 ms. 7. dakika: 60 FPS, p95 22,8, p99 24,8, en uzun 27 ms. Isınma kaynaklı yavaşlama görülmedi, gölgelere dokunmaya gerek yok. Süreler işlemci tarafında iki kare başlangıcı arasıdır; p95'in 16,7'den büyük olması kare aralığı oynaması, ortalama 60. Telefon modeli ekran görüntüsünde yazmıyor, bellek ölçülmedi.
- **Main'de (22 Aralık 2026, oyuncunun onayıyla), Build 17'nin içinde:** zifiri gece ve yeni far sistemi, Güncelleme 1 (zaman, mevsim, hava), Güncelleme 2 (karakter, beden, hayatta kalma modu), Güncelleme 3 (ilk gün), Güncelleme 4 (inşaat), Güncelleme 5 (gerçekçi dünya), Güncelleme 6 (araba), Güncelleme 7 (av ve balık), Güncelleme 8 (zombiler), Güncelleme 9 (derinlik), `YOL_HARITASI.md`. Hepsi aşağıda.
- **Main'de ve Build 18'in içinde ayrıca:** Güncelleme 10 (çalışma masası, yeni yapım ve çanta ekranı, gövde arkasında görünme) ve Güncelleme 11 (oyuncunun Build 17 notları). Oyuncu Build 17 için "Oyun gayet akıcı, başlangıç için iyiyiz" dedi. Kare süreleri sayıyla henüz gelmedi.
- **Main'de (22 Aralık 2026, oyuncu onayıyla), TestFlight'a gönderilmedi (Build 19 için ayrı onay gerekir):** Güncelleme 12 (malzeme ve eşya çeşidi), 13 (harita), 14 (seviye kilitleri ve mantık hataları), 15 (gizlilik ve ev güçlendirme), 16 (ruh hâli), 17 (karakter oluşturma), 18 (başka insanlar), 19 (olaylar), 20 (araç çeşidi), 21 (beslenme ve silahlar) ve 22 (yaşayan dünya), aşağıda.
- **Main'de (22 Aralık 2026, `1ce2e29`, oyuncu onayıyla) ayrıca:** Güncelleme 23–28.
- **Main'de (22 Aralık 2026, oyuncu onayıyla) ayrıca:** Güncelleme 29–36. Çalışma dalı main ile aynı.
- **Build 19** (Güncelleme 12–36, kaynak `10ced3f`). 23 Aralık 2026 saat 01.06'da (Türkiye) Kıyı Drift Dahili grubu için `IN_BETA_TESTING` doğrulandı, [Actions #22](https://github.com/aticfps/kiyi-drift-ios/actions/runs/51177340902). Oyuncu telefonda denedi: "Oyun şu an bile tek kelimeyle muazzam"; takılma çok az, hafif bir kasma hissi kaldı (Güncelleme 37a bunun için). Kare süreleri sayıyla gelmedi. Arşiv artık **imzasız** alınıyor (`CODE_SIGNING_ALLOWED=NO`), çünkü otomatik imza her çalıştırmada yeni bir geliştirme sertifikası açıyordu ve hesaptaki sınır doldu (#21). Tek imzayı `ci/resign_upload.sh` geçici dağıtım sertifikasıyla atar; uygulama kimliği profilden okunur. **Her derlemeden önce** en az bir kez `PART` vermeden, Mac'in yaptığı gibi tek süreçte koş.
- **Main'de (`cfa578b`, oyuncu onayıyla):** Güncelleme 37. Build almadan önce bütün testleri temiz bir kopyada tek süreçte bir kez çalıştır.
- **Oyuncunun 22 Aralık gecesi verdiği talimat:** yol haritasındaki güncellemeleri sırayla, teker teker bitir; hata düzeltmeleri için sorma. Main ve TestFlight bu talimatın içinde değil, onlar için yine onay al.
- **Build 17'nin içinde ayrıca:** sürüşe başlarken donma düzeltmesi, menüdeki dikey çizgiler ve küçük kusurlar (aşağıda).
- Derleme iOS 26.5 SDK ile yapıldı. Çalıştırmanın uyarısına göre Nisan 2027'den itibaren iOS 27 SDK gerekiyor.

### Ateş edince donma (Build 26, IMG_6375)

- **Belirti:** oyuncu, yaratıcı mod: "Her atista cokuyor iki kez girip denedim". Telefonun kaydı çökme değil donma gösterdi (`0x8BADF00D`): ana iş parçacığı `_physics_process` içinde, beş GDScript işlevi derinde.
- **Sebep:** `undead.add()` bir bölgenin sayısını "Dünyadaki zombi" payından bir kez daha geçiriyordu. Pay 1,7 iken ("Çok" ya da ZOR) her gelen ve gidenle sayı 1,7 katına çıkıyordu; ölçüm: üç kısa yürüyüşte 971 milyon. Atıştan sonra `ask_around()` her biri için zar atıyor. Sayı kayda da yazıldığı için her açılışta yeniden oluyordu. Pay 1 iken görülmez, eski testler yalnız onu deniyordu. Hata Güncelleme 17'den beri var.
- **Düzeltme:** `shift` artık baş sayısı (`moved()`), pay yalnız doğal kalabalığa uygulanır (`count()`), bir bölgede en çok `FULL` (80). `mend()` bozulmuş kayıtları açılışta onarır. Aynı deneme: en çok 3, atış donmadan bitiyor.
- **Kanıtın sınırı:** donma Build 26'nın koduyla burada üretildi ve telefon kaydındaki çağrı derinliğine uyuyor; oyuncunun ayarının "Çok" olduğu doğrulanmadı. Oyuncu yaratıcı modda olduğunu doğruladı, zombi ayarını söylemedi. Build 26'nın koduyla yaratıcı modda dört deneme (yürü, 9 kez ateş et): "Yok" (varsayılan) ve "Normal"de donma yok, en uzun bekleme 34 ms; "Çok"ta sayı 12,7 milyara çıkıyor ve ilk atışta kilitleniyor. Main'de "Çok" ile en büyük sayı 5, en uzun bekleme 26 ms. Oyuncunun ayarı "Çok" değildiyse başka bir sebep daha aranmalı.
- Denetim: `tests/undead.gd`, payı 0,5, 1 ve 1,7 ile. **Zorluk çarpanı olan her şeyi yalnız 1 ile deneme.**

### Kement (25 Aralık belgesi 2, 7. aşama)

- **Eşya:** 9 ip, 0,6 saat, masa istemez, 2. seviye. Düğme basılı tutulunca ÇEVİR, sonra FIRLAT; tutunca ÇEK, boş ipte TOPLA. Aynı anda bir ip (`life/lasso.gd`, `state`: "", fly, back, held, tied).
- **Kim kimi çeker:** ağırlık ve yorgunluk (`pulls`, `TIRES`). Ayı tutulmaz, domuz ve kurt döner (`FIERCE`), küçükler ve kuşlar ilmekten kayar (`SLIPS`). Yorulan evcil hayvan SÜRÜNE KAT ile sürüye girer. Zombi bacağından yakalanır, çekilince düşer. Hayvan leşi ve ceset sürüklenir.
- **Bağlama:** ağaca, direğe ya da arabaya. Bağlarken yükü gövde taşır. Kayda yalnız ip girer, ipteki hayvan girmez.
- **İp:** 12 nokta (`POINTS`), ilmek 10 parça. Kendi zarı var (`dice`). Gövdelerin etrafından dolanır (`bends`), içinden geçmez.
- **İlmeğin yeri:** `wild.collar()` hayvanın boynunu çizildiği filmden okur (`necks`: NECK ve NAPE sütunları), her karede. Boyun ölçüleri `wild.NECKS` tablosunda; **hayvan modeli değişirse tablo da değişmeli**, `tests/lasso.gd` `necks()` yeniden ölçer ve farkı yazar. Zombi ve cesette ayak bileği (`lasso.grip`, `undead.bones`, `undead.bones_lying`). İp ilmeğin oyuncuya bakan kenarından çıkar (`knot`).
- **Kol:** ip önce kalçanın yanında çevrilir, güç arttıkça baş üstüne çıkar (`aloft`); el hiçbir an sıçramaz (testi var). Tam güç 1,45 sn.
- **Ses:** 16 kayıt (`rope_*`), CC0, kaynakları README'de; kesim `deney/b5_kement/sesler.py`.
- Denetim: `PART=lasso`. Çekim: `deney/b5_kement/kement.gd` (SAHNE=geyik, agac, zombi, yuk, surek, domuz) ve yakın plan `boyun.gd`. Çekimde sahneyi her karede sakinleştirirken yakında zombi ya da kurt bırakma: hayvan her karede yeniden ürker ve hışırtı tekrarlar.
- **Yapılmadı:** zombiyi köprüden aşağı çekme, ipteki hayvanın kayda girmesi.

### Elektriğin kısa süre geri gelmesi (25 Aralık belgesi 2, 7. aşama)

- **Olay:** `life/surge.gd`. Yalnız gece, oyuncu bir kasabadayken. Son olaydan 4 ile 8 gün sonra sırası gelir (`REST`), sonra gecenin her saatinde %30 (`CHANCE`); aynı kasabada en az 10 gün (`SAME`). Gün ağarınca biter. Kayda yalnız sıradaki gün ve kasabaların son günü girer. Kendi zarı var (`dice`, 1313); testler `Surge.share=0.` ile kapatır.
- **Üç sebep, oyuncuya söylenmez:** `grid` %62, 16-40 sn, mahalle mahalle gelir ve gider; `backup` %24, 10-26 sn, unutulmuş jeneratör bir ya da iki mahalleyi besler; `strange` %14, 4-9 sn, her şey aynı anda yanar ve söner, radyolar sayı okur (PROJE EDEN'e açık kapı).
- **Mahalle:** dünya 52 metrelik karelere bölünür, 6 devre (`circuit()`). **Aynı hesap `world/house.gdshader` içinde de var; birini değiştiren ötekini de değiştirir** (testi var).
- **Işık:** sokak lambalarının yere ve duvara düşen ışığı tek bir küçük resimde toplanır (`world/glimmer.gd`, `town_light`), `world/beams.gdshaderinc` okur; yalnız bir şey değişince yeniden çizilir, elektrik yokken hiç çalışmaz. Ampuller `world/halo.gdshader`. Pencereler, tabelalar ve vitrinler evin gölgelendiricisinde (`tag.x=7` tabela). Trafik ışığı önce kırmızı, sonra yanıp sönen sarı.
- **Evin içi:** bazı odaların lambası ve açık unutulmuş televizyon (`room()`): duvara mavi ışık, camında kar (`world/snow_screen.gdshader`).
- **Etkisi:** yanan lamba 52 metreye kadar zombileri çağırır; altındaki oyuncu uzaktan görülür. Radyodan yarım cümle, `life/airtime.gd` kayıtlarından.
- **Yaratıcı mod:** palette "Elektrik gelsin". Denetim: `PART=surge`. Çekim: `deney/b5_elektrik/kare.gd` (TV=1 televizyonlu ev, X ve Y yer, NEDEN sebep).
- Işık haritası bütün ışıklı gölgelendiricilere bir doku daha ekledi (sınır 16); "Apple graphics" bağlama işi temiz (207 program, `BAD=0`, 26 Aralık 2026).

### Bölgesel hasar ve nişan (25 Aralık belgesi 2, 6. aşama)

- **Bölgeler:** `life/parts.gd`, 11 bölge (baş, boyun, gövde, kollar, eller, bacaklar, ayaklar). Her bölge iskeletin eklemlerine bağlı kapsül; isabet o anki duruşa göre bulunur (`undead.touch()`). Yerdeki serbest beden de aynı yoldan. Yakın dövüşte çizgi, hareketin geldiği yerden gelir (`fight.blow_on()`), mermide namludan (`line_up()`, `trace()`); kolu geçen mermi gövdeye sürer.
- **Nişan:** vuruş düğmesinin solundaki figür (`screen.aim_button()`): GÖVDE, BAŞ, KOLLAR, BACAKLAR. Altın hedeflenen, kırmızı gerçekten vurulan bölge; hedefin üstünde dört küçük köşe. Yeni oyunda ve ölünce gövdeye döner (`fight.clear()`). **Testte `stand()` nişanı sıfırlar; `aim_` sonra verilir.**
- **Zombide sonucu:** her zombide `parts` (bölge başına biriken zarar) ve `code` (eksik uzuv sayısı, gölgelendiriciye gider). Bacak .42: topallar, tırmanamaz; .95: öne kapaklanır, sürünür. Kol .5: sarkar, tutması ve kapıya vurması zayıflar. Kesici .7: uzuv kopar. Saçma yalnız ilk 4 metrede koparır. Tek mermi koparmaz. Baş ancak ölürken kopar: yandan kesik %75, yukarıdan balta %20, yakın saçma %70.
- **Çizim:** `life/parts.gdshaderinc` kesilen yerden sonrasını toplar, kesit yüzü çizer; kopan parça aynı ağın yalnız o bölümüdür (en çok 14, `undead.PIECES`), kayda girer. Yalnız KAN: Tam iken görünür; diğerlerinde kol sarkar, oyun etkisi aynıdır. `INSTANCE_CUSTOM.z` tam kısmı `code`, kesri iki an arası; yarım duyarlıkta sığar (`PART=undead` arar).
- **Denge:** gövdeye nişanda eskiye yakın tutuldu (`deney/b5_bolge/vurus.gd`, eski ve yeni ağaçta). Balta 1,05 → 1,20, mavzer 1,83 → 1,97 (3 m); hafif makineli 14 m'de .38 → .35. Başa nişan tabancada 3 m'de %98, 14 m'de %27 isabet.
- **Yaşayan insanlar:** bölge zararı var, uzuv kaybı yok. **Yapılmadı:** hayvanlarda bölge yok.
- **Mızrak hatası:** fark etmemiş zombiye çömelerek saplama betik hatasıyla boşa gidiyordu; düzeldi, testi var.
- Çekim: `deney/b5_bolge/bol.gd`. Denetim: `PART=undead` (`parts`), `PART=game` (düğme yerleri).

### Zombiye çarpma, kan ve araç kiri (25 Aralık belgesi 2, 5. aşama)

- **Serbest beden:** `life/limp.gd`, 13 nokta ve kemik boyları. Çarpılan zombi kaputtan aşar, camı çatlatır, kayar, ağaca çarpar, düştüğü gibi kalır; ölmediyse yattığı yerden kalkar. Aynı anda en çok 6 beden (`undead.LOOSE`), saniyede 60 kez, arabanın yanında 120 kez hesaplanır. Bu buluttaki işlemcide beden başına adım 85–165 µs; telefonda ölçülmedi.
- **Arabanın biçimi:** `drive/makes.gd` içinde türe göre `rings` (dışbükey parçalar) ve kamyonet kasası için `walls`. Model değişirse bunlar da değişmeli; `PART=undead` "the car they meet is the one that is drawn" arar.
- **"Arabanın içine giriyorlar" (oyuncu):** doğruydu. Bedenin araba yakınındayken sac içinde kalan payı araba, kamyonet ve minibüste %5, %10 ve %14'tü, şimdi yaklaşık %0,1. Sebepler: çatı 17 cm alçak sayılıyordu, kol ve bacakların ortasına bakılmıyordu, beden geç serbest kalıyordu, çizim geriden geliyordu.
- **Eski çizim hatası (main'de hâlâ var):** motor, zombi ve hayvan `MultiMesh`'lerini ikinci kez yumuşatıyordu; hepsi bir an geriden çiziliyordu. **Yerini `_process` içinde kendimiz hesapladığımız her `MultiMeshInstance3D` için `physics_interpolation_mode=PHYSICS_INTERPOLATION_MODE_OFF` ver.** Hesaplanan satırlara bakmak bu hatayı göstermez, çekilen kareye bak.
- **Kan:** `life/stains.gd` yerdeki damla, sıçrama, sürtme ve göller (en çok 220). Kurur, günlerle ve yağmurla silinir, kayda girer. Kendi zarı var (`life.stains.dice`). Yara bölgesi ve üst baştaki kan `figure.gdshader` ve `husk.gdshader` içinde. Ana menü ayarlarında **KAN**: Kapalı, Az, Tam (`game.gore`).
- **Araç kiri:** `drive/grime.gd`: çamur, toz, çarpılan yerde kan, çatlak ön cam. Aracın kendi yerinde tutulur, kayda girer. Yağmur yıkar (kan 2,5–5 dakika, tam çamur 7 dakikaya kadar), su geçişi alt yarıyı temizler. Cam ancak onarılınca düzelir.
- **Yapılmadı:** duvarda kan yok; hayvanlar serbest bedene geçmez; bedenlerin kol ve bacakları birbirinin üstüne binebilir.
- Çekim ve ölçüm: `deney/b5_carpma/` (`film.gd`, `kan.gd`, sac içinde kalan pay `girme.gd`, süre `sure.gd`). Denetim: `PART=undead` (`limp`, `dirt`), `PART=title`, `PART=worlds`.

### Kapılar ve araca binme (25 Aralık belgesi 2, 4. aşama)

- **Araç:** `drive/doorway.gd`. Oyuncu kapıya yürür, açar, bacak ya da kalça önce olmak üzere oturur, kapıyı çeker; inişte tersi. Aceleyle ve yaralıyken ayrı hareketler. Yerler `drive/makes.gd` içinde araca göre (araba, kamyonet, minibüs); eğimde aracın kendi düzleminde. Hareketin yazılışı `life/staged.gd`: kalça, ayak ve el izleri aracın metresiyle. Sağdan binince sürücü koltuğuna kayar, sürücü kapısından iner. Araç kendi kendine kayarsa hareket kesilir.
- **Kapılar:** `life/leaf.gd` tek kanat (menteşe, hız, araya giren varsa durma), `life/leaves.gd` evlerinki, `life/builds.gd` `swing()` oyuncunun yaptıkları. Kanat artık yarım saniyede döner: `passable()` ancak yarıdan sonra doğru. **Testte kapı açıp hemen geçme;** önce `builds.turn_doors(.05)` döndür.
- **El ve adım:** `life/grip.gd` tarzı seçer (düz, avuçla, sessiz, aceleyle, ağır) ve kapıya yürütür; `life/motion.gd` `hold_on()` eli kolda, `tread()` tabanı yerde tutar. Kilitli kapı zorlanır, omuzla kırılan kapı `ram()`. Yürümek her an işi bırakır.
- **Oyuncunun geri bildirimi:** "oyuncu kayıyor kapı açarken o saçma" → tabanlar 1,7 m'ye kadar sürükleniyordu, şimdi en çok 5 cm (`tests/doors.gd` sınırı 6 cm). "Arabaya binerken dınt diye bi ses geliyo" → kayıtlardaki çınlayan mandal; gıcırtılar ve metal mandal tamamen çıkarıldı. **Kapı sesine çınlayan kayıt koyma;** `deney/b5_kapi/cinlama.py` uzayan tonları bulur, `sesler.py` sesleri kayıtlardan yeniden keser.
- **Ses oyunu etkiler:** çarpılan kapı 12 m içinden duyulur, çömelerek kapatılan duyulmaz.
- **Yapılmadı:** dünyadaki büyük garaj kapıları kapalı kalır, evlerin iç oda kapıları açık durur. Kayan market kapısı yazıldı ve testte, ama görüntüyle bakılmadı.
- **Bilinmeyen:** `creative` testindeki koşu bir kez 4,8 m'de durdu (beklenen 7,3), sonra üç denemede ve ayrı bir betikte tekrarlanmadı. Test artık yolu kesen şeyi yazar (`in his way`).
- Çekim: `deney/b5_kapi/ev.gd` (kapı), `bak.gd` (araba). Denetim: `PART=doors`, `PART=stead`, `PART=game`, `PART=life`.

### Hasar alma hareketleri (25 Aralık belgesi 2, 3. aşama)

- **İskelet:** 13 yerine 17 eklem (`life/figure.gd` `BONES`): bel, boyun ve iki el eklendi. `ORDER` ana eklemden başlar. Yaşayanların gölgelendiricisi `bones[54]`, zombi filmi 51 sütun.
- **Seçici:** `life/hurts.gd`, bütün canlılar için tek yer. `choose()` darbenin yönü, sertliği, silah türü, yeri, hız, yara ve ağırlıktan birini seçer; son iki tepki seyrek gelir. `beast()` hayvanlar için aynısı.
- **İnsan ve zombi:** 12 tepki (`ALL`): twitch, nod, bow, jolt, spin, reel, stagger, fold, arch, lurch, knee, trip. `put()` duruşun üstüne koyar, `where()` ayakları yere sabitler, `travel()` gövdeyi taşır. Ayak kayması en çok 8 cm, koşarken takılmada 2 m'de 20 cm.
- **Oyuncu:** `motion.struck()`. Üst üste darbe en çok 3 tepki tutar ve giderek hafifler; yürürken kendi adımı korunur, kontrol kesilmez.
- **Hayvan:** `wild.flinch()`, `limbs.gd` içinde 9 film (`HURTS`). Değişince `deney/v3_hayvan/yaz.gd` ile `life/gaits.res` yeniden yazılır. Satır sayısı üç yerde: `ROWS`, `beast.gdshader`, `beast_ink.gdshader`.
- **Tuzak:** `INSTANCE_CUSTOM` yarım duyarlıklıdır, 2048'den büyük tam sayılar bozulur. Zombi satırları bu yüzden `Husk.HALF`'tan (1536) iki yana sayılır; gölgelendiricilerdeki `HALF` ile aynı kalmalı.
- **Çekim:** `deney/b5_hasar/` (`zombi.gd`, `insan.gd`, `hayvan.gd`, ölçüm `olc.gd`). Denetim: `PART=bodies` (`hurts`), `PART=undead`, `PART=wild` (`struck`).

### Yeni sis (25 Aralık belgesi 2, 2. aşama)

- `world/fog.gd` ve `world/fog.gdshader`, eski `mist.gdshader` örtüsünün yerine. Sis arazide durur: çevrenin 32×32'lik küçük haritası (yükseklik, nem, orman) karede en çok 10 hücre doldurulur. Çukur ve su üstünde koyu, sokakta ince; uzakta artar, rüzgârla akar, far ve fenerle aydınlanır, bina ve ağaçlar içinde erir.
- Yoğunluk ve gecelik pay `world/weather.gd` içinde; bina içinde `indoors.closed_in()` ile kesilir.
- Yazılımla çizimde süre: eski örtü 11,7 ms, onaylanan ağır örnek 27,7–35,9 ms, oyuna giren hafif sürüm 11,6–11,9 ms. Telefonda ölçülmedi.
- Denetim: `PART=fog`.

### Hızlı düzeltmeler (25 Aralık belgesi 2, 1. aşama)

- **Hayvana çarpma ağırlığa göre:** `wild.deadly(kg)` = 4 + 0,6·√(kg−10) m/s (en çok 17). Zarar, hızın buna oranının karesi. Ölmeyen hayvan savrulur (`a.thrown`), kanar ve kaçar; 0,8 saniye yeniden çarpılmaz.
- **Kapı kimsenin içinden kapanmaz:** `indoors.held_open(k)`; eşikte zombi ya da insan varsa "Kapı kapanmıyor, arada biri var".
- **Başarım sayfasının arkasındaki arazi çizilmez:** `coarse.hide_land(yes)`.
- **Gerçek hata, Build 25 ve 26'da var:** ana menüden başarımlar açılınca menü sahnesi ve müziği tamamen kapanıyor, geri dönünce de gelmiyordu. `on_action` içinde "feats" ve "feats_back" artık sahneyi kapatmıyor.
- Denetimler `tests/wild.gd`, `tests/undead.gd` ve `tests/title.gd` içinde.

### Silah hissi (25 Aralık 2026)

- **Silahın kendi kemiği var** (`Figure.GUN`, on dördüncü; gölgelendiricide `bones[42]`). Silah gövdeden tutulur, iki el ona gider: `Figure.shoulder()`, `arm()`, `spot()`. Silahın kendi uzayında sağ avuç sıfır, namlu −Z. Yerler `spots` içinde: `butt`, `fore`, `mag`, `bolt`, `breech`, `eject`, `muzzle`. Modeller `forge()`. **Silahı ön kola geri bağlama:** oyuncu "Kollar durmadan aşağı inip çıkıyor" dedi.
- **Duruşlar** `Motion.HOLD` (nişan, hazır, taşıma, koşu, doldurma), yerine koyan `bear_gun()`, gövde `with_gun()`, doldurma `FILLING`, geri tepme `KICK`. `hunt.poised`: son nişandan sonra silah yaklaşık 3 sn omuzda, sonra yarı aşağıda, sonra taşımada. İki atış arasında el ölçümü: avcı tüfeği 74 → 5 cm, tabanca 55 → 4 cm.
- **Zombilerin hazır hareketleri 13 kemik kullanır** (`husk.gd`, `F.BONES*3`); `Figure.rows` artık daha uzun, tabloya bütününü koyma.
- **`life/blast.gd`:** alev, kısa ışık, duman, kovan, yüzeye göre çarpma, titreşim (yalnız telefon), yankı (ev, şehir, orman, açık), doldurma sesleri. Hepsi iki çoklu örnek ağı; menü örtüsü altında ısıtılır.
- **Bir silahın sesi her atışta aynı:** `throats.hush` süresince zombi sesi patlamaya girmez, sonrasını bekler; çarpma sesi 0,2 sn sonra ve hafif gelir; `shot_*` perdesi neredeyse sabit. Oyuncu revolverde duymuştu, sebep zombinin bağırmasıydı. Atışlar arasındaki fark yedi silahta en çok 1,5 dB.
- Silahlı başka insanlar aynı tutuşu ve tabanca sesini kullanır; alev ve duman yalnız oyuncuda.
- Testler: `tests/arsenal.gd` `held()`.

### Açılıştaki nadir çökme (25 Aralık 2026)

- **Belirti:** ARM'da `craft` ve `events` parçaları yaklaşık 150 açılışta bir, ilk saniyelerde `signal 11` ile kesiliyordu; hep yolların ilk planlanışında (`ranks.gd` `survey`). Eski bir hata, `fe31d7d` ile de oluyor.
- **Sebep Godot 4.8'in kendisinde:** türü yazılmamış bir işlem (`a.x+b`) ilk çalıştığında motor, nasıl yapılacağını kodun içine not eder ve "hazır" işaretini adresten önce koyar (`gdscript_vm.cpp`, `OPCODE_OPERATOR`). İki çekirdek aynı satırı ilk kez aynı anda çalıştırırsa biri boş adrese gider. Kanıtı `deney/yaris_kaniti.gd`: 108 denemenin 102'si çöktü; aynı kod önce bir kez tek çekirdekte çalışınca 96'da 0, türler yazılınca 74'te 0.
- **Önlem:** oturumun ilk işini tek çekirdek yapar. `Ranks.survey` önce her boydan bir yeri, `World.practise` ilk parçayı tek başına hesaplar. Açılış süresi aynı kaldı (Linux'ta 7,5–8,3 sn, sonra 7,5–7,6 sn). ARM'da önlemle 3102 açılışta 0, önlemsiz 2728 açılışta 2 çökme. Son deneme en sık çöken düzende yapıldı (`craft`/`events` açılışı, 16 iş, Actions 51819225545): önlemsiz 1323 açılışta 9 çökme, **önlemle 1504 açılışta 0**. Önlem işe yaramasaydı bu sonucun şansla çıkma olasılığı yirmi binde birden az. Kapandı.
- **Ders:** yeni bir işi aynı anda birçok çekirdeğe vermeden önce bir kez tek çekirdekte çalıştır; işçilerde koşan sık kodda türleri yaz.

### Ücretsiz model denemesi (25 Aralık 2026, beşinci adım)

- **Karar: bugünkü modeller kalıyor.** Poly Haven'ın CC0 kanepe, koltuk, masa, sandalye ve bitkisi 330–690 üçgene indirildi, oyunun renklerine boyandı ve aynı odada, aynı ışıkta gündüz ve gece çekildi. Bu piksel boyunda yuvarlak hatlar lekeye dönüyor; düz kutulardan kurulan mobilya daha okunaklı ve daha hafif (kanepe yaklaşık 72 üçgen).
- **Ders:** bu görüntüde ayrıntı değil, belli köşeler ve birbirinden ayrı renk yüzeyleri iş görür. Eşya güzelleştirilecekse `Rooms.thing` içindeki kutularla yapılmalı.
- **İnsan, zombi ve hayvan** için oyunda deneme yapılmadı: bulunan ücretsiz seçenekler oyuncunun onayladıklarından açıkça iyi görünmedi. Bir hareket eksik kalırsa lisansı CC0 ya da MIT olan kaynaklara bakılabilir.
- **Lisans uyarısı:** Quaternius'un yeni paketleri artık CC0 olmayabilir, yeniden dağıtımı yasaklayan kendi lisansı var (arama özetinden, sayfada doğrulanmadı). Depo herkese açık: dosyası paylaşılamayan hiçbir model buraya konmaz.

### Piksel görünüm kalıcı (25 Aralık 2026, 25 Aralık belgesinin dördüncü adımı)

- Ana menü "Ayarlar" sayfasındaki ve mola ekranındaki piksel düğmesi, `pixel_style`, `show_pixels()`, keskin çizim yolu, kök ekranın MSAA'sı ve yumuşak kar tanesi kalktı. Kök ekran hiç 3B çizmez (`coarse.setup`), dünya yalnız `drive/coarse.gd` içinde çizilir.
- **Eski ayar dosyası:** `pixel=false` yazan dosya sorunsuz açılır, görüntü piksellidir, öteki ayarlar kalır; ilk kayıtta bu satır silinir (gerçek görüntüyle denendi). Oyun kayıtlarında bu ayar hiç yoktu.
- Ses, müzik, kamera ve gösterge ayarları aynen durur.

### Bina içi görüş (25 Aralık 2026, 25 Aralık belgesinin üçüncü adımı, oyuncunun onayıyla: "Beğendim ben bunu")

- **Kural:** görmediği oda karanlık, bir kez baktığı oda loş (`RECALLED`), dışarısı kapı ve pencereden göründüğü kadar aydınlık (`ABROAD`). Duvar arkasındaki zombi, insan ve hayvan çizilmez. Bildiği odalar kayda girer (`looked`).
- **Duvarlar eğri kesilmez.** Yalnız içinde durduğu odanın önündeki duvar baştan sona alçalır (`SAWN`), bir de gördüğü bir zombiyi kapatan duvar; diğerleri tavana kadar tam boy, kapıların üstü de duvar (`Rooms.lintel`). Çerçeve, kapı kanadı, resim ve perde borusu duvarıyla birlikte iner. Oyuncunun geri çevirdikleri: iç duvarların yarım kalması ("iç duvarlar tavana kadar değil bazıları yarıya kadar") ve tam boy ama noktalı saydam duvar ("Bu olmadı bence").
- **Kod:** `life/sight.gd` gözün çevresindeki duvarları tek satırlık bir haritaya yazar (yalnız 3 cm yer değiştirince ya da kapı açılıp kapanınca), bilinen odaları tutar, hangi duvar parçasının ineceğine karar verir (`hides`). `world/sight.gdshaderinc` bunu gölgelendiricilere verir; `coast`, `light` (nesneler), `husk`, `husk_ink` ve `rooms` kullanır. `world/cutaway.gd` dışarıdan bakınca yalnız bilinen odaları gösterir, girip çıkarken çatı kesimi ikisi arasında devredilir (`handed`, `leaving`).
- **Fener üst katta alt katın dış duvarını aydınlatmaz** (`under_floor`, `world/beams.gdshaderinc`).
- **Orta kattan inerken** (üç katlı binalar ve EDEN) yukarı çıkan merdiven karakteri kapatıyordu; inerken ve merdivenin arkasındaki sahanlıkta artık çizilmez (`clear_stairs`, gölgelendiricide `flight_high`). EDEN'de kimse artık kendi odasının dışında, duvarın öbür yanında durmaz (`depths.spot`).
- **Bakılan yerler:** ev, apartman, belediye, fabrika, EDEN'in üç katı (yer altı). Bakılmayan: dükkân, sığınak, çiftlik binaları.
- **Testler:** `PART=sight` (18 kontrol): 714 odada 14.777 bakış düz çizgi hesabıyla aynı, bir bakış bu makinede en çok ~1 ms.
- **Bilinen:** merdivende kat değişirken görüntü bir anda değişir (eskiden de öyleydi). Yüksek mobilya onu yine kapatabilir. İç kapılar kapanmaz.

### Yakın dövüş hissi (25 Aralık 2026)

- **`life/bout.gd` vuruşların tablosu:** `MOVES` on beş hareket (hazırlık, ara, temas, sonrası; elin yeri, aletin ucu ve ağzı, gövde), `WAYS` hangi silah hangi hareketleri sırayla yapar, `hold` temasta ne kadar durur, `force` ne kadar iter. Yeni yakın dövüş silahı: `fight.gd` `HAND`'e ve `WAYS`'e satır.
- **Kollar açık savrulur, geri kısma:** oyuncu ilk önizlemede "Dirsek sanki vücuda fazla yakın gibi o tam savurma hissi yok" dedi. `Figure.stretched()` eli omuzdan, iki koldan önce düzleşenin izin verdiği yere kadar uzatır; `stretch` payını `moment()` verir. Hedef yakınsa `Motion.room` payı kısar, iki elli silahta yarım adım geri çekilir.
- **Alet kendi kemiğinde** (`Figure.GUN`, silahlarla aynı), `Figure.wield()`. Sol elin yeri `WAYS.left`. Vuruş yokken alet eskisi gibi elde sarkar; vuruştan sonra 2,6 sn hazır duruş (`GUARD`).
- **Hasar temas anında:** `Bout.at(hareket)`. Vurunca `blow.stop` kadar durur (0,035–0,12 sn), sonra `Bout.through()` payı kadar ilerler; ıskalayınca durmaz. Testlerin elle kurduğu `move`'suz vuruş eski 0,6 anını kullanır.
- **Çıplak el:** silah yokken ve zombi yakınken büyük düğme YUMRUK olur: `jab`, `cross`, `hook`, `kick`. Yakında kimse yoksa çalışmaz.
- **Zombinin tepkisi:** `undead.reel()` tepkiyi `life/hurts.gd`'den alır ("Hasar alma hareketleri"); düşerken `falls_by()` ile darbenin yönüne döner. `husk.gd` film tablosu 2560 satır (sınır 3584, `Husk.HALF`).
- **Sesler:** `blow_*` (kesici, ahşap, demir, sivri, yumruk, tekme), `swing0-2`; duvar ve ağaca vurunca `fight.clash()` yüzeyin sesini çalar. Sesi `Fight.knock(tür)` ile iste, `army` testi metin önekini tanımaz.
- **Kalan:** yakın dövüş silahı taşıyan haydutlar eski `slash` hareketini yapar. Kare hızı ve titreşim telefonda ölçülmedi.
- Testler: `tests/undead.gd` `bouts()` (her silahın her hareketi: iki el alette, hasar temasta, duruş süresi, tepkinin yönü, boşa vuruş).

### V3, 1. adım — Hareketler (24 Aralık 2026, oyuncunun onayıyla: "Evet, hareketleri ekle")

Main'de (24 Aralık 2026); TestFlight'a gönderilmedi, telefonda denenmedi. V3 sırası: hareketler (bitti) → insan modelleri → zombiler, Runner ve gece gözleri → hayvanlar → yollar → başarımlar. **Her adım için önce önizleme, sonra oyuncunun onayı.**

- **Yürüyüş** kaydedilmiş bir adımdan gelir (Quaternius, `Walk_Formal_Loop`, CC0): `life/motion.gd` `TIP`, `FORTH`, `UP` tabloları ve `stroll()`. Clip dosyası oyuna girmez, yalnız bu sayılar. Kolların salınımı kayıttakinden fazla, ayağın kalkışı biraz daha azdır. Basan ayak sabit kalır.
- **Koşu ve hızlanma eski harekettir** (Güncelleme 66 öncesi açı tabloları): `HASTE`, `RUN`, `dash()`. Yürüyüşle arasını `hurry()` (1,6–2,1 m/sn) açar. Koşuyu ayak hesabına çevirme, oyuncu istemedi.
- **Yokuş:** `Motion.ground` verilirse `plant()` her ayağı altındaki gerçek zemine koyar, kalçayı alttaki ayağın yettiği kadar indirir, tabanı eğime yatırır, adımı kısaltır (`stride_metres()`), gövdeyi eğer. Zemin `L.drawn` (chunk'ın 2 m üçgenleri); köprüde `walker.planks`; bina içinde ve suda yok. İnsanlarda 30 m içinde açık.
- Adım `Motion.travel(hız, dt)` ile ilerler; `tick(dt, pay)` resmin iki fizik adımı arasındaki yerini alır, ayak gövdenin gerisinde kalmaz.
- **`Walker.WALK` 2,3 → 1,5 m/sn.** Sonuçları: koşarak kovalayan yürüyen zombi (1,28) artık yük ya da kar altında yürüyeni yakalar; Runner (3,2) zaten koşmadan geçilmez. Koşu 5,25 aynı.
- **Zombiler değişmedi:** onların adımı `life/shamble.gd` içine ayrıldı, pişmiş duruşları öncekiyle bire bir aynı çıktı.
- **Ölçüm** (gerçek dünya zemini, 300 satırlık resimde piksel; önce → şimdi): dik yokuşta yürürken basan ayağın zeminden sapması ortalama 1,3–2,1 → 0,08–0,13; kayması kare başına 0,57–0,73 → 0,08–0,11. Düzde kayma aynı (0,05). **Koşuda ayak düzde önceki koşudan çok kayar** (0,2–0,3 → 0,7–0,8): eski hareketin bedeli, oyuncunun seçimi. Kişi başına hesap bilgisayarda 0,06 → 0,12 ms.
- Yokuş yukarı salınan ayağın burnu yere sürtmesin diye ayak eğimle biraz kalkar ve burun daha az iner (`plant()`, `stroll()`).
- Karşılaştırma çekimi: gerçek yürüyücüyle iki kopyada aynı yer (`deney/v3/film.sh`), zemin ölçümü `deney/v3/titre_gercek.gd`, zombi duruşlarının özeti `deney/v3/husk.gd`. Testler: `PART=bodies` (dört eğim, üç hız). Yürüme yavaşladığı için `tests/undead.gd` içinde "yürüyen zombiyi geride bırakır" sınırı 6 → 5 m; zombi sesi sayımı zara bağlıydı, 100 yerine 300 saniye ölçülür.
- **Bilinen sınır:** `PART=bodies` dik yokuşta (%45) yürürken ayağın %15'e kadar kaymasına izin verir (ölçülen %9,5; düzde %2–3).

### V3, 6. adım — Başarımlar ve üç yeni mekanik (24 Aralık 2026, önizlemeden sonra oyuncunun onayıyla: "Evet ekle")

Main'de; TestFlight'a gönderilmedi, telefonda denenmedi, FPS ölçülmedi. Dışarıdan varlık yok. Önizleme parçaları `deney/v3_basarim/` içinde kaldı (eski hâl, oyuna alma).

- **Başarımlar:** `life/feats.gd` 50 başarım, 7 grup, 3 zorluk, gizliler. Oyuncuya aittir, hayata değil: `user://feats.cfg`. Yaratıcı modda kazanılmaz; ekransız testlerde dosya kullanılmaz. **Steam:** `outside` (id alan, başarınca `true` dönen fonksiyon) ve `owed` (henüz iletilmeyenler); kimlikler aynı kalmalı. `drive/plaque.gd` üstten inen bildirim (kovalanırken, uyurken, sayfa açıkken bekler), `drive/honours.gd` sayfa (ana menü ve mola), simgeler `art/feats.png` (çizen: `deney/v3_basarim/simge.py`).
- **Koşullar tek yerde:** `life/deeds.gd`. Yarım saniyede bir bakar (`tick`), gerisi olay yerlerinden çağrılır (`struck`, `drove`, `healed`, `made`, `searched`, `heard`, `lightning`…). Süren sayımlar kayıtla saklanır; ölünce "ölmeden" isteyenler baştan başlar (`died`, `revived`). Eski kayıtta zaten yapılmış hikâye işleri açılışta sayılır (`remember`). Yeni başarım: `ALL`'a satır, simge, `deeds.gd`'de koşul, `tests/feats.gd`'de test.
- **Araç parçaları** nereden söküldüğünü taşır (`from`, kayışta `belt_from`); arabanın kendi parçasında yoktur.
- **Sessizlik** (`life/hush.gd`): `through()` sesin kalan payıdır. Gök gürültüsü duyulduktan sonra yaklaşık dört saniye, yağmur, rüzgâr, ırmak ve helikopter örter; rüzgârsız gecede ses 1,3 kat uzağa gider. `wild.loudness()` ve `life.sound()` (yüzde altmışı) buna uyar, yani hayvanlar ve zombiler için de geçerlidir. Gösterge yalnız gerekince çıkar; GÖSTERGELER sayfasında DUYULMA MESAFESİ ile kapanır, mekanik kalır.
- **Evlerin son günü** (`world/kin.gd` kim, `life/lastday.gd` oyuncunun bildiği): müstakil evlerde on çeşit aile, ev başına en çok üç ipucu, evin sonuna göre (gitti, dayandı, hastalandı) ayrı kapanış cümlesi, saklı yer bir kez açılır. En az iki ipucu ve saklı yerin eşyası sığmadıysa ev hiçbir şey anlatmaz; örnekte 84 evin 52'si anlatıyor.
- **Eski kayıt koruması:** aile eşyaları `p.since`'ten sonraki numaraları kaydırır. `Plans.plan(s,f,false)` eski düzeni verir; `lastday.renumber()` eski kayıttaki aranmış dolapları, sökülmüş eşyayı, radyo pilini ve sobayı aynı eşyanın yeni numarasına taşır, yeri kalmayanın içindekini yere bırakır. **`Kin.pieces` ya da `Kin.of` değişirse aynı koruma yeniden gerekir.**
- **Kendi yayının** (`life/onair.gd`): röle onarılınca (`story.fixed`) direğin dibinde YAYIN. Akşam 18–21, gecede bir söz, bir litre benzin (depo 8 L, bidondan DOLDUR). Altı söz ve sonucu: *Buradayım* (gerçek ziyaretçi, tüccar ya da haydut; tepeden 1,6 km uzaktaysan yalnız ayak izi), *Güvenli yol* (haritaya yer), *Takas* (mal kapıya konur, 90 m uzaklaşınca değişir, her zaman dürüst değil), *Uyarı* (son 1,5 günde sürü gördüysen; güven), *Kaybolanlar* (evlerde çözülen soyadları; o aileden biri gelebilir), *Yalnız müzik* (moral, ama 5–9 zombi gelir). Dinleyen dört gün susunca azalır. `state.due` bekleyen, `state.log` gelen cevaplar. Güven, yeni tanışılan insanların başlangıç güvenine en çok 0,2 ekler. Sözler `life/tale_tr.gd`, `air.` ile başlar.
- **Önizlemeden fark:** takas durakta değil rölenin kapısında yapılır; durak yerleri uzaktan bilinmediği için.
- Testler: `PART=feats`.
- **Apple denetimi:** 51654450659 koşusunun altı işi de başarılı (81e7e6f; bu adımda yeni gölgelendirici yok).
- **Ölçüm** (bilgisayarda, telefon değil): ev planı 4,4 → 4,6 ms (yan iş parçacığında), başarım yoklaması yarım saniyede bir 0,02 ms, iki saniyede bir 0,10 ms. FPS ölçülmedi.
- `drive/looks.gd`: GÖSTERGELER satırları BÜYÜK boyda sıklaşır (`line()`), yoksa dokuz satır ekrana sığmıyor. Onuncu satırdan önce dokunma yüksekliğine bak.
- Testler dördü aşkın koşu bir arada çalışırsa bellek biter ve parça hata yazmadan kesilir: `FAILURES=0` yoksa parça geçmemiştir. `creative` yer yer gezerken kare ilerletmediği için 4 GB'a çıkıyordu; oyunda sızıntı yok (kare ilerleyince 190–330 MB). Test artık her yerden sonra bir kare bekliyor, yine de 2,5 GB kullanıyor.
- **V3'ün altı adımı main'de** (24 Aralık 2026, oyuncunun onayıyla: "maine al"). Birleşmiş hâlde 44 parça, 2938 kontrol, `FAILURES=0`. TestFlight'a gönderilmedi (orada Build 24); Build 25 için ayrı onay gerekir.
- **Main'de ayrı bir oyun da var:** başka bir oturum `drift-yarisi/` klasörünü ("APEX: Sideways") ve `.github/workflows/drift-yarisi-ios.yml` dosyasını ekledi. Bizim oyunun derlemesine girmez (Godot klasörü atlar). Dokunma; main yine ilerlemişse önce `origin/main`'i çalışma dalına birleştir.

### V3, 4. adım — Hayvanlar (24 Aralık 2026, önizlemeden sonra oyuncunun onayıyla: "Evet, yeni hayvanları oyuna ekle")

Main'de (24 Aralık 2026); TestFlight'a gönderilmedi, telefonda denenmedi. Dışarıdan varlık yok, hepsi kendi kodumuz.

- **Beden:** `life/pelts.gd` (on dört tür, 27 eklem, 554–1232 üçgen). `Beasts.body()` artık `{"mesh","form"}` döndürür; eski `high/along/graze` alanları ve `Beasts.sweep()` yok. Tabanlar düz kesilir.
- **Hareket:** `life/limbs.gd`. Her hareket bir kez hesaplanıp resme yazılır (`CLIPS`, 602 satır), gölgelendirici satırları okur (`life/beast.gdshader`). **Telefonda hesaplanmaz:** hazır filmler `life/gaits.res` (3,3 MB). `limbs.gd`, `pelts.gd`, `Beasts.PACE` ya da ölüm kayıtları değişirse yeniden yaz: `godot --headless --path . --script res://deney/v3_hayvan/yaz.gd`. Eskiyse `PART=wild` düşer. Bu bilgisayarda açılışa toplam 55 ms (yükleme 13, beden 41).
- **Hangi an çizilir:** `Wild.stance()` hız, boyun, yatma ve `act`'e göre iki satır ve arasını verir. Satır numarası yarım duyarlı sayıdır; 512'yi geçme.
- **Ölüm:** gövdeler fizik motorunda düşürüldü (`deney/v3_hayvan/olum.gd`, kayıtlar `olum/`). `Wild.drop(a)` yönü ve yeri seçer: koşarken takılıp yuvarlanır (`tumble`), dururken yana devrilir (`fall`), `_` ile biten aynalanmıştır; sırtı hep oyuncuya gelir (`way_down()`), yoksa duruyor gibi görünüyordu. Leş, vurulduğu yerden `gones` kadar öteye yatar; ağaç, duvar ya da su varsa daha yakına; eğime yatar (`bed()`). `Wild.lay()` yalnız kapandan çıkan ölü hayvan içindir. Eski kayıtlarda `how` yoktur, "fall" sayılır.
- **Kendine özgü hareketler:** `Wild.deed()` hayvanı durdurup hareketi oynatır, niyetinin süresi o arada işlemez. Kurt ulur (`howls()`, sesle birlikte bir iki kurt), ayı saldırmadan önce 1,5 sn şahlanır, domuz, keçi ve koyun başıyla, kurt, tilki, köpek dişiyle vurur (`blow()`). Vuran hayvan artık vurduğu yerde durur, sonra çekilir. Köpek ve kedi bakınırken oturur, yanında gezen köpek 2,5 sn beklersen oturur (`a.sit`).
- **Denge değişti:** ayı artık saldırıdan önce uyarır (3,5 m'den uzaksa), ama saldırısı 3 yerine 5 sn sürer; önce yarı yolda vazgeçebiliyordu.
- **Dış çizgi:** `life/beast_ink.gdshader`, `next_pass`; boynuza çizilmez, küçük hayvanda yumuşar. Her hayvan bir kez daha çizilir. Isı dürbününde artık insan, zombi ve hayvanın çizgisi de aynı ışığı alır (`game.gd`).
- **Düzeltilen eski hata:** ölen hayvanın renginden son basamaklar atılıyordu, inek, köpek, kedi ve keçi ölünce başka renge dönebiliyordu.
- **Bilinen sınırlar:** en hızlı koşuda ayak biraz kayar, en çok tavşanda; tavşan ve kuş küçük olduğu için az ayrıntı görünür; yatan inek ve keçinin alttaki boynuzu toprağa girer. Telefonda yük ölçülmedi.
- **Çekim:** `deney/v3_hayvan/canli.gd` (oyunun kendi davranışı), `film.gd`, `sira.gd`; ölçüm `olc.gd` (ayak), `yerde.gd` (zemin), `sure.gd` (açılış). Testler: `PART=wild` (`films`, `falls`, `deeds`, `gaits`), `PART=bodies`.

### V3, 3. adım — Zombiler, Runner, gece gözleri (24 Aralık 2026, iki önizlemeden sonra oyuncunun onayıyla: "Şimdi olmuş işte evet ekle")

Main'de (24 Aralık 2026); TestFlight'a gönderilmedi, telefonda denenmedi.

- **Beden:** `life/corpse.gd` artık insan modelinden başlar ve bozar: `WRECKS` (gaunt, bent, swollen, big, runner), yırtık etekler (`fray`, `strip`), tırnak, `mark()` (açık kaburga, karın, kopuk çene, saplanan demir, tahliye bandı, hasta bilekliği, sarmaşık). `SIDES` boruların kenarını azaltır; zombi başına ortalama üçgen 2319 → 2174, görüntü aynı.
- **Görünüşler:** `Husk.LOOKS` (19 yavaş) ve `Husk.RUNS` (4 Runner). Numaradan görünüşe her zaman `Husk.look(n)` ile git, `LOOKS[n]` Runner'da patlar. Runner'ın görünüşü `Husk.running(who)`.
- **Duruş:** filmde her hareketten dört tane var (`Husk.WAYS`, `way()`): eğik, yana bükük, başı arkada, dördüncüsü Runner (`hunter()`). Film 1576 satır; yarım duyarlı sayı yüzünden 2048'i geçmemeli (test bakar).
- **Runner koşusu:** alçak; bir eli önde, öbürü göğsünde, savrulmaz (oyuncunun isteği).
- **Düşme:** 13 ağırlıklı parça oyunun fizik motorunda düşürüldü, hareketi yazıldı (`deney/v3_zombi/dusme.gd`, `sim.sh`): geriye, öne, koşarken takılıp öne. **Kalkma:** sırtüstünden hazır animasyon (Quaternius, UAL 2, CC0, "LayToIdle"), yüzüstünden elle (`Husk.risen`). Hepsi `life/falls.res`; yeniden yazmak için sırasıyla `sim.sh`, `kayit.gd`, `topla.gd`, `yaz.gd`.
- **Yer değiştirme:** kalçanın yolu `Husk.gone` içinde. `undead.tumble()` farkı zombinin yerine ekler, yere basan el, diz ve ayak kaymaz. Duvar varsa durur. Ölen beden `bodies` içinde yatacağı yerde durur, `from/row/fade` anahtarları yalnız düşerken vardır.
- **Süreler:** `FALLS` 1,1 sn; `RISES` yavaş 2,5, Runner 1,35 sn (önce hepsi 1,5). Yarasıyla bir daha ayağa kalkamayanlar artık yüzüstü düşünce doğrudan sürünür, önce kalkıp sonra yere inmez.
- **Göz:** `husk.gdshader` içinde yüze boyanır, ayrı nesne ya da ışık yok; en az bir piksel; `dark` ile artar, gündüz sıfır; duvar arkasında görünmez. Yalnız Runner.
- **Dış çizgi:** `life/husk_ink.gdshader`, `next_pass`; her zombi bir kez daha çizilir.
- **Yük (bu makinede, eski ve yeni sırayla ikişer kez; telefon değil):** şehirde 50 zombiyle kare işi ortancası açık havada 3,3–3,4 → 3,7–3,8 ms, fırtınada 3,8–4,6 → 4,4–4,9 ms. Yazılım çiziminde ekrandaki 50 zombinin payı 33–35 → 47–56 ms, çizim çağrısı 38 → 59; artış dış çizgiden. Telefonda kalabalıkta yavaşlarsa ilk bakılacak yer burası.
- **Çekim:** `deney/v3_zombi/` içinde `dizi.gd` (sıra), `goz.gd` ve `gece.gd` (gece), `film.gd` (hareketler), `oyunda.gd` (oyunun kendi akışında düşme), `yigin.gd` ve `kal.gd` (ölçüm). Testler: `PART=undead`, `PART=bodies`.

**Bu arada düzeltilen iki hata (oyunda):** (1) `world/cast.gdshaderinc` uzaklığı bir kez fazla dönüştürüyordu; fener, far ya da ateş ışığındaki her beden kendi gölgesinde kapkara kalıyordu. (2) "Ormanda başla" seçilince önceki karakterin evinin içinde uyanılabiliyordu; `Arrival.clearing()` ev duran açıklığı seçmez.

**Yeni zombilerden sonra bulunan ve düzeltilen hata, yatanların gölgesi:** koyu çizgi katmanı (`life/ink.gdshader`, `life/husk_ink.gdshader`) yalnız `POSITION` yazıyordu; Godot böyle bir gölgelendirici için gölge haritasına eğilmemiş modeli çizer. Yerde yatan zombinin altında ayakta duranın gölgesi vardı. Artık `VERTEX` da yazılıyor ve `IN_SHADOW_PASS` içinde hiçbir şey çizilmiyor. Yeni bir çizgi gölgelendiricisi yazılırsa aynısı gerekir. Test: `tests/bodies.gd` `lines()`.

**Apple denetimi:** 51603735538 (fener gölgesi düzeltmesiyle, yeni zombilerden önce) altı işin altısı da geçti. Yeni zombi gölgelendiricileriyle 51610301499: altı işin altısı da geçti (183 program bağlandı, hatalı yok).

### V3, 2. adım — İnsan modelleri (24 Aralık 2026, önizlemeden sonra oyuncunun onayıyla: "Evet")

Main'de (24 Aralık 2026); TestFlight'a gönderilmedi, telefonda denenmedi. Piksel boyutu değişmedi (yürürken 300 satır).

- **Vücut yapıları:** `Figure.BUILDS` (plain, slim, broad, heavy, old: omuz, kol ve bacak, bel, kamburluk, boy) ve `form()`. Görünüşte sayı olarak durur: `look.build`, adları `Person.SHAPES`. Başka insanlarda `Folk.who()` bunu özetten (hash) seçer, eski çekilişlerin sırası değişmez; yaşlılar hep "old". Oyuncu karakter ekranında **YAPI: NORMAL, İNCE, GENİŞ** seçer; kilosu yine `body.girth()` ile görünür. Eski kayıt "plain" olur.
- **Model:** baş 1,12 kat (`HEADS`, gölgelendirici yüzü kendi boyunda boyar), saç ve sakal gerçek hacim (`mop()`, `beard()`), kalın kol ve el, kadın gövdesi. Cep, düğme şeridi ve fermuar `patch()` ile giysinin yüzeyini izler; giysinin gövdeden uzaklığı tek yerde: `room()`. Gömlek pantolonun içinde ve kemerli, ötekiler dışarıda.
- **El nerede:** geniş ya da iri birinin eli daha dışarıdadır, `span`. Elde tutulan her şey onunla kayar; elin ucundaki bir nokta için `figure.grasp(uzaklık)` kullan, `FIST_R` ile kendin hesaplama.
- **Dış çizgi:** `life/ink.gdshader`, malzemenin `next_pass`'i (`figure.ink`). Eklemler `send()` içinde, günün ışığı `game.paint()` içinde verilir. Her insan bir kez daha çizilir. Gölge ve lamba çizimine girmez.
- **Işık:** `PLANES` tanımlayan gölgelendiricide güneş üç basamaktır (`world/light.gdshaderinc`); şimdilik yalnız insanlar.
- **Duruşlar:** `Motion.EASE` (kollar kavuşuk, eller cepte, el belde, ayaklar açık, tek ayağa yaslanma). Boşta 3 saniye duran kişi kendi duruşlarından birine geçer, 14 saniye kalır. Yürüyünce, iş yaparken, nişan alırken, üşürken bırakır; elinde bir şey varken kollarını kavuşturmaz.
- **Zombiler** bu adımda değişmedi, 3. adımda yenilendi.
- **Karakter ekranı artık pikselli** (oyuncu sordu, önizlemeden sonra "Evet"): aynı 300 satır, kamera yakın olduğu için ince görünür. Piksel ayarı 25 Aralık'ta kalktı.
- **Çekim araçları:** `deney/v3_insan/insan.gd` (oyunun kendi ürettiği insanlar: kamp, kaban, alet, gece), `ekran.gd` (karakter ekranı), `cek.sh`. Testler: `PART=bodies`.
- **Seçenek (yapılmadı):** 414 satırlık ince piksel; yaklaşık 1,9 kat piksel çizer, ayarlara konup telefonda denenmeli.

### V3, 5. adım — Yollar (24 Aralık 2026, önizlemeden sonra oyuncunun onayıyla: "Evet")

Main'de (24 Aralık 2026); TestFlight'a gönderilmedi, telefonda denenmedi. Dışarıdan varlık yok. **`Genesis.VERSION` 68 → 69: eski kayıtlarda yollar değişir**, yerleşimlerin yeri aynıdır.

- **Ağ (`world/ranks.gd`):** önce plan, sonra yol. Kasaba ve şehirler (boy 3–4) birbirine ana yolla (`MAIN`), köyler en yakın kasabaya ve komşu köye dar asfaltla (`COUNTRY`), mezralar en yakın köye asfalt ya da çakılla (`GRAVEL`) bağlanır, kalanı toprak (`TRACK`). Asfalt planlanan her parça gerçek yol çizgisiyle denetlenir (`trusted`), döşenemeyen bırakılıp başka yol aranır. Plan geliş yönüne bağlı değildir: çakıl hedefleri yalnız ilk tahmine (`costs`), asfalt hedefleri kesinleşmiş değerlere (`worths`) bakar.
- **Sertlik:** 0 toprak, 1 çakıl, 2 köy asfaltı, 3 ana yol; arası sürekli. `L.hardness(e, metre, boy)` uçlarda yavaşça değişir (`tips_of`), `L.raised(n)` gelen yolu yerleşimin ana sokağından geçirir. `road_at` [10] sertlik, [11] kaldırım (ray için -1), [12] yıpranma. Segment 18 sayı. Tutuş `ground_weights` ile aynı oranda karışır.
- **Çizim:** yer ağı `CUSTOM1` taşır (sertlik+1, kaldırım, yıpranma, metre); kaldırımsız yolları `world/road.gdshaderinc` `country()` boyar, kaldırımlı sokaklar eskisi gibi. Çizgiler `world/roads.gd`: ana yolda orta ve kenar, köy yolunda seyrek orta çizgi. Yaya geçidi ve trafik ışığı yalnız yerleşimde.
- **Yarım kalmış yol çalışması:** `world/relics.gd` `"works"`.
- **Harita:** ana yol kalın (`drive/atlas.gd`). **Ayak sesi:** köy asfaltı 3 m'ye kadar sert (`drive/tread.gd`).
- **Yol defteri (`world/ledger.gd`):** bulunan yol çizgileri ve plan dünya başına `user://roads/<tohum>.map` içine yazılır (yaklaşık 0,5 MB, en çok dört dünya). Başlığında sürüm, tohum ve yol betiklerinin özeti var; uymayan ya da bozuk dosyaya bakılmaz, her şey yeniden bulunur ve aynı çıkar. Yazan `world.gd` `look_ahead`, okuyan `game.gd` (`_ready`, `inhabit`). Ekransız çalışırken kapalı.
- **Uzak kavşaklar yolun türünü sormaz:** `trunks_in` artık yalnız çizgi verir, `rank`/`kind` yoktur.
- **Ölçüm (bu makine, ilk bölgenin yolları, tohum ev / 777 / 4242):** eski oyun 4,4 / 2,7 / 0,3 sn; şimdi ilk gidişte 5,9 / 5,0 / 2,4 sn. Oyunun açılışı (ev dünyası): eskiden 14,5–16,7 sn, şimdi defter yokken 19,9, defter varken 13,0 sn. Yolda giderken yeni bölgeyi keşif iş parçacığı önceden bulur. Hiç gidilmemiş uzak bir yere ışınlanmak (yaratıcı mod, yeni dünya) ortalama 2,4 yerine 4,4 sn hesap ister.
- **Çizim yükü:** aynı yerde yazılımla çizimde kare ortası 37–38 → 40–43 ms (yer boyası ve yol boyunca elektrik direkleri). Telefonda FPS ölçülmedi.
- **Asfalt payı (yerleşimler arası yollarda, tohum ev / 777 / 4242):** %33 / %49 / %42; ev tohumunda eskiden %3,4 idi.
- **Eski hatalar:** iki yüzey arasındaki düz kahverengi şerit (karışan tür numarası demiryolu sanılıyordu) ve ayrılan yolların arasındaki leke düzeldi.
- **Çekim ve ölçüm:** `deney/v3_yol/` (betikler geçici klasörü gösterir). Testler: `PART=ranks`. Bütün parçalar temiz bir kopyada koştu; düşen dört kontrolün biri eksik addı (yaratıcı mod listesi), üçü eski yollara göre dar arayan testlerdi, düzeltildi ve `free` ile `game` yeniden koştu.
- **4. adımın Apple denetimi:** 51628710526 koşusunun altı işi de başarılı.

### V3 belgesi — inceleme (24 Aralık 2026), oyuna hiçbir şey eklenmedi

Oyuncunun "Yeni Geliştirme Talepleri ve Kalite Hedefleri V3" belgesi: önce inceleme, önizleme ve rapor; **uygulamaya onun onayıyla geçilir**, her geliştirmenin önizlemesi gösterilir.

- **Oyuncunun kararı:** koşu eski hareket olacak (yeni koşu "tavşan gibi zıplıyor"), yürümeden koşuya geçiş de eski olacak. Eski hareket `git show c07ab26^:life/motion.gd`.
- **Yokuşta titreme:** gövde ve kamera değil, ayaklar. `settle()` tek en alçak noktayı düz zemine koyar; basan ayak yokuşta 1,6-4,6 piksel sapar (düzde 0,3). Çözüm denemesi: ayakları gerçek zemine oturtan bacak hesabı (`deney/v3/yeni.gd`, `feet` ve `leg`).
- **Asfalt neden şehirde kalıyor:** `make_straight` yalnız GRAVEL ya da DIRT verir; `add_edge` yerleşimin ilk 120-300 metresini PAVING yapıp keskin keser. Ölçüm (üç tohum): toprak %80, çakıl %18-19, asfalt %1-2.
- **Hareket kaynağı:** Quaternius Universal Animation Library 1 ve 2 Standard, CC0 1.0 (IAFahim/humanoid-clips deposundan, lisansı okundu). `klipler.dat` pişmiş hâli. Geri yürüme, dönüş ve hayvan yok.
- **Denemeler** `deney/v3/` içinde (`.gdignore` var, oyuna ve derlemeye girmez). Kurmak için: deponun bir kopyasına `oyun.patch` uygula, `*.gd` dosyalarını köke, `ink*.gdshader` dosyalarını `life/` içine koy, eski hareketi `life/motion_old.gd` diye çıkar; yollar geçici klasörü gösterir, düzelt.
- Zombi, Runner, gece gözü, geyik, insan ve yol geçişi denemelerinin görüntüleri ve on beş başlıklı rapor oyuncuya gönderildi.

### Yeni oturum için iş sırası

1. **Build 22 telefonda denendi, oyuncu sorun görmedi.** Kare süreleri sayıyla gelmedi, fırsat olursa ormandan bir duraklatma ekranı iste. Binaların düzeldiği Build 21'de doğrulandı. Hava seslerinin düzeyini, sonra araçların tümsekte fırlamadığını ve ormanda kare sürelerini sor. Oyuncudan ilk dakikanın "en uzun" değerini (Build 16'da 231 ms) ve sık ormanda, gece zombili şehir merkezinde ve fırtınada kare sürelerini iste. Ayak seslerini, bina diplerini ve yeni HUD'u da sor.
2. **Takılma bildirilirse.** Yalnız p99 veya en uzun kare yüksekse `World.BUDGET` ve `World.SLICE` değerlerini küçült, sürekli yüksekse gölgelere bak.
3. **Sonra.** `YOL_HARITASI.md` sırası. Güncelleme 1–22 bitti. Oyuncu ikinci listenin (15–22) hepsini sırayla istedi ("Hepsini sıra sıra yapalım"); "İkinci liste" tamamlandı, sıradaki iş kullanıcıyla seçilecek.

### Beşinci liste — yeni içerik, dünya ve hatalar (Güncelleme 38–47)

Oyuncunun 23 Aralık listesi. Sıra: araç fırlaması ve gölgeler (38), ormanda FPS (39), hayvan hızları (40), HUD (41), ormanlar ve bataklıklar (42), çatıda kar ve sarkıt (43), otoyollar (44), demiryolu (45), özel yapılar (46), elektronik öğrenme (47). Teker teker, sormadan yapılır. Oyuncunun sözü: "Her şey bittikten sonra build al ve testflight'a gönder." Yani hepsi bitip bütün testler geçince Build 20 gönderilir. Bu söz main'i anmaz; main için ayrıca sor. Ayrıntılı istek `YOL_HARITASI.md` "Beşinci liste" bölümünde.

### Altıncı liste — görünmez binalar, sinyaller, yıldırım, hava sesleri (Güncelleme 48–51)

Oyuncunun Build 20 videosuyla gelen "Ek Geliştirme Talepleri ve Tespit Edilen Hatalar" listesi. Oyuncu iş bitince main ve Build 21 için onay verdi ("İşin bitince maine alıp build al").

### Hikâye 1 — Teknik plan, yeni ad ve marka

- Plan, mimari kararlar ve karakterler `YOL_HARITASI.md` "Dokuzuncu liste — hikâye" bölümünde. Belgenin kendisi `STORY_BIBLE.md`, metni değiştirilmez.
- Oyunun adı `project.godot` içinde "The Silence"; simge `art/icon.png`, menüdeki yazı `art/logo.png`. Bundle ID, Xcode projesinin adı, TestFlight grubu ve ses kanallarının adları bilerek eski kaldı; değişirse imza ve kayıtlar bozulur. App Store Connect'teki görünen ad hâlâ "Kıyı Drift", onu yalnız oyuncu değiştirebilir.
- Oyuncunun kararı: hiçbir kişi ve yer adı Türkçe olmayacak. `world/land.gd` `PREFIX`/`SUFFIX`/`BIOME_NAMES`, `world/safe.gd` `NAMES`, `world/kerbside.gd` sokaklar, `life/folk.gd` insanlar. Dükkân ve uyarı yazıları (MARKET, HASTANE) Türkçe kalır. Yer adında düz `.to_upper()` kullan, `L.upper()` yalnız Türkçe sözcükler içindir.
- Eski kayıtlarda duran yer adları açılışta yenilenir (`life/story.gd`, `life/folk.gd`, `drive/atlas.gd`). Dünyanın yerleşimi değişmedi.
- Hikâye metinleri `life/tale_tr.gd` tablosunda; `Tale.say(anahtar)`, `Tale.page(anahtar)`. Mektuplar kayıtta yalnız numarayla durur. Yeni parça: `PART=tale`.

### Hikâye 2 — Açılış sinematiği ve ana menü

- **Açılış:** `drive/opening.gd`, `drive/film.gdshader`, `art/film_*` (altı katmanlı resim). İlk açılışta oynar, dokununca biter; oynarken 3B dünya çizilmez (`get_viewport().disable_3d`).
- **Menü:** `drive/title.gd` (sayfalar: ana, Serbest Mod, Ayarlar, Jenerik), `drive/stage.gd` (arkadaki canlı manzara; yeri tohumdan bulunur). Menü açıkken sahne kendi havasını ve saatini zorlar (`climate.forced`, `game.staged()`); oyuncunun `kept_time` tarihi buna karışmaz.
- **Müzik:** `drive/score.gd` (`PIECES`, `play(ne)`). Sürekli çalmaz. Parçalar bu oyun için yazılan bir programla üretildi.
- **Testler:** `tests/title.gd` (`PART=title`). **Denenmedi:** telefon.

### Hikâye 3 — Yeni oyunun başlangıcı ve ilk yayın

- **Ev:** `world/cabin.gd`. Tohuma değil kayıtlı hayata aittir (`Cabin.raised`, kayıtta `arrival.houses`), o yüzden `Genesis.VERSION` ve eski kayıtlar değişmedi. Yalnız çevresinde kesilmiş, kırılmış, yapılmış bir şey olmayan bir açıklığa konur; yoksa eski usul ormanda başlanır.
- **Sahne:** `life/arrival.gd`. "Yedi yıl sonra", fırtına (2,6 saat, sonra takvimin havasına karışır), 22.33, sönmek üzere bir soba, iki ses. Sözler `life/tale_tr.gd` `cast.first` ve `cast.second`, belgedekinin aynısı. Radyo yanında kimse yokken ya da o uyurken konuşmaz, dönmesini bekler. Fırtına sürerken evin 90 m çevresinde zombi belirmez.
- **HUD** dokunana ya da yayın bitene kadar gizlidir. Öğretici yayından sonra, evin içindeki işlerle başlar (`lesson.housed`).
- **Kayıtlar:** `life/saga.gd` (`CASTS`, `kept`) ve `drive/records.gd` (mola ekranında KAYITLAR).
- **Soba:** her evdeki demir soba artık yakılır, beslenir ve evi ısıtır (`house.grate`, `fires` içinde `stove`).
- **Yağmur** içinde bulunulan evin odalarının üstüne çizilmez (`life.keeps_off`).
- **Benim kararım:** karakter ekranının ZORLUK bölümünde "SON YAYIN / ORMANDA" seçimi var, varsayılan SON YAYIN. Radyodaki sesler kendi yazdığım konuşma programından; kulağa nasıl geldiğini oyuncu söylemeli.
- **Testler:** `tests/arrival.gd` (`PART=arrival`). **Denenmedi:** telefon.

### Hikâye 4 — Radyo, yayınlar, ilerleme

- **Kadran:** `life/dial.gd`. Çantadaki telsizin DİNLE düğmesi ve evlerdeki eski radyoların RADYO düğmesi açar (`life_screen.open=="radio"`). Parmakla çevrilir, TARA sonraki yayını bulur, SAKLA kaydeder. Dünya bu sırada akmaya devam eder, pil azalır.
- **Yayın tablosu:** `life/saga.gd` `STATIONS`: frekans, güç, saat, yer, cihaz, hava ve "önce ne duyulmuş olmalı" koşulları. Sözler `cast.<ad>` (`life/tale_tr.gd`), sesler ve satır zamanları `life/airtime.gd` + `art/cast_*.ogg` (ikisini de aynı program yazar; metin değişirse sesin de yenilenmesi gerekir).
- **Çekim:** `saga.strength`: cihaz, yükseklik, gece, fırtına, içeride ya da yer altında olmak, kaynağa uzaklık, onarılmış röle. Zayıfsa sözlerin bir kısmı gelir, o satır kayda "…" olarak geçer; sonra yeniden dinlenince dolar (`got`, her satır için bir bit).
- **Zincir:** ilk yayın → `mara` → `voss` → `numbers`. Her biri bir öncekinden bir süre sonra, yalnız kendi saatinde. Sonuna kadar duyulan hikâye yayını kendini saklar. Canlı sesler dört akşamda bir çıkar ve bir şeyi bir kez söyler.
- **EDEN'in yeri:** `world/eden.gd`, oyuncunun kuzeyindeki yer altı üslerinden biri (dünyada zaten var, yerleşim değişmez). İlk kez radyo açılınca arka planda aranır, kayda yazılır (`saga.eden`). Sayılar yayını yakındaki bir kasabadan kilometre sayar; askerî telsiz sinyalin güçlendiği yönü gösterir.
- Eski telsiz hikâyesi 6,210 MHz'de, hava raporu 5,450 MHz'de aynen sürer.
- **Testler:** `tests/radio.gd` (`PART=radio`). **Denenmedi:** telefon; seslerin kulağa nasıl geldiği.

### Hikâye 5 — Mekânların anlattığı

- **Kasabanın kaderi:** `world/chronicle.gd`. Her kasabanın sekiz sondan biri var (yarım tahliye, salgın, karantina, kıtlık, çatışma, afet, düşen savunma, göç); `world/identity.gd`'deki eski `fate` değerinden çıkar, sokaktaki izlerle çelişmez. Küçük kasabaların bir kısmı plana bilerek alınmamış (`left_out`).
- **Giriş levhası:** `world/entrance.gd` (relics.gd'yi genişletir). Yol kenarında boyalı levha ve kadere göre bir sahne; yanında OKU düğmesi çıkar. Yer `Chronicle.board` ile bulunur; levha dikilecek düz yer yoksa o kasabada levha olmaz.
- **Kâğıtlar:** `life/papers.gd`, sözler `life/papers_tr.gd`. Üç tür: `town.<son>.<adım>.<biçim>`, `place.<yer>.<n>`, `doc.<ad>`. Bir binadan en çok bir kasaba/yer kâğıdı ve bir gizli belge çıkar.
- **Gizli belgeler** binaya değil sıraya bağlı (`DOCS`): okunmamış ilk belge, uygun türden aranan sonraki yerde çıkabilir; bulunamadıkça ihtimal artar. Atılan okunmamış belge yeniden çıkar. Sonuncusu EDEN'in yerini kasaba adı ve kilometreyle verir.
- **KAYITLAR** sayfasında iki raf var: YAYINLAR ve KÂĞITLAR.
- `Genesis.VERSION` 68: levhalar yeni katı cisimler getirdi. Yollar, evler ve EDEN'in yeri değişmedi.
- Yaratıcı ve serbest modlarda kâğıt ve levha okuma kapalı.
- **Testler:** `tests/papers.gd` (`PART=papers`). **Denenmedi:** telefon.

### Build 25 yorumu (25 Aralık 2026) — HUD simgeleri, gece noktaları, ısınma

Oyuncu: "Resimdeki buglar da oluşuyor", "Fps droplar takılmalar stutterlar mevcut", "Telefonda ısınma ve ciddi performans problemleri de mevcut". **Hiçbiri telefonda doğrulanmadı.**
- **Karışan HUD simgeleri (IMG_6359–6361):** ortak şekil sayfası (`drive/pen.gd`) silme emrini, resim gerçekten çizilmeden unutuyordu. `open()` artık `Engine.get_frames_drawn()` ile bakıyor; uygulamaya dönünce sayfa baştan kurulur (`renew()`). Çizilmeyen karelerden sonra yanlış nokta 2663 → 10. Deneme: `deney/v4/tabla.gd`.
- **Duyulma çemberi kalktı** (oyuncunun isteği), gösterge duruyor.
- **HUD iki kat çiziliyordu:** duyulma göstergesi görünürken bütün HUD karede iki kez yenileniyordu (900 karede 1799). Şimdi 225. `refresh()` fizikten çağrılır ve yalnız işaret bırakır (`due`), çizimi `_process` karede bir kez ister; ses çizgisinin kendi sayfası var (`ear`). Yağmur/kar katmanı da karede bir kez çizilir. Test: `tests/feats.gd` `gauge()`.
- **Arazi artık kaba resmin kendi boyunda işleniyor** (`drive/coarse.gd`, `drive/dots.gdshader`): 3B dünya yaklaşık 664×307 noktalık ayrı bir görüntüye çizilir, piksel süzgeci orada çalışır, ekrana kare kare büyütülür. Eskiden küçük resim önce bütün ekrana yayılıyor, kopyalanıyor ve süzgeç 2,7 milyon noktanın her biri için çalışıyordu. Görüntü aynı: sekiz sahnede (gündüz, gece, far, yaya, hareket) 24 tondan büyük fark noktaların %0–0,8'i, ince kenarlarda. Piksel görünümü kapalıyken eski yol aynen çalışır. Yazılımla çizimde 2436×1125 kare 180 → 136 ms; **telefon değil, yalnız oran.**
  - `get_viewport()` piksel görünümünde 3B çizmez. Dünyayı gizlemek için `game.coarse.show_land(false)`; 3B ölçümü için `game.coarse`.
  - Far gölgeleri (`lights.casts`) onun çocuğudur, böylece ondan önce çizilir.
- **Gece bina kenarındaki noktalar (IMG_6362–6364):** telefondaki noktalar tek tek kaba piksel, bir sütun hâlinde; renkleri gece ışığının yaklaşık 18 katı. Burada üretilemiyor, **sebep kanıtlanmadı**. İki savunma: ışığın kendisi sınırlı (`light.gdshaderinc`, `coast.gdshader`) ve zifiri karanlıkta dört yanı karanlık olan yalnız nokta son resimden silinir (`pixel.gdshader` `speck()`; sarı/amber göz ve lambalar hariç). Yapay noktalarla: eskide hepsi görünüyor, yenide hiçbiri.
- **Çürüyen açıklamalar:** ışığın üst üste iki kez eklenmesi (tek geçiş), bir malzemede eski gün ışığı kalması, "hep 141 bin üçgen" (yalnız sayaç; boş gruplar çizilmez), oyun kodunun Build 24'ten ağır olması (iki sürümde de karede yaklaşık 1,5 ms).
- **Bakılmayı bekleyen:** uzağa ışınlanınca bir kez 150–180 ms (`feel()`), hızlı sürüşte yeni araziye girerken tek kare 24 ms'ye varabiliyor, yolların işçi iş parçacığındaki hesabı.

### Araştırma raporu (25 Aralık belgesinin ilk aşaması)

Oyuna hiçbir şey eklenmedi. Sonuç: Three.js gerekmiyor; fal.ai ancak ayrı onayla küçük bir deneme (yaklaşık 3 $); karakter 34 piksel boyunda olduğu için çokgen değil hareket, ışık ve görüş önemli. Önerilen sıra: 1 silah hissi, 2 yakın dövüş, 3 oda görünürlüğü, 4 pikselin kalıcı olması, 5 ücretsiz model denemesi, 6 gerekirse fal.ai, 7 iki oyunun ortak klasörü. **Her adım önizleme ve onay ister.**

### Build 24 yorumu (24 Aralık 2026)

- Oyuncu: "On numara olmuş şok içindeyim". Tek hata: açılış filminin şehir sahnesinde apartman ışıkları "kare kare duruyor". Işıklar düz dikdörtgenlerdi, cephenin eğimine uymuyordu. Yeni `art/film_city_lit.png`: her ışık kendi camının içinde ve cephe eğiminde, çevresinde hafif parıltı. Sahne resmi ve gölgelendirici aynı. Build 24'te yok.
- **"Şu iki hata da var" 1, gece farları kesen bitmeyen siyah bantlar:** arabanın ittiği ağır eşya (bariyer, çöp konteyneri, saman balyası) yeni yerinde yüksekliğini kaybediyordu. Yüksekliği bilinmeyen engel ev sayılır, gölgesi hiç bitmez. `world/breakage.gd` `fall()` yüksekliği taşıyor; odun yığını da (`Props.pile`) yüksekliğini söylüyor. Aynı yerde birebir üretildi (tohum 1453, Ashhaven, -651/709,5, saat 1.36, dört bariyere vurulmuş), düzeltmeden sonra gölge kısa. Test: `tests/breakage.gd`.
- **2, zifiri karanlıkta bina kenarlarında yanıp sönen parlak noktalar:** bu makinede hiç üretilemedi; yalnız iPhone kaydında var. **Sebep kanıtlanmadı, düzeltme en olası iki sebebe karşı:** (a) tam kenardan görünen duvarlar artık çizilmiyor (`abs(NORMAL.z)<.004`, dört gölgelendirici); (b) her şeyin arkasındaki kum rengi günün ışığını alıyor, gece neredeyse siyah (`game.gd` `SAND`, `backdrop`; yer altında `Depths.VOID`). Bir aralıktan görünse de gece parlamaz.
- `ci/night/dark.gd` ve `.github/workflows/apple-night.yml`: aynı sokağı Apple grafiğinde eski (`9f10edb`) ve yeni kodla art arda çizip parlayan noktaları sayar (`DARK as_it_is dots N`).
  - Sonuç (`c61e5d6`, sanal Mac, iki iş de ANGLE ile çizdi): parlak nokta **eski kodda da yeni kodda da yok**, yeşil zemin de hiçbir aralıktan görünmedi. Hata orada üretilemiyor, düzeltmeyi yalnız gerçek telefon kanıtlar.
  - (c) Renklere üst sınır (`230f194`): `house`, `coast`, `objects`, `rooms`, `meadow` gölgelendiricilerinde hiçbir yüzey kardan parlak olamaz. Videodaki mavi noktaların rengi, gece ışığının çok büyük bir sayıyla çarpımına uyuyor. Deneme: duvar ve eşya renkleri bilerek 40 katına çıkarıldı; eski kodda en parlak nokta 252, yeni kodda 52 (parlak nokta 0).
  - Build 25'te noktalar yine görünürse bakılacak yer: `EMISSION` ve `beams()`; geri kalan her şey sınırlandı.
- Testler (parça parça, `fb6f71a`): 42 parça, 2751 denetim, hatasız.

### Tanıtım filmi (24 Aralık 2026)
- Oyuncu Instagram Reels için bir tanıtım filmi istedi, müziği kendisi verdi. Müzik ve film **depoya konmaz** (depo herkese açık, müziğin hakkı bizde değil). Bu film oyunun resmî fragmanı değil; App Store için hakkı temiz müzikle ayrı bir film gerekir.
- İlk sürüm (2 dk 42 sn) beğenilmedi: uzun, tekrarlı, sahneler yapay. İkinci sürüm sıfırdan kuruldu: **yaklaşık 59 sn, hiçbir sahne tekrar etmez, film içinde yazı yoktur** (oyuncunun isteği).
- Biçim: 1080×1920, 30 kare. Oyun yatay çekildi ve dosyaya sağa yatırıldı; başta "Rotate your phone / Use headphones" kartı, sonda oyunun adı, "YAKINDA" ve App Store, Google Play, Steam simgeleri var.
- Çekim yolu: oyunun bir kopyasında görüntü alanı 640×360, `lines`=360, `--fixed-fps 60` (ağır çekim için); yaratıcı modun `find_place`, `snow`, `complete`, `hold` ve `undead.rise` işlevleriyle sahneler kuruldu, kareler ham kaydedilip 3 kat (en yakın komşu) büyütüldü. Zombiler aynı hedefe yürüyünce tek sıraya diziliyor; her birine ayrı hedef ve aralarına itme verilince doğal duruyor. Oyunun kodunda değişiklik yok.

### Hikâye 9 — Baştan sona denetim ve performans

- **Baştan sona hikâye testi (`tests/journey.gd`, `PART=journey`):** üç dünyada, elde yalnız pilli küçük radyoyla ilk geceden sona kadar oynanır; hiçbir şey hazır verilmez. Yayınlar uyanılan yerden 1.–4. gecede duyuluyor, dokuz gizli kâğıt dünyanın gerçek yerlerinde 5–8 aramayla ve toplam 18–22 km yolla bulunuyor, kapı açılıyor, üç son da geliyor.
- **Bulunan ve düzeltilenler:**
  1. EDEN bazı dünyalarda 36 km uzağa düşüyor (`20261224`), sayı yayını oradan küçük radyoyla duyulmuyordu. `Saga` `far` 45 km oldu, uzaklık cezası azaldı.
  2. Radyo ilk açılınca EDEN arka planda aranır (bu makinede 4–25 sn). O sırada ana sayfaya dönmek 10–25 sn sürüyordu. Arama artık yarıda kesilir (`Saga.give_up`, `Eden.find` `stop`), sonra yeniden başlar. Arama sürerken adım süreleri değişmiyor.
  3. Bütün müzikler ve radyo sesleri açılışta belleğe alınıyordu (~14 MB); şimdi çalınca yükleniyor (`Score.tape`, `Airtime.tape`).
- **Build 23 ile karşılaştırma** (bu makinede, gerçek çizimle, aynı yerler ve saatler; telefon ölçümü değil): adım ortancası 1,7–2,0 ms → 1,2–2,1 ms, çizim çağrısı 24–78 → 24–70, bellek 164–180 → 166–187 MB, açılış 13,4 → 13,1 sn. Yürürken tek karede 35/55 göründü; aynı noktada durunca şehirde 52/54, yani fark yok. Menünün arkasındaki yer değiştiği için menüde ~50 MB daha çok arazi yüklü.
  4. Kapanan oyun sahnesi yüklü arazisini bellekte bırakıyordu (sahne başına ~240 MB). Oyuncuyu etkilemez, tek sahne vardır; ama bütün testler tek süreçte koşunca bellek 13,9 GB'a çıkıp süreç öldürüldü. `game.gd` `_exit_tree` artık `scene.depart()` çağırır.
- **Eski kayıt:** Build 23'ün koduyla yapılmış bir hayat yeni kodla yeri, çantası ve tohumuyla açıldı. iOS kayıtları Belgeler klasöründe durur, oyunun adından etkilenmez. Masaüstünde klasör `config/name`'e bağlıdır: PC sürümü çıktıktan sonra ad değişirse kayıtlar taşınmalı.
- **Apple çizim denetimi:** iOS simülatöründe 165 programın hepsi bağlandı (`BAD=0`), `opengl3` ve `opengl3_angle` ile 22 çizim türünün hepsi göründü (`BLANK=0`).
- **Denenmedi:** telefon, sesler kulakla.

### Hikâye 8 — Üç son

- **Seçim (`life/fate.gd`):** her biri iki kez sorulur, biri seçilince ötekiler kapanır, hiçbiri zorunlu değildir.
  - *Yeniden Doğuş:* Mara ve Ashcroft'un dört adımı dinlendikten sonra Ashcroft'a KAPILARI AÇTIR.
  - *Acı Gerçek:* Mara'nın dört adımı ve dokuz gizli kâğıttan altısı okunduktan sonra Mara'ya HEPSİNİ YAYIMLA; eksikleri o tamamlar.
  - *Sonsuz Sessizlik:* EDEN'e girmiş ya da `voss` yayınını duymuş olan, çelik kapıda ya da Voss'un yanında YOLA ÇIK der. EDEN'den 2,5 km uzaklaşınca son gelir; ondan önce geri inerse vazgeçmiş olur.
- **Kapanış filmi (`drive/closing.gd`):** 46 saniye, oyunun kendi dünyasından üçer kare (`art/end_*`), kendi müziği. İki dokunuşla geçilir, o sırada dünya bekler. Sonra oyun kaldığı yerden sürer; son, kâğıtların arasına yazılır.
- **Dünyadaki izler:**
  - Topluluklar haberi yarım gün sonra duyar (Acı Gerçek 0,2, Sessizlik 3 gün). Sekiz türün güveni farklı değişir, SON HABER satırında üç son için ayrı ayrı konuşurlar.
  - Yeniden Doğuş: fiyatlar önce ucuzlar, 4. günden sonra kıtlıktan yükselir (su arıtma onarıldıysa az). Yollarda biraz daha çok insan olur, topluluklar birbirini haritaya işaretler, gündüz Agnes, Edith ve Wren yukarıda ateşin başındadır; onlara zarar gelmez.
  - Acı Gerçek: Ashcroft yönetimi bırakır, sabah kapıda bekleyenler artık beklemez, asker sayımı kalkar, eski askerler pahalı satar, kapısını kapatanlar yeniden hediye ister.
  - Sonsuz Sessizlik: kuzeyden bir veda yayını, sonra sessizlik. EDEN'in kapısı dönene yine açıktır.
  - Altı yeni yayın: `open`, `short`, `net`, `files`, `answer`, `farewell`.
- **Eski kayıtlar:** sonu olmayan hayat olarak açılır.
- **Testler:** `tests/ends.gd` (`PART=ends`). **Denenmedi:** telefon; seslerin ve film müziğinin birlikte nasıl duyulduğu.

### Hikâye 7 — PROJE EDEN

- **Yer:** `world/eden.gd`'nin seçtiği yeraltı üssünün alt katında, koridorun kameradan görünen duvarında çelik kapı (`life/depths.gd` `wall_of`). Üs ve dünya değişmedi, dünya sürümü aynı.
- **Kapı hep açılabilir:** `mara` ya da `mara2` yayınını bütün duyan, dört gizli kâğıt okuyan, `voss2`'deki şifreyi bilen ya da üç ayrı gün vuran girer. Bilmeyene ne dinleyeceği söylenir.
- **Aşağısı:** 46 × 24 m, üç kat (`world/eden_rooms.gd`), asansör üst kata iner. Ayrı bir bina gibi `life/indoors.gd`'ye verilir; yer altındayken kamera yalnız 10. katmanı çizer, yukarıdaki dünya çizilmez ve durur. Katlar, kapının önünde beklerken arka planda hazırlanır.
- **İnsanlar:** gündüz on bir kişi işinin başında, öğlen bir kısmı yemekte, gece çoğu uyuyor (`CAST`). Eşyaların arasından yol bularak yürürler. Mara, Dr. Ashcroft ve Voss dört adımda kendi payını anlatır; anlatılanlar ve sekiz kâğıt KÂĞITLAR rafına girer.
- **İsteğe bağlı iyilik:** Tomas'a 1 pompa, 2 filtre verilirse su arıtma çalışır (`state.fixed`, 8. aşama bunu kullanır).
- **Voss:** ilk `voss` yayınından sonra üssün 45–100 m dışında ateş başında bekler, yeri kayda yazılır.
- **Yayınlar:** `mara2` (2 kâğıt) ve `voss2` (3 kâğıt).
- **Kurallar:** içeride silah kullanılmaz, dolap aranmaz, yapı kurulmaz; bırakılan eşya kapının önüne çıkar; ölünürse çanta yukarıda kalır. Serbest modlarda kapı yok.
- **Çizim denetimi düzeltildi:** `tests/seen.gd` açılış filmini kapatmadan ölçüyordu, sonucu anlamsızdı.
- **Testler:** `tests/eden.gd` (`PART=eden`). **Denenmedi:** telefon; seslerin nasıl duyulduğu.

### Hikâye 6 — Topluluklar

- **Sekiz topluluk:** `life/creed.gd`, sözler `life/people_tr.gd`. Surlu yerleşimlerde Bekleyenler, Üçüncü Tabur, Kapalı Kapı, Doğu Kanadı, Yarı Yolda Kalanlar; adada St. Helier yolcuları; yol noktasında Dört numaralı nokta; kulede yangın gözcüsü. Hangisi olduğu yerin tohumundan çıkar, yerlerin sayısı ve sıklığı değişmedi.
- **Kural:** her birinin bir kuralı var (sofra, silah, eşik hediyesi, yara, iş, gece ışığı). Çiğnenirse önce uyarırlar, sürerse güven düşer (`life/haven.gd` `rule`). Kapalı Kapı'ya ilk girişte eşiğe bir şey bırakmak gerekir (`barred`).
- **Kendi hayatları:** eksikleri, bolca olan malları, istedikleri karşılık ve günün onlara özgü bir saati farklı (`habit`, `meet`). Bekleyenler her sabah yedide kapıda sıraya girer.
- **Geçmişleri:** konuşma sayfasındaki GEÇMİŞLERİ düğmesi güven arttıkça dört adımda anlatır; dördüncüde sakladıkları bir belgeyi verirler. İki yayını da duymuşsa ne düşündüklerini söylerler. Anlatılanlar KÂĞITLAR rafına girer.
- **Kayıt:** yalnız `met["place …"].told` ve `gift` eklendi; dünya sürümü değişmedi.
- **Testler:** `tests/people.gd` (`PART=people`). **Denenmedi:** telefon.

### Güncelleme 69 — Mantık hataları, genel denetim, performans

Bulunan ve düzeltilen sorunlar, önem sırasıyla:

- **Ağır:** yerleştirme bittikten sonra ekranda kalan KOY düğmesi türü boş bir parça kuruyor, sonraki her karede hata çıkıyordu (`life/builds.gd` `put`). Kayıttaki böyle bir parça artık açılışta atlanır.
- **Ağır:** adı olmayan bir ses istenince oyun kodu yarıda kalıyordu (`drive/effects.gd` `play_sound`). Şimdi hata yazılır, ses çıkmaz.
- **Orta:** süt sınırsız içilebiliyor, karakter günlerce tok kalıyordu (`life/life.gd` `sip`, sınır `Body.SATED`).
- **Orta (yalnız yaratıcı mod):** değnekten alınan tavuk bırakılamıyor; mektup, kitap ve dergi içeriksiz geliyordu (`creative.thing`).
- **Hafif:** jeneratör ve çekme halatı harcanan malzemeden kat kat ağırdı; jeneratör 30 hurda, halat 20 ip ister.
- **Performans:** ana iş parçacığı son sorulan yol ve yükseklikleri hatırlar (`world/land.gd` `asked`, `stood`; `L.forget()` temizler, sonuç birebir aynıdır). Zombiler kıyıdan uzaktayken suyu sormaz (`life/undead.gd` `inland`).

Kalıcı denetimler:

- **`tests/check.gd` `Ear`:** herhangi bir parçada motorun ya da oyun kodunun yazdığı her hata o parçayı başarısız yapar. Önceden böyle hatalar sessizce geçiyordu.
- **`tests/soak.gd` (`PART=soak`):** dört modda her şeye rastgele dokunan oyuncu; sayı bozulması, kayıtta kaybolan bilgi ve düğüm birikmesi aranır. `SOAK=3 SOAK_SEED=8` daha uzun ve başka bir oyun oynatır; büyük bir değişiklikten sonra birkaç tohumla çalıştır.
- `tests/craft.gd`: tariflerle döngü kurup bedavaya eşya çoğaltılamaz, her eşyanın bir kaynağı vardır. `tests/free.gd`: her eşyanın her kullanımı denenir. `tests/army.gd`: koşullu yazılmış ses adları da bankada aranır.
- **Eski kayıt:** Build 22'nin koduyla üretilen iki kayıt (köy ve şehir; ev, araba, çanta) yeni sürümde eksiksiz açıldı ve oynandı.

**Ölçüm** (bilgisayarda, ekransız; telefon değil): şehirden geçişte dünya akışı ortanca 0,07 ms, p99 2,5–2,8 ms, en çok 4,6 ms; otoyolda p99 2,6 ms; bellek en çok 378 MB. Zor sahneler: Güncelleme 68 ile sırayla ikişer kez ölçüldü, kare işi ortancası şehirde 1,6–2,0'dan 1,0–1,1 ms'ye, 50 zombiyle 3,8–5,0'dan 2,4–3,3 ms'ye, 50 zombi ve fırtınada 4,9–5,7'den 3,5 ms'ye indi; bu son sahnede p99 hâlâ 7–11 ms, sıradaki iyileştirme yeri orası. Ormanda fırtına p99 3,9 ms, yerleşimde 4,6 ms (tek ölçüm). Çizim yükü altı noktada Güncelleme 66 ile aynı (orman 51–65 çizim, 116–121 bin üçgen). **Denenmedi:** telefon; 60 FPS doğrulanmadı. Güncelleme 61 ve 66 gölgelendiricilerinin Apple denetimi, GitHub Mac işleri başlatmadığı için bekliyor.

### Güncelleme 68 — Serbest modlar

- **Serbest sürüş ve karda sürüş artık yaşayan dünya (`game.drive_out`, `creative.ride`):** oyuncu çalışan arabada başlar, durunca iner; evler, hayvanlar, zombiler, insanlar, üretim ve inşaat vardır. Yaratıcı modun kuralları ve değnek paneli geçerlidir. Kayıt tutulmaz (`life.path()` boş döner), hayatta kalan karaktere dokunmaz.
- **`game.at_large()`:** serbest sürüşte (yaşam açık ya da kapalı) doğru. Mola ekranı, +6 saat, mevsim, fırtına, sıradan harita bunu sorar.
- **ARACI TOPARLA (`creative.tidy`):** arabayı onarır; oyuncu yürüyorsa arabayı yanına getirir. Suya düşünce araba kuru ve sağlam döner (`dry`).
- **YERLER sayfası (`world/finder.gd`, `life/palette.gd`):** 89 yer. Liste dünyanın kendi tablolarından çıkar; yeni bir yapı türü eklenince kendiliğinden görünür (adı `Finder.NAMES` içine yazılır, test eksik adı yakalar). Arama telefonda ayrı iş parçacığında sürer ("Aranıyor…"), dünya değişmeden önce `palette.settle()` beklenir.
- **DÜNYA sayfası:** mevsimin günü, 80 cm kar, yıldırım. **KURAL:** YAKIT BİTMEZ. Yeni araç ve hayvan türleri panelde kendiliğinden çizilir.
- **Test anahtarı:** `Creative.rides`; `tests/check.gd` kapatır, `tests/free.gd` açar.
- **Testler:** `tests/free.gd` (`PART=free`): her eşya, araç, hayvan, zombi, yapı parçası ve yer türü panelde var mı, gidilen yerde gerçekten o bina var mı. **Denenmedi:** telefon.

### Güncelleme 67 — Bütün yapıların ayrıntıları

- **Eşyalar (`world/decor.gd`):** yaklaşık 100 yeni parça: masa üstü, duvar, tavan ve halı dahil. Oda türüne göre `world/plans.gd` `enrich` dağıtır. Bu ikinci geçişin kendi zarı vardır, eski eşyaların numarası değişmez (kayıtlar numarayı tutar). `p.since` eklenen ilk numaradır.
- **Yapının geçmişi (`world/tales.gd`):** her bina nasıl boşaldığını gösterir: terk, kaçış, direniş, yağma, hastalık, kamp. Kasabanın kaderine uyar.
- **Küçük yapılar (`Building.SHOWN`):** lunapark, hayvanat bahçesi, stadyum ve otogardaki yedi küçük bina artık girilen, aranan yerler. Önleri kameraya bakar (`Sights.facing`).
- **Çevre:** lunapark, hayvanat bahçesi, stadyum, otogar, han (`world/sights.gd` `MORE`), havaalanı, liman, üs, depo (`world/outpost.gd` `more_`), istasyon peronu (`world/trackside.gd`).
- **İçeride:** odaya girince kısa bir söz ve yeni mektuplar (`life/indoors.gd`, `life/story.gd`, toplam 19).
- **Kurallar:** eklenen eşya yolu ve dolapların önünü kapatmaz; ulaşılamayan parça silinir. Eski kayıtta oyuncunun kurduğu parçayla çakışan yeni eşya kaldırılır (`life/builds.gd` `homes_of`).
- **Düzeltme (`life/keeper.gd` `settle`):** sürüm değişince basamaklı arazideki üs gereğinden yüksek kalabiliyordu.
- `Genesis.VERSION` 67. **Ölçüm** (bilgisayarda, ekransız): şehirde kare işi ortanca 0,07 ms, p99 2,33 ms, en çok 3,64 ms.
- **Testler:** `tests/homes.gd` (`PART=homes`). **Denenmedi:** telefon.

### Güncelleme 66 — İnsan, zombi ve hayvan modelleri, hareketler

- **Hayvanlar (`life/pelts.gd`):** bütün gövdeler yeniden yapıldı. Tilki, köpek, kedi, keçi ve inek eklendi (`life/beasts.gd` 9–13). Tüy rengi doğuştaki tondan gelir (`COATS`), kayda yeni alan girmedi. Kulak, kuyruk ve gövde kendi kendine oynar (`beast.gdshader`). Keçi ve inek ahıra alınır, sağılır, yavrular (`life/stock.gd`).
- **İnsanlar (`life/figure.gd`):** kadın ve erkek gövdesi, altı saç (`HAIR`), kilo (`girth`), eksik uzuv (`lacks`). Yeni kıyafetler: kapüşonlu, ceket, palto, ikaz yeleği, doktor ve mutfak önlüğü, etek, eşofman, baret, kasket, yazma. Kumaş desenleri `life/cloth.gdshaderinc` içinde (`WEAVE`, eşyada `weave`).
- **Dolap (`life/folk.gd` `vary`):** herkes yaşına, işine ve havaya göre başka giyinir. Zar kişinin adından gelir, hep aynıdır. `who()` içindeki yeni zarlar sonda atılır, eski kişiler değişmez.
- **Zombiler (`life/husk.gd`):** 6 yerine 19 tip. `CROWD` nerede kimin çıkacağını söyler (üs, köy, şehir, hastane, karakol). Üstünden mesleğine uygun eşya çıkar (`has`). İlk altı tipin sırası değişmez, kayıt numarayı tutar.
- **Yürüyüş (`life/motion.gd` `foot`, `high`, `walk`):** açı tabloları kalktı. Yere basan ayak yerinde kalır, diz ve kalça ona göre hesaplanır. Kayma %25–124'ten %1–2'ye indi (0,5 m/sn sürünürcesine yürüyüşte %15). Zombi klipleri de bununla çizilir.
- **Yeni tepkiler:** hızlanınca öne, frende geriye, virajda içe yatma (`sway`, `lean`); yerinde dönerken küçük adımlar; darbe sarsıntısı (`struck`); kişiye özel yürüyüş, yaşlıda kambur ve kısa adım (`manner`); merdivende el ve ayakla tırmanma (`rung`).
- **Karakter ekranı:** saç ve beden satırları. Kişi çalı arkasında kalmaz (`game.open_view`).
- `Genesis.VERSION` 66: eşya tabloları ve köy çevresindeki sürüler değişti.
- **Testler:** `tests/bodies.gd` (`PART=bodies`). **Denenmedi:** telefon; Apple gölgelendirici denetimi (GitHub Mac işleri kapalı). `beast`, `figure` ve `husk` gölgelendiricileri değişti.

### Güncelleme 65 — İklim ve hava olayları

- **Fırtına türleri (`world/climate.gd` `KINDS`):** gök gürültülü (soğukta tipi), dolu, kuru fırtına, sağanak. Tür yıl içinde art arda gelmez. Şiddetli fırtına olasılığı düşürüldü (`WILD`). `sky_at()` altıncı değer olarak türü verir.
- **Günler süren hava (`spell_of`, `days_at`):** yazın sıcak dalgası (+6°), kışın ayaz (−6,5°), sonbahar ve ilkbaharda yoğun sis. Mevsimde en çok bir tane; öncesi ve sonrası yumuşak. Hepsi tohumdan ve tarihten gelir, kayıt değişmez.
- **Kırağı:** soğuk açık gecelerde `rime` birikir, güneşle gider. Ekrana `climate.white()` ile gider: otlar beyazlar, yürünen kar (`depth`) değişmez.
- **Bölge:** `felt_open` (kıyı, sırt, ova) rüzgârı artırır; kuru bozkır aynı buluttan az yağmur alır. Nem ve rüzgâr mola ekranında yazar (`weather.moist`, `weather.speed`).
- **Etkiler (`world/exposure.gd`):** dolu açıkta kalanı morartır (en çok üç, çelik başlık korur), arabanın sacını göçertir, ekini paralar. Islak asfaltta tutuş azalır, hızda su yastığı olur; ıslak yol donunca buz tutar (`sim.slick`). Sis, tipi ve toz görüşü iki taraf için de kısaltır. Hayvanlar dolu ve kavurucu sıcakta yatar.
- **Görüntü ve ses:** sekip duran dolu taneleri, yerde dolu, toz çizgileri ve savrulan yapraklar (`drive/touch.gd` `draw_hail`, `draw_dust`), türe göre ışık. Üç yeni ses yatağı. Gölgelendirici değişmedi.
- **Yaratıcı mod:** HAVA satırında 11 seçenek. Yeni seçenek `SKIES` sonuna eklenir, kayıt sıra numarasını tutar.
- **Ölümsüzlük düzeltildi:** ölümsüzün canı bir adımlığına bile düşmez (`body.health` ayarlayıcısı), yangın da işini bölmez (`life/blaze.gd`).
- **Testler:** `tests/skies.gd` (`PART=skies`). **Denenmedi:** telefon.

### Güncelleme 64 — İnsan yerleşimleri ve nadir güvenli bölgeler

- **Yerler (`world/safe.gd`, tohumdan bulunur):** surlu yerleşim (üç boy: 5, 8, 12 kişi), yol kontrol noktası, gözetleme kulesi, tahta köprüyle bağlı ada yerleşimi. 2400 m kareler; 370 km²'de 9 yaşayan yer. Bir kısmı düşmüş: boş, yıkık, ölü dolu.
- **Çizim (`world/haven.gd`):** kütük, sac ya da beton sur, adı yazan kapı, kuleler, girilebilen evler, revir, demirci, depo, bostan, sera, kuyu, ocak başı, sofra, tezgâh, mezarlar. `lay_out()` insanların duracağı yerleri de verir.
- **Yaşam (`life/haven.gd`):** herkesin işi ve günlük saati var (yemek, iş, ateş başı, uyku; gece nöbetçisi). Evler arası yol AStarGrid2D ile, ayrı iş parçacığında kurulur. Nöbetçiler ölüleri okla vurur. Kapı gündüz açılır, gece KAPIYA VUR ister.
- **İtibar:** yer başına `folk.met["place …"]`. Çalışmak, takas ve yardım artırır; eşya karıştırmak düşürür; birine vurmak üç gün düşmanlık demektir. İçeride kuşatma ve hırsız olmaz.
- **Hizmet:** revirde yara baktırma, sıcak yemek, alet onarımı, bir saat çalışma, konuk evi. Başka insanlar bu yerleri haber verir, haritaya işaretlenir. Yaratıcı modda dört yeni ışınlanma yeri.
- **Dikkat:** aynı anda tek yer canlıdır (`havens.at`); figürler `folk.list` içinde `kind=="haven"` ve `role` ile durur. Nöbetçi okları `"by"` taşır, oyuncuya sayılmaz.
- **Testler:** `tests/haven.gd` (`PART=haven`). **Denenmedi:** telefon.

### Güncelleme 63 — İnşaat ve üs kurma

- **21 yeni yapı (`life/builds.gd` kurallar, `life/stead.gd` modeller):** bahçe kapısı, tel çit, sac duvar, beton duvar, iki kanatlı araç kapısı, kazıklı engel, kum torbası siperi, hurda barikat, hendek, nöbetçi kulübesi, kuyu, su deposu, sac çatı, tahta ve taş döşeme, raf, masa, yatak, kuzine, projektör, rüzgâr türbini.
- **Savunma:** kazıklar duvara vuran zombiyi yaralar; hendek zombiyi düşürür ve yavaşlatır, arabayı durdurur; projektör 150 W ister. Yapım listesinde yeni **SUR** sayfası.
- **Su ve elektrik:** kuyu bitmeyen temiz su; depo 400 L, yağmurda dolar, çatı yanında dört kat hızlı; türbin rüzgâra göre en çok 520 W, başlığı döner.
- **Dünyadaki evler:** içine mobilya konur, kuzine evi ısıtır, yatak evi "yuva" yapar, raf 200 kg taşır. Evde PARMAKLIK, SAC KAPLA (kapı 95 yerine 305 darbe), CAM TAK.
- **Yeni eşyalar:** tel örgü, dikenli tel, çimento, ham kireç, kireç, sac, cam, çuval.
- **Dikkat:** yapım ekranının sayfaları `life/cards.gd` içinde üç ayrı listede (`PAGES`, `PAGE_SIGN`, `PAGE_SKILL`); üçü aynı uzunlukta olmalı, test denetler.
- **Testler:** `tests/stead.gd` (`PART=stead`). **Denenmedi:** telefon.

### Güncelleme 62 — Araç gereç çeşitliliği

- **Yeni aletler (`life/items.gd`, kurallar `life/tools.gd`):** kazma, dövme kazma, balyoz, tornavida takımı, pense, çok amaçlı çakı (bıçak + tornavida + pense), tırmık, yaba, tırpan, koli bandı, motorlu testere, akülü matkap, akülü taşlama.
- **Her aletin işi var (`gain`):** kazma taş kırar (elde taş gerekmez, 3 yerine 5 taş) ve kütük söker; balyoz duvar yıkar, mobilya kırar; tornavida cihazdan daha çok parça çıkarır; pense ve tornavida araba işini hızlandırır; tırmık ot temizler; yaba gübre taşır; tırpan ot ve ekini oraktan çabuk biçer. El testeresi de ağaç keser.
- **Makineler (`MOTORS`):** motorlu testere benzinle çalışır (depo 0,5 L, bidondan dolar), ağacı el testeresinden yaklaşık 9 kat hızlı keser, 130 m'den duyulur; ayrı düğmesi var (MOTORLA KES, MOTORLA DOĞRA). Matkap ahşap yapıyı, taşlama demir eşyayı hızlandırır; ikisi çalışan jeneratörün yanında dolar. Taşlama kilidi kesiksiz açar ve aranmış hurdayı bir kez keser (HURDAYI KES). Yarıda bırakılan iş de yakıt harcar.
- **Onarım (ONAR):** yüzde 62'nin altına inen saplı alet bantla ya da çubuk ve kayışla, makine hurda ve kabloyla (tornavida ya da anahtar ister) onarılır; her onarım üst sınırı yüzde 10 düşürür. Bileme eskisi gibi biley taşıyla.
- **Hareket (`life/motion.gd labour`):** testereleme, kürekle kazma, biçme, tırmıklama, çivi çakma, sıkma, motorla kesme. **Uzun saplı aletler iki elle tutulur (`life/figure.gd reach`):** sol kol sapa gerçekten uzanır, yetişmezse el sap boyunca kayar. Balta ve çapa için de geçerli.
- **Ses:** 15 CC0 kayıttan 22 kesit (`tool_*.ogg`, kaynaklar README'de).
- **Bulunma ve yapım:** tamirhane, depo, itfaiye, hangar, alet sandığı, lokomotif, araba bagajı; kazma, balyoz, yaba, tırpan, pense, tornavida demirci ocağında dövülür, tırmık tezgâhta yapılır.
- **Düzeltilen hata:** `life.finish` işi, iş kaydı silindikten sonra bitiriyordu; kayıt artık `works.finish`'e veriliyor.
- **Testler:** `tests/tools.gd` (`PART=tools`). **Denenmedi:** telefon.

### Güncelleme 61 — Askerî bölgeler, yeraltı üssü ve nadir ekipman

- **Yeraltı üssü (`vault`, `world/landmark.gd`, `world/outpost.gd`):** toprağın 4,5 m altında iki kat; aşağı inen beton yol, istinat duvarları, gözetleme kuleleri, tel örgü, beton bariyerler, kamyon ya da zırhlı araç. Yürünebilir eğim. 26×26 km'de yaklaşık 20 tane; başlangıç noktasına 1.500 m'den yakın hiç yok. Haritadaki adı "Yeraltı üssü". Var olan sığınak (`bunker`) duruyor.
- **İçi (`world/plans.gd`, `world/rooms.gd`):** komuta, koğuş, cephanelik, revir, arındırma, makine dairesi, depo; penceresi yok. Ranza, konsol, harita masası, jeneratör, sarnıç, silah dolabı, cephane sandığı, koruyucu giysi askısı.
- **Karanlık ve hava (`life/kit.gd`):** öğlen bile zifiri; 13 °C'ye yakın sabit serinlik; eski çelik sesleri. Üslerin yüzde 70'inde hava kirli: kapı açıldıktan sonra üst kat 1, alt kat 3 saatte temizlenir ya da gaz maskesi gerekir (filtre 4 saat).
- **Ekipman:** çelik başlık, gaz maskesi, gece görüşü, ısı görüşü, balistik yelek, kamuflaj, askerî bot ve sırt çantası, filtre, pil, el dürbünü, askerî telsiz, sağlık çantası, kumanya, piyade tüfeği, makineli tabanca, askerî mermi, el bombası, süngü. Yeni giysi yeri: yüz.
- **Kurallar:** yelek mermide çatlar ve korumayı kaybeder; kamuflaj fark edilmeyi azaltır; görüş gözlükleri pil harcar, telsiz gibi doldurulur; ısı görüşünde zombiler soğuktur, görünmez; dürbün bakarken 30 m öteyi gösterir ve orada ne olduğunu söyler; el bombası 3,4 saniyede patlar, atanı da yaralar.
- **Bulunma:** bu eşyalar evde, arabada, dükkânda çıkmaz; askerî kamyonda yalnız sıradan olanlar vardır. Kimi filtre boş, kimi plaka çatlak gelir.
- **Çizim:** `drive/pixel.gdshader` içine `sight` ve `clock`, `life/figure.gdshader` ile `life/beast.gdshader` içine `warm` eklendi. HUD'da gözlük ve dürbün düğmesi yalnız eşya varken görünür.
- **Kayıt:** `Genesis.VERSION` 61 oldu. Eski kayıtlar açılır.
- **Testler:** `tests/army.gd` (`PART=army`); ayrıca kodda çağrılan her sesin gerçekten bulunduğunu denetler. Tabanca kontrolü (`tests/undead.gd`) 24 yerine 120 hedefle ölçer: küçük örnekte sonucu zar belirliyordu (isabet eskisiyle aynı). **Denenmedi:** telefon.

### Güncelleme 60 — Gerçekçi sokaklar

- **Sokak eşyası (`world/kerbside.gd`):** `along(chunk)` yol çizgilerinden sonra çağrılır. Kaldırımın yola bakan kenarına 21 tür (`THINGS`): duba, yangın musluğu, dağıtım kutusu, çöp sepeti, posta kutusu, telefon, park sayacı, saksı, bisikletlik, masa sandalye, bank, reklam direği, otomat, tabela, çöp yığını, bavul, market arabası, bebek arabası, dışarı atılmış eşya, palet, varil. Yola 12 tür (`ROAD`): yol çalışması, patlak boru, dubalar, yıkık lamba, fren izi, cam, kâğıt, yağ lekesi, moloz, dal, kayıp eşya, lastik.
- **Mahalleye göre:** `quarter_of` çarşı, konut, sanayi ve eski mahalleyi ayırır; her birinin kendi olasılığı ve eşyası vardır. Küçük kasabada daha azdır.
- **Trafik düzeni:** park çizgileri, durma çizgileri, şerit okları, on bir trafik levhası, sokak adları, çıkmaz sokakta bariyer ve "çıkmaz" levhası.
- **Ara sokaklar:** çamaşır ipleri, kasalar, yığınlar; yeşil küplerin yerini gerçek otlar aldı (`world/lots.gd`).
- **Geçiş kuralı:** her eşya yerini bir doluluk ızgarasından alır (`room_for`, `take_up`): kapı önü ve duvar içi boş kalır, kaldırımda ve yolda geçilecek yer bırakılır.
- **Yeni aranacak yerler:** otomat ve alet sandığı (`life/loot.gd`). Bavul, sandık, otomat gibi küçük şeyler artık "GİR" demez (`Life.SMALL`).
- **Zemin:** kent kaldırımı ve otoparkı çizilen araziyi izler (`City.lift`, `City.drawn`).
- **Kayıt:** `Genesis.VERSION` 60 oldu.
- **Süre (geliştirme makinesi, telefon değil):** kent parçası başına arka planda ortanca 10 ms, en çok 25 ms. Gölgeli köşe sayısı kent parçasında ortalama 22.800 → 28.358, en çok 46.458 → 49.836.
- **Testler:** `tests/streets.gd`. **Denenmedi:** telefon.

### Güncelleme 59 — Çok katlı kavşaklar, rampalar, spiral ve dağ yolları

- **Planlama (`world/flyover.gd`):** otoyol üstünde dört tür (`KINDS`): `spiral` (iki kat yukarı dönerek çıkan dört kol), `clover` (yonca), `diamond` (elmas), `bridge` (sade üst geçit); ayrıca otoyolun kendisi demiryolunun üstünden geçer ve çukur yerde viyadüğe çıkar (`aloft`). Yaklaşık her 5 km'de bir büyük kavşak aranır (`site`), kendi yolu en yakın köy yoluna bağlanır (`feeder`); bağlanamayan uç beton bloklarla kapalı biter (`stub`).
- **Bağımlılık sırası (özyineleme olmasın diye):** otoyol → büyük kavşaklar (demiryolunu ve `L.run_of`'u sormaz) → demiryolları onların çevresinden → küçük kavşaklar.
- **Şeritler:** her kol bir `ribbon` (`pts`, `hs`, `arcs`, `decks`). Yerde duran parçalar `L.banks` ile zemini biçimlendirir (rampa, birleştiği yolun yüksekliğini alır), havadakiler `F.decks` içindedir. Rampalar en çok %11,5, üst geçide çıkan köy yolu en çok %14.
- **Kat kuralı:** "şu noktada zemin ne kadar yüksek" sorusu artık **kimin sorduğuna** bağlıdır. `Flyover.y(p, ayak+STEP_UP)`, `top`, `road`, `slope`, `xyz` kullan; `L.y(p)` yalnız topraktır. Bir engelin hangi kata ait olduğu `scene.levels[disk]=Vector2(alt,üst)`, sorusu `Flyover.misses(...)`. Araba, yürüyen, zombi, insan, hayvan, ok, kamera, ışık, toz, ayak sesi, kayıt (`high`) buna göre çalışır. Köprü altı yağmur ve kardan korur (`life.cover`, `life.overhead`).
- **Modeller (`world/decks.gd`):** beton tabliye, korkuluk duvarı, ayaklar, başlıklar, derz, yama, sarmaşık, sönük lamba, viraj okları; yerdeki rampada bariyer ve boya.
- **Dağ yolları (`world/passes.gd`):** düz yolun 16 m'den derin yarma istediği yerde yamacı izleyen kıvrımlı bir yol aranır (yön de bilen A*, 33 m'lik ağ, `LIMIT` %13, en çok %15, `CUT` 14 m). Bulunamazsa eskisi gibi yol yoktur. Üç dünyada (1453, 5, 77) ±6 hücrede 176 güç yerin 46'sında bulundu. Uçurum yanında korkuluk, keskin virajda kırmızı oklu levha.
- **Harita:** kavşaklar kat sırasıyla çizilir (`atlas.decks`).
- **Kayıt:** `Genesis.VERSION` 59 oldu; eski kayıttaki üs ve eşya korunur, yollar değişebilir.
- **Süre (geliştirme makinesi, telefon değil):** iki ucu dik bir yol için dağ araması 37–46 ms (ilk sürümde 85 ms); oyunun ilk açılışı 3,6 s idi, 4,9 s oldu (ilk sürümde 7,6 s). Sürerken aramalar 950 m önceden arka planda yapılır (`World.AHEAD`); saniyede 40 m ile üç dünyada hiçbir parça geç kalmadı. Ana iş parçacığında kare payı ortanca 0,07 ms, %95 1,42 ms, en çok 2,9–3,9 ms ve bellek 200–214 MB: 59 öncesiyle aynı. Kat sorusu 0,5–3 µs, spiralin içinde 12 µs.
- **Bu sırada düzeltilenler:** kampın içinde (3,6 m) artık ağaç bitmez, orada uyanan ağacın içinde kalmaz; `World.prefetch` en çok `LOAD` kadar uzağı sıraya alır (ölçüm aracı bir kilometrekare istiyordu, oyun değil).
- **Testler:** `tests/flyover.gd`. **Denenmedi:** telefon.

### Güncelleme 58 — Dünya tohumu ve kayıt koruması

- **Tohum (`world/genesis.gd`):** `Genesis.use(kod)` bütün dünyayı o sayıya çevirir (`L.SEED`, `L.sow`, bütün `static` önbellekler `REMEMBERED` listesinden silinir). `HOME`=1453 ilk dünyadır ve **bit bit eskisiyle aynıdır** (parmak iziyle ölçüldü). `read()` rakamı ya da herhangi bir kelimeyi sayıya çevirir, `show()` "482 113 907" diye yazar, `any()` rastgele dokuz hane verir. Aynı sayı + aynı `VERSION` = aynı dünya.
- **Kural — `Genesis.VERSION`:** aynı sayının başka bir dünya vermesine yol açan **her** değişiklikte bir artırılır. Yeni bir `static` önbellek eklenirse `REMEMBERED` listesine ya da `tests/worlds.gd` içindeki `ELSEWHERE` listesine yazılır; unutulursa test söyler.
- **Kayıt koruması (`life/keeper.gd`):** kayıt hangi sürümle yapıldığını (`made`), tohumu, eşyalarının yanındaki evleri (`beside`) ve gördüğü her parçanın izini (`prints`) taşır. Sürüm değişmişse: oyuncunun kurduğu her şeyin 4 m'lik hücrelerine üreteç artık bina ya da ağaç koymaz (`Chunk.make_way`), yapılar zeminin değişen yüksekliğine göre oturur (`settle`), oyuncu suya ya da duvara denk gelirse kıyıya alınır (`ashore`), izi değişen parçalarda numarayla tutulan kayıtlar (kesilen ağaç, kırılan nesne, aranan ev) temizlenir ki yanlış nesneye uygulanmasın.
- **Birden çok dünya (`life/shelf.gd`):** her kip için altı dünya saklanır (`*_dunya1.save` …). Yeni dünya eskisini silmez, rafa kaldırır.
- **Ekranlar:** ana menüde **Dünyalar** (`drive/worlds.gd`: liste, oyna, kopyala, iki kez sorarak sil, yeni dünya), karakter kurarken **DÜNYA** sekmesi (`life/maker.gd`), ikisinde de tohum alanı ve küçük harita (`drive/seedpad.gd`: rastgele, ilk dünya, kopyala, yapıştır, kendi tuş takımı, bilgisayar klavyesi). Duraklatma ekranında tohum yazar ve kopyalanır. Serbest sürüşün de kendi tohumu var.
- **Başlangıç yerleri:** 1453'ün elle seçilmiş on beş yeri aynı; başka tohumda `find_camps()` ormanın derinini arar (yollardan ve köylerden en az 536 m, 32 tohumda ölçüldü).
- **Süre (bilgisayarda):** dünya değiştirme yaklaşık 0,1 s, yeni dünyanın ilk zemini 0,3–2 s; o sırada "DÜNYA KURULUYOR" yazar. Telefonda ölçülmedi.
- **Testler:** `tests/worlds.gd` (tohum, sekiz dünya, önbellekler), `tests/shelf.gd` (raf, sayfalar, eski kayıt, korunan alan). **Denenmedi:** telefon.

### Güncelleme 57 — Metropoller ve bina çeşitliliği

- **Plan (`world/cityplan.gd`):** on bölge (`KINDS`/`ZONES`): `cbd` iş merkezi, `trade` ticaret, `old` eski şehir, `core` merkez, `mid` avlulu bloklar, `outer` seyrek ve sıra evler, `estate` siteler, `villa`, `works` sanayi, `edge` kenar. 6×6'lık şablon şehre göre döner ve aynalanır; iş merkezi, eski şehir ve meydan yan yana, sanayi ile villalar karşı uçlarda.
- **İki koordinat:** her şey düz *çizimde* yerleşir, `Plan.world/bent` onu kıvrılmış şehre taşır, `Plan.plan` geri çevirir. Sokağa bakan yapı `settle()` içinde sokağın ortasından ölçülüp sokağa dik durur; `clear()` kıvrımda iç içe girenin sonrakini siler. Büyük alanlar (stadyum gibi) `hub` ile tek parça döner. Çizim koordinatıyla dünya koordinatını karıştırma.
- **Caddeler (`world/gear.gd`, yeri `city.gd` `avenues`, `stroll`):** 26 m'lik bulvarın ortasında yeşil şerit, metropolde tramvay hattı, durakları ve yolda kalmış tramvaylar; döner kavşaklar (`Plan.island`, en az üç kolu olan yerde; ışık direği konmaz); yaya sokağı, büfeler, tezgâhlar; bir merdiveni çökmüş üst geçitler.
- **Bloklar (`world/city.gd`):** `offices`, `arcades`, `lanes`, `closed` (avlu, U biçimi), `apart`, `terraces`, `slabs`, `points`, `ring_of_flats`, `villas` (havuz, çit), `halls`, `plant` (testere çatılı fabrika, baca, silo, tank), `stores` (konteyner sahası), `bazaar`, `gardens`. Avlu ve otopark zemini `tar()` ile asfalt, stabilize ya da taş. Parklarda gölet.
- **Binalar (`world/facade.gd`):** kat planına dokunmadan görünüş: konutta 12 tarz (`LOOKS`: klasik, cumbalı, tuğla, uzun balkonlu, panel, çinili, sıvasız, ahşap, taş, sıra ev, camlı…), işyerinde camlı, bantlı, ızgara, kanatçıklı cephe; çatıda çekme kat, yarım kalmış kat, bostan, anten kulesi, helikopter pisti, otopark. Yeni kamu yapıları `Plans.PUBLIC` ve `Building.CIVIC` içinde: iş hanı, 14 kata kadar kule, AVM, katlı otopark, adliye, tiyatro, sinema, hastane, üniversite, postane, banka, müze, spor salonu. **Hepsine girilir**, odaları gezilir. Cami, kubbe, minare yok.
- **Yüksek bina ve kamera:** `cutaway.tall` ekrana girebilecek yüksek binaları toplar, `stand_off()` kamerayı geri çeker; yoksa yakın düzlem binayı keser. Çatıda duran şeyin yüksekliği `s.rise`.
- **Yol kavşağı ile demiryolu:** kavşak raylara 45 m'den yakınsa `L.lifted()` birleşen bütün yolları aynı seviyeye getirir (eskiden 9 m'lik uçurum kalabiliyordu).
- **Ölçüm (bilgisayarda, ekransız, son kodla):** şehir parçası başına köşe 65.500 → 50.300, üretim 148 → 120–141 ms (ortanca, üç ölçüm), şehirde sürerken karenin en kötü %1'i 3,63 → 2,26 ms; 4 ms'yi aşan kare 1500'de 10 → 1 (o tek kare 6,2 ms; önceki iki ölçümde hiç yoktu). Gölgelendirici değişmedi.
- **Zemin ve sundurma:** `tar()` aşınmış yerleri düzensiz toprak ve ot lekesi olarak çizer; park yolları engebede bölünüp yere uyar. Banka, müze, adliye ve tiyatronun sütunlu sundurması altında duranı bina kapatmaz (`Cutaway.under_porch`).
- **Kayıtlar:** eski kayıttaki yer aynı kalır ama şehirdeki binalar ve sokaklar değişti. Şehir içinde kurulmuş üs yeni bir binayla çakışabilir.
- **Testler:** `tests/town.gd` (on bölge, sokağa taşan ya da iç içe bina yok, çizim ile dünya arası gidiş dönüş, çeşit sayısı, 88 binada her odaya girilir). **Denenmedi:** telefon.

### Güncelleme 56 — Engellerden atlama ve tırmanma

- `drive/scramble.gd`: önde ne var (`ahead`), nasıl geçilir (`HOW`), nerede olunur (`moment`), kim başarır (`fit`, `why_not`). Yükseklik `scene.tops`, yapılar ve araba listesinden gelir; yüksekliği yazılı olmayan hiçbir şeye çıkılmaz. Yeni bir engel yaparken `Batch.part(..., yükseklik)` ya da `chunk.low()` yeter.
- Beş hareket: `step` 0,5 m'ye kadar, `hop` tek elle 1,02 m, `vault` iki elle 1,4 m, `slide` geniş şeylerin üstünden oturarak 1,36 m, `climb` 2,25 m. Eller `Motion.reach()` ile engelin tepesine konur, düşüş hızı gerçek yerçekimine yakındır.
- Nasıl: düğme (ATLA, AŞ, TIRMAN, ÜSTÜNDEN GEÇ) ya da koşarken alçak engele dayanınca kendiliğinden; peşinde zombi varken yüksekçe olanlar da. Yürürken durur.
- Sınırlar: yorgunluk, sırt yükü, yaralı kol ve bacak, hastalık, soluk. Omuzda tomruk varken yalnız alçak şeyler. Arkası boşluk, su ya da köprü dışıysa olmaz. Yağmur, buz ve yorgunluk ayak kaydırır; tel ve çalı sıyırabilir. Soluk harcar, ses çıkarır.
- Zombiler (`undead.climbs`): yürüyen 1,12 m, topal 0,55 m, koşan 1,36 m; çoğu öbür yana düşer. Vurulunca bulunduğu yana düşer. Oyuncunun kurduğu çit ve duvarlara tırmanmazlar, eskisi gibi vururlar. Hayvanlar ve başka insanlar atlamaz.
- Engel arama 82 µs (395 engel arasında), saniyede 8 kez. **Testler:** `tests/over.gd`. **Denenmedi:** telefon.

### Güncelleme 55 — Zombi sesleri

- `life/throats.gd` (`life.undead.throats`): 49 kamu malı kesit (`art/z_*.ogg`, 700 KB, kaynaklar README'de), dört gırtlak (`deep`, `rasp`, `dry`, `high`). Her zombinin gırtlağı ve perdesi `who` sayısından gelir ve hep aynı kalır.
- Türler (`SORT`): `calm` dolaşan, `pant` yakındaki soluk, `see` fark eden, `hunt` kovalayan, `scream` koşan, `bite` saldıran, `pain` vurulan, `end` ölen. Her birinin ses gücü, menzili, bekleme aralığı ve önceliği ayrı. Bir gırtlaktan aynı anda tek ses çıkar, aynı kayıt üst üste çalmaz.
- Yön ve uzaklık: her ses kendi hattında (6 ağız, 3 ayak) görüntünün soluna sağına yerleşir, uzaklaştıkça kısılır ve boğulur. Çalarken de izlenir, yaklaşan zombi yaklaşırken duyulur. En yakın ikisinin sürüyen ayağı 15 metreden gelir.
- `way()` arada ne olduğuna bakar: duvar, kapalı ya da açık kapı, tahtalı pencere, kat, bina köşesi, kendi kurduğun oda, araba. Açık kapıdan gelen ses kapının yönünden duyulur.
- Kapıya vurma sesi de bu hatlardan geçer. Yeni bir zombi sesi için `throats.cry(z,tür)` ya da `throats.noise(...)` kullan; `game.fx.play_sound` yönsüzdür.
- Maliyet: 50 zombide adım başına ortalama 9,5 µs, en çok 140 µs (bu makinede, sessiz sürücüde; hatların süzgeç yükü ölçülmedi). **Denenmedi:** telefon; kayıtlar kulakla dinlenerek değil açıklama ve ölçümle seçildi, kullanıcıya önizleme gönderildi.

### Güncelleme 53 — Kapı önleri (Build 22 notu, fotoğraf IMG_6325)

Main'de (`0446bec`); Build 23 için ayrı onay gerekir.

- **Sebep 1, gömülen karakter:** bina, duvarlarının değdiği en yüksek yere göre düz durur (`Building.stands_on`), yani yamaçta kapısı sokaktan yukarıda kalır. Ölçüm: 306 kapının dörtte birinde fark 45 cm'den çok, en çok 1,4 m. Eşik taşı bina yüksekliğinde çiziliyor, karakter ise zeminde yürüyordu.
- `world/stoop.gd`: her kapıdan zemine inen sahanlık ve basamaklar (`s.stoops`), yükseğinde korkuluk. `scene.raised(p)` çıplak zeminden ne kadar yukarıda durulduğunu verir; oyuncu, zombi, insan ve hayvan bunu kullanır. Yeni bir figür zemine basacaksa `L.y(p)+scene.raised(p)` de. Yandan 42 cm'den yüksek basamağa çıkılmaz (yalnız oyuncu); araba yüksek basamağa çarpar.
- **Sebep 2, havada duran lacivert parça:** dükkân tabelasıydı; birinci kat balkonunun döşemesi yazısını ve sağ yanını kapatıyordu. Dükkânın hemen üstünde artık balkon yok, pencere var (`Plans.windows`).
- Aynı türden bulunanlar: bina temeli yamaçta zeminin üstünde bitebiliyordu, veranda direkleri havada kalabiliyordu, çöp konteyneri, bahçe duvarı ve park etmiş araba kapının önünü kapatabiliyordu (`Stoop.clear`).
- **Testler (`tests/doors.gd`, `PART=doors`).** **Denenmedi:** telefon.

### Güncelleme 54 — Titreyen uyarılar

- **Sebep:** `undead.chasing` her fizik adımında sıfırlanıyor, ama zombiler sırayla 2–8 adımda bir işleniyordu; sayı ara adımlarda 0 oluyordu. Aynısı `holding` ("Tutuldun!") için de geçerliydi. Artık her adımda hepsi sayılır.
- Ekran `undead.after` sayısını gösterir: artınca hemen, azalınca 1,6 sn, sıfırlanınca 3,5 sn sonra değişir. Benzetimde 42 saniyede sayı 600 yerine 14, uyarı 50 yerine 5 kez değişti.
- Durum simgeleri (`life/screen.gd` `steady()`): eşikte gidip gelen simge 2,5 sn kalır; aynı ağırlıktakilerin sırası sabittir (önceden yer değiştirebiliyorlardı).
- `holding` artık kesintisiz sayıldığı için tutulunca yavaşlama da kesintisiz; eski ortalamaya yakın kalsın diye `freedom()` .22/.1 yerine .42/.22.

### Güncelleme 52 — Genel optimizasyon

Oyuncunun Build 21 notu: "az önce 15-20 dk oynadım kasma yoktu sonra ormanlardan geçince kasmalar olmaya başladı fps düştü baya". Main'de (`5041e45`) ve Build 22'de.

- **Zamanla birikme yok:** 20 dakikalık benzetimde aynı ormanda kare hesabı artmadı (2,21 → 1,82 ms), nesne ve bellek düzeyi sabitlendi.
- **En pahalı şey HUD'du.** Apple çipinde (`tests/cost.gd`, "Apple cost" işi) orman karesi: şekiller tek tek çizilince 10,3–15,8 ms, tek sayfadan 3,7–5,2 ms, HUD'suz 3,4–5,2 ms. Ağaçlar, gölgeler ve ot tek tek kapatılınca belirgin kazanç çıkmadı. **Sınır:** bu sanal bir Mac ve ANGLE sürücüsü, telefon değil; oranlara bak, süreye değil. Telefonda doğrulanmadı.
- `drive/pen.gd`: HUD'un daire, yay, çizgi ve kutuları `hud.pen.*` ile çizilir. Aynı yerde üçüncü kez görülen şekil 2048² sayfaya bir kez beyaz çizilir, sonra renklendirilip basılır. HUD'a yeni şekil eklerken `draw_circle`, `draw_arc`, `draw_polyline`, `draw_colored_polygon` kullanma; test yakalar. HUD dört karede bir yenilenir, dokunuşta hemen.
- `game.gd` `tell()`: malzemeye yalnız değişen değer gider. `FAINT`: gündüzün çok hafif loşluğu gece sayılmaz, lambalar açık gündüzde hesaplanmaz (önceden gündüz saatlerinin %53'ünde boşuna hesaplanıyordu; kare süresine etkisi yazılım çizicisinde ölçülemedi).
- `drive/puff.gdshaderinc`, `drive/chip.gdshader`: toz ve kar parçacıkları doğarken bir kez yazılır, hareketi ekran kartı hesaplar. Tekerlek izi her adımda baştan kurulmaz, ucuna eklenir. Bir parçacığın ineceği an doğarken bulunur (sapma ortanca 0,1 mm, p99 10 cm; uçurum kenarında daha çok).
- Masaüstünde kare başına oyun hesabı, ormanda arabayla: ortanca 4,70 → 4,04 ms, p95 7,55 → 6,43 ms; yürürken 2,00 → 1,93 ms.
- Lambaların Apple çipindeki etkisi ölçülemedi: "Apple cost" işi 23 Aralık'ta iki kez boş Mac bulamadı. GitHub böyle durumda işi hiç başlatmadan "cancelled" yapar; bu bir hata sonucu değildir, `rerun-failed-jobs` ile yeniden dene.
- **Deneme betiği tuzağı:** arabayı `sim.reset` ile uzağa taşıyınca `view_on_car(0., true)` çağır. `jump_camera()` yetmez: kamera süzülürken hedefteki arazi boşalır ve kareler zeminsiz çıkar.
- **Oyuncudan iste:** ormanda birkaç dakika sürdükten sonra duraklatma ekranındaki kare süreleri.

### Güncelleme 51 — Hava ve çevre sesleri

- `world/skysound.gd`: 16 döngü (`BEDS`). Yağmur: çiseleme, sağanak, toprak, yaprak, su, araç tavanı, cam, saç çatı, kiremit çatı. Kar: sessiz yağış, tipi. Rüzgâr: açık arazi, ağaçlar, şehir, fırtına, içeriden. `mix(e)` yalnız hesaplar (testler onu sorar), `survey()` yeri, `shelter()` aracı ve çatıyı okur. Toplam `TOP` üstüne çıkmaz.
- Dışarının bütün sesleri (`world/ambience.gd` dahil) `KiyiOutside` kanalından geçer; araçta ve evde alçak geçiren süzgeçle boğulur. `WITHIN` içindekiler süzülmez.
- Her döngü kendi zamanında kabarır ve alçalır, geçişler yumuşaktır. Eski `field_rain`, `field_wind`, `field_thunder` kalktı. Yeni döngü eklenince `.import` içinde `loop=true` olmalı.
- Sac çatı sayılan binalar: `TIN` (ahır, sanayi, garaj, depo, baraka).

### Güncelleme 50 — Yıldırım ve gök gürültüsü

- `world/lightning.gd`: ne zaman, ne uzaklıkta, kaç vuruş. Ortalama aralık: şiddetli fırtına 48 sn, sağanak 170 sn, yaklaşan fırtına 62 sn (yalnız ufukta), tipi 460 sn; çisede ve sakin karda yok. Testte bir saatte 76 / 20 / 53 / 12. Gürültü uzaklık / 343 m/s sonra gelir. Bir çakmada en çok üç vuruş.
- `world/bolt.gd`: görüş alanına düşen yıldırımın her seferinde yeni kurulan çatallı çizgisi. En yüksek ağaca düşer (`windfall.tallest`), yarısında ağaç devrilir; oyuncunun üstüne düşmez. Gölgeler o an yıldırımdan uzağa döner.
- Ses: yakın, orta, uzak üçer kayıt; uzaklaştıkça alçalır, boğulur ve uzar; aynı kayıt art arda çalmaz.
- Ölçüm (masaüstü): hava sesleri kare başına ortanca 0,016 ms, yakın yıldırım bir kez yaklaşık 1 ms. Telefonda ölçülmedi.

### Güncelleme 49 — Sinyaller ve dörtlü flaşör

- `drive/blinkers.gd`: dakikada 90, bozuk ampulde hızlı; ampul ısınıp soğur; dönüş, şerit değişimi ya da 420 m sonra kendi kapanır. Röle sesi araç içinde. Hayatta kalmada dörtlü aküyü tüketir ve araçla kalır.
- Düğmeler direksiyonun üstünde (klavye Z, X, H); ayarlardan kapatılabilir. Küçük lamba yuvaları: 0–3 arka ve iç, 4–5 ön sinyal, `FIRES` (6) ve sonrası ateş ve lambalar.

### Güncelleme 48 — Görünmez binalar

- **Bulgu:** binalar yalnız `world/house.gdshader` ile çizilir. Güncelleme 38–47'de köşe ile piksel arasında taşınan değer sayısı motorunkiyle birlikte 16–17'den 21–22'ye çıkmıştı; telefonların güvence altına aldığı sayı 15. Sınırı aşan malzeme çizilmez, çarpışma ise kalır; bu, oyuncunun gördüğü belirtiye uyar.
- **Düzeltme:** değerler paketlendi (kendi değeri 16 → 7). Görüntü 8 sahnede aynı kaldı. `tests/check.gd` `whole_shader()` hiçbir malzemeye 10'dan fazlasına izin vermez.
- **Kanıt (iOS simülatörünün OpenGL ES sürücüsü, "link" işi, çalıştırma 51269555936):** sınır 15 vektör, 60 bileşen. Build 20'nin 7 bina programının 7'si de reddedildi (`Implementation limit of 60 varying components exceeded`), düzeltilmiş kodun 7'si de bağlandı. Mac'in ekran sürücüsü ikisini de çizer, orada hata görünmez. Oyuncu Build 21'de telefonda doğruladı. **Hâlâ görünmeyen bina varsa** sıradaki şüpheli `world/cutaway.gd` peçesi.
- `tests/seen.gd` (ekran ister): 21 bina ve yapı türünün her birini düğümü açık ve kapalı çizip karşılaştırır, `BLANK=0` olmalı. `.github/workflows/apple-gl.yml` ("Apple graphics") aynı denemeyi Mac'te yapar, gizli değer kullanmaz.
- Duraklatma ekranında GÖSTERGELER düğmesi artık kare sürelerinin altında kalmıyor.

### Güncelleme 47 — Elektronik öğrenme ve üretim

- **Öğrenme (`life/gadgets.gd`):** yeni beceri `electro`. Kitap okumadan ilerlemez: üç cilt sırayla okunur ve tavanı 3, 6, 10. seviyeye açar (`CAP`). `Skills.practise("electro")` tavanı aşmaz. Dergi (`magazine`, altı sayı, birer saat) bir cihazın şemasını öğretir; ses tuzağı, el dinamosu, hareket alarmı, telsiz yapımı, güneş paneli ve jeneratör yapımı seviyenin yanında şemayı da ister. Okunanlar `skills.read` içinde `electro1..3` ve `mag0..5` olarak kayda girer.
- **Tarifler (ELEKTRİK sayfası, hepsi masada ve havyayla):** onarım: el feneri 1, soba 2, telsiz 3, mini buzdolabı 4, jeneratör 5. Yapım: havya 1, el feneri 2, ses tuzağı 2, devre kartı 3, dinamo 3, hareket alarmı 4, telsiz 5, güneş paneli 6, jeneratör 8. Devre yanma olasılığı beceriyle düşer. İnce iş olduğu için ışık ister.
- **Bozuk cihazlar:** `Gadgets.DEAD` bulunan fener, telsiz, soba, buzdolabı ve jeneratörün bir bölümünü bozuk çıkarır. Çantada ONAR (tarife götürür) ya da PARÇALA; acemi küçük parçaları kırar.
- **Yeni cihazlar:** ses tuzağı 20 sn sonra öter, 72 m'den zombi toplar; hareket alarmı 6 m'ye zombi girince öter ve uyandırır (ikisi de `hunt.traps`); dinamo telsizi kolla doldurur; güneş paneli (`Builds.KIND.solar`) sessizdir, yalnız lamba ve buzdolabını taşır, bulut ve kar verimi düşürür, takılan akü geceyi karşılar (`Power.shine`).
- **Nerede bulunur:** yeni dükkân TEKNIK (elektronikçi), kütüphane rafları (`Loot.SHELVES`; her kütüphanede ortalama iki ilk cilt), hangar, kontrol kulesi, okul, evler. Televizyon, makine sökünce parça verir.
- Yeni yapı türü eklenince `tests/icons.gd` ile `art/builds.png` yeniden çizilir (ekran ister). Testler `tests/craft.gd` `electronics()`.
- Ölçüm (masaüstü, arayüzsüz, yanında test çalışırken): kare en uzun 5,39 ms. Telefonda ölçülmedi.

### Güncelleme 46 — Özel yapılar ve bölgeler

- **Şehrin içinde (`world/sights.gd`, yeri `cityplan.grand(town)`):** stadyum, lunapark, hayvanat bahçesi, otogar; ayrıca han (kervansaray) ve otel. Büyük şehir `Cityplan.metro(town)`. 148 şehirlik örnekte stadyum 73, hayvanat bahçesi 40, lunapark 26 şehirde var; her şehirdeki takım farklı.
- **Şehrin çevresinde ve kırda (`world/landmark.gd` yeri bulur, `world/outpost.gd` çizer):** havalimanı (yalnız büyük şehirde; pist araziye göre 676, 526 ya da 390 m), askerî üs, liman (yalnız açık denizde), su deposu, iskele, su kulesi, yel değirmeni, sığınak. Kırdaki değirmen ve sığınak 1200 m'lik karelerde aranır.
- **Zemin:** `Landmark.height` yeri düzler, `Landmark.shore` rıhtımı ve iskeleyi yürünür yapar. Yolları döşeyen kod `L.dist` değil **`L.wet`** kullanır (inşaattan önceki su). Landmark yalnızca `L.natural`, `L.base_height`, `L.road_at`, `L.node`, `L.city_of` sorabilir; `L.sample`/`L.y` sorarsa sonsuz döngü olur.
- **Hız:** bir şehrin çevresini bulmak bilgisayarda 1–3 sn sürebilir. `Landmark.due(p)` + `World.look_ahead` bunu şehre 5,6 km kala arka planda yapar; `in_reach` uzaktaki şehri hiç hesaplatmaz. Yeni sorgu eklerken `of_city`'den önce `in_reach` sor.
- **Girilen yeni binalar:** otel, otogar, havalimanı terminali, koğuş, karargâh, sığınak (rampayla yer altına iner, penceresi yok).
- **Hayatta kalma:** `loot.gd` `PLACE`'e uçak, hangar, kontrol kulesi, helikopter, konteyner, gemi, askerî araç, çadır ve sandık vb. eklendi; askerî dolaplardan `ARMY`, sığınak deposundan `RATIONS` çıkar. Su kulesi, depo ve su tankerinden temiz su içilir, şişe doldurulur; dona kapılınca akmaz. `Landmark.crowd(p)` üsleri ve havalimanlarını kalabalık yapar.
- **Harita:** yakınından geçilen özel yer haritaya adıyla işlenir (`atlas.found`, kayda girer). Yaratıcı modda hepsine ışınlanılır.
- Test: yeni parça `PART=places`. Ölçüm (masaüstü, arayüzsüz): kare p99 1,52 / 1,40 / 3,04 / 2,02 ms, en uzun 4,07 ms. Telefonda ölçülmedi.
- Sınır: her büyük şehre havalimanı sığmıyor (denenen 7'nin 5'inde yer var). Eski kayıtta yeni yerlerin kurulduğu zemin ve bazı şehir blokları değişti. `tests/check.gd`'deki tarla örneği (-7,3) artık değirmen olduğu için (-7,5) oldu.

### Güncelleme 45 — Demiryolları ve trenler

- **`world/railway.gd` (güzergâh):** otoyolla aynı arama, ama eğim en çok %5 (geçitlerde kısa süre %7), kurp yarıçapı en az 145 m. Her komşu şehir çiftinde hat yok: çiftlerin %78'i istenir, garı sığmayan ya da yolu bulunmayan düşer. Test alanında 11 hattan 8'i kuruldu, 12 şehrin 11'inde gar var.
- **Hat numarası:** `id.z` **eksidir** (`L.rail(z)`). Köyler arası yolu isteyen kod artık `L.plain(int(s[11]))` kullanmalı; `s[8]==0` üçünü de kapsar. `road_at()[7]`: 0 yol, 1 otoyol, **2 demiryolu**. Zemin gölgelendiricisi demiryolunu tür 2,25'ten tanır.
- Her hattın her şehirde kendi garı var (`gates_of`). Otoyolla kesiştiği yerde hat otoyolun yüksekliğine iner ya da çıkar.
- **Köy yolu rampası (`L.ramped`):** köyler arası yol, otoyol ve demiryolu geçidine 50–260 m'lik rampayla ulaşır. Önceden 50 m içinde dik tırmanıyordu; bu otoyol geçitlerini de düzeltti.
- **`world/trackside.gd`:** ray ve travers (eksik, bükülmüş, sökülmüş yerlerle), hemzemin geçit (kalas, çapraz levha, kolu kırık bariyer), telgraf direği, sinyal, gar (meydan, bina, iki peron, bekleyen tren), köy durağı (ad levhası, su kulesi), trenler. Yaklaşık her 1150 m'lik dilimde bir tren olabilir; yarısı raydan çıkmış. Lokomotif, yolcu, kapalı, tanker, dökme yük ve düz vagon; pas, yosun, sarmaşık.
- Vagonlar aranır (`wagon`, `coach`, `engine`, `tank_car`), gar binasına girilir (`station_hall`). Tanker vagondan hortum ve bidonla yakıt çekilir.
- Demiryolu köprüleri taş kemer ya da çelik kafestir. Haritada hat kesik ince çizgidir.
- `Motorway.smooth` artık her virajı bitene kadar yumuşatır ve noktaları eşit dizer.
- Ölçüm (masaüstü, arayüzsüz): kare p99 1,54 / 1,34 / 2,60 / 2,15 ms (gidiş, dönüş, şehir, otoyol). İlk bölge kurulurken çevredeki bütün hatlar bir kez aranır, en uzun parça 1,5 sn sürdü (önce 0,84). Telefonda ölçülmedi.
- Sınır: trenler hareket etmez, üst geçit ve tünel yok; dağda yarma 60–70 m'yi bulabilir. Eski kayıtta hattın geçtiği yerde zemin değişti.

### Güncelleme 44 — Otoyollar ve dünya ölçeği

- **`world/motorway.gd` (güzergâh):** birbirine en yakın şehirler bağlanır (aradan ikisine de daha yakın üçüncü şehir geçmiyorsa, en çok 21 km). Yol 140 m'lik ızgarada `AStarGrid2D` ile aranır; su, yamaç, köy (yarıçap + 150 m) ve başlangıç kampı (520 m) pahalıdır. Eğim en çok %7,5, viraj yarıçapı en az 80 m. Bir yol masaüstünde 30–130 ms, bir kez hesaplanır ve `ways` içinde kalır.
- **Yol numarası:** `id.z` 1–3 köyler arası yol, **4–9 otoyol** (`L.fast(z)`), 10 ve üstü sokak. `s[8]==0` artık otoyolu da kapsar; köyler arası yolu isteyen kod `L.fast(int(s[11]))` ile ayırmalı. `L.road_of(id)` ikisini de verir.
- `road_at()` sonuna iki değer eklendi: [7] otoyol mu, [8] en yakın otoyola uzaklık. Otoyolda uzaklıklar yarıya iner (`WIDE` 0,5), yani 4,6 = 9,2 m. Zemin gölgelendiricisi otoyolu tür 3,45'ten tanır.
- Kavşakta otoyol yatağını korur, köy yolu 50 m içinde ona tırmanır ya da iner. Üst geçit yok: zemin tek katlı yükseklik alanıdır.
- **`world/wayside.gd` (yol kenarı):** korkuluk, çizgi, gerçek köy adı ve uzaklığıyla çıkış tabelası, üst tabela, her şehirden önce gişe, yaklaşık 5 km'de bir dinlenme tesisi (kafe, market, tamirhane, pompa, tır parkı), terk edilmiş araçlar. Her yönde bir şerit hep açıktır ve test edilir.
- Köprü (`bridge.gd`) `wide` ile genişler; otoyol köprüsü hep beton kirişlidir, ortasında beton duvar vardır.
- **Düzeltme:** bataklık gölcükleri bütün yolların üstünü kaplayabiliyordu; yol artık set üstünde (`L.dam`).
- Ölçüm (masaüstü, arayüzsüz): otoyolda kare p99 2,56 ms; otoyol parça başına 2–7 bin üçgen ekler. Telefonda ölçülmedi.
- **Eski kayıtlar:** otoyolun geçtiği yerde zemin değişti; tam oraya kurulmuş bir üs yolun üstünde kalabilir.

### Güncelleme 43 — Çatıda kar, sarkıt, erime ve mevsim

- **`world/roofsnow.gd`:** evin kışı. `slope()` eğimli çatı (dik çatı az tutar, kar saçağa doğru yığılır, sırttan rüzgâr alır, güneşli yüz daha az), `terrace()` düz çatı (korkuluk dibinde yığın), `icicles()` sarkıt ve damla, `bank()` dik çatıdan kayıp duvar dibinde yığılan kar (kapı önü boş). `building.gd` içinde `roof()` eğimleri döndürür, `winter()` en son çağrılır: bu köşelerin **rengi renk değil sayıdır**, üstlerine boya sürme.
- Hepsi örgüde düz yatar, `house.gdshader` kaldırır. Yüzey numaraları: 9 kar, 14 buz, 15 damla.
- **İklim (`climate.gd`):** `shed[13]` çatının bıraktığı kar (güneş ve ılık hava artırır, yeni kar sıfırlar), `hang[13]` sarkıt boyu (gündüz güneşi eritir, ayaz dondurur; 0,3 derecenin üstünde kısalır). `depth` gibi takvimden hesaplanır, kaydedilmez.
- Erimede çatı yama yama açılır, eski kar grileşir, sarkıttan su damlar, ıslak duvar ve kiremit koyulaşır.
- **Mevsim:** sonbaharda çatı ve çıkıntılarda yaprak, sert ayazda kırağı, kurak yazda toz, yağmurda koyu cephe.
- Şehir karesi yazılım çiziminde yazın 84 → 85–91 ms, karda 118 ms (doku koşula alınmadan önce ölçüldü). Bellek şehirde 231 → 247 MB. Telefonda ölçülmedi.

### Güncelleme 42 — Ormanlar ve bataklıklar

- **`world/wildwood.gd`:** ormanın ve bataklığın karakteri tek yerde. `stand(p)` = [yaş, açıklık, fırtına devriği]: genç sık orman, karışık orman, altında fidan bekleyen birkaç dev ağaçlı yaşlı orman, açıklıklar ve kökleriyle devrilmiş ağaçların yan yana yattığı yerler. `floor()` orman tabanını koyar: eğrelti yatakları, böğürtlen, fidan, yosun, mantar halkası, kopmuş kalın dal, kütük. Kalın yaşlı gövdelerin dibinde yosun var.
- **Bataklık:** `wet(p)` = [sazlık, ıslak koru, açık turbalık]. Uzun kamış, su mercimeği ve nilüfer, kızılağaç, söğüt, huş ve boğulmuş kuru ağaçlar, pamuk otu, yosun. Zeminde (`coast.gdshader`) çamur ve duran su. Göller büyüdü: `pool` formülündeki .12 üç yerde (`land.gd`) aynı olmalı.
- **Etkisi:** `L.bog(p)` 0..1. Bataklık yayayı en çok %38 yavaşlatır ve ayakkabıyı ıslatır, donunca taşır. Araba için zaten MUD zemini var.
- Bataklık karanın yaklaşık %7–8'i; oranı değiştirmedik, çünkü yeryüzü yüksekliği ona bağlı ve eski kayıtlardaki yapılar yerinden oynardı.
- Gölge dahil orman karesi yazılım çiziminde 138 → 153 ms oldu (telefonda ölçülmedi). `bench` süreleri aynı.
- Testte ağaç seçerken boyuna bak: genç ağaç artık çok (2,3 m'den başlar).

### Güncelleme 41 — Sade ve ayarlanabilir HUD

- **`drive/looks.gd`:** hangi gösterge ne zaman görünür, tek yerde. `stir(ad, saniye)` bir şeyi bir süre gösterir; `row(kip)` saatin yanındaki düğmeleri, `vitals()` araç çubuklarını verir. Yeni bir düğme `row` içine, çizimi `touch.draw_row` içine, yeri `slot(ad)` ile gelir; sabit koordinat yazma.
- **Sürüşte:** saat ve sıcaklık tek kısa satır. Hız, vites ve devir altta ince bir satır. Far düğmesi karanlıkta ya da far yanarken, sis farı fırtınalı gecede, yakıt, akü, ısı ve hasar yalnız azalınca ya da değişince. Motor kapatma düğmesi yalnız dururken.
- **Yayada:** öneri satırı yeni bir şey söylediğinde 10 saniye görünür, tehlikede hep. Düğme yazıları ilk 100 saniyede. Yerin adı girince ortada belirip kaybolur; fırtına uyarısı da oraya gelir.
- **"⋯" düğmesi** gizli olanların hepsini 8 saniye açar.
- **Mola > GÖSTERGELER:** boyut, saydamlık, harita, saat, hız, araç çubukları, düğme yazıları. `driver.cfg` içinde `[hud]`.
- **Boyut:** HUD düğümünün kendisi ölçeklenir (`touch.lay_out`). İçerideki her koordinat çizim birimindedir: dünyadaki bir yer için `hud.spot(xyz)`, dokunuş için `from_view`, bütün ekran için `whole()` kullan, `unproject_position` ve `e.position` doğrudan kullanılmaz. Sayfalar (çanta, harita, menü) her zaman ölçek 1'dedir.
- Pedallar daha küçük çizilir, dokunma alanları aynı kaldı.

### Güncelleme 40 — Hayvanlar

- **Hızlar (`Beasts.WHAT` run, `Beasts.PACE`):** geyik 45 → 32 km/sa, tavşan 38 → 30, kurt 39 → 31, domuz 31 → 24, ayı 34 → 27, koyun 20 → 17, tavuk 14 → 11. Bunlar kısa kaçış hızıdır, türün rekoru değil. Birkaç saniye sonra yorulur, tırısa düşerler (`burn`).
- **Hareket:** her türün hızlanması (`push`) ve yere tutunması (`grip`) var; hızlıyken yay çizerek döner, keskin dönüşte yavaşlarlar. Suyu önceden görüp kıyı boyunca kıvrılırlar.
- **Ayaklar:** adım boyu hızla uzar (`Beasts.stride`), bacağın salınımı adım boyu ve kalça yüksekliğinden hesaplanır (`Beasts.sweep`). Yürüyüş, tırıs ve dörtnal ayrı (`Beasts.gait`: 1, 1,25, 2). Bir hızı değiştirirsen `stride` değerini de gözden geçir; test ayak kaymasını ölçer.
- **Günlük hayat:** otlar, adım adım ilerler, başını kaldırıp bakınır, öğlen ve kötü havada yatarlar. Beş dakikanın dörtte biri ile üçte biri yürüyerek geçer, hiç koşmazlar.
- **Tepki:** uzaktaki rölanti motoru 18–21 m'den duyulur, hızlı araba 70 m'den. Arabanın önünden yana kaçarlar. Gece farda bazıları donup kalır. Kaçtıkları tehlikeyi 40 saniye unutmazlar; iki tehlike arasında kalınca yana çıkarlar.
- **Takılma düzeltildi:** uzaktaki kamp ve sürü yerleri oyun akışında aranıyordu ve ara sıra 16–31 ms sürüyordu. Artık arka planda (`life/errand.gd`). Testler `Errand.aside=false` ile hemen sonuç alır.

### Güncelleme 39 — Ormanda FPS

Oyuncunun bildirdiği düşüşün üç nedeni bulundu; ağaç sayısı ve görüntü değişmedi.

- **Gölge haritası:** 2048×2048'lik harita, resmin yaklaşık 20 katı noktadır ve her yaprak orada da `objects.gdshader`'ın bütün hesabıyla çiziliyordu. Gölgeler artık aynı örgüden, `shade.gdshader` ile çizilir: her şey köşelerde karara bağlanır, hiç `discard` yok. Yeni bir yaprak türü ya da sallanma eklersen iki gölgelendiriciyi birlikte değiştir. `discard` ekleme.
- **Görünmeyen gölge:** gece ve kapalı havada güneş gölgesi görünmediği hâlde çiziliyordu. `game.paint` artık `light.shadow_caster_mask=0` yapar. `shadow_enabled` kapatılmaz; o, bütün gölgelendiricileri yeniden derletir.
- **Ekran dışı ağaçlar:** örgüler parça boyunca uzun şeritlerdi, ucu görünen bütünüyle çiziliyordu. `chunk.winding` (Hilbert eğrisi) ile `World.SLICE` 6000: her dilim yaklaşık 16–19 m'lik bir küme. Otlar parça başına dört kare (`Meadow.split`).
- **Ölçüm (bu bilgisayarda, ekran kartı yok, yazılımla çizim; oranlar yol gösterir, süreler telefon süresi değildir):** sık orman gündüz 231 → 138 ms, gece fırtınası 222 → 106 ms. Çizilen üçgen 197 bin → 117 bin, gölgede 193 bin → 148 bin. Çizim çağrısı 99 → 136. Şehir merkezi 112 → 104 ms.
- **Ayrı ayrı ölçülenler:** ormanda betik süresi sürüşte ortanca 3,5 ms, yürüyüşte 1,8 ms; çarpışma, animasyon ve hayvanlar ormanda belirgin bir yük değil. **60 FPS telefonda doğrulanmadı.**
- **Dünya:** ağaçların ekilme sırası değiştiği için yerleri de değişti (`Life.PLANTED` 37).

### Güncelleme 38 — Havaya fırlayan araba ve uzun gölgeler

- **Neden:** yükseklik yalnız en yakın yolun yatağından alınıyordu. İki yolun ayrıldığı ya da kesiştiği yerde zemin bir santimde 10 metreye kadar sıçrıyordu; yaylar bunu 83 m/s'ye varan bir itmeye çeviriyordu.
- **Zemin (`land.meet`):** yakındaki bütün yolların yatakları uzaklığa göre harmanlanır, 25–33 m arasında söner. Doğal zemindeki 5–13 cm'lik gizli basamaklar da (plato ve kayalık eşikleri) kapandı. Kalan en büyük basamak köprü kenarı ve gerçek uçurumlar.
- **Yaylar (`springs.CLIMB`, `CLIMB_LEAST`, `GIVE_BACK`):** teker bir engele hızıyla orantılı tırmanır; lastik takoz aldığının %40'ını geri verir. Kapalı bir engel arabayı durdurur, fırlatmaz.
- **Yokuş:** aracı geri iten kuvvet tekerin gerçek yüküyle hesaplanır.
- **Köprüden düşen araba** korkuluğun dibine değil şeridine geri konur (`handling.haul`).
- **Gölgeler (`game.turn_sun`):** güneş en alçakta bile gölge, nesnenin boyunun yaklaşık 1,3 katını geçmez (önce 3 katıydı).
- **Ölçüm:** 50 km/h ile 423 kavşak geçişi, üç araç türü: yukarı hız en çok 59 → 4,8 m/s, yerden yükselme 9 m → 25 cm. Bilgisayarda kare süresi değişmedi; ilk yükleme parçaları daha yavaş (ortanca 39 → 52 ms, tek koşu). **Telefonda denenmedi.**
- **Kayıtlar:** `Life.PLANTED` 37 (zemin değişti, kesilmiş ağaçlar bir kez yeniden görünür).

### Dördüncü liste — gerçekçilik, fizik ve çevre (Güncelleme 29–36)

Oyuncunun 22 Aralık belgesi ("Bitene kadar bunu yap"): kamera (29), araç fiziği ve hasarı (30), çarpışma ve çevre (31), kar (32), yeryüzü (33), şehirler (34), terk edilmişlik (35), genel denetim (36). Sırayla, sormadan yapılır; main ve TestFlight için onay gerekir. Ayrıntı: `YOL_HARITASI.md`, "Dördüncü liste".

### Güncelleme 37 — Kasma, devrilen araba, kırılan köprü ve duvar

Oyuncunun Build 19 yorumundan: "Takılmalar çok az oluyor, hafif kasma hissi az oluyor" ve listedeki eksik gerçekçilik.

- **37a, kasma:** kalan bütün gölgelendiriciler açılışta hazırlanır (`game.warm_up`, `casts.warm`, `chart.materials`); yeni bir etki malzemesi eklenirse oraya da ekle. HUD iki karede bir çizilir (`hud.refresh`, `tied` iken her kare), yağmur ve kar ayrı katmanda (`hud.air`). Uzak zombiler seyrek adım atar (`undead.beat_now`), arası yumuşatılır. Dakikalık kayıt arka planda yazılır (`life.save(true)`, `life.written()` bekler). `World.BUDGET` 1000. Bilgisayarda betik süresi (ortanca/p99, ms): 50 zombi ile yürüyüş 3,09/5,15 → 2,30/4,46; gece fırtınası 6,96/10,64 → 5,48/8,99. **Telefonda ölçülmedi.**
- **37b, devrilme (`drive/tumble.gd`, yeni):** araba yandan kaldırıma, alçak engele ya da çim topağına takılınca devrilir; yan, tavan ya da tam tur. Tavan ve yanlar ezilir (`panels.bash`), alt taraf modellidir (`coupe.belly`). Serbest sürüşte DOĞRULT düğmesi; hayatta kalmada inip levye, tomruk, tahta ya da krikoyla doğrultulur, tavan üstünde yağ ve benzin akar. Yatan araba kayda girer (`c.roll`).
- **37c, köprüler (`world/bridge.gd`):** ahşap, çelik ve taş kenarlar 3 metrelik parçalarla kırılır (`breakage.STUFF` `balustrade`, `railing`, `parapet`); makaslı köprünün ana kirişleri kırılmaz. Tahta suda yüzer, demir ve taş dibe gider.
- **Suya düşme (`handling.plunge`, `sink`, `haul`):** derin suda (kıyıdan 8 m, `DEEP`) araba birkaç saniye yüzer, burnu öne batar. Serbest sürüşte ve yaratıcı modda köprüye geri konur; hayatta kalmada şoför çıkıp yüzer, araba içindekilerle birlikte kaybolur. Sığ derede batmaz, sürerek çıkar.
- **Duraklar (`roads.bus_stop`):** artık parça olarak kurulur; köyde duvar bloklarına ayrılır (`booth`), şehirde çelik durak devrilir, DURAK tabelası ayrıca kırılır.
- **Bina duvarı (`settlement.mark`, `house.gdshader` `breach`):** çarpılan yerde tuğla (ahşapta tahta, sacda metal) kenarlı delik, çatlak ve yerde moloz; aynı yere ikinci vuruş deliği büyütür. `settlement.scars` ve `life.scars` ile kayda girer, en çok 160 bina. Bina çökmez, delikten içeri girilmez.
- **Toz** köprü üstünde çıkmaz.
- **Kayıtlar:** `Life.STANDING` 6 (eski kayıtta kırılmış çitler bir kez yeniden ayakta görünür), `Life.PLANTED` 36.
- **Ölçüm (bilgisayar, tek koşu):** kare p99 2,04 / 1,74 / 2,84 ms (şehir), en çok 3,75; bellek 178 MB, şehirde 227 MB. Açılıştan sonra derlenen gölgelendirici yok.

### Güncelleme 36 — Genel denetim

- **Arabaya binip inmek (`drive/doorway.gd`, yeni):** kapı açılır, şoför biner ya da iner, kapı kapanır (.95 / .8 sn). Yalnız görüntüdür: oyun hemen geçer, araba hareket edince canlandırma biter. Kapı, gövdenin aynı ağının ikinci çizimidir (`panels.swing`); gölgelendirici birinde kapıyı, ötekinde gerisini siler. İçeride koltuk, taban, direksiyon var (`coupe.cabin`). Kapının yeri `makes.gd` `door`. Şoför sol kapıyı kullanır, orası kapalıysa sağı.
- **Soğukta buğu (`drive/cloud.gd`):** oyuncu ve yaşayan insanlar 8 derecenin altında nefes verir, zombiler vermez; egzoz 12 derecenin altında buhar atar, gazda hafif duman. Kuru asfaltta kayan lastik beyaz duman çıkarır.
- **Toz** kumsal dışında zeminin rengini alır (`earth`); önce her yerde parlak turuncuydu.
- **Silecek** (`coupe.wipe`): motor açıkken yağmur ve karda çalışır, ön cam `makes.gd` `glass`.
- **Gövde ve tekerlek:** araba çok yatınca tekerlekler gövdeden ayrılıyordu, artık çamurlukla birlikte döner. Havada 63 dereceye kadar yatabiliyordu; `springs.LEAN` geri çeker.
- **Yol çizgileri** kar altında kalır (`objects.gdshader`, UV.y .21); önce karın üstünde görünüyordu.
- **Binanın arkasında kalmak:** `cutaway.hides` artık çatıyı, damdaki merdiven kulübesini ve arabanın iki yanını da hesaba katar.
- **Kaba sahneler:** doğanın aldığı kasabalarda kaldırımdaki yeşil kutu yığını yerine gerçek ağaç ve çalıların sardığı araba; piknikte gerçek ağaç; kum torbası siperi gerçek torbalardan; düğünde devrilmiş masalar.
- **Bakılıp giderilmiş bulunanlar:** ev içindeki eğreltiler (`builds.clear_grass`), kapı ve pencere vuruşlarının kaydı (`indoors.pound`), hayvan ve zombi ilişkisi (`ties.gd`). Aşağıdaki eski "bilinen sınır" satırlarında hâlâ geçebilirler.
- **Kayıtlar:** `Life.STANDING` 5, `Life.PLANTED` 36.
- **Ölçüm (bilgisayar):** kare p99 2,16 / 2,08 / 2,52 ms (şehir), en çok 4,18; bellek 166 MB, şehirde 226 MB. **Telefonda ölçülmedi.**
- **Açık kalan:** Güncelleme 37'de tamamlandı.

### Güncelleme 35 — Terk edilmişlik

- **Yollar:** `L.forsaken(p)` (0..1) doğanın yolu ne kadar geri aldığını söyler; aynı formül `coast.gdshader` içinde `lost`. **Biri değişirse öbürü de değişmeli.** Asfaltta don çatlakları, yosun, bordür dibinde toprak; toprak yolun ortasında ve kenarında ot. `meadow.gd` `reclaim` yolun üstüne alçak ot diker. Çizgiler ve yaya geçitleri parça parça silinir, toprak yola artık yaya geçidi çizilmez.
- **Yol kenarı hikâyeleri (`world/relics.gd`, yeni):** kasabalar arasında 88 m'de bir olası yer, on beş çeşit: hendekte araba, yolda kalmış araba, kaza, devrilmiş ağaç, taş kayması, kamp, otobüs, çeşme, yıkık ev, traktör, dağılmış bavullar, mezar, yazılı tabela, barikat, el arabası. Hepsi çarpışmalı, bir şerit hep açık.
- **Kaçış yolu:** halkı kaçan yerleşimin (panik, kuşatma, yangın, sel) çıkış yolunda sağ şeritte terk edilmiş araç kuyruğu.
- **Binalar:** en az yıpranma .22 (önce .09); daha çok kırık ve tahtalı pencere; `Building.scars`: çatıda delik ve mertek, düz damda fidan, duvarda yerleşimin yaşadığına göre son yazılar (`LAST_WORDS`), kapı yanında arama işareti.
- **Araçlar:** duran arabalar tozlu ve paslı, lastikleri inik, üstünde yaprak, altında ot, bir kısmının camı yok (`Street.settle`).
- **Düzeltme:** yemekli ve sağlık sahnelerinin ortasında ağaç bitebiliyordu.
- **Kayıtlar:** `Life.STANDING` 4, `Life.PLANTED` 35. Eski kayıttaki yapı bir hurdanın üstünde kalabilir.
- **Ölçüm (bilgisayar):** kare p99 2,44 / 2,15 / 3,19 ms (şehir), en çok 5,16; parça üretimi arka planda ortanca 61 ms (önce 55); bellek 166 MB, şehirde 230 MB. **Telefonda ölçülmedi.**

### Güncelleme 34 — Yerleşimler

- **Sokak planı (`world/townplan.gd`, yeni):** köy ve kasabaların sokakları artık bir ana caddeden büyür. Köy: kıvrımlı ana yol, bir iki dar sokak ya da ortada yeşil alan. Kasaba: düz cadde, meydan, arka sokaklar, kıvrımlı eski mahalle. Büyük kasaba: T kavşaklı düz sokaklar ve bir köşede eski mahalle. Eski iç içe halka planı kalktı.
- **Yön ve yollar (`world/land.gd`):** yerleşim komşularına göre döner (`bearing`); şehirlerarası yol sokağın ucuna bağlanır (`arms_of`, `gate`), merkezde yıldız kavşak olmaz. Viraj 10 m'den dar olamaz (`loosen`). Aynı adlı iki yer kalmadı.
- **Arsalar (`world/parcels.gd`, yeni):** her arsanın yeri ve yönü tek yerden okunur. Düz sokakta 13 m ızgara, kıvrımlı sokakta yol boyunca. Yerleşime bir şey koyan kod `i,j*13` yerine `Parcels.of(town)` kullanmalı.
- **Bahçeler (`world/yard.gd`, yeni):** her evin çevresinde çit ya da duvar, kapı yolu, sebze tarhı, meyve ağacı, odun, çamaşır ipi, kuyu. On çeşit çevirme var, her yerleşimin kendi alışkanlığı var; hepsi çarpışmalı ve kırılır.
- **Karakter:** her yerleşimin kendi sıva, kiremit ve çatı biçimi (`building.gd` `manner`). Köyde otopark ve otobüs konvoyu yok, okul tek katlı.
- **Bordür:** kaldırım kenarında taş sırası ve gölgeli oluk; evlerin arası artık beton değil, çim.
- **Şehir parkları ve meydanları (`city.gd` `park`, `plaza`):** blok başına tek tasarım: yollar, ağaç öbekleri, çocuk parkı, çit; meydanda kesintisiz taş döşeme ve ağaç sıraları.
- **Hayvan:** evden kaçan hayvan kapı eşiğinde takılıyordu; şimdi duvar boyunca uzaklaşır (`ties.gd` `past_wall`).
- **Kayıtlar:** köy ve kasabaların sokakları ve evleri yer değiştirdi. Eski kayıttaki yapı bir sokağın ya da evin üstünde kalabilir. `Life.STANDING` 3, `Life.PLANTED` 34.
- **Ölçüm (bilgisayar):** kare p99 2,48 / 2,11 / 3,36 ms (şehir), en çok 5,35; parça üretimi arka planda ortanca 55 ms (önce 48). **Telefonda ölçülmedi.**

### Güncelleme 33 — Yeryüzü

- **Arazi (`world/land.gd` `relief()`):** düz ovalar, 46 m'ye varan yuvarlak tepeler, kenarı dik yaylalar ve dallanan vadiler bölgeden bölgeye değişir. Eski bölgede ve kamplarda yarı güçte. Alçak tepeler artık dağ gibi soğuk sayılmaz (`chill_at`).
- **Yollar:** tepelerin çevresinden dolaşır (`keep_level`), derin yarmalarda şev genişler (`shoulder`). Ölçüm: yarma/dolgu %90'ında 4,2 m altı, en dik yol 0,22.
- **Tarlalar (`plot()`):** beş tür (buğday, yonca, sürülmüş, nadas, anız), düzensiz sınırlar, sınırda çalı. Aynı hesap `coast.gdshader` içinde de var: **birini değiştiren ötekini de değiştirmeli.** Taralı çizgi görüntüsü kaldırıldı; tarlalar köyün son evlerinin arkasında başlar.
- **Çayır (`world/meadow.gd`, `meadow.gdshader`, yeni):** parça başına tek MultiMesh. Rüzgârda eğilir, tekerlek ve ayak altında yatar, yavaşça doğrulur; araç, yürüyen ve hayvanlar otu iter. Karda gömülür, yangında kararır. Uzak kamerada seyrelir (`world.set_lush`).
- **Kamera:** önce yalnız dağlarda bakılıyordu; şimdi hiçbir tepe kamera ile zemin arasına giremez (`stand_off`).
- **Karlı başlangıç** düz bir yol seçer (`snowy_road`).
- **Evler:** kapısı mobilyanın arkasına açılan odalar vardı (ölçülen 2901 odada 189 → 31; kalanların bakılan sekizi ölçüm hatası, odaları boş). `plans.gd` `open_up` artık tek kapılı odalara da bakar.
- **Evdeki hayvan** ürkünce kapalı pencereye takılmaz, açık kapıya gider; duvarlar arasında önce döner, sonra koşar. Tomruk yığınının içinde ağaç bitmez.
- **Kayıtlar:** zemin yükseklikleri, bazı köylerin ve ağaçların yeri değişti. Eski yapılar bugünkü zeminden farklı yükseklikte kalabilir.
- **Ölçüm (bilgisayar):** kare p99 2,56 / 2,55 / 3,52 ms (şehir), en çok 5,3; parça üretimi arka planda 40–52 ms (önce 28–40). Otların ve tarla gölgelendiricisinin ekran kartı yükü **telefonda ölçülmedi**.

### Güncelleme 32 — Kar

- **Araçtaki kar (`drive/coat.gd`, yeni):** kaput, ön cam, tavan, arka cam ve bagaj için ayrı ayrı, santimetre olarak tutulur. Motor ısındıkça kaput, kalorifer çalıştıkça camlar erir; silecek ön camı temizler. Hızın rüzgârı kuru karı savurur, ıslak ve eski kar tutunur. Tavan ısınınca sert frende karı öne, gazda arkaya kayar. Güneş, yağmur ve ılık hava eritir. Hava ve ısınma oyun saatine (1 saat = 150 sn), savrulma gerçek saniyeye bağlı. −8 derecede 30 km/s ile altı dakika sonra: kaput 5,7, tavan 12,9 cm (başta 14).
- **Kar örtüsü (`drive/drift.gd`, yeni):** gövdenin üst yüzlerinden bir kez üretilen ağ; `car.gdshader` onu kar kadar kaldırır, ezikler ona da uygulanır. Kar yoksa gizli. Araca ait bölge sınırları `makes.gd` içinde `seams`.
- **Park etmiş araçlar** (hayatta kalma): bırakıldığından beri yerdeki kar ne kadar değiştiyse onlarınki de o kadar değişir; çatı altında kar tutmaz. Kayıtta `snow`.
- **Yer (`coast.gdshader`):** az karda ot ve toprak görünür, derinleştikçe rüzgârın yığdığı sırtlar çıkar; erirken grileşir, yolda sulu kar olur. İzler derinliğe göre: ince karda yaş zemine kadar iner, derinde mavi gölgeli oluk olur. 19 cm'den sonra aracın altı da kara sürter.
- **Ayak izi:** yürüyen, zombiler, insanlar ve hayvanlar `drive/snowpack.gd` `tread()` ile iz bırakır; derin karda ayak sürür ve bacaklar gömülür (`walker.in_snow`). Yeni kar izleri derinliğine göre doldurur.
- **Çatı:** eğimli ve düz çatılarda kalınlığı olan kar (`building.gd` `snow_slab`). **Ağaç:** taşıdığı kar ayrı hesaplanır (`climate.crown`); rüzgâr, güneş ve ılıkta yerdekinden önce dökülür. Otlar ve çiçekler kara gömülür; çit, duvar, bank üstleri kar tutar.
- **Tipi** artık saatte 6 cm'ye kadar kar getirir (önce en çok 3,6). Açık havada güneş hafif donda da eritir.
- **Ölçüm:** izler 0,07 ms, araç karı 0,005 ms. Kare süresi değişmedi. Karlı zeminde piksel başına dört doku okuması eklendi; **telefonda ölçülmedi**.
- **Kamyonet kasası:** tekerlek yuvaları tabandan çıkıyordu, üstüne kasa yuvası kondu.

### Güncelleme 31 — Çarpışma ve çevre

- **Kırılan eşya (`world/breakage.gd`, yeni):** bahçe ve otlak çitleri, tel örgü, duvar, çalı, bank, masa, tezgâh, kulübe, salıncak, durak, varil, lastik yığını, balya, çöp kutusu, mezarlık duvarı, kum torbası ve plastik bariyer çarpınca tepki verir. `STUFF` tablosu her malzemenin ne kadar hız istediğini, kütlesini ve nasıl dağıldığını tutar: parçalanır, devrilir, sürüklenir ya da ezilir.
- **Kural (`drive/handling.gd`, çarpışma döngüsü):** yalnız dik gelen hız sayılır; çite sürtünmek onu kırmaz. Gereken hız aracın ağırlığına göre değişir (1000 kg temel). Kırmak enerji alır, kütle aracı yavaşlatır, hasar kaybedilen hıza göredir. Yetmeyen darbe eşyayı zayıflatır; hafif çite gazla yaslanınca da kırılır.
- **Ağaç:** 7,4 metreden kısa ağaçlar çarpınca devrilir (boyuna göre 2–18 m/sn ister), ince gövdesi yolu kesmez. Büyük ağaç durdurur. Levha ve direkler dayanımına göre devrilir.
- **Kurucular** eşyayı `Batch.part(...)` ile işaretler, `chunk.take()` disklerini çarpışmaya katar. Yeni çit ya da eşya eklerken bunu kullan; `Plot` içinde `loose(...)`.
- **Kalıcılık:** kırılanlar parça numarasıyla saklanır; hayatta kalma kaydında `wrecked`. Parçaların sırası değişirse `Life.STANDING` artırılmalı. "Aracı toparla" serbest sürüşte hepsini geri diker.
- **Bahçe çitinin** ortası eskiden çarpışmasızdı ve kapısından ray geçiyordu; ikisi de düzeldi.
- **Ölçüm:** bir kırılma 0,4–1,9 ms; sürüşte en yavaş yüzde bir 2,7–2,9 ms (önce 2,6–2,7), şehirde 3,4 ms (önce 2,7).
- **Bilinen sınır:** uçan parçalar birbirine ve arabaya çarpmaz; bina, köprü korkuluğu ve otobüs durağı binası kırılmaz.
- **Denenmedi:** telefonda.

### Güncelleme 30 — Araç fiziği ve hasarı

- **Süspansiyon (`drive/springs.gd`, yeni):** dört tekerlekte yay, amortisör ve lastik takoz; gövdenin ağırlık merkezi, öne-arkaya ve yana yatma ataleti var. Tekerlek yuvasında en çok 10 cm yukarı, 13 cm aşağı gider; daha fazlasında gövde kalkar. Tekerleğin kaportadan çıkması böyle bitti. Sayılar araca göre `makes.gd` içinde (`cg`, `bounce`, `damper`). Birimler gerçek: yerçekimi 9,81.
- **Tutuş yüke bağlı:** gazda arka, frende ön teker daha iyi tutar. Eğimde araç yana kaymaz, ama frensiz dik yokuşta kayar.
- **Model:** tekerlek yuvaları `car.gdshader` içinde kesilir (`arch`), içinde koyu duvar var; tekerlekler kaportayla aynı hizada.
- **Yol pürüzü (`world/surface.gd`, yeni):** zemine göre ince pürüz, stabilizede oluklar, yolda çukurlar, kaldırım kenarı. Çukurlar `coast.gdshader` içinde **aynı hesapla** çizilir (`toss`, `pit_at`); biri değişirse öteki de değişmeli.
- **Lastik patlaması:** hızla kaldırıma ya da çukura girmek ve tekerleğe yakın sert çarpma lastiği yorar (`strain`), 1 olunca patlar (`burst`). Serbest sürüşte de olur; göstergenin yanında dört tekerlek çıkar. "Aracı toparla" düzeltir; hayatta kalmada lastik değişir.
- **Rüzgâr:** itme, aracın yan yüzü (`flank`), ağırlığı (`kg`) ve havanın araca göre hızından hesaplanır. 50 km/s hızla en sert fırtınada iki saniyede araba 0,9 m, minibüs 1 m kayar; duran araç kıpırdamaz.
- **Sis farları:** araba ve kamyonette, üstteki düğme ya da G. Kısa, geniş ve alçak; siste önünü açar. Uzun far siste geri yansır (`world/fog.gdshader`).
- **Bölgesel ezilme** önceden vardı; ön sol, ön sağ, orta ve üç araçta görüntüyle denetlendi, değiştirmeye gerek olmadı.
- **Denenmedi:** telefonda his ve kare hızı.

### Güncelleme 29 — Kamera

- Araçta varsayılan kamera artık yayadaki kadar yakın ve alçak; hızlandıkça biraz açılır ve önü gösterir. Üstteki çerçeve düğmesi ya da C yüksek görünüme geçirir; geçiş yumuşaktır, seçim `driver.cfg` içinde kalır (`close_view`).
- Araca binip inerken görüntü atlamaz. Aracın çevresindeki ağaç tepeleri açılır (`seek`).
- **Denenmedi:** telefonda.

### Üçüncü liste — Build 18 notları (Güncelleme 23–28)

Oyuncunun 22 Aralık listesi: ışık ve gölge (23), köprüler (24), araç sesleri (25), ortam sesleri (26), doğa (27), yaratıcı mod (28). Sırayla, sormadan yapılır; main ve TestFlight için onay gerekir. Ayrıntı: `YOL_HARITASI.md`, "Üçüncü liste".

### Güncelleme 28 — Yaratıcı mod

- **Ne:** ana menüde ayrı satır. Hayatta kalma modunun bütün kodunu kullanır ama kendi dünyası, kendi karakteri ve kendi kaydı vardır (`…_yaratici.save`). Hayatta kalma kaydı ve serbest sürüş etkilenmez; `tests/creative.gd` bunu sınar.
- **Kod:** `life/creative.gd` durum, kurallar ve bütün işler; `life/palette.gd` ekran. Oyunun geri kalanı yalnız kural sorar (`life.creative.god()`, `easy()`, `open_handed()`, `light()`, `unseen()`, `quick()`, `pace()`, `view()`, `sun()`). Mod kapalıyken bunlar hep olağan değeri verir.
- **Panel:** yaya da direksiyonda da üstteki değnek düğmesi (klavyede Tab); dünya durur. Yedi sayfa: EŞYA (bütün eşyalar, raflara ayrılmış, 1/10/50 al, giy, ele al), ARAÇ (üç araç hazır, eksik ya da hurda; renk; yakındakini onar, doldur, hasarla, boya, kaldır), CANLI (dokuz hayvan, zombiler, insanlar, ortalığı boşalt), YAPI (27 yapı bitmiş ya da şantiye olarak), DÜNYA (saat, zaman akışı, mevsim, hava, kar, olaylar, 17 yere ışınlanma), BEDEN (açlık, ısı, yara, hastalık, ruh hâli, duruş ve hareketler), KURAL (ölümsüzlük, ihtiyaç, malzeme, ağırlık, anında iş, görünmezlik, hız, kamera, zombi ve haydut miktarı, beceriler, baştan başlat).
- **Harita:** işaret konunca **IŞINLAN** düğmesi çıkar.
- **Yeni içerik eklerken:** eşya, araç, yapı ve hayvan listeleri oyunun kendi tablolarından okunur; `Items.DEF`, `Makes.KINDS` ve `Builds.KIND` içine eklenen her şey panelde kendiliğinden çıkar. Yeni hayvanın adını `Palette.LIVING`, rengini `COATS` içine de yaz.
- **Düzeltilen eski hata:** uzağa atlayınca, bir işçinin hazırlamakta olduğu zemin parçası beklenmeden geçiliyor, zemin birkaç kare eksik kalabiliyordu (`world.update`). Artık hemen kurulur.
- **Ölçüm:** kare süresi değişmedi (p99 2,2–2,4 ms, bellek tepe 313 MB; bu makinede). **Denenmedi:** telefonda kullanım.

### Güncelleme 27 — Doğa

- **Ağaçlar (`world/flora.gd`):** 18 tür (kızılçam, fıstık çamı, sedir, köknar, ladin, ardıç, servi, kayın, meşe, çınar, akçaağaç, kızılağaç, huş, söğüt, kavak, üvez, zeytin, meyve ağacı) ve kuru ağaç; hangisinin nerede büyüdüğünü `chunk.gd` `species()` söyler (soğuk, sıcak, kuru, dere kenarı). Yapraklar, iğneler, kışın çıplak dallar, baharda çiçek `objects.gdshader` içinde.
- **Kalıplar:** her ağaç, çalı, taş ve ot dokuz biçimde bir kez yapılır (`Flora.mould`), sonra döndürülüp ölçeklenerek yere basılır (`Batch.press`). Parça kurma süresi ölçümde 85 ms'den 62 ms'ye indi. Yeni bitki eklerken aynı yolu kullan.
- **Taşlar:** granit, kireçtaşı, arduvaz, kumtaşı; yere göre. Yedi tür çalı, ot öbekleri, çiçekler, düşmüş dal, kütük, fidan.
- **Nehirler (`L.river`, `L.stream`, `L.fresh`):** gerçekten su; köprüler kendiliğinden kurulur, akıntı ve çakıllı kıyı `coast.gdshader` içinde, dere sesi `amb_brook`. Başlangıcın 650 m, kamp noktalarının (`L.CAMPS`) 240 m yakınında ve şehirlerde nehir yoktur.
- **Uçurumlar:** dağ yamaçları 19 m basamaklarla kırılır (`STEP_HIGH`), su kenarında ve başlangıca yakın yerde yoktur.
- **Eski kayıtlar:** ağaç numaraları değiştiği için kesilmiş ağaçlar bir kez sıfırlanır. Yapıların, barınakların, evin ve oyuncunun çevresi `life.yard` ile boş kalır; nehirde uyanan kıyıya alınır. **Açık kalan:** başlangıçtan uzakta, yeni nehrin tam üstünde kurulmuş bir yapı suyun içinde kalabilir. Bazı köylerin yeri de kaydı.
- **Düzeltilen eski hata:** kamera için alçaltılan bina o sırada bellekten kalkarsa `cutaway.gd` her karede hata veriyordu; artık yerine göre tutuluyor.
- **Ölçüm:** bellek tepe değeri 313 MB (önce 243). Ormanda çizilen üçgen yaklaşık 200 bin. **Denenmedi:** telefonda kare hızı.

### Güncelleme 26 — Ortam sesleri

- **`world/ambience.gd` (yeni):** iki tür ses. *Yataklar* hiç bitmeden çalar, düzeyi yere göre değişir: deniz, göl çırpıntısı, yaprak hışırtısı, kurbağa, gece cırcırları, ağustos böceği, sabah korosu, uğultu, boş kasabada gevşek saclar. *Çağrılar* tek tek, bir yandan ve bir uzaklıktan gelir: martı, karatavuk, serçe, guguk, saksağan, karga, şahin, ördek, ağaçkakan, baykuş, bülbül, uzak köpek, dal gıcırtısı.
- **Ne belirler:** `survey()` yarım saniyede bir orman, bataklık, tarla, bozkır, dağ, kıyı (tuzlu mu), kasaba, güneş, mevsim, sıcaklık, rüzgâr ve yağmura bakar; `mix()` ve `voices()` yalnız hesap yapar, testler onları sorar. Yağmurda ve fırtınada kuşlar susar. Silah sesinden sonra 24 saniye sessizlik.
- **Düzeltilen hata:** cırcır böcekleri yalnız arabadayken çalıyordu ve kışın da ötüyordu; artık ortam sesinin parçası.
- **Başarım:** duyulmayan yatak durdurulur (`stream_paused`). Yeni sesler 1,5 MB.
- **Yük altında test:** "ground is ready ahead of the car" on beş parça aynı anda koşarken bir kez kaldı, tek başına geçti; zamana bakan bir testtir.
- **Kaynak:** hepsi CC0, `README.md` içinde. **Denenmedi:** telefon hoparlörü.

### Güncelleme 25 — Araç sesleri

- **Build 18'de** üç aracın da motoru aynı kayıttı; Güncelleme 20 yalnız perdeyi değiştirmişti. Artık her türün kendi rölanti ve sürüş döngüsü var: araba (önceki sesler), kamyonet (V8 rölanti, 1965 Jeep sürüş), minibüs (dizel).
- **`drive/engine_audio.gd`, `VOICES`:** tür başına devir oranı, perdenin devri izleme sıkılığı, süzgecin kapalı ve tam gaz açıklığı, ses düzeyi, geri vites tınısı, fren gıcırtısı sıklığı. Yeni araç türü bu tabloya da eklenmeli.
- **Yeni sesler:** vites geçiş tıkırtısı (en sık 0,7 saniyede bir), geri viteste hızla yükselen dişli tınısı, frende balata sürtmesi, durmadan hemen önce bazen gıcırtı, el freni, kontak kapanınca sarsılıp susan motor. Marş ağır araçta daha pes; motor tutunca bir an devirlenir.
- **Kaynak:** hepsi CC0, `README.md` içinde. `gear_whine` ve `brake_rub` hesapla üretildi, kayıt değil.
- **Denenmedi:** telefon hoparlörü. Ses düzeyleri bilgisayarda ölçüldü, kulakla karar oyuncuda.

### Güncelleme 24 — Köprüler

- **Sorun:** her köprü 1,9 m yükseklikte düz bir plakaydı. Kasaba düzlüğü yakındaki gölün suyunu da yukarı kaldırıyordu; taranan 387 köprünün 59'unda zemin ya da su tahliyenin üstüne çıkıyordu.
- **Arazi (`world/land.gd`):** `settlement_pad` artık suyu kaldırmaz, kıyıdan 36 m içeride tam düzlüğe ulaşır. `clear_height` yolun su üstünde en az 2,5 m, geniş suyun ortasında 4,6 m'ye kadar yüksekte kalmasını ister. `keep_dry` kıyıyı yalayan yolu suyun içinden karaya çeker ve açık sudaki kıvrımları düzeltir. `wet_road` köprünün nerede gerektiğini söyleyen tek yerdir; `on_bridge`, `drive_dist`, çizim ve testler onu kullanır.
- **Modeller (`world/bridge.gd`, yeni):** `Bridge.of(yol kimliği)` geçişleri verir: başlangıç, bitiş, tür, zar. Dört tür: ahşap kazıklı, taş kemerli, çelik kafes, beton kirişli. Seçim uzunluğa, yol türüne ve zara bağlı. Uçlarda kenar ayağı, kanat duvarı ve baba var. Korkuluklar katıdır; suyun içindeki ayaklar katı değildir (diskler iki boyutlu, tahliyeyi kapatırdı).
- **Ses:** ahşap ve çelik köprüde ayak sesi tahta, taş ve betonda sert (`Bridge.way_at`).
- **Dünya parmak izi değişti:** 1102009921 (öncesi 836486503). Su kıyısındaki yollar ve kasaba kenarları birkaç metre oynadı. Eski kayıtta kıyıya kurulmuş bir yapı yola ya da suya denk gelebilir; eski kayıtla denenmedi.
- **Ölçüm (masaüstü):** kare p99 2,7–2,9 ms, en uzun 8,7 ms (tek kare). **Denenmedi:** telefon.

### Güncelleme 23 — Lamba gölgeleri

- **Sorun:** lambalar her engeli sonsuz yüksek bir direk sayıyordu; farın önündeki insan yalnızca uzun bir çizgi bırakıyordu.
- **Silüet (`drive/casts.gd`, `world/cast.gdshaderinc`):** insan, zombi ve hayvanlar gece, her lambanın gördüğü biçimde 512×896'lık tek bir küçük resme uzaklık olarak bir kez daha çizilir (`CAST` ile aynı gölgelendirici). `world/beams.gdshaderinc` zemini ve duvarları aydınlatırken oraya bakar. Işıkta kimse yoksa çizilmez, gündüz hiç çalışmaz. Lamba başına en çok 14 beden.
- **Alçak engeller:** `scene.tops`, `builds.tops`, `cars.tops`, `life.lows` diskin yüksekliğini söyler; kaya, çit, araba, korkuluk, mezar taşı duvarı artık sonu olan gölge verir. Listede olmayan disk yüksek sayılır (ağaç, ev).
- **Gölge yüksekliği:** ışık merceğin üstünden geliyormuş gibi hesaplanır (`HUNG`, `HELD`, `BURNS`); gerçek mercek yüksekliğinde yerde yalnızca bacaklar görünürdü. Gölge uzaklaştıkça uzar.
- **Yeni hayvan ya da insan türü:** `wild.sheet` ve `folk.draw` üzerinden kendiliğinden girer. Yeni gövde gölgelendiricisi `CAST` bölümünü taşımalı.
- **Ölçüm (masaüstü, 24 zombi, ateş ve fener):** `lights.tick` 0,13 → 0,27 ms. **Denenmedi:** telefon.

### Güncelleme 22 — Yaşayan dünya

- **Kod:** `life/ties.gd` (hayvanlar ile zombiler arasındaki ilişki ve hayvanların evlere gelişi), `wild.ties` olarak kullanılır.
- **Zombi ve hayvan:** zombiler yavaş, yaralı ya da kapalı hayvanın peşine düşer (`prey`), araya çit girerse çiti döver, leşin başına çöküp yer (`feed`, leşte `eaten` 0..1: et, yağ ve deri azalır, kemik kalır). Yerken seni daha az fark ederler. Av hayvanları zombiden kaçar ve sonra sakinleşir. Domuz zombiyi devirir, ayı öldürür.
- **Kurtlar avlanır:** gece geyik, tavşan ve açıktaki koyuna saldırır, avı yer; leşine yaklaşırsan sana döner. Kapalı ağıla girmezler.
- **Ayı (yeni tür, `Beasts.BEAR`):** nadir (sürülerin %2'si, orman ve dağ), kışın uyur. Kurutma sehpasındaki eti yer, gece et kokusuna kapıya gelir, kapıyı zorlar ve kırar. Yakınına girersen çoğunlukla saldırır. Ateş uzak tutar.
- **Eve gelenler:** kurt açık kapıdan ya da kırık pencereden girer, alçak çitin üstünden atlar, kapalı kapıyı tırmalar ama kıramaz. Yollar `life/undead.gd` alanlarıyla bulunur (`ties.tracking`). Hayvanlar artık yapılan duvarların ve evlerin içinden geçemez.
- **İn:** köylerde evlerin yaklaşık %9'una bir hayvan yerleşmiş olabilir; kapı aralıktır, yaklaşınca sesi duyulur (`Ties.share`, öteki testlerde 0).
- **Suda takip:** zombi peşindeysen suya girer, dipten yavaşça yürür (kıyıdan en çok 42 m), derinliği 2,15 m'yi geçmeyen yerde yüzeni aşağı çeker. Peşinde kimse yoksa kıyıya döner. Uyarı bir kez yazılır.
- **Testler (`tests/living.gd`, `PART=living`):** 60 kontrol. **Denenmedi:** telefon.

### Güncelleme 21 — Beslenme ve silahlar

- **Besin (`life/items.gd`):** her yiyecekte `prot` (gram protein) ve `vit` (günlük vitaminin yüzdesi). Türlü, içine giren malzemeninkini taşır.
- **Beden (`life/body.gd`):** `protein` 8 günde, `vitamin` 13 günde biter (0..1). Protein eksikse az vurur, az taşır, yara geç kapanır; vitamin eksikse çabuk üşütür ve yorulur. Günde 50 g protein yeter. Vitamin hapı eczanede.
- **Kilo:** 75 kg başlar, 46–108 arası; tok gezince artar, aç kalınca düşer. Zayıf güçsüz ve üşüyen, kilolu çabuk tıkanır. Bel çevresi figürde görünür (`figure.girth`). Vücut sayfasında kilo, protein ve vitamin satırı; dört yeni işaret. Eski kayıtlar tok başlar.
- **Yeni silahlar (`life/fight.gd` GUN):** toplu tabanca (sert, hiç tutukluk yapmaz), mavzer (42 m, bir mermi iki zombiyi geçer, sürgülü), kısa av tüfeği (testereyle kesilir, yakında ezici). Yeni mermi: tüfek mermisi.
- **Parçalar (FIT):** dürbün (62 m, kamera nişan yönüne kayar), susturucu (ses dörtte bir, 60 atışta dağılır, yalnızca bulunur), namlu daraltıcı, silah feneri, silah kayışı (son ikisi masada yapılır). Elde ve kartta görünür.
- **Kir ve tutukluk:** her atış kirletir (`dirt`), kirli silah tutukluk yapar (`jam`); bir daha basınca açılır. Bez ve silah yağıyla temizlenir, iç yağı idare eder.
- **Ganimet:** karakol, çadır, atölye, çekmece, eczane; bulunan silahlar kirli, bazılarının üstünde parça var.
- **Testler (`tests/arsenal.gd`, `PART=arsenal`):** 70 kontrol. **Denenmedi:** telefon.

### Güncelleme 20 — Araç çeşidi

- **Türler (`drive/makes.gd`):** `coupe` (eski araba), `pickup` (kamyonet), `van` (minibüs). Boy, dingil, çekiş, son hız, tutunma, yumuşak zemin kaybı, yatma, depo, tüketim, bagaj hep oradaki tablodan. Kayıtta `kind` yoksa araba sayılır; eski kayıtlar değişmez.
- **Sürüş (`drive/handling.gd`):** `make(kind)` sayıları alır. Araba değerleriyle sonuç eskisiyle birebir aynı (test var). Son hız: araba 21, kamyonet 18, minibüs 16 m/sn.
- **Gövdeler (`drive/coupe.gd`):** her türün ağı ilk gerektiğinde bir kez kurulur (`ready_shape`, 34–38 ms, hayatta kalma açılırken), kopyalar paylaşır. `become(kind)` düğümü çevirir. Kamyonetin kasasındaki yük (`carry`) görünür: tomruk, lastik, sandık.
- **Bulunuşu:** onarılabilir araçların %52'si araba, %28'i kamyonet, %20'si minibüs; yerin zarından gelir, dünya parmak izi aynı.
- **Taşıma:** araba 160 kg ve tomruk almaz; kamyonet 420 kg ve 14 tomruk; minibüs 300 kg ve 4 tomruk.
- **Minibüsün arkası:** ARKAYA GEÇ ile girilir, araba koltuğundan rahat uyunur, kapısı daha geç kırılır.
- **Çekme (`life/tow.gd`, `cars.tow`):** çekme halatı (12 ot ipinden, Zanaat 2; tamirhanelerde de bulunur) öndeki aracın arkasını arkadakinin önüne bağlar. Arkadaki yolu izler, ağırlığı ve inik ya da eksik lastiği hızı düşürür, takılınca öndekini tutar; halat yıpranır ve kopabilir. Kayda girer.
- **Düzeltilen hata:** araba sürerken yakındaki öbür araçlar görünmüyordu ama çarpılıyordu; artık sürerken de çiziliyor.
- **Testler (`tests/garage.gd`, `PART=garage`):** 44 kontrol.
- **Denenmedi:** telefon; çekilen araca zombi ve hayvan çarpması hesaplanmıyor. (Serbest sürüş: Güncelleme 68.)

### Güncelleme 19 — Olaylar

- **Yangın (`life/blaze.gd`, `life.blaze`):** 4 m'lik hücreler; yakıt araziden (`fuel`: orman, çayır, tarla), hız kuruluktan (`dryness`) ve rüzgârdan. Yolda, suda, karda, kayada ve yanmış yerde durur; yağmur söndürür; her yangının payı (`budget`) vardır, kendiliğinden biter. Hücre bilgisi araziden geldiği için çizilmeyen yerde de sürer.
- **Çıkışı:** başından ayrılınan açık ateş (ocakta ya da çatı altında olmaz), kuru fırtına, yanıcı şişe, meşaleyle OTU TUTUŞTUR. İlk günlerde kendiliğinden çıkmaz.
- **Yaktıkları:** oyuncu, zombi (üstünde alevle yürür), ahşap yapılar (`BURNS`: çit 26 sn, tomruk duvar 170 sn; sıva dayanıklılığı artırır), tarla, barınak, toplanacak bitkiler. Taş ve tuğla yanmaz. **Bulunan evler yanmaz**, içeride güvendesin.
- **Söndürme:** kovayla SU DÖK (beş hücre), kürekle TOPRAK AT, boş elle SÖNDÜR (yüksek alevde olmaz).
- **Görüntü:** `world/scorch.gdshaderinc`; 80×80 hücrelik küçük doku zemini karartır, közleri parlatır, yanmış ağacın yaprağını, otu siler. Yangın yokken tek karşılaştırmadır. Alevler tek `MultiMesh`, en çok 64. 5 günden sonra yeşerir, 17 günde silinir. Yanmış ağaçtan dal yerine kömür çıkar.
- **Helikopter (`life/events.gd`):** ilk kez 5,5–8,5. günde, sonra 9–15 günde bir, gündüz. Gördüğünün çevresinde yaklaşık 85 saniye döner, sesi 230 m içindeki zombileri çağırır. Çatı altında ya da ağaçta çömelince kaybeder. Yanan ateş ya da meşaleyle işaret verene büyük olasılıkla sandık atar (haritada işaretli).
- **Büyük sürü:** ilk kez 9–13. günde, 45–75 zombi, bir yönden öbürüne yürür (`z.march`). 45 saniye önceden uğultu duyulur. Denemede yolunda ayakta duran 56 saniyede öldü; 14 m yanda çömelen hiç fark edilmedi.
- **Telsiz:** uçuşu, sürüyü ve yangın tehlikesini bir gün önceden söyler.
- **Yanıcı şişe (`molotov`):** kolonya ve bez, Zanaat 3. seviye; atılır, kuru havada yangın çıkarır.
- **Ölçüm (masaüstü):** 220 hücrelik yangında ilerletme yarım saniyede bir ortalama 0,5 ms, çizim güncellemesi 0,4 ms (en uzun 1,1). Telefonda ölçülmedi.
- **Testler (`tests/events.gd`, `PART=events`):** 52 kontrol; diğer parçalar olaysız koşar (`Blaze.share`, `Events.share`).
- **Denenmedi:** telefon; olayların sıklığı oynanarak ayarlanmadı.

### Güncelleme 18 — Başka insanlar

- **`life/folk.gd` (`life.folk`):** kamplar tohumdan gelir (`site`, 300 m'lik hücreler, yaklaşık beşte birinde biri var): yalnız, iki kişi, tüccar, haydut. Hayatın başladığı yerlerin 380 m yakınında haydut olmaz, ilk 2 gün hiç çıkmaz. Arama pahalı olduğu için hücreler `scout` ile teker teker önceden hesaplanır; `site` oyun sırasında doğrudan çağrılmamalı.
- **Kamp:** çadır, tezgâh, oturaklar, ateş. Ateşin kaydında `camp` vardır; kayda ve haritaya yazılmaz. İnsanlar oturur, dolaşır, zombi gelince dövüşür ya da kaçar; ölen geri gelmez.
- **Konuşma (`life/talk.gd`, `open=="talk"`):** güven 0–1 artar (yardım, hediye, yara sarma, adil takas). Günde bir haber (haydut, tüccar, kamp, şehir) haritaya işaret koyar. Güvenen kişi mesleğini öğretir (bir oyun saati).
- **Takas:** para yok, her eşyanın değeri var (`value`: yıpranma ve bozulma düşürür, `WORTH` elle ayarlı). Karşıdaki payını ister, güven payı azaltır. Taşıyamayacağını alamazsın.
- **Haydutlar:** önce durdurup eşya ister (EŞYANI VER en değerlileri verir, sonra bırakırlar); verilmezse saldırırlar. Ağır yaralanan kaçar. Yakındayken uyunmaz. Zorlukta yeni satır: HAYDUT (Yok/Normal/Çok).
- **Gelenler:** birkaç günde bir gündüz biri gelir (muhtaç, tüccar, haydut). Açıkta uyuyana gece hırsız gelebilir; vurulursa çaldığını düşürür.
- **Dövüş:** `fight.of(z)`, `foes`, `before`, `met` zombi ile insanı birlikte ele alır. Dost birine ilk vuruş yalnız korkutur, ikincisi o kampı düşman eder. Zombiler yakındaki insana gider (`z.prey`).
- **Kayıt:** `folk` (tanışılanlar, güven, malları, haritadaki yerler); eski kayıtta yoksa kimseyle tanışılmamıştır.
- **Testler (`tests/folk.gd`, `PART=folk`):** 57 kontrol; diğer parçalar insansız koşar (`Folk.share=0`). Dört mevsimde ilk gece atlatılıyor. Masaüstü ölçümünde p95 1,95–2,18 ms, en uzun 3,74 ms; bu ölçüm kampsız sürüştür, bir kampta iki kişinin çizimi ayrıca yaklaşık 0,1 ms.
- **Denenmedi:** telefon; takas fiyatları ve haydut sıklığı oynanarak ayarlanmadı. İnsanlar evlere girmez, araba kullanmaz, arabayla onlara çarpılmaz; konuşma sesi yok.

### Güncelleme 17 — Karakter oluşturma, zorluk, öğretici

- **`life/person.gd` (`life.person`):** 12 meslek (başlangıç becerileri, iş giysisi, özellik puanı), 11 iyi ve 11 kötü özellik (karşıt çiftler, puan toplamı 0'ın altına inmez), görünüş, dünya kuralları. Etkiler `k("carry")` gibi çarpanlarla sorulur, 1 sıradan insandır. `shape(body)` bedenin payını (`appetite`, `thirst`, `drowse`, `mend`, `wind`, `hardy`) yazar; yeni `Body` yaratılınca `life.known()` çağrılmalı.
- **Zorluk:** KOLAY / NORMAL / ZOR üç hazır ayar, altında dört satır (zombi, eşya, açlık-susuzluk, öğrenme) tek tek değişir. Zombi "Yok" olabilir. Eşya payı `person.portion` ile, aynı dolapta her zaman aynı sonuçla çıkar. NORMAL eski denge ile aynıdır.
- **Ekran:** `life/maker.gd`, `hud.mode="maker"`. HAYATTA KAL (kayıt yoksa) ve YENİ → EMİN MİSİN? buraya gelir; BAŞLA `life_made` eylemini verir. `life` ve `life_new` eylemleri ekransız başlatır, testler ve denemeler bunları kullanır. Kişi menüde arabanın yerinde durur (`game.show_person`).
- **Öğretici:** `life/lesson.gd`, on adım; her biri yapılınca geçer, GEÇ hepsini kapatır, zombi kovalarken görünmez. Kayıtta `lesson` (−1 kapalı).
- **Eski kayıt:** `person` yoksa sıradan insan, normal dünya. Ölümden sonra kişi, özellikler ve beceriler aynı kalır.
- **Denenmedi:** telefonda dokunma ve okunurluk; ZOR ayarın ilk haftası oynanarak ölçülmedi.

### Güncelleme 16 — Ruh hâli

- **`life/mind.gd`:** panik (saniyeler içinde gelir, yarım dakikada geçer), stres, can sıkıntısı, mutsuzluk; hepsi 0–1, kayıtta `mind`.
- **Nedenler:** panik zombiden, kurttan, yaralanmadan, ışıksız geceden (dövüş becerisi ve öldürülen zombi sayısı azaltır). Stres panik, ağrı, açlık ve susuzluktan. Sıkıntı hep aynı yerde boş oturmaktan. Mutsuzluk sıkıntı, stres, ıslaklık, açlık ve hep aynı yemekten.
- **Etkiler:** panik el titretir (`body.nerve`, nişan, vuruş, nefes), kalp sesi ve kenar kararması. Panikte ve çok gerginken uyunmaz; stres uykuyu bozar, kâbus uyandırır. Mutsuzken iş üçte bire kadar yavaşlar.
- **Çareler:** roman, gazete, mızıka (26 m duyulur), iskambil, telsiz; ateş başında dinlenmek, ıhlamur, sakinleştirici, güzel yemek, güneş, yeni yerler. Aynı eğlence üst üste az işe yarar.
- **Denge:** dört mevsimde ilk gece atlatılıyor; en zorlu ilkbaharda ikinci günün sonunda mutsuzluk yüksek. Oynanarak ayarlanmadı, **telefonda denenmedi.**

### Güncelleme 15 — Gizlilik ve ev güçlendirme

- **Çömelme (`life.low`, HUD'da ÇÖMEL/KALK):** yavaş (yaklaşık 1,3 m/sn), koşulmaz, ses beşte birin altında. Zombi hemen değil, `wary` dolunca fark eder (`undead.slow_look`); düğmenin halkası ne kadar fark edildiğini, kırmızı görüldüğünü gösterir. Yüzünce, dinlenince ya da uyuyunca kalkar.
- **Sessiz vuruş (`fight.mark`, düğmede SESSİZ):** farkında olmayan zombiye arkadan çömelerek; bıçakla çoğu kez tek vuruş, 14 m yerine 3 m duyulur. 11. beceri: Gizlilik (`sneak`).
- **Pencereler (`indoors.gaps`):** zemin katta, insan sığan ve önü eşyayla kapalı olmayan pencereler. Yarısı kilitli. AÇ/KAPAT, CAMI KIR (45 m duyulur, eldivensiz el kesilebilir), CAMI TEMİZLE, GİR/ÇIK (1,5 sn; kırık cam kesebilir).
- **Tahta ve perde:** içeriden, kapalı kapıya ve pencereye 3 tahtaya kadar (her biri 1 tahta, 2 çivi, çekiç). SÖK ile geri alınır. Evlerin yaklaşık yarısında perde hazır asılı; yoksa kumaş ya da 4 bezle asılır. Bütün pencereler örtülüyse içerideki ışık dışarıdan çok az görünür (`house.shown`).
- **Zombiler:** açık yol varken cama vurmaz; yoksa kapı, cam ve tahtaları kırar (cam 14, tahta 45 vuruş), pencereden tırmanıp girer, yarısı içeri düşer. Örtüsüz pencereden içeriyi görür (`house.peeped`).
- **Kayıt:** `fits` (ev → açıklık → durum). Çizim `life/fittings.gd`: değişen her ev için tek küçük ağ, 85 m içinde.
- **Düzeltilen hata:** evin içindeyken kameranın önündeki duvarı açan yer bilgisi (`seek`) oda malzemesine verilmiyordu; ön duvar karakteri kapatabiliyordu.
- **Eksik:** üst kat pencerelerinden atlanmaz; kendi yapılarına (kütük ev) perde ve pencere gelmedi. **Telefonda denenmedi.**

### Güncelleme 14 — Seviye kilitleri ve mantık hataları

Oyuncunun isteği (22 Aralık 2026): "Oyundaki mantık hatalarını düzelt, mesela yap dediğimde seviye seviye kilitli olmalı bazı şeyler".

- **Kilit tabloları:** `recipes.gd` `RANK` (tarif → basamak; becerisi `Recipes.skill`: OCAK aşçılık, İLAÇ ilk yardım, gerisi el işi), `builds.gd` `RANK` (yapı → [beceri, basamak]), `cars.gd` `RANK` (düz kontak 1, radyatör 2, motor bakımı 3). Yeni tarif ya da yapı eklersen buraya da yaz; tabloda olmayan herkese açıktır.
- **Baştan açık el işi:** ip, bezden iplik, taş bıçak, taş çekiç, sopa, teneke alarm, tenekeden hurda, hasır şapka. Ateş çubuğu, taş balta ve meşale 1; yay, mızrak ve çivi 2; demir bıçak 3; demir balta ve testere 5. Yapıda masa, çit, taş ocak, korkuluk ve tarla açık; örme duvar, kapı, çatı 1; kütük 2; sur, kule, demirci ocağı 3; tuğla 4.
- **Öğrenme:** ilk kez yapılan her şey 0,3 saat fazladan öğretir (`FIRST`); aynı şey 5. yapımdan sonra yarım, 15.'den sonra çeyrek öğretir (`worth`). Yapım sayıları kayıtta `skills.made`. Seviye atlayınca ne açıldığı yazar (`life.learned`).
- **Ekran (`cards.gd`):** kilitliler altta, en yakın basamak önce; kilit simgesi, ilerleme çubuğu, nasıl öğrenileceği. Sayfanın altında o sayfanın becerisi.
- **Eski kayıt:** `skills.made` yoksa `life.credit` elindeki alet ve yapıların basamağını verir.
- **Düzeltilen mantık hataları:** "Ateş yayı" silah sanılıyordu, adı **ateş çubuğu** oldu (kimliği `fire_drill`). Soğuk demirci ocağı bedava ateş sayılıyordu; artık kıvılcım ister, sonra 2,5 saat sıcak kalır (`hot`). Yemek ve ilaç el işi öğretiyordu. Çukur ve fırın ateş çubuğunu yıpratmıyordu. Karanlıkta iğne işi yapılabiliyordu; artık ışık ister, diğer el işleri 1,5 kat uzar. Ağır yapılar çıplak elle sökülüyordu; çekiç ya da balta ister. Yapıyı söküp yeniden kurmak ders veriyordu, sökülen ottan yapraklı dal çıkıyordu. Eğreti barınak yalnız çantadaki dalı sayıyordu; artık yakındaki yığını da sayar.
- **Deneme:** dört mevsimde ilk gece atlatılıyor. Ateş yazın ve güzün iki saat kadar geç, yağmurlu baharda karanlıktan sonra yanıyor. **Basamak saatleri oynanarak ayarlanmadı, telefonda denenmedi.**

### Güncelleme 13 — Harita

Oyuncunun isteği (22 Aralık 2026): minimap; basınca tam ekran harita; gezilen yerler görünsün, diğer yerler sisli kalsın. Aynı mesajda kararı: ölünce çanta düştüğü yerde kalır.

- **Bilgi (`drive/atlas.gd`):** dünya 512 m'lik paftalara, her pafta 32×32 kareye (16 m) bölünür; görülen kare bir bit. Kayda yalnız bitler, görülen binalar ve bir işaret girer (100 km'lik yol 90 KB'nin altında). Hayatta kalan karakterin haritası kendi kaydında (`life.atlas`, kayıtta `map`), serbest ve karda sürüşünki `driver.cfg` içinde (`game.kept_atlas`). Karakter ölünce harita kalır, yeni karakterde sıfırlanır.
- **Görüş (`sight`):** yayan 62 m, arabada 90 m, kulede 260 m, evde 14 m; gece, fırtınada, karda ve sık ormanda kısalır.
- **Pafta (`Atlas.draw`):** 256×256 piksel, tohumdan, iş parçacığında çizilir (masaüstünde ortalama 31 ms): kıyı, orman, tarla, bozkır, bataklık, dağ gölgesi, yollar. Görülen binalar sonradan `stamp` ile basılır.
- **Ekran (`drive/chart.gd`, `chart.gdshader`):** solda yuvarlak küçük harita, sayfaların ve düğmelerin arkasında. Dokununca (`M` tuşu) `hud.mode="map"`: oyun durur ve kaydedilir. Sürükle, iki parmakla ya da +/− ile yakınlaş (1–14 m/nokta), dokunarak işaret koy, ortala düğmesi. Harita, bakılan yönle aynı durur; K kuzeyi gösterir.
- **İşaretler:** ev (sedir), barınak, bindiğin arabalar (`car.mine`, bu sürümden sonra binilenler), tuzak, yanan ateş, düşürdüğün çanta, kendi işaretin. Uzakta olanlar küçük haritanın kenarında yön gösterir.
- **Eski kayıt:** haritası olmayan kayıtta yapı, barınak, araba ve çanta çevresi açılır (`life.remember`).
- **Testler (`tests/map.gd`, `PART=map`):** 40 kontrol.
- **Ölçüm (masaüstü):** küçük harita işlemcide kare başına ortanca 0,1 ms, en uzun 3,1 ms (yeni pafta ya da bina gelince); sürüşte kare p95 2,1–2,4 ms, en uzun 5,1 ms; parmak izi değişmedi. Sis gölgelendiricisinin telefondaki ekran kartı yükü ölçülmedi. **Telefonda denenmedi.**

### Güncelleme 12 — Malzeme ve eşya çeşidi

Oyuncunun isteği (22 Aralık 2026): gerçekçilik mekaniklerine odaklan, oyunda yapılabilecek malzeme ve eşya çeşidini artır.

- **Tarifler artık `life/recipes.gd` içinde (`ALL`).** Alanlar dosyanın başında yazılı: `from` (malzeme; `Builds.EITHER` grubu, `water` litre, `salt` tutam olabilir), `need` (harcanmayan), `tool` (alet türü), `bench`, `fire`, `forge`, `level`, `fails`, `turns`, `gives`. Yeni tarif yalnız bir satır ister; `tests/craft.gd` malzemesine ulaşılabildiğini ve gerçekten yapıldığını dener.
- **Zincirler:** ağaç kabuğu ve deri → kösele → sırım, ceket, pantolon, çizme, matara, çanta. Isırgan ve yün → iplik → kumaş → dikiş. Tomruk → tahta. Kil → kurutma → fırın → çömlek, testi, küp, kandil, tuğla. Tomruk → odun kömürü → hurda demirle çivi, iğne, çekiç, bıçak, orak, levye, balta, ok ucu. Reçine → zift. Kül ve yağ → sabun.
- **Kendi yürüyen işler (`life/stations.gd`, `WORK`):** sepi teknesi 46 saat (donunca durur), kömür çukuru 12 saat, çömlek fırını 7 saat; içindeki, yapının `load` alanında kayda geçer. Islak kil fırında çoğunlukla çatlar. Demirci ocağı işlerken yanar, çekiç sesi uzağa gider.
- **Yeni duvarlar:** tahta duvar ve tuğla duvar. `KIND` sonuna eklendi; `art/builds.png` yeniden çizildi.
- **Yıpranma:** giysi giyildikçe (önce ayakkabı) ve ısırılınca yırtılır (`hole` 0–1); delik ısıyı, yağmur korumasını ve ısırığa direnci düşürür. İğne, iplik ve bezle **YAMA**. Demir aletler bileği taşıyla **BİLE**; her seferinde biraz daha azı geri gelir.
- **Şifalı otlar (`life/forage.gd`):** ısırgan, civanperçemi, sarı kantaron, kekik, saz; mevsimleri ayrı. Eski bulguların sırası değişmedi. Lapa kanı keser, kantaron yağı yanığı kapatır, söğüt çayı ağrı keser, atel burkulan bacağı taşıtır.
- **Eşya sökme (`life/salvage.gd`):** aranıp boşaltılmış mobilya **PARÇALA** ile tahta, çivi, bez, hurda ve kablo olur; kalıcı olarak odadan gider. Hurda arabanın gövdesi de sac verir.
- **Savunma ve av:** çivili sopa, sapan, demir uçlu ok, demir mızrak, teneke alarm (zombi çarpınca uyandırır), deri kolluk.
- **Işık:** mum ve yağ kandili kapalı yerde saatlerce yanar, rüzgâr söndürür. İki el doluyken yere konur.
- **Yiyecek:** turşu, reçel, yoğurt, omlet, çorba, kuru mantar ve elma; kavanoz ve teneke yedikten sonra elde kalır.
- **Yapım ekranı 11 sayfa:** KAMP, MALZEME, ALET, AV, GİYSİ, OCAK, İLAÇ, DEMİR, YAPI, ÇİFTLİK, ELEKTRİK. Sekizden çok gereken varsa ipucu adın yanında yazar.
- **Eski kayıt:** Güncelleme 11 koduyla yazılan, 151 eşyalı ve dört yapılı bir deneme kaydı yeni kodda açıldı. Oyuncunun telefonundaki kayıtla denenmedi.
- **Ölçüm (masaüstü):** sürüşte kare p95 2,0–2,4 ms, en uzun 6,7 ms (tek kare, ilk geçiş), bellek 84–90 MB, parmak izi 836486503, değişmedi. `life.crafts()` 151 eşyalı çantayla 3,6 ms; liste kurulurken her sayım bir kez yapılır (`works.tally`). **Telefonda denenmedi.**
- **Denge denenmedi:** süreler ve miktarlar kaynak ve hesapla seçildi, baştan sona oynanarak ayarlanmadı.

### Güncelleme 11 — Oyuncunun Build 17 notları

Oyuncunun isteği (22 Aralık 2026): zemine göre ayak sesi, binaların dibindeki çirkin görüntü, HUD ve arayüzün iyileştirilmesi, oyunda cami olmaması, yürürken teklemenin düzelmesi.

- **Tekleme (`life/body.gd`, `drive/walker.gd`):** kare hızı değil, koşuyla yürüyüş arasında gidip gelmeydi. Nefes %2'nin üstündeyken koşu açılıyor, %1'de kesiliyordu. Artık tek sınır var (`SPENT`), son çeyrekte hız yavaşça düşer (`sprint_left`), zemin hızı yumuşak değişir (`pace`), çubuğun koşu sınırında pay var.
- **Bina dibi (`world/cutaway.gd`):** oyuncuyla kamera arasına gerçekten giren bina bütün olarak 1,15 m'ye iner ve gerçek zemin kat odaları loş görünür; diğer binalar bütün kalır. En çok altı bina (`MOST`). Kat planı olmayanlar (durak, saat, sundurma) `shelter` malzemesiyle eski açıklığı kullanır. `house.gdshader` içinde `veil*`, `rooms.gdshader` içinde `stub`.
- **Cami yok:** model, plan, minber, kubbe ve minare silindi. Yerine **halk kütüphanesi** geldi (`library`; okuma salonu, arşiv; kitap ve kâğıt bulunur). Oyuncu istemediği için geri ekleme.
- **Dünya parmak izi değişti:** 836486503 (öncesi 1863876281). Sebep yalnız cami yerine kütüphane; kayıt düzeni değişmedi, o arsalardaki bina değişir (Build 17 kaydıyla ayrıca denenmedi).
- **Ayak sesleri (`drive/tread.gd`):** dokuz zemin (asfalt/beton, tahta, çakıl, toprak, kum, çim, yaprak, çamur, kar), dörder kesit, aynısı art arda gelmez. Zemini `ground()` seçer: evde oda döşemesi, köprü, kar örtüsü, yol türü, kaldırım, şehir avlusu, orman altı, yağmurda çamur. Yeni zemin: `LOUD` satırı ve dört `art/step_*.ogg`. Kesitler ölçümle seçildi, kulakla dinlenmedi; **oyuncudan yorum iste**.
- **HUD (`drive/touch.gd`, `life/screen.gd`):** her şey aynı camda (`glass`, `disc`, `frame`). Solda durdurma, saat kadranlı yer kutusu ve fener; ortada altta devirli hız göstergesi, hasar yalnız varsa; hayatta kalmada yanında yakıt, akü, ısı. Yayayken araba simgesi uzaklığını yazar. Hayatta kalmada ÇANTA, YAP ve silah yuvarlak simge; çantanın halkası doluluğu, durum simgesinin halkası şiddeti gösterir. Büyük düğme ve yan seçenekler neyle yapıldığını gösterir (`WITH`). Test, düğmelerin birbirine binmediğini denetler.
- **Ölçüm (masaüstü):** aynı makinede önceki sürümle art arda: şehirde kare p95 2,0 ms, en uzun 3,8–4,0 ms (öncesi 2,0–2,1 ve 4,6–6,2). Bu ölçüm sürüştür, HUD'un ekran kartı yükünü ve yürürken bina kesmeyi içermez. **Telefonda denenmedi.**

### Güncelleme 10 — Çalışma masası ve yeni ekranlar

Oyuncunun isteği (22 Aralık 2026): malzeme yapımı için güzel bir ekran; meşale gibi şeyler için önce çalışma masası.

- **Çalışma masası (`builds.KIND.bench`):** 9 dal, 2 ot ipi, 2 taş ve bıçak ister; sedir gibi yerleşir, evde de durur. Başında ayakta çalışılır.
- **Masada yapılanlar (`works.RECIPES` içinde `bench`):** meşale, taş çapa, tahta kova, mızrak, yay, ok, olta, balık sepeti, deri kaban, kalpak, eldiven. Elde kalanlar: ot ipi, taş bıçak, ateş yayı, taş balta, sopa, ilmek, tüy bağlama, un, yün örgüler; bunlar da masada 1,35 kat çabuk biter. İlk gece için gereken hiçbir şey masa istemez.
- **Malzeme:** masa başında 6 metre içindeki yığınlar ve sandıklar da sayılır ve harcanır (`works.stock`). Binalardaki masa ve çalışma masaları da masa yerine geçer (`works.at_bench`).
- **Ekran (`life/cards.gd`):** YAP ve ÇANTA aynı düzende: üstte sayfalar, solda liste, sağda kart. Kartta her malzemenin var/gereken sayısı, eksik olanın nereden bulunacağı (`FOUND`, `TOOLS`), süresi ve adedi yazar. Yapılabilen bir eksiğe dokununca onun tarifine geçer (`way_to`). Seri yapım: `works.again`.
- **`life.crafts()`:** satırlar `{"do","arg","text","note","needs","ok","icon"}`; `needs` satırı `[ad, tamam mı, {"id","have","want"} ya da "tool", "bench", "fire"]`. Yeni sayfa eklersen `cards.PAGES` ile aynı sırada olmalı. Yeni malzeme eklersen `cards.FOUND` satırını da yaz; test eksik kalanı söyler.
- **Yapı resimleri (`art/builds.png`):** oyundaki modellerden `tests/icons.gd` ile çizilir. `KIND` içine parça eklenir ya da sırası değişirse yeniden çalıştır.
- **Gövde arkası (`peek.gdshaderinc`, `close_by`):** oyuncunun hemen önündeki gövde ve kaya da dar bir açıklıkla açılır. Oyuncunun ekran görüntüsünde karakter gövdenin arkasında kayboluyordu.
- **Ölçüm (masaüstü):** `life.crafts()` 2,2 ms; ekran açıkken saniyede iki kez ve her dokunuşta çağrılır. Sürüş ölçümü değişmedi: kare p95 2,0–2,4 ms, en uzun 4,2 ms, bellek 84–99 MB. Telefonda ölçülmedi.

### Güncelleme 9 — Derinlik

Hepsi yalnız hayatta kalma modunda.

- **Beceriler (`life/skills.gd`):** on dal, on basamak (`STEPS` saat). `JOB` ve `DEED` hangi işin neyi öğrettiğini söyler; yeni iş eklersen buraya da ekle. Kitap dört saatte okunur, altı saatlik iş kadar öğretir ve sonrasını 1,4 kat hızlandırır. Ölünce kaybolmaz.
- **Tarım (`life/farm.gd`):** `CROP` tablosunda sekiz ürün; büyüme sıcaklığa, suya, gübreye ve ota bağlı. Ürün 6–13 günde, güzlük buğday yaklaşık 24 günde olur. Metrekare verimleri benim tahminim.
- **Yer yapıları (`builds.GROUND`):** tarla, yalak, sandık, korkuluk, kümes, yemlik, jeneratör, lamba, buzdolabı, soba. Hepsi inşa ızgarasındaki `STAND` yerine kurulur. `yard_at` çitle kapalı mı diye bakar.
- **Hayvanlar (`life/stock.gd`):** koyun ve tavuk. Köy çevresinde başıboş gezerler (`wild.draw_up`), yemle alıştırılır, koyuna ip takılır. Açıkta bırakılan geceleri kurt ve tilkiye gider: denemede üç gecede 30 hayvandan açıkta 10'u kayboldu, çitli yerde hiçbiri.
- **Elektrik (`life/power.gd`):** 2200 W, menzil 16 m, depo 12 L, saatte 0,42–1,25 L. Lamba 60, buzdolabı 110, soba 1400, şarj 120 W; iki soba fazladır, sustururlar. Lambalar ateşlerle aynı iki ışık yuvasını paylaşır (`lights.near_fires`), yani **aynı anda en yakın iki ışık yeri aydınlatır**. Kapalı yerde `fumes` artar, bir saatte baş döndürür, iki üç saatte öldürür.
- **Telsiz ve hikâye (`life/story.gd`):** telsiz karakolda, itfaiyede, teknede, nadiren evde bulunur. Hava raporu takvimin kendisinden okunur, hep doğrudur. Akşam 18–21 arası ses gelir ve adımlar başlar: köydeki çanta, tepedeki verici (lamba, 2 kablo, 5 L benzin, anahtar takımı), üç gün sonra 17:00'de kıyıya inen deniz uçağı. Kıyıda ateş yanmıyorsa uçak döner, yeniden çağrılır. **UÇAĞA BİN** hayatı kurtuluşla bitirir; **KAL** her mevsim bir erzak sandığı getirir. Yerler sesin ilk duyulduğu noktadan hesaplanır (`places`, ~0,1–0,2 sn, iş parçacığında) ve kayda girer.
- **Ölüm (oyuncunun kararı, 22 Aralık 2026):** karakter ve becerileri gitmez. `life.die` çantayı düştüğü yere bırakır (`drop_bag`, `fell`), `life.revive` ertesi sabah onu uyandırır: kendi sediri, yoksa barınağı, o da yoksa 170 metre ve ötesinde kuru bir yer (`lair`, `aside`). Kıyafet, beceri, kitap, hikâye ve dünya kalır; sağlık %60 olur, yaralar ve hastalıklar geçer. Yeni karakter yalnız menüdeki **YENİ** ile ya da uçağa bindikten sonra başlar (`create`); onda beceriler sıfırdır, tarla ve yapılar kalır.
- **Kayıt:** `skills`, `stock`, `story`; parçaların hâli `builds` içinde. Eski kayıtlar açılır.
- **Testler (`tests/farm.gd`, `PART=farm`):** 145 kontrol; hikâye telsizden uçağa kadar baştan sona denenir (oyuncu yerden yere taşınarak, yürünerek değil).
- **Ölçüm (masaüstü):** kare p95 2,4–2,6 ms, en uzun 5,0 ms, bellek 88–91 MB, parmak izi 1863876281, değişmedi (sürüş ölçümü, tarla ve hayvan olmadan). 30 hayvan, 58 çit parçası, jeneratör ve altı lambayla hızlandırılmış zamanda bir oyun adımı ortanca 1,3 ms, p99 2,6 ms, en uzun 3,5 ms. İçeriği değişen parçada `builds.touch` yerine `builds.redraw` çağır; `touch` bütün çit ve oda hesabını tazeler. **Telefonda denenmedi.**
- **Bilinen sınırlar:** hikâyenin bütünü ve tarlayla kışı çıkarmak gerçek süresiyle oynanmadı. Uçağın inişi canlandırılmaz, sesiyle birlikte suda belirir.
- **Kaynaklar:** ekim ve don [Colorado State](https://extension.colostate.edu/resource/vegetable-planting-guide), [Minnesota](https://extension.umn.edu/planting-and-growing-guides/planting-vegetables-midsummer-fall-harvest); tavuk [Alabama Extension](https://www.aces.edu/wp-content/uploads/2022/09/ANR-2913_FeedingtheLayingHen_080822L-G.pdf); jeneratör [Kärcher PGG 3/1](https://www.kaercher.com/int/professional/outdoor-power-equipment/pgg-3-1-10422070.html), [Yamaha EF2800i](https://global.yamaha-motor.com/business/pp/generator/lineup/120v-60hz/1-3/ef2800i/).

### Güncelleme 8 — Zombiler

Güncelleme 68'den beri serbest sürüşte de vardır.

- **Çizim (`life/husk.gd`, `husk.gdshader`):** insan iskeletinin aynısı, altı kıyafet. Bütün hareketler önceden tek dokuya yazılır (15 hareket, her an bir satır); her kıyafet tek çizim çağrısıdır. Yeni hareket: `CLIPS` ve `moment()`.
- **Nüfus (`life/undead.gd`, `crowd`):** 48 m'lik göz başına şehir merkezinde ~5, kenarında ~2, kasabada ~2, kırda 0,02. 92 m içindekiler canlanır, en çok 50. Öldürülen göz üç günde bir kişi geri dolar (`shift`). Evlerin yaklaşık yüzde 40'ında içeride biri vardır (`TENANTS`, `housed`).
- **Duyular:** gündüz önünü 22 m, karanlıkta ~7 m görür; meşale ve fener ele verir. Ateş, meşale ve far uzaktan çeker (`beacon`). Ses: `life.sound(p, menzil)`; tabanca 420 m, tüfek 560 m, motor 150 m, balta 55 m. Uzaktakiler oyun saatiyle yola çıkar (`coming`) ve sonra gelir.
- **Yol bulma (`life/field.gd`):** oyuncunun çevresinde 44×44 m, evde 40 cm'lik ızgara; iş parçacığında ~2 ms. Duvar ve kapı pahalı geçittir, sürü en zayıf yeri bulup döver.
- **Kırma:** `builds.BLOWS` (çit 25, örme 110, kapı 130, kütük 520, kazık sur 720, taş 2000 vuruş), ev kapısı 95. Kimseyi görmeyip duymazsa ~36 vuruşta bıkıp gider (`PATIENCE`). Kırık ev kapısı 4 dal ve 1 iple **ONAR** ile kapanır.
- **Gece sürüsü (`hours`):** üçüncü günden sonra karanlıkta, yerleşime yakınlık ve ışıkla artan ihtimalle gelir, uyuyanı uyandırır. Yakında zombi varken uyunmaz.
- **Dövüş (`life/fight.gd`):** balta, taş balta, levye, beyzbol sopası, yontma sopa, kürek, bıçak, taş bıçak (`HAND`); tabanca ve av tüfeği (`GUN`, karakolda, nadiren evde). Balta bir iki, taş bıçak dört vuruş. **VUR** basılı tutulursa sürer, nefes ve alet harcar. Tutulan yavaşlar, **İT** ile kurtulur; yerdekine **EZ**. Ok ve mızrak da işler. Araba çiğner ama yavaşlar ve ezilir; duran arabanın camını kırarlar.
- **Yara:** çizik, kesik, ısırık (`body` içinde `bite`). Isırık kesin ölüm değil, çok kirli yaradır; var olan iltihap işler. Oyuncu 22 Aralık 2026'da onayladı. Kalın giysi ısırığın bir kısmını tutar (`COVER`).
- **Ceset:** beş gün kalır, cebi bir kez aranır.
- **Kayıt:** `undead`, `killed`; eski kayıtlar açılır. Kapı kaydına üçüncü bit (kırık) eklendi.
- **Testler (`tests/undead.gd`, `PART=undead`):** 55 kontrol. Diğer parçalar zombisiz koşar (`Undead.share=0`).
- **Kuşatma denemesi (hiçbir şey yapmayan, uyuyan oyuncu, altı gece):** örme duvar iki gecede de düştü, kazık sur kalan dördünde dayandı (ikisi sabaha varmadan deneme süresi dolunca kesildi).
- **Ölçüm (masaüstü):** kare p95 2,1–2,6 ms, en uzun 5,4 ms, bellek 85–90 MB, parmak izi 1863876281, değişmedi (bu ölçüm zombisiz sürüştür). Hepsi peşindeyken 60 zombiyle bir adım ortanca 1,6 ms, p99 5,4 ms. **Telefonda denenmedi; ilk bakılacak yer şehir merkezi.**
- **Bilinen sınırlar:** zombiler hayvanlara ilgisizdir. Yüzen oyuncuyu izlemezler. Ev kapısının yediği vuruş sayısı kaydedilmez. Dövüş elle oynanarak dengelenmedi, testlerle ölçüldü.
- **Kaynaklar:** ses menzilleri oyuncu ölçümlerinden ([pzfans.com](https://pzfans.com/what-attracts-zombies-to-bases)), sarsak yürüyüş [PMC10442642](https://pmc.ncbi.nlm.nih.gov/articles/PMC10442642/), kapı darbe deneyleri [NIJ](https://www.ojp.gov/pdffiles1/nij/32269.pdf).

### Güncelleme 7 — Av ve balık

Hepsi yalnız hayatta kalma modunda. Serbest sürüşte su yine sınırdır (`walker.reach` .5, hayatta kalmada 1e6).

- **Hayvanlar (`life/beasts.gd`, `life/wild.gd`, `beast.gdshader`):** geyik, tavşan, yaban domuzu, kurt, keklik, ördek. 190 m'lik her hücrenin sürüsü tohumdan çıkar (`draw_up`); hücrelerin yaklaşık %30'unda hayvan var, kurt yaklaşık yüzde birinde. Sürü gün boyu altı nokta arasında dolaşır (`route`), izler bu yolun üstündedir. Hücreler adımda bir tane hesaplanır (`look_ahead`, ~0,4 ms). Vurulan sürü azalır (`thinned`), ürküp kaçan bir süre dönmez (`shy`).
- **Duyular:** görme, duyma ve rüzgârla koku (`notice`). 30 m'deki geyik duran insanı 21, yavaş yürüyeni 35, yürüyeni 49, koşanı 71 m'den fark eder; rüzgâr altından 62 m. Domuz yakına girene saldırır. Kurt sürüsü karanlıkta çevrede döner, cesareti artınca ısırır; ateş uzak tutar, birini vurmak sürüyü kaçırır. Açıkta uyuyanı bulabilirler (`night`).
- **Silahlar (`life/hunt.gd`):** yay (30 m) ve mızrak. Sağ üstteki düğme ele aldırır; büyük düğme basılı tut, çek, bırak. Mızrakta kısa basış saplar, uzun basış fırlatır. Ok ve mızrak yere saplanır, geri alınır. Silah eldeyken diğer işler büyük düğmeden yan düğmelere kayar. Yaralı hayvan kanar, kaçar ve düşer.
- **Tuzak ve yüzme:** ilmek tavşan izinin yanına kurulur, iyi yerde yaklaşık yarım günde bir tavşan tutar; balık sepeti suya bırakılır. Deri yüzmek bıçak ister, geyik 1,7 oyun saati sürer ve yaklaşık 22 kg et verir.
- **Balık (`life/angling.gd`):** deniz, göl ve bataklık için 11 tür; mevsim, saat ve soğuk belirler (`odds`). Atma, bekleme (zaman 9 kat hızlanır), vuruş, misina çekişmesi.
- **Su (`life.wade`, `struggle`):** her metrede 17 cm derinleşir, 1,3 m'den sonra yüzülür. Kibrit, kâğıt ve kuru ot bozulur. Yazın yüksüz yaklaşık 145 sn, 15 kg yükle 60 sn, ilkbahar başında 80 sn yüzülür; sonrası boğulmadır. Donmuş gölde yürünür. Köprüden suya, sudan köprüye geçilmez (`walker.ledge`).
- **Yiyecek (`life/larder.gd`):** bozulma hızı sıcaklığa bağlı (−10°'de neredeyse durur, 30°'de iki buçuk kat). Közleme, kemik suyu, tuzlama, deniz suyundan tuz, kurutma sehpası (20°'de bir gün, dumanlı ateşin yanında 14 saat, yağmurda çürür). Dört kilo etten bir kilo kuru et çıkar. Öğün büyüklüğü açlığa göredir (`bite_of`), kalan çantada durur.
- **Kayıt:** `wild`, `hunt`, `larder`, `numb` anahtarları; eski kayıtlar da açılır.
- **Testler (`tests/wild.gd`, `PART=wild`):** 78 kontrol.
- **Ölçüm (masaüstü):** kare p95 2,1–2,5 ms, en uzun 8,7 ms; 19 hayvanla bir adım ortanca 0,13 ms, en uzun 1,4 ms; parmak izi 1863876281, değişmedi. **Telefonda denenmedi.**
- **Bilinen sınırlar:** hayvanlar evlerin içine girmez, kapı kırmaz. Kurt saldırısı ve kış avı baştan sona oynanarak dengelenmedi, yalnız testlerle ölçüldü.
- **Kaynaklar:** kaçma mesafesi [wildlifeonline.me.uk](https://www.wildlifeonline.me.uk), kurutma [Penn State Extension](https://extension.psu.edu/drying-jerky), soğuk su [Minnesota Sea Grant](https://seagrant.umn.edu).

### Güncelleme 6 — Araba

Hayatta kalmada araba artık var, ama bulunduğu hâliyle hiçbiri yürümez. Serbest sürüş aynı kaldı.

- **Araba mekaniği (`drive/mechanic.gd`):** arabanın hâli tek bir sözlüktür, oyundan bağımsız sınanır. Akü (ömür ve doluluk), kayış, yağ, su ve antifriz, yakıt ve bayatlığı, dört lastik (diş ve hava), farlar, motor, kontak. `crank` marşı, `bump` vurdurmayı, `run` yolda aşınmayı, `sit` duran arabanın başına geleni hesaplar.
- **Kurallar:** soğukta akü az verir, yağ koyulaşır, marş zor basar. Kayış koparsa su kaynar ve akü dolmaz. Yağsız motor kendini yer. Antifrizsiz su −5'te radyatörü çatlatır. Farlar dolu aküyü yaklaşık 5,5 oyun saatinde bitirir. Yakıt bekledikçe bayatlar.
- **Nerede:** `places` içinde `["runner", nokta, [], yön]`. Şehirde yaklaşık 1.300 hurdaya 14 tane düşer (`Street.runner`), köy ve kasabada `chunk.left_behind` seyrek olarak yol kenarına koyar. Her birinde ortalama dört beş şey eksiktir, lastiğin biri hep yoktur. Kalan bütün arabalar hurdadır; **KAPUT** ile parçaları sökülür.
- **Arabaları tutan yer (`life/cars.gd`, `life.cars`):** el sürülen araba `list` içine geçer ve bırakıldığı yerde kalır. En yakındaki `game.car` ile çizilir (far, ses ve ezik onundur), iki tanesi daha onun kopyasıdır (`coupe.copy`). Boya ve pas `car.gdshader` içindeki `coat` ve `dust`.
- **İşler:** hepsi `works` içindeki tek `mechanic` işidir, oyun saatiyle sürer. Anahtar takımı, kriko, pompa, hortum ve bidon ister. Akü kucakta, lastik omuzda taşınır (`Items.burden`). İstasyonların yer altı deposundan hortum ve bidonla yakıt çekilir.
- **Direksiyonda:** **MARŞ/KAPAT** düğmesi; yakıt, akü ve ısı göstergesi. Beden ve saat işlemeye devam eder (`life.ride`), sıcak motor kabini ısıtır, sert çarpma yaralar. Oyuncunun yapısına çarpmak onu yıpratır: çit kırılır, kazık sur dayanır (`builds.rammed`).
- **`drive/handling.gd`:** `power` (motorun gücü, kapalıyken 0), `flats` (inik ya da eksik lastik), `extra` (oyuncu yapıları ve diğer arabalar). Serbest sürüşte 1, 0 ve boş kalmalı; `cars.leave()` geri koyar.
- **Kayıt:** `cars` anahtarı (`list`, `gone`, `wrecks`, `tanks`). Yüklenen arabanın motoru kapalıdır.
- **Testler (`tests/cars.gd`):** mekanik tek başına; ardından oyunda dokunarak bir arabanın bütün parçaları takılır, çalıştırılır, sürülür, farı açık bırakılır, kaydedilir. Parçalar eldeyken işin kendisi yaklaşık 2,7 oyun saati sürüyor; asıl süre parçaları bulmaktır ve **baştan sona oynanarak ölçülmedi.**
- **Ölçüm (masaüstü):** kare p95 2,1–2,5 ms, en uzun 6,8 ms; parmak izi 1863876281, değişmedi. Köye araç koyan adım parça başına 0,013 ms. **Telefonda denenmedi.**
- **Bilinen sınırlar:** aynı anda en çok üç onarılabilir araba çizilir. Bulunan arabaların hepsi aynı kupedir, renkleri değişir. Hurdadan sökülen parçanın yeri dışarıdan görünmez.

### Güncelleme 5 — Gerçekçi dünya

Dünya baştan dağıtıldı: şehirler nadir ve büyük, binaların içine giriliyor, biyomlar yenilendi. **Eski yer adları ve koordinatlar geçersiz**; aşağıdaki geçmiş bölümlerde geçen kasabaları arama. Bugün kasaba denemesi için `L.node(8,-8)` (Taştepe), şehir için `L.city_of(0,0)` (Yıldızşehir, 4875, 4872) kullanılıyor.

- **Yerleşimler (`L.node`):** boy 0 kavşak, 1 mezra, 2 köy, 3 kasaba, 4 şehir. 7×7 hücrede en çok bir şehir. Taranan 49 büyük hücrede 10 şehir çıktı; en yakın yerleşimin kenarı ortalama 607 m.
- **Şehir planı (`world/cityplan.gd`; Güncelleme 57 ile yenilendi, yukarıya bak):** 2.080 m çap, yürüyerek bir uçtan bir uca 15,1 dakika. İlk hâli: geniş bulvarlar mahalleleri ayırır: merkez, orta, dış, toplu konut, sanayi, kenar. Yıldızşehir'de 61 km sokak ve yaklaşık 3.300 bina planlandı; suya ve dik yere düşenler atlanır.
- **Şehirde ne durur (`world/city.gd`):** merkezde yan duvarı ortak bitişik apartmanlar avlu çevirir, dışarı doğru seyrekleşir, kenarda bahçeli evler olur. Bir mahalleye bir kez karar verilir (`pieces`), her chunk kendi parçasını kurar.
- **Bina (`world/building.gd` dışı, `world/plans.gd` içi, `world/rooms.gd` ağı):** bina kısa bir sözlüktür; oda, duvar, kapı, pencere, merdiven ve mobilya ondan hesaplanır, dışarıdan görünen pencere gerçekten bir odanın penceresidir. Yeni bina türü için: `Building` içinde tarif, `Plans.rooms` içinde bölme, `Loot` içinde eşya. `Plans.open_up` kapıyı kapatan mobilyayı kaldırır.
- **İçeride yürüme (`life/indoors.gd`, `life.house`):** yaklaşınca kat planı kurulur, disk çarpışmaların yerini duvarlar alır, çatı ve üst katlar açılır. Kapılar kilitli olabilir, kırılabilir, açık bırakılabilir (esinti yapar). Dolaplar tek tek aranır, yatakta uyunur. Kayda `doors` ve `floor` girer.
- **Biyomlar:** kızılçam, kavak, huş, söğüt, kayın ve maki; sık orman ve devrik kütük, sazlı bataklık, otlu bozkır, 255 m'ye çıkan dağlar. Ağacın görünüşü `sort`, kullanımı `kind`. Kar bantları 13 (`climate.BANDS` ve `snow.gdshaderinc` birlikte değişmeli).
- **Yokuş:** yukarı yürümek yavaşlatır (en az %34 hız) ve daha çok enerji ister. Kamera, tepe araya girerse geri çekilir (`game.back`, `stand_off`); sabit 53 sayısını kullanma.
- **Testler (`tests/town.gd`):** 52 binanın bütün odalarına girilebilir, 1.613 dolabın 33'ü dışında hepsine ulaşılır; şehir 15 dakikadan uzun; 182 sokağın 178'inde girilebilir bina var (kalan dördü su kıyısında ya da boş). `tests/life.gd` gerçek yürüyüşle kapı, merdiven, dolap, yatak ve üst katta kayıt dener.
- **Denge denemesi:** `tests/night.gd` dört mevsimde de ilk geceyi sağ atlattı. İlkbaharda yağmur yüzünden ateş 20. denemede tuttu, iç sıcaklık 34,6'ya indi.
- **Ölçüm (masaüstü):** `bench.gd` artık şehrin içinden de geçer. Kare p95 2,1–2,3 ms, en uzun 5,2 ms; parça üretimi ortanca 49 ms (iş parçacığında), şehir merkezinde en çok ~205 ms. Dünya parmak izi 1863876281. Çizilen üçgen: sık orman ~230.000, şehir merkezi ~70.000, bataklık ~84.000. **Telefonda ölçülmedi; ilk bakılacak yer sık orman.**
- **Bilinen sınırlar:** dağda karakter nadiren (%1) sırtın ardında kalır. Arabanın oyuncu yapılarına çarpması Güncelleme 6'da geldi.

### Güncelleme 4 — İnşaat

YAP panelindeki **İNŞAAT** bölümünden bir yapı seçilir, karakterin önünde saydam hâli görünür, **KOY** kazıkları çakar. Malzeme çantadan ve 6 m içindeki yığınlardan harcanır; yapı adım adım, gözle görülür biçimde yükselir.

- **`life/builds.gd` (`life.builds`):** `KIND` bütün yapıların tablosudur (adımlar, saat, sızdırmazlık, ısı kaybı, yıpranma, gereken alet). Yapılar 2 m'lik, dünya eksenlerine paralel bir ızgarada durur; anahtar `Vector3i(x, y, tür)`, tür 0 ve 1 kenar, 2 çatı ya da kule, 3 ocak ya da sedir. Yeni yapı eklemek için: `KIND`, `ORDER`, `model()` içinde bir çizim.
- **Yapılar:** çit, örme duvar, kütük duvar, kapı (açılır), çatı, taş ocak, sedir, taş duvar, kazık sur, gözcü kulesi. Duvar kille sıvanır (**SIVA**, iki kat).
- **Zemin işi:** `KÜTÜĞÜ SÖK` kökü çıkarır (`Windfall.GONE`, orada bir daha ağaç bitmez), `TAŞ KIR` kayadan taş, `KİL KAZ` su kenarından kil verir. Kürek evlerden ve atölyelerden çıkar. Yapraklı ağaç doğranınca ip olarak kullanılan kabuk da verir.
- **Oda ve ısı:** `room_at()` duvarların çevrelediği gözleri bulur (en çok 30). Ocak odayı ısıtır, ısı odanın kendisinde saklanır (`heat`), kayda girer. Testte iki göze iki göz kütük ev, 0° civarı kış gecesinde dışarıdan 20° sıcak oldu; ateş söndükten üç saat sonra 8° kaldı. Örme duvar daha az tutar, sıva kaybı azaltır. Çatı altında ateş yalnız ocakta yanar, yağmurdan sönmez.
- **Yıpranma:** her yapının sağlamlığı günle ve fırtına saatiyle azalır (en çok çatı), sıfırda çöker ve malzemesinin bir kısmı yere kalır. **ONAR** son adımın malzemesinden bir pay ister. Üstüne ağaç devrilen yapı hasar görür.
- **Görünüm:** duvarlar 16 m'lik öbeklerde, çatılar bitişik oldukları sürece tek parça çizilir. Karakter içerideyken çatı yalnız gölge düşürür. Çatılı gözün zemini topraktır, kar tutmaz, içeride yağmur çizilmez. Duvarlar ateşin ve el fenerinin ışığını keser.
- **Denge denemesi (`tests/house.gd`, denetimlere dahil değil):** taş baltası, bıçağı ve ateş yayı olan biri iki gözlü örme evi 4,2, kütük evi 5,2 oyun gününde tek başına bitirdi ve gecesini içinde geçirdi. Yazın geçerli: sonbaharda barınaksız ve ateşsiz çalışan denek ev bitmeden öldü.
- **Ölçüm (masaüstü):** 88 parçalık yerleşim 34.784 üçgen, 9 çizim; bir duvar adımı 2,3 ms, 20 gözlü çatıda bir adım 6,2 ms, kayıttan ilk çizim 75 ms (menü sırasında). Boş kare 0,001 ms. Telefonda ölçülmedi.
- **Bilinen sınırlar:** zemindeki eğreltiler evin içinde kalıyor. Aynı göze ocak ve sedir birlikte sığmaz, uyumak için en az iki göz gerekir. Arabanın yapılara çarpması Güncelleme 6'da gelecek (hayatta kalmada henüz araba yok).

### Güncelleme 3 — İlk gün

Karakter artık hiçbir şeysiz uyanır (yalnız mevsimlik giysi). Sıra: çakmaktaşı ve taş → taş bıçak → ot ipi → ateş yayı → ateş → taş balta → ağaç → barınak. Bölge kutusunun altındaki satır (`life.goal()`) ilk üç gün ne yapılacağını, susayınca su sesinin geldiği yönü söyler.

- **`life/works.gd` (`life.works`):** uzun el işleri. `JOBS` hareketi ve harcanan gücü, `RECIPES` YAP listesindeki aletleri tutar. İş oyun saatiyle ölçülür; `start()` süreyi 2,4 + 9,5·√saat gerçek saniyeye sığdırır ve o sırada `haste` artar, beden bütün saati öder. Bırakılan kesik `cuts` içinde kalır. Yeni iş eklemek için: `JOBS`, `hours_of`, `finish` ve bir teklif ya da YAP satırı.
- **Ağaç:** `world/windfall.gd` artık elle kesileni de tutar: satır `[yön, gün, durum]`, durum 0 fırtına, 1 kesilmiş, 2 doğranmış. `entry.down[i]` varsa ağaç ayakta değildir. Doğrayınca gövde kalkar, kütük kalır; `STUMP` 10. günde fidan, `GROWN` 34. günde tam ağaç. Bir gövde 1–4 tomruk, dal, yapraklı dal ve çıra verir.
- **Tomruk** 14 kg, omuzda en çok iki, çantaya sayılmaz; yavaşlatır, koşturmaz, başka işe başlayınca yere bırakılır. Ateşe atılınca uzun yanar.
- **Ateş yayı:** 18 dakika sürer, kuru havada %62 tutar; yağmur ve ıslaklık şansı hızla düşürür, çıra yardım eder. Kibrit ve çakmak yalnız evlerde ve arabalarda bulunur.
- **Meşale:** 1,4 saat yanar, ışığı `lights` içindeki ilk ateş yuvasını kullanır (`life.flare`, `life.torch_tip`). Eller doluyken yere saplanır.
- **`life/shelter.gd`:** 9 dal ve 1 iple iskelet, 18 yapraklı dalla çatı, 6 ot ya da dalla yatak. Ağzı 4,5 m içindeki ateşe döner. `home.kind == "lean"` iken karakter görünür (`hidden()` false). Günde %3,5, fırtınada saatte %16 seyrelir.
- **Balta** başka kaynaktan: gerçek balta ve bıçak evlerde, kulübelerde, arabalarda çıkabilir ve dört kat hızlıdır.
- **`tests/night.gd`:** denge denemesi (kontrollerin parçası değil). Eşyasız biri basit bir planla ilk 28 saati oynar. Dört mevsimin 3. gününde de sağ çıktı; en düşük iç sıcaklık 35,0. Yağmurlu ilkbahar gününde ateş akşama kadar tutmadı, yine de yaşadı.
- **Denge değişikliği:** susuzluktan ölüm 4,4 yerine 5 litre eksikten sonra başlar. Yazın bütün gün ağaç kesip hiç içmeyen biri önceden 20 saatte ölüyordu; şimdi hareketsiz ve susuz 77 saat.
- **Ölçüm (masaüstü):** `bench.gd` kare p95 1,9 ms; hayatta kalma karesi ortanca 0,23–0,44, p95 en çok 0,88 ms. Telefonda ölçülmedi.

### Güncelleme 2 — Karakter, beden ve hayatta kalma modu

Menüde **HAYATTA KAL** (kayıt varsa **DEVAM** ve yanında **YENİ**, ikinci dokunuşla onay). Serbest sürüş ayrı durur.

- **`life/life.gd` (`game.life`, yalnız `on` iken çalışır):** karakter, çanta, zaman, aranan yerler, yere bırakılanlar, ateşler. `around()` bedenin gördüğü havayı verir (ağaç altı, duvar dibi, ev içi, ateş). `find_offers()` ekrandaki düğmeleri, `crafts()` YAP listesini, `start/finish` süren işi yürütür. Dinlenirken zaman 14 kat, uyurken 70 kat akar (`haste`). Başlangıç yerleri `SPOTS`: yol ve kasabaya en az 600 m uzak 15 orman; dünya değişirse testte "every life begins deep in the woods" düşer.
- **`life/body.gd`:** saatle çalışan beden. `tick(saat, çevre, watt)` olay listesi döndürür. Değerler gerçek ölçülerden: iki kütleli ısı modeli, giysi yalıtımı ıslanınca düşer, günde ~2400 kcal ve ~3 L su. Kış gecesi çıplak 3 saatte hastalanır, 5,7 saatte ölür; ateş ve kuru kıyafetle toparlanır, 19. saatte iyileşir (yol haritasındaki bitiş ölçütü, testte).
- **`life/items.gd` ve `life/loot.gd`:** eşya tablosu ve yerlerin içi. Eşya `{id,n,...}` sözlüğüdür; tazelik `born`, kalan `left`, su `full`, ıslaklık `wet`. Bir yerin içi konumundan ve günden belirlenir, canlı zar yok. Yalnız arananlar ve alınanlar kayda girer.
- **`life/forage.gd`:** `chunk` işçi iş parçacığında `finds` satırlarını kendi zarıyla üretir (dünyanın rastgeleliğine dokunmaz). Görüntü `MultiMesh`. **Uyumluluk çizicisinde `use_custom_data` açılırsa `use_colors` da açılmalı**, yoksa köşe renkleri bozuk çıkar.
- **`life/fires.gd`, `life/flame.gdshader`:** ateşin odunu, ısısı, ıslaklığı; en parlak iki ateş `lights.glow_at` 4 ve 5'e yazılır ve `beam_stop` dokusunda kendi halkası olur, bu yüzden ağaçlar ve insan gölge yapar.
- **`life/figure.gd` ve `life/motion.gd`:** tek ağ, 17 eklem, köşe gölgelendiricisinde bükülür. Duruş 33 açı. Kıyafet ağın içinde kurulur (`dress`). Yeni duruş eklersen "lowest part is on the ground" testi yere batmayı yakalar.
- **`life/screen.gd` (`hud.life_screen`):** simgeler, ana düğme, ÇANTA, YAP, VÜCUT, arama listesi, uyku ve ölüm ekranı.
- **Yer satırları:** `chunk.places` = `[tür, nokta, [Vector3(x,z,yarıçap)…]]`. Yeni bina türü eklenirse `Loot.PLACE`'e de yazılmalı.
- **Kayıt:** `user://life.save`, başında SHA-256 özeti. Önce `.new` yazılır, eskisi `.old` olur; bozuk dosyada bir öncekine dönülür. Başsız çalışmada kayıt yapılmaz.
- **Kamera önündeki ağaçlar** yayanın çevresinde seyrelir (`world/peek.gdshaderinc`).
- **Koşma:** parmak halkanın dışına çıkınca (Shift). Nefes ~40 saniyede biter.
- **Ölçüm (masaüstü):** `bench.gd` parmak izi aynı, kare p95 1,9 ms. Hayatta kalma karesinin işlemci süresi ortanca 0,23–0,43 ms, p95 en çok 1,03 ms. Telefonda ölçülmedi.
- Derleme betiği `ci/export-ios.sh` artık `life` klasörünü de kopyalıyor. Kökte yeni klasör açılırsa oraya da eklenmeli.
- Seçilen varsayılanlar: (ölünce karakterin gitmesi kaldırıldı, bkz. Güncelleme 9); yeni karakter mevsimlik giysiyle uyanır (Güncelleme 3'ten beri kibritsiz).

### Güncelleme 1 — Zaman, mevsim ve hava

- **`world/climate.gd` (`game.climate`):** her şey tek sayıdan çıkar: `time`, ilk yazın başından beri geçen gün. Bir gün 60 gerçek dakika, bir mevsim 8 gün, bir yıl 32 gün. Sıra: Yaz 0–8, Sonbahar 8–16, Kış 16–24, İlkbahar 24–32. Tam sayı gece yarısı, `x.5` öğle. Yağışlar ve fırtınalar günün numarasından ve dünya tohumundan çizilir, canlı zar atılmaz. Bu yüzden kayıt yalnız `time` tutar, ileri atlamak zaten gelecek olan havayı getirir, fırtına önceden belirti verebilir.
- **Güneş:** enleme göre hesaplanır. Karanlık saat yazın 9,4, kışın 14,6. `game.turn_sun()` ışığı sağdan sola çevirir, gölgeler gün içinde uzayıp kısalır.
- **Sıcaklık:** mevsim, birkaç günlük sıcak ve soğuk dalgalar, saat, bulut, yağış; yer farkı `L.cold(p)` ile (yükseklik, kıyıya uzaklık, kuzey). Üç yıllık benzetimde yaz en çok 31°, kış en az -8°.
- **Kar:** cm olarak 8 soğukluk bandında tutulur (`climate.depth`). Aynı hesap `L.snow_depth` / `L.covered` ve `world/snow.gdshaderinc` içinde; birini değiştirirsen ötekini de değiştir. Yazın hiçbir bantta kar yok, kışın her bantta var, dağda 40–90 cm. Eski `winter`, `fresh`, `L.snow`, `L.chill` kalktı; dağ ve yayla ayrımı `L.alpine`.
- **`world/weather.gd` (`game.weather`):** iklimin oyuncunun bulunduğu yerdeki etkisi: yağmur mu kar mı, ıslaklık, sis, hamle hamle rüzgâr, şimşek, `blind` (kapanan görüş), `shove` (itme). Gerçek saniyeyle çalışır.
- **Şiddetli fırtına:** yarım mevsimde en çok bir, yılda ~6 tane, 3,5–5,5 oyun saati (9–14 gerçek dakika). Yaklaşık 4 gerçek dakika önce hava sarımsı yeşile döner, rüzgâr hamleleri ve uzak gök gürültüsü başlar, arayüzde "FIRTINA YAKLAŞIYOR" yazar. Fırtınada hareketli araba yana itilir (2 saniyede ~2,7 m), park hâlindeki itilmez; yaya rüzgâra karşı yavaşlar.
- **`world/windfall.gd`:** fırtına 6–15 saniyede bir ağaç ya da direk devirir. `chunk.trees` her ağacın zar durumunu saklar, devrilince aynı ağaç ayrı düğüm olarak kurulur ve birleşik ağdaki köşeleri tek noktaya toplanır (`World.collapse`). Gövde yere inince, üstünde kimse yokken çarpışmalı olur. Yarıya yakını yol kenarından seçilir ve şeridin yarısını kapatır. Parça yeniden yüklenince ağaç hâlâ yerdedir; 8 gün sonra yerine yenisi gelir. En çok 200 ağaç hatırlanır.
- **Yaya ve araba karda:** `Handling.snow` bantları alır, 16–24 cm kar eski davranışın aynısı, daha derini daha ağır. Yaya 8 cm'den sonra yavaşlamaya başlar.
- **Arayüz:** bölge kutusunda tarih, saat ve sıcaklık. Mola ekranında takvim, havanın sözle anlatımı ve üç atlama düğmesi: `+6 SAAT`, `MEVSİM`, `FIRTINA`. Bunlar denemek için; hayatta kalma modunda olmayacak.
- **Kayıt:** `driver/time` ve `world/felled`. Eski sürümün mevsimi ve saati yeni takvime çevrilir (`game.read_world`). KARDA SÜRÜŞ hep kış 5. gün sabahında başlar, serbest sürüşün tarihine ve devrilen ağaçlarına dokunmaz. Başsız çalışmada oyuncunun kaydı ne okunur ne yazılır.
- **Yüzey etiketleri (`world/flora.gd`):** `STREET` 5 taş ve sokak eşyası, `LAWN` 6 çim, yabani ot ve çalı. Önceden taşların bir kısmı yaprak (1) etiketliydi, sonbaharda turuncu olurdu.
- **Ölçüm (masaüstü):** `bench.gd` parmak izi aynı (4007064759), kare süresi eski sürümle aynı düzeyde (p95 2,0, p99 2,5 ms). Fırtınada `paint` ~0,2 ms, ağaç seçme en çok 0,35 ms, devirme en çok 1 ms, tarih atlama 3,7 ms. Telefonda ölçülmedi.
- Deneme için tarihler: 9,29 sonbahar fırtınası (sabah), 22,54 kış tipisi (öğle), 26,75 ilkbahar fırtınası (akşam karanlığı), 20,42 derin kar.

### Zifiri gece ve farlar

- **Gece:** `game.pitch()` alacakaranlıktan sonra 0'dan 1'e çıkar, `NIGHT` neredeyse siyah. `pixel.gdshader` içindeki `lift` gece karanlık tonları yükseltmeyi bırakır. Kar, yağmur, duman ve toz da kararır, yalnız ışığın içinde parlar.
- **`drive/lights.gd` (`game.lights`):** sol far, sağ far ve yayanın feneri üç ayrı huzme. Her huzme 96 yöne bölünür, her yönde ilk engele uzaklık `beam_stop` dokusuna yazılır. Engeller arabanın çarptığı disklerin aynısı, bu yüzden evler ve ağaçlar gölge yapar. Disklerin yüksekliği yok: alçak bir engel de arkasını karartır.
- **`world/beams.gdshaderinc`:** bütün ışıklı gölgelendiriciler bunu kullanır. Yeni bir ışıklı malzeme eklersen `lights.feed(malzeme)` çağır. Gündüz `dark` 0 olur, hiçbiri çalışmaz; gündüz görüntüsü eski sürümle piksel piksel aynı (merkez ve dağ).
- **Lambalar:** `sim.lamps`, `sim.tails` (1 sağlam, 0,75 altı çatlak ve titrek, 0,25 altı kırık), `sim.lamp_bend` çarpık far. `knock_lamps` çarpma noktasına yakın lambayı kırar. Sert önden çarpma ikisini birden kırar. Onarım hepsini düzeltir. Park, fren ve geri vites lambaları var.
- **Arayüz:** hız kutusunun yanında KISA, UZUN, KAPALI düğmesi (F tuşu) ve iki far için birer nokta: yeşil sağlam, sarı çatlak, kırmızı kırık. Düğme gaza basan parmağı bırakmaz. Yayada FENER düğmesi.
- **Maliyet:** gece kare başına işlemcide ~0,17 ms (orman) ile ~0,28 ms (yoğun merkez), masaüstünde ölçüldü. Telefonun GPU'sundaki yükü ölçülmedi, Build 17'de gece yoğun merkezde "KARE SÜRESİ" değerlerine bak.
- Akü, yakıt ve motor çalıştırma yok (6. güncelleme).

### Küçük kusurlar (8. aşamadan sonra)

- **Levha ve durak önündeki ağaçlar:** `Roads.town_signs` komşu parçadaki levhaları da `chunk.views` ve `forecourts` listesine yazar. `Chunk.hides_view` levhanın kamera tarafındaki (güney) ağaçları eler. 70 levhada örtülen 12 → 2; kalan ikisinde ağaç levhanın 3 m arkasında, önünü kapatmıyor.
- **Komşu kasabanın yolları:** `L.trunks_of` şehirlerarası yolları ayrı önbellekler, `L.incoming` kasabaya komşudan gelenleri verir (özyineleme yok). Çıkmaz ve ara sokaklar bunlara da 19 m bırakır. `L.trim` yola değmeden 2–13 m yanında biten normal sokakları son kavşağa ya da yolla birleştiği yere kadar kısaltır: 74 → 6 uç.
- **Yaya geçitleri:** halka yolların dönemeçleri kavşak sayılıyordu. `Roads.arms` üç koldan azını eler, üst üste binen geçitler kalktı.
- **Yazıçay ve büyük kasabalar (boyut 3):** `Lots.fill_courts` boş parkeyi çimenlik ada, çiçeklik, çukurda ağaç ve bankla doldurur. Hepsi çarpışmalı, kapı önleri ve yol açık kalır. Parça üretimi bu kasabalarda ortalama ~%13 uzadı (işçide), ana iş parçacığının süresi aynı (p99 2,3 ms).
- **Kümesler:** `Props.place_coop` kümesi evin arkası yerine doğu ya da batı duvarına koyar. Kamera kuzeye bakar, güneş de kuzeyde, evin arkası görünmez, önü gölgedir.
- **Ara sokak ağzı ve tekerlek izi:** ara sokağın toprağı asfaltın ortasına kadar uzanıyordu, artık kaldırımda biter (`road_at`). Toprak yollardaki baklava desenli izler düz iki çizgi oldu: işaretli yol uzaklığı `CUSTOM0` ile gölgelendiriciye gider.
- Dünya bu yüzden değişti, `bench.gd` parmak izi artık 4007064759.

### 8. aşama — Performans

- **Sorun:** dünya akarken ana iş parçacığı masaüstünde bile 36 ms'ye kadar duruyordu. Üç nedeni vardı: ev ağları köşe köşe ana iş parçacığında hazırlanıyordu, araba her parça gelişinde bütün dünyanın engellerini yeniden diziyordu, uzak parçalar toplu boşaltılıyordu.
- **`world/world.gd`:** köşe hesabı işçide (`Settlement.prepare`). Hazır parça `jobs` kuyruğunda adım adım eklenir (zemin, 12 000 köşelik dilimler, evler tek tek), kare başına `BUDGET` 1,5 ms. 70 m'den yakın parça bütçe beklemez. Engeller en son ve topluca eklenir. Normal sürüşte çağrı başına bir uzak parça boşalır. `version` yalnız kameraya 125 m'den yakın değişimde artar. Kırılan nesneler `break_solids` / `mend_solids` ile bildirilir; `obstacles` listesini doğrudan değiştirme.
- **`drive/handling.gd`:** yalnız 64 m içindeki engeller dizinlenir, 28 m'de bir yenilenir (`solids_near`). Yaya da aynı yolu kullanır. `L.road_at` %17 hızlandı, sonucu aynı.
- **Ölçüm** (`tests/bench.gd`, masaüstü, OpenGL yüklemesi dahil, Karasu çevresinde 30 m/s, ana iş parçacığının akış süresi):

  | | önce | sonra |
  |---|---|---|
  | p95 | 12,0 ms | 1,9 ms |
  | p99 | 24,0 ms | 2,4 ms |
  | en uzun | 34,3 ms | 5,9 ms |
  | 4 ms'yi aşan kare (1500'de) | 125 | 1 |

  Aynı yoldan dönüşte en uzun 36,1 → 5,1 ms. En yakın eksik zemin 142 m ötede. Bunlar kare süresi değil, iki sürümü karşılaştırma sayıları.
- **Dünya değişmedi.** Karasu çevresindeki 49 parçanın parmak izi aynı (2590999263). Merkez, sanayi ve dağ görüntüleri eski sürümle piksel piksel aynı. Kıyıda yalnız dalgalar farklı (zamana bağlı). Parça üretimi hâlâ ~50 ms, işçide.
- **Oyun döngüsü:** yoğun merkezde kare başına iki fizik adımı 1,4 → 1,3 ms. Sis, yağmur ve arayüzün yükü ölçüm gürültüsü düzeyinde. Yazılımsal çizicide çizim süresinin yarısından fazlası gölgeler (48 → 22 ms, gölgesiz). Telefonun GPU'sunda oran farklı olabilir. Gölge haritasını 1024 yapmak ~%8 kazandırıp gölge kenarlarını bozdu, 2048 bırakıldı. 1536 bir şey değiştirmiyor.
- **Bellek:** gezilen her bölge kalıcı ~0,11 MB yol verisi bırakıyor. 516 bölgede +57 MB. Çok uzun oturumlar için `L.buckets` temizliği eklenebilir, şu an gerek yok.
- **Sürüşe başlama donması:** ilk dakikadaki 231 ms büyük olasılıkla "SERBEST SÜRÜŞ" sonrası ilk karedeydi (masaüstünde aynı yerde yeniden üretildi, telefonda doğrudan görülmedi). Yakın parçalar o anda üretiliyordu ve menü MSAA'lı, sürüş MSAA'sız çizildiği için malzemeler yeniden derleniyordu. Artık menü açıkken `World.prefetch` iki başlangıç yerini işçide hazırlar, `game.warm_up` açılışta üç kapalı kare boyunca bütün efektleri sürüş ayarlarıyla çizer. Karlı yol araması da işçide. Masaüstü, gölgelendirici önbelleği kapalı: düğmeden ilk kareye 1821 → 282 ms, düğmenin kendisi 539 → 61 ms. İlk gazda (toz) 495 → 120 ms.
- Yeni bir efekt malzemesi eklersen `warm_up` içine de ekle.
- **`drive/meter.gd`:** gerçek kare sürelerini ölçer, duraklat ekranında ilk ve son tamamlanan dakikayı gösterir. Menüde geçen süre sayılmaz.
- `tests/check.gd` içindeki sürüş testi artık gerçeğin 4 katı hızında koşuyor. Önceden 17 kat hızlıydı ve sonucu ana iş parçacığının hızına bağlıydı.
- Ölçüm komutu: `xvfb-run -a -s "-screen 0 1000x600x24" godot --rendering-driver opengl3 --audio-driver Dummy --path . --script res://tests/bench.gd`. `--headless` ile de çalışır, o zaman ağ yüklemesi sayılmaz.

### 7. aşama — Hava ve atmosfer

- (Bu bölümün hava yönetimi Güncelleme 1 ile değişti, yukarı bak.) `world/weather.gd` mevcut fırtınayı yerel sıcaklığa göre yağmur ve kara ayırır. Gün doğumunda nem ve kıyıya yakınlık sisi artırır. Rüzgâr kar ve yağmuru sürükler, bitkiler sallanır. Islak zemin yağıştan sonra nem oranına göre kurur. `world/coast.gdshader` su birikintilerini, damla halkalarını ve far yansımalarını gösterir. Islaklık görseldir. Lastik tutuşu, kar birikmesi, sıkışma ve erime korunur.
- `drive/touch.gd` yaya ve araç modlarında en çok 312 yağmur çizgisini üç katmanda çizer. `game.gd` fırtına ışığını ve gecikmeli gök gürültüsünü yönetir. `art/field_rain.ogg` ve `art/field_thunder.ogg` kvgarlic saha kaydından çevrimdışı kesitlerdir. Lisans ve kaynak README.md içinde.
- Karşılaştırmada arayüz gizlendi, konum ve fırtına gücü sabit tutuldu. Gölpınar (6326,-3004), kıyı (92,-163), dağ yolu (-4025,-1642). Piksel filtresi dört sahnede açık, birinde kapalıydı. `tests/check.gd` içinde atmosphere_tests 13 yeni kontrol içeriyor.

### 6. aşama — Araç çeşitliliği

- `world/fleet.gd` ortak parça geometrisinde 14 model üretiyor. İtfaiye ve polis araçları ilgili kurumların, bisiklet okulların, şehir otobüsü durakların, motosiklet dükkânların yakınında. Atölyelerde çekici ve yükleyici, sanayi avlusunda tır veya kamyon, sahilde iki tekne tipi ve karavan, tarlalarda traktör ve biçerdöver görülebilir. Eğim ve alan kontrolü başarısızsa araç atlanır. Biçerdöver tablası ek çarpışma diskleri kullanır.
- `world/street.gd` hatchback ve açık kasalı kamyonet, çökmüş lastik ve ezilmiş kaput, ters dönmüş veya bitkilerle kaplı araçlar ekler. Önceki ambulanslar, servisler, minibüsler ve açık bagajlı araçlar korundu. Yeni araçlar sabit çevre dekorudur. Oyuncunun sürüş sistemi değişmedi.
- `world/roads.gd` panik ve kuşatma kasabalarının uygun çıkışlarında gerçek yolun tek şeridine kuyruk koyar. `tests/check.gd` içindeki fleet_tests modellerin tekrar üretimini, çarpışma alanını ve karşı şeridi denetler. Tarla makinelerini ekinlerin yerel dönüşümünden önce yerleştir. Aksi halde araç ikinci kez döner.
- 1453 tohumu için örnekler (x, z). İtfaiye (-3844,4663), polis (-3749,4538), otobüs (-442,689), sanayi (-94,-3844), traktör (-149,91), biçerdöver (-425,338), balıkçı teknesi (352,-20), karavan (88,-160), kaçış kuyruğu (-2617,-5096).

### 5. aşama — Kırsal yaşam ve doğa

- `world/plot.gd` ortak yerel dönüşümü ve çarpışma eklemeyi üstleniyor. `world/aftermath.gd` ile yeni `world/rural.gd` bunu paylaşıyor. Yeni dekorlar parça başına mevcut iki geometri grubunu kullanır.
- `Chunk.neighbourhood` köy ve küçük kasaba kenarlarında boş parsellere açık kapılı ağıl ve suluk, asmalı çardak, sebze yataklı kümes ya da kömürlüklü sac garaj seçer. Kamu ve tahliye parsellerini korur. Avlular sabit çarpışmalı.
- `Rural.field` nem, sıcaklık, yükselti farkı, su, yol ve önceden ayrılmış alanları denetler. Buğday, balyalı hasat alanı ve meyve bahçesi zeminin üçgenlerini izler. Ekinlerden araçla geçilir. Ağaç gövdeleri, balyalar, çitler ve vana engeldir. Düz parsellerde sığ sulama kanalı görseldir, yeni akış fiziği yok. Orman geçişlerinde çiçekler, döküntü ve devrilmiş gövdeler var. Yoğun buğday alanlarında cihazda bellek ve kare süresini kontrol et.
- Tohum 1453 için örnekler (x, z). Buğday (95, 167), hasat (-412, 220), meyve bahçesi (99, 352), ağıl (-417, -445), sac garaj (-1572, 706), çardak (-530, 346). `tests/check.gd` içinde `rural_tests` parsel sınırlarını, yol ve su mesafesini, çarpışmaları ve açık traktör izlerini denetler.

### 4. aşama — Terk ediliş ve çevresel anlatım

- `world/aftermath.gd` sahneleri mevcut parça geometrisine ve sabit çarpışma listesine ekliyor. Araçlar ve eşyalar dekor olarak sabit. Tren kısa bir yan hatta duruyor. İşleyen demiryolu ağı yok.
- `Identity.of(town)` artık komşular arasındaki gerçek yol bağlantılarından kaçış kenarını ve açısını seçiyor. İstasyon kuyruğu, tek şeritli köprü kazası ve kamp aynı çıkış yolunu kullanıyor. Kamp uygun düz arazi bulursa kasaba sınırının 85–145 m ötesine kuruluyor. Her yerleşimde bütün sahneler oluşmaz.
- `Civic` kamu yapılarından sonra parselleri ayırıyor. Aynı türden en fazla bir okul, pazar ve sağlık bahçesi tahliye sahnesi alıyor. Konutların önündeki aile sahnesi sokak mobilyasıyla aynı yeri paylaşmıyor.
- Kader ağırlıkları korundu. Düzenli tahliyede daha az araç, panikte açık bagajlar, kuşatmada barikat ve kalaslar, yangın odağında is, alçak sel bölgelerinde çamur izleri, doğanın geri aldığı yerlerde sarmaşık, yarım inşaatta beton iskelet ve vinç, gizemli kasabalarda az yıpranma ve sessiz sokaklar var. Kurak bölgelerde sel eleniyor.
- 1453 tohumu için örnek dünya koordinatları (x, z). Benzin (-2501, -4911), düğün (-4955, -790), okul (-4656, -2865), aile (5191, 2430), köprü (-11393, -5785), sağlık (-4774, -2950), pazar (-4762, -3027), piknik (-4775, -2858), tren (-4862, -2977), kamp (-2706, 6248). Tohum değişirse `tests/check.gd` içindeki sabit örnekleri yenile.
- Her aşamada kurallar: araştır, doğrudan kodla, gerçek motor görüntüsü al (öncesi/sonrası), test et, bu notu güncelle. Yeni nesnelerin çarpışması olsun. Oyuncuyla kısa Türkçe konuş.

### Bilinen kusurlar ve düzeltilmesi gerekenler

- **Performans:** bir bölgeye ilk girişte tek parça ~80 ms istasyon/mezarlık/sanayi yeri arıyor (kasaba başına bir kez, işçi iş parçacığında, kareyi durdurmuyor). `Civic.make_layout` kasaba başına ~30 ms.
- Görüntü çekim sondaları ve araçlar oturumun geçici klasöründeydi, depoda yok. Yeni oturumda aynı mantıkla yeniden yazılmalı. Mantık: `coast.tscn`'i yükle, `g.on_action("free")`, `g.scene.update(p,999.)`, `g.scene.finish()`, `g.paint()`, `g.aim`/`g.camera` ayarla, `root.get_texture().get_image().save_png`. Çalıştırma: `xvfb-run ... --rendering-driver opengl3`. Sonra `~/.local/share/godot/app_userdata/Kıyı Drift/driver.cfg` silinmeli.
- Kamera hep aynı yönden baktığı için bazı yapılar (durak, levha) çoğu yerde arkadan görünüyor. Sonda, ön yüzü kameraya bakan örneği seçmeli: spec'lerde `face` alanı var.
- 664 serbest sokak ucundan 6'sı hâlâ bir şehirlerarası yolun yanında bitiyor (ör. Karayurt (-2826, -1981), Taşkaya (-4718, -2888)).
- Asfalt yol yalnız boyut 3 kasabalarda var (şehirlerarası yollar toprak/çakıl). Şerit çizgisi, yaya geçidi ve trafik lambası bu yüzden yalnız oralarda.
- Bataklık su birikintilerinde köprü yok (sığ, araç geçiyor). İsteğe bağlı: köprü yanında suya düşmüş korkuluk gibi hikâye ayrıntıları.
- Kasaba giriş tabelasının arka yüzü üstü çizili ad (çıkış); yön ve hız levhalarının arkası gri takviyeli.

### İlk üç aşamada eklenen dosyalar

`world/lots.gd` (boş parsel türleri, meydan, ara sokak), `world/identity.gd` (nüfus, kader, kaçış yönü, varlık), `world/civic.gd` (kamu binaları), `world/station.gd` (benzinlik + `apron` zemin), `world/cemetery.gd`, `world/estate.gd` (sanayi sitesi), `world/sign.gd` (tabela yazısı, Türkçe harfler, rakamlar), `world/roads.gd` (köprü, yol boyası, kavşak, trafik lambası, giriş/hız/yön levhası, otobüs durağı). Ayrıntılar aşağıdaki "21 Aralık 2026 akşam oturumu" ve "AŞAMA 3" bölümlerinde.

---

(Eski not) **O zamanki çalışma dalı `codex/bolgesel-yerlesimler`.** Önce bu dalın en son hâlini al ve buradaki DEVIR.md’yi oku. `main` hâlâ `ca244b4` sürümünde. Yeni şehirler ve terk edilmiş mahalleler geliştirme dalında. Yeni bir dal gerekiyorsa bu dalın ucundan oluştur. Oyuncuyla kısa Türkçe konuş.

### Sessizlikten Önce (27 Aralık 2026)

Ana menüde ayrı satır (`before`). Altı bölüm: 1, 12, 19, 28, 46 ve 47. günler, sonunda yedi yıl sonra aynı sokak. Zorunlu değil, ana kayda yazmaz. Yer açmak için jenerik satırı Ayarlar'ın içine taşındı.

- `life/once.gd`: akış ve kendi kaydı `user://once.save` (`state`: tohum, yer, bölüm, seçimler, iki ev; `legacy`: bitirilen oyunun izleri). Bölüm adım adım yürür: `goal, at, near, use, say, ask, cut, until, secs, go, end`. Seçim yapmayan da seçmiş sayılır (`else`). `once.on` iken `game.at_large()` yanlıştır, arabası yoktur (gizli arabanın farı `drive/lights.gd` içinde söndürülür).
- `life/once_days.gd` günlerin kendisi, `life/once_tr.gd` bütün yazılar, `life/once_page.gd` hedef, alt yazı, seçim ve son sayfa, `life/once_sound.gd` sesler.
- `life/once_place.gd`: `anatolian` meydanlı bir kasaba arar ve kendi eksenini kurar (`v`, `off`, `on_lot`). Dokuz tohumun dokuzunda buldu; bulamazsa `Genesis.HOME`.
- `world/era.gd` `whole`=1: aynı tohumdan aynı kasaba bozulmamış kurulur, rastgele sıra değişmez. Çağ değişmeden önce `game.depart()` çağrılır: arka planda toprağı soran her iş (parça kurma, harita, karlı yol araması) durur. Bu olmadan `motorway.gd` çöküyordu.
- `life/citizens.gd` kalabalığı tek çizimde verir (`life/citizen.gdshader`), `life/traffic.gd` trafiği. Sınır: 45 insan, 12 araç; testte bakılır.
- `life/echo.gd`: ana oyunda aynı tohumda altı kâğıt, kilitli ya da açık iki kapı, boşaltılmış ev, dolapta bir kez erzak, haritada işaret. Okunan kâğıt KAYITLAR'da durur. `life/indoors.gd` `is_locked` ve `rummage` ona sorar.
- Karakterin çevresindeki gece ışığı karda artık parlak bir halka değil: `drive/lights.gd` `white`.
- Süre: kendi kendine oynayan betik bir bölümü 70–95 saniyede bitirir; okuyarak ve gezerek oynayana 15–20 dakika düşünülür, sözü verilen yarım saatten kısadır.
- Eksikler: PROJE EDEN yalnız sezdirilir (çadırdaki belge, yarım kalan yayın). İçeri girilen ev yok, dövüş yok; ikisi de bilerek.
- Test: `PART=once` (`tests/once.gd`) bütün günleri baştan sona oynar.
- Arabalar ve eşyalar geçit vermez (`once.gd`, `collide`, WIDTH); kalabalıkta oyuncu yavaşça
  aralarından geçer (SQUEEZE), yoksa kuyrukta kilitlenebilir. Eskiden arabanın içinden de
  geçiliyordu.
- Bilinen küçük kusur, bütün oyunda: `walker.move` eksen eksen ilerler; ince bir direğe ya da
  masanın köşesine tam teğet giden oyuncu durur, çubuğu biraz çevirince kurtulur.

## Geçmiş sürüm — Build 14

- **Build 14 TestFlight’ta aktif.** Apple 21 Aralık 2026 saat 19.08’de (Türkiye) derlemeyi `VALID` olarak işledi. `Kıyı Drift Dahili` grubuna eklendi ve `IN_BETA_TESTING` durumu doğrulandı. Bekleyen yükleme yok.
- [GitHub Actions #9](https://github.com/aticfps/kiyi-drift-ios/actions/runs/50839825438) başarılı. [Build 14 oyun kodu](https://github.com/aticfps/kiyi-drift-ios/commit/81dd34f71cf1151ab1a50fe59aa366e9c8558a86) sonrasında bu devir için yalnızca belge değişti.
- **125 otomatik kontrol geçti.** Gerçek iPhone performansı henüz ölçülmedi. Build 14 için oyuncudan henüz cihaz geri bildirimi gelmedi.
- Bu oturum devirle kapandı. Otomatik olarak yeni sürüm gönderme. Her `main` birleştirmesi ve TestFlight gönderimi için oyuncudan ayrı onay al. Build 14 onayı kullanıldı.

## Oyuncunun yönü ve sonraki adım

Çevrimdışı, tek oyunculu, yatay iOS oyunu. Hedef açık dünya sandbox hayatta kalma. Şu anda yalnızca sonsuz dünyanın bölgeleri ve atmosferi geliştiriliyor. Süre baskısı istenmiyor. Yeni hedef ve sıra `YOL_HARITASI.md` içinde. Araçtan inme ve serbest yürüyüş korunacak.

8. aşamada mevcut sürüş ve dünya davranışını koru. Özellikle iPhone XS Max’te yoğun merkezlerde ve yeni parçalar yüklenirken kare süresi, takılma ve bellek kullanımını kontrol et. Araç ve yaya geçişlerini, kar altında çatıları ve mahalleye dönüldüğünde aynı yıpranmanın oluştuğunu karşılaştır. Sonraki bölge için henüz karar verilmedi. Rize yamaçları, Kars taş köyleri ve Muğla marinaları yalnızca fikir.

## Aynı konumları yeniden bulma

- Karasu için `L.node(2,0)`, Cevizçay için `L.node(1,0)`, Yazıçay için `L.node(-1,0)`, Elmaören için `L.node(3,-1)` kullan.
- Önceki görsellerdeki caddeyi `town.p + Vector2(0,-44).rotated(town.angle)` ile, Cevizçay sanayisini aynı formülde -83 ile bulabilirsin. Bunlar kamera hedefleri. Aracı yerleştirmeden önce yol ve engel kontrolü yap.

## Dünya ve sürüş

- Oyun **sandbox** oldu (oyuncunun kararı):
    - Araba 2,5 m/s altındayken **İN** düğmesi çıkar. Her yerde yürünür, düşman ve silah yoktur. Arabanın yanında **BİN** ile dönülür.
- Yeni modeller `world/flora.gd` içinde: çam, yapraklı ağaç, köşeli kayalar.
  - Kar, sonbahar rengi, kışın yaprak dökme ve yosun `world/objects.gdshader` içinde mevsime göre hesaplanır. Yüzey türü `Batch.tag` ile UV'ye yazılır.
- Yağan kar yeniden 2B oldu (oyuncunun isteği). 3B `world/snowfall.*` silindi. `drive/touch.gd` `draw_snow()` üç katmanlı tanelerle çizer.
- Biriken kar: derinliği `world/climate.gd` tutar (Güncelleme 1). `snowpack.fill` izleri karo karo doldurur. `game.car_snow` araba shader'ında `snow_on`.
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

### Bilinen sınırlar

- Koordinatlar float. Yaklaşık 30 km'den sonra titreme başlayabilir. Çözüm olarak ileride orijin kaydırma gerekir.
- Kırılan nesneler (direk, fidan, odun yığını), parçaları silinip yeniden yüklenince sağlam döner. Fırtınanın devirdiği ağaçlar devrik kalır.
- Demo (`-- demo`) eski kumsala göre ayarlı direksiyon girdileri kullanıyor, yeni dünyada bir yere çarpabilir.

## Build 14’teki değişiklikler

### Yerleşimler

- land.gd yerleşimin konumundan kıyı, yayla, orman ve ova mimarisini seçer. Büyük yerleşimlerde ızgara, halkalı veya kademeli sokaklar oluşur. Ana yollar merkezde asfaltlanır. Kavşaklarda ana yolun yüksekliği korunur.
- chunk.gd parselleri 13 m aralıkla yerleştirir. props.gd içinde 11 bina planı var. Arazi ve doluluğa göre bazı tipler çıkmayabilir. Bina çarpışma alanı cepheyle birlikte döner. Kaldırımlar ve çatılarda mevsimsel kar var.

### Türkiye’den mimari referanslar

- Kıyıda Ayvalık evlerinin taş cepheleri, kepenk ve kiremitleri, orman yerleşimlerinde Safranbolu'nun ahşap çıkmalı evleri örnek alındı. Yerleşimler hâlâ prosedürel. Düz caddelerde bitişik nizam, eğimli ve dar yerlerde müstakil yapılar var.
- props.gd içindeki facade, hip_roof ve finish_surfaces pencere, çatı ve yüzey verilerini üretir. Binalarda UV metre cinsinden yerel kaplama koordinatı, UV2.y malzeme türü. Çatı ve cephe malzemeleri house.gdshader içinde. Izgara kasabalarda iki merkez aksı kaldırıldı. Ağaç ve taş döşeme eklendi.

### Bitişik apartmanlar ve küçük sanayi

- world/avenue.gd büyük kasabaların düz caddelerine çift cepheli apartmanlar ve sanayi atölyeleri yerleştiriyor. Dükkanlar ve atölyeler şimdilik dış model. Çift cephe aynı parselin hasar ve çarpışma sistemini paylaşıyor.
- 13 m kare parsellerde yola paralel blokların her köşesi parsel eksenlerine göre ölçülüyor. Serbest dönen müstakil evlerin yarıçap testi korunuyor. Eğimli ve dar noktalarda müstakil yerleşim devam ediyor.

### Sokak ayrıntıları

- world/street.gd belirli düz cephelerde park araçları, konteynerler, bahçe duvarları ve otobüs durakları oluşturuyor. Sabit çarpışma alanları var. Park araçları sürülemez. Duraklara otobüs seferi eklenmedi.
- world/land.gd yol kimliğini segmentlere ekliyor. world/settlement.gd aynı hattaki ardışık direkleri bölge yükleme sırasından bağımsız bağlıyor. Darbede teller gizleniyor, onarımda geri geliyor. world/coast.gdshader aşınma izlerini ve yamaları çiziyor.

### Terk edilmiş mahalleler

- world/decay.gd nem, kıyıya yakınlık, mahalle ve parsel konumu üzerinden kalıcı yıpranma üretir. Cephe çatlakları, sarmaşıklar, kırık camlar, pencere tahtaları, duvar dibinde ot ve sıva parçaları ekler. Ağır yıpranma her binada görülmez.
- house.gdshader CUSTOM0.w üzerinden yıpranmayı alır. Yosun, akıntı lekeleri, tuğlalar ve pas kar katmanının altında kalır. Yıpranma görseldir, çarpışma hasarından ayrıdır. Park araçlarına da konuma göre pas uygulanır. Yeni düşman veya görev yok.

- Altı yerleşimdeki 317 örneğin 107’si ağır yıpranmış, 149’u iyi korunmuş. Kalıcı görünüm konumdan tekrar üretilir. Çarpışma sonrası geçici hasar ayrı tutulur.

## 21 Aralık 2026 akşam oturumu (Claude): bina kalitesi ve kasaba planı

Oyuncunun uzun vadeli istek listesi (12 aşama: şehir planı, kamu ve ticari binalar, yollar, terk edilmişlik, kırsal ve doğa, araçlar, hava, performans) bu oturumda başladı. Sıra ve kurallar: zombi, düşman, silah, görev, açlık, envanter yok; main ve TestFlight için onay bekle; diğer işlerde onay istemeden ilerle; her aşamada gerçek oyun görüntüsüyle önce/sonra göster.

Referans araştırması: Türk apartmanlarında çatıda güneş enerjili su ısıtıcısı (TOKİ projelerinde yaygın) ve camla kapatılmış balkonlar; Detroit'te büyük ön verandalar ve ilk çöken kısmın veranda olması; Doğu Avrupa bloklarında dar balkonlar, zemin katta balkon olmaması, sonradan camlanan balkonlar.

Yapılanlar (aşama 1'in ilk kısmı, `world/props.gd` ve `world/chunk.gd`):
- Merkez dışındaki villa, dağ evi, köşk, sıra ev, han ve apartmanların yaklaşık %60'ı arkaya kanat alır: L, T veya U planı. Kanat bir kat alçak, kendi pencereleri ve düz ya da tek eğimli çatısı var. Kanatlar ayrı çarpışma diskleri ekler. Kanatlı evlerde ana gövde w≤3,5 ve d≤2,35 ile sınırlı, böylece her şey 6,49 m parsel yarıçapında kalır (test).
- Yeni ekipman: köşelerde yağmur borusu, eğimli çatıda oluk, yan duvarlarda klima dış üniteleri, uydu çanağı, düz çatılarda 0–3 güneş enerjili su ısıtıcısı (ahşap üslupta yok), eğimli çatılarda TV anteni, 3+ katlı apartmanlarda paslı yangın merdiveni, kat kat değişen balkonlar (açık korkuluk, cam balkon, yok), tek ya da iki katlı evlerde veranda, villalarda garaj kapısı.
- Kasaba yoğunluğu merkezden kenara azalır (`density`), merkez dışındaki evler yola göre ±0,16 rad döner.
- `world/lots.gd`: binasız parseller artık boş kalmıyor. Mahalle zenginliği (`Lots.wealth`, 4×4 parsellik bölgeler) içeriği seçer: zengin bölgede cep parkı, oyun alanı (salıncak, kaydırak, bank), bostan; yoksul bölgede site otoparkı (park etmiş arabalarla), garaj sırası (bazı kapılar açık), yıkılmış ev temeli (duvar kalıntıları, moloz, ot), bostan ve kulübe. Kasaba kenarındaki parsellerin yarısı boş kalır. Hepsi `chunk.shadow` içinde, sabit çarpışma diskleriyle.
- Ada içleri (yoldan 18,5–34 m uzak parseller) artık yalnızca açık kullanımlarla (otopark, bahçe, park, yıkıntı) %60 olasılıkla doluyor.
- Açılı yerleştirilen evlerin önündeki sokak eşyaları kayboluyordu: `Street.populate` artık sokağın kendi yönünü (`facing`) alıyor.
- Kavşak köşeleri ve kama biçimli parke alanlar (yola 6,8–10,6 m, bina sığmıyor): `Lots.square` küçük meydan donatısı koyar: havuzlu çeşme, anıt kaidesi ve heykel, büfe (bazıları kepenkli), ağaçlı saksı ve iki bank, duvar çeşmesi. Ayrıca 13 m ızgaranın ara noktaları (i+.5, j+.5) da kullanılır; çevredeki dört parselden en çok biri bina alabiliyorsa nokta ondan 1,6 m uzaklaştırılır (blok köşesi 6,49 m'ye kadar uzanabilir). Kasaba çekirdeği (yarıçapın %70'i), boyut ≥ 2. Katı cisim çakışma sayısı değişmedi (dört kasabada 493 → 493).
- `world/identity.gd` (yeni): kasaba kimliği, kasabanın kendi hücresinden sabit tohumla, tüm parçalar aynı kararı okur. Kuruluş nedeni (coğrafyaya göre: liman/balıkçı, maden/yayla/geçit, orman, tarım/pazar), sanal nüfus (oyun ayarı, istatistik değil), simge (fener, silo, maden kulesi, su kulesi, kereste, saat kulesi…), kader (düzenli tahliye, panik, kuşatma, yangın, sel yalnızca su yakınsa, doğanın geri aldığı, yarım inşaat, gizemli), meydan tipi (Anadolu, Cumhuriyet, pazar, sahil yalnızca kıyıda, ulaşım; küçük kasabalarda yalnızca ilk üçü), kaçış yönü (komşu büyük yerleşime). Şimdilik yalnızca meydan tipi ve kader kullanılıyor; simge, kaçış yönü ve nüfus sonraki aşamalar için hazır.
- Ana meydan: `Lots.square_lot(town)` merkez kavşağa komşu, düz, yola 10,6–18,5 m bir parseli seçer (büyük kasabada (1,1) saat kulesine ayrılmış). `Lots.main_square` parke ve bordür döşer; Anadolu: büyük çınar ve taş oturak, kahvehane masaları ve plastik sandalyeler, duvar çeşmesi; Cumhuriyet: anıt, üç bayrak direği, yan çitler, banklar; pazar: iki sıra tenteli tezgâh, kamyonet; sahil: babalar, römorkta tekne, ağ yığınları; ulaşım: dolmuş durağı, minibüs, iki taksi, büfe. Kader panik/kuşatma/yangınsa sandalyeler devrik, tentelerin bir kısmı çökmüş. Örnek: Karasu (balıkçı, yangın, Anadolu meydanı), Gölören (Cumhuriyet), Elmaören ve Yeşildağ (pazar).
- Çıkmaz sokaklar (`L.dead_ends`, `L.spur`): kasaba sokakları üretilirken en fazla 3/8/14 (boyut 1/2/3) kör uçlu sokak eklenir. İki tür: (1) kenardaki ızgara sokakları kasaba dışına doğru 2–4 parsel uzar, (2) bir sokaktan bloğun açık tarafına dik kol çıkar. Her ikisi de parsel ızgarası üzerinde, böylece yanlarındaki parseller yeni sokağa bakar. Her yarım parsel noktası, çıktığı sokak dışındaki tüm sokaklara ≥ 19 m (iki yanda birer parsel sırası kalsın); sığmazsa kısaltılır. Uç yuvarlak, cep gibi okunur. Karasu ve Elmaören kenarlarındaki geniş boş (X) alanlar artık sokakla erişiliyor; katı cisim sayısı 5535 → 6363 (daha çok ev), çakışma oranı aynı (~%8,8, evlerin kendi parçaları). Dikkat: komşu düğümün sahip olduğu şehirlerarası yollar bu denetimde görülmez.
- Ara sokaklar (`L.alleys`): boyut 2/3 kasabalarda 2/5 dar yol, bir ızgara sokağından paralel sokağa bloğu 3 parsel boyunca keser (kasaba yarıçapının %75'i içinde, diğer sokaklara ≥ 19 m). Dar yol tekniği: segment verisine 13. alan `narrow` eklendi (`seg[12]`, `road_at(p)[6]`); `road_at` bu yollara uzaklığı `ALLEY=1.75` ile çarpar. Böylece zemin boyası, araç tutuşu (`ground_weights`), parsel mesafeleri ve çarpışma açıklığı hep birlikte daralır (gerçek şerit yarı genişliği ~2,6 m). Kıyı/ahşap kasabalarda çakıl, diğerlerinde toprak. Yoldan geçen parseller ev yerine `Lots.alley` alır: 3,3 m'de bahçe duvarları, kapılar, yıkılmış duvar parçaları (yıpranma > .45), duvar üstünden meyve ağaçları, halı silkme demiri, odun yığını, ot. Dar yollarda lamba/direk konmaz (`roadside` atlar). Bilinen kusur: zemin ızgarası dar yolun kenarında hafif köşeli görünüyor.
- Zengin–yoksul farkı: `Identity.wealth(town,i,j)` (Lots.wealth bunu çağırır). 4×4 parsellik mahalle tabanı + kıyıya yakınlık (+.22) − atölye tarafı (−.25, boyut 3) ; merkez halkasında (%30) parsel parsel karışık. Yıpranmadan bağımsız. Etkileri: yoğunluk ×1,12 (yoksul) … ×0,8 (zengin) (boş kalan parseller zenginde park/bahçe olur); ön bahçe duvarı (`Street.wall(b,rich,rng)`): yoksulda tel örgü ya da sıvasız, yarım bırakılmış briket, ortada sıvalı duvar ve demir korkuluk, zenginde kesme taş ve budanmış çit; park araçları (`Street.vehicle(...,rich)`): zenginde SUV (yüksek, tavan barlı), yoksulda eski pikap ve solgun boya; yoksul düz çatılı evlerde kolon filizleri ve paslı demirler (`Props.rebar`), en yoksulda yan duvara sac sundurma ve kömür çuvalları (`Props.lean_to`, çarpışmalı). Parsel yarıçapı testi değişmedi (6,338).
- AŞAMA 2 başladı: `world/civic.gd`. Kasabanın sanal nüfusundan bina listesi (`Civic.wanted`): boyut ≥ 2 belediye; ≥ 500 okul (her 9000'e +1, en çok 3); ≥ 1500 sağlık ocağı (her 12000'e +1, en çok 2); ≥ 3000 market (her 15000'e +1, en çok 3); ≥ 5000 karakol; ≥ 20000 itfaiye. Yer seçimi (`Civic.layout`, kasaba başına önbellekli): düz ızgara sokağına tam 13 m'de bakan, düz zeminli parseller; belediye meydana en yakın, diğerleri hedef halka mesafesine göre (sağlık .35, market .4, karakol .5, okul .55, itfaiye .65), aralarında en az bir parsel. Okul ve marketin yanındaki parsel bahçe/otopark olur (`Civic.yard`: basketbol sahası, yüksek tel örgü, düşmüş okul çantası; market için `Lots` otoparkı). Binalar sokakla hizalı bloklar (yarı genişlik 6,2, derinlik 4–4,5; test listesine hizalı plan olarak eklendi): okul (3 kat, krem-kiremit bantlar, giriş saçağı, OKUL tabelası, bayrak direği), sağlık ocağı (beyaz-mavi, ambulans saçağı, rampa, SAGLIK), karakol (lacivert bant, önde dikenli tel duvar, nöbet kulübesi, anten, POLIS), belediye (taş renkli, dört sütunlu giriş, saat, iki bayrak, BELEDIYE), itfaiye (tuğla, üç araç kapısı biri açık, hortum kulesi 12 m, ITFAIYE), market (cam cephe, tabela bandı, alışveriş arabaları; panikte devrik). Tabela fontuna U, P, B, D, Y, G, H eklendi. Kurallar: sokak eşyası (araç, çöp) yalnızca market ve sağlık ocağı önünde.
- Benzin istasyonları (`world/station.gd`): şehirlerarası yolların (segment `s[8]==0`) kasaba dışında radius+18/28/40 halkalarını kestiği yerler; önce kaçış yönündeki yol. Boyut 1 (nüfus ≥ 500) 1 köy tipi (tek ada, küçük saçak), boyut 2 bir, boyut 3 iki istasyon. Merkez yoldan 14 m yanda; zemin düz (±0,9 m), sudan uzak, ön yüz dışında başka yola ≥ 8 m. Türler: standart (%50), yıllardır kapalı paslı (%35, tahta perdeli cam, çok ot), yanmış (%15; kader yangınsa ilk istasyon; is, çökmüş saçak köşesi, yanmış araç). Saçak, pompa adaları, cam cepheli market, fiyat direği, AKARYAKIT tabelası. Beton saha ve otlar obje katmanında (`chunk.shadow`), bina bina gölgelendiricisinde. Merkezini içeren parça üretir (`chunk.stations()`); `chunk.forecourts` ile 13 m içindeki yol kenarı direkleri, ağaçlar ve dağınık objeler atlanır.
- Küçük ticaret: tabela çizimi `world/sign.gd`'ye taşındı (`Sign.board`, SIGNS, FONT; Avenue bunu çağırır, döngüsel preload olmasın diye). Her "shop" evinin tabelası var (BAKKAL ağırlıklı, FIRIN, BERBER, KAFE, ECZANE). Boyut ≥ 2 kasabalarda merkezin %60'ı içindeki apartman/handan %32'si zemin katını dükkâna verir (cam vitrin + tabela; merkez %35 içinde %15 BANKA). Seçim parsel karmasıyla, rng sırası değişmeden. Spec'te `label` alanı.
- Mezarlık (`world/cemetery.gd`): her kasabanın (boyut ≥ 1) kasaba dışında radius+34/48/64'te, yollardan ≥ 7 m, sudan uzak, eğim farkı < 3,5 m bir yerde 24×18 m mezarlığı; kapı kasabaya bakar. Taş duvar parçaları zemini izler (yıpranmayla eksik), açık paslı demir kapı, 6 sıra mezar taşı (bazıları eğik, devrik), ot, servi ağaçları (`Cemetery.cypress`). İstasyonlara ≥ 34 m. Test bölgesindeki 57 kasabanın hepsinde yer bulundu. `chunk.forecourts` artık (x, y, yarıçap) tutuyor; mezarlık 16 m.
- Sanayi sitesi (`world/estate.gd`): boyut ≥ 2 ve nüfus ≥ 5000 kasabalarda bir tane; kaçış yönünün tersindeki şehirlerarası yolda, kasaba kenarından 45–110 m dışarıda, yoldan 17 m yanda. İki `Avenue.build(...,"workshops")` bloğu (4 atölye) yola bakar; önde beton avlu: paslanmış hurda araçlar (bazıları gömülü), lastik yığınları, varil, yağ lekeleri, ot, SANAYI tabelası. Zemin 28×19 m, ±1,6 m eğime kadar; avlu 4×3 karo halinde her karo kendi zemin yüksekliğinde (yokuşta toprağın altında kalmasın), avludaki eşyalar karonun yüksekliğini alır. `chunk.forecourts`'a 20 m. Test bölgesindeki 17 uygun kasabanın 13'ünde yer bulundu.
- Eksik düzeltmeleri: istasyon sahası 3×3 karo, 2,2 m kalın, karolar zemini izliyor (eğimde havada kalmıyor), şerit çizgileri ve otlar karoyla birlikte; yol kenarı direkleri ve lambalar artık direk noktası sahadaysa dikilmiyor (`chunk.clear` → `on_forecourt(q)`), böylece teller istasyon/mezarlık/sanayi üstünden geçmiyor. `Decay.dress(...,cap)`: kamu binaları en çok 0,6 yıpranır (belediye/itfaiye sarmaşığa gömülmüyor). `Sign.board(...,size)` / `Avenue.signboard(...,size)`: kamu ve istasyon tabelaları 1,4 kat. Cumhuriyet meydanı anıtı 1,6 kat (katı yarıçap 1,95); Anadolu meydanı çınarı 13–15 m. Zengin villa/dağ evi/kulübenin (shape "", derinlik ≤ 4) arka bahçesinde havuz (`Props.pool`; terk edilince yeşil su ve yaprak), yoksul evlerin arkasında tahta kümes ve tel kafes (`Props.coop`); ikisi de çarpışmalı ve 6,49 parsel dairesi içinde (test: 6,374). Spec'te `yard` alanı ("pool"/"coop"). `Civic.make_layout` düzlük kontrolünde erken çıkış (ilk kasaba ısınması 37→31 ms).
- Saha zeminleri: `Station.apron(g,p,yaw,base,size,core,col,step)` zemini izleyen yükseklik alanı (1,5–1,75 m ızgara, yüzey zeminden 0,2 m yukarıda) ve çevresinde 1,6 m etek; içindeki `core` dikdörtgeni `base` yüksekliğinde düz kalır, dışarıya 2,5 m'de zemine iner (zemin yüksekse zemini izler). İstasyon: `base` saçak+dükkân alanındaki en yüksek nokta, bina oraya oturur; fiyat direği 8 m boyla aşağı uzar. Sanayi: düz çekirdek yok, avlu eşyaları yüzey yüksekliğini alır. Karo basamakları ve aradan çıkan çimen kalktı. Kümes büyüdü (1,6×1,3 m, açık tahta, renkli sac çatı, 1–3 tavuk), yosun katmanının dışında (finish 7) ki avluda seçilsin.
- Performans notu (`prof/perf.gd`, Karasu çevresi 49 parça): ortalama parça örnekleme 17,4 ms, mahalle 15,0, istasyon/mezarlık/sanayi 1,7, dağınık objeler 14,3 ms. Bölgeye ilk girişte bir parça ~80 ms istasyon/mezarlık/sanayi yeri arar (komşu kasabaların yol ağı dahil, kasaba başına bir kez, işçi iş parçacığında). Cihazda ölçülmedi.
- Testler: FAILURES=0.

### AŞAMA 3: yollar ve ulaşım (`world/roads.gd`, `chunk.build` içinde roadside'dan sonra, scatter'dan önce)
- Köprüler: şehirlerarası yollar göl ve denizde suyun altında kalıyordu, araç da `dist<-2,45` duvarına takılıyordu. `road_line` artık kıyıdan 4 m içindeki noktaları `L.BRIDGE_DECK` (1,9 m) yüksekliğe çıkarıyor; ardından eğim ileri-geri iki geçişle 0,22'ye sınırlanıyor (test "road grades stay drivable": en dik 0,22). `L.sample` suyun içinde zemini yol yüksekliğine çekmiyor (su köprü altında kalır, kıyıda dolgu yükselir); `L.y` aynı kaldı, araç köprü yüksekliğinde gider. `L.drive_dist(p)`: köprü şeridinde (`L.on_bridge`: yola < `BRIDGE_HALF` 4,3 m, dar sokak değil, kıyı < 4) en az 2 döner; `drive/handling.gd`, `walker.gd`, `cloud.gd` bunu kullanır (köprüde sıçrama/su yavaşlaması yok). `Roads.bridges`: 3 m'lik yay adımlarında tabla parçaları (toprak yolda ahşap, tahta çizgili; diğerlerinde beton, bordür), iki yanda dikme ve korkuluk, 1,5 m arayla çarpışma çemberleri (araç düşmez), her 12 m'de ayak (beton iki kolon + başlık, ahşapta dört kazık). Tabla ve korkuluklar yol başına (kenar kimliği) yay uzunluğuyla adımlanır; her parçanın köşeleri `Roads.along(segs,arc)` ile polilin üzerindeki ortak noktadan ve dönüşte açıortay normalinden (gönye) hesaplanır, `Roads.slab` dört köşeden kutu çizer; kıvrımlarda kama boşluğu kalmaz. Sığ bataklık birikintileri köprüsüz kaldı (araç oradan geçebiliyor). Walker testi artık `drive_dist` ile su arıyor.
- Yol boyası (`Roads.markings`, `chunk.flat` katmanı, kar ve yıpranma alır): yalnız asfalt (PAVING; boyut 3 kasaba sokakları ve büyük kasabaya 120 m'lik giriş yolları), dar sokak hariç. 8 m'de bir 3 m'lik kesik orta çizgi (kavşağa 10 m kala yok; yıpranmayla bazıları silinmiş), şehirlerarası asfaltta kenar çizgileri, kavşaklarda her kolda 8 m dışarıda 8 çubuklu yaya geçidi (yıpranmayla eksik çubuklar), 23 m'lik adımlarda rögar kapakları (bazıları kapaksız kara delik) ve bordür ızgaraları. Kavşaklar asfalt segment çiftlerinin kesişiminden (`Roads.crossings`). `Roads.decal`: yola yatık düz dörtgen, iki uçta `L.y`.
- Sönük trafik lambaları: her asfalt kavşağın iki karşı köşesinde (köşeden 7,6 m), iki kafa, sönük lambalar; yıpranmayla bazıları eğik. Devrilebilir direk (`kind:"pole"`, dayanım 0,7).
- Kasaba giriş tabelaları (`Roads.town_signs`): her şehirlerarası yolun kasaba yarıçapı+12 m'yi kestiği yerde, içeri gelenin sağında 5,6 m: mavi levhada kasaba adı (Türkçe harfler: Ç/Ş kuyruk, Ö/Ü nokta, Ğ çizgi, İ nokta; `Sign.MARKS`), altında "NÜFUS <sanal nüfus>"; arka yüzde kırmızı çizgiyle üstü çizili ad (çıkış). 14 m dışarıda yuvarlak 50 hız levhası. İkisi de devrilebilir direk; çevrelerine ağaç dikilmez (`chunk.forecourts`).
- `Sign.text(b,x,y,z,yazı,ölçek,renk)` ayrı; `Sign.board(...,size,col)` artık genişliği yazıya göre büyütüyor ve renk alabiliyor; FONT'a rakamlar, J, W, X, boşluk, nokta, tire eklendi.
- Performans: yol eşyaları parça başına ~1,5 ms (Karasu çevresi 49 parça ortalaması).
- Yön levhaları (`Roads.direction_sign`): şehirlerarası yolun kasaba yarıçapı+50 m'yi kestiği yerde, kasabadan çıkanın sağında: mavi levhada yolun öbür ucundaki kasabanın adı ve kalan yol (km, virgüllü tek ondalık; `Roads.edge_length` kenar polilininden, önbellekli), üstte beyaz "D-xxx" devlet yolu plakası (kenar kimliğinden). Öbür uç kavşak düğümüyse (boyut 0) levha yok.
- Otobüs durakları (`Roads.bus_stop`, plan "stop", house gölgelendiricisi): yarıçap+36 m'de, kasabaya gelenin sağında yoldan 7,4 m; beton zemin, boyut ≥ 2'de çelik durak (`Street.shelter`), köylerde (boyut 1) üç duvarlı badanalı beton durak, köy adı ön saçak levhasında (içeriye boyanınca üstten bakan kamerada çatı kapatıyordu); yıpranma en çok 0,6; kenarda DURAK levhası (0,45 ölçek) kısa direğin üstünde kelepçeyle, direk levhanın arkasında kalır. Çarpışmalı; 5 m çevresine ağaç yok.
- Tabela ve durak yerleri `Roads.sites(segment)` ile yalnız segmentten hesaplanır (saf fonksiyon); `Roads.town_signs` bunları kurar. Elektrik direği (42 m) dikilmeden önce `Roads.wire_blocked` iki komşu açıklığın (±42 m) bir tabelaya 3,5 m'den (durakta 4,5 m) yakın geçip geçmediğine bakar; geçiyorsa direk atlanır, böylece hangi parçadan gelirse gelsin tel tabela ve durak üstünden geçmez. `town_signs` `roadside`'dan önce çalışır.
- Sign FONT'a virgül eklendi; DURAK tabela rengi.
- Levha arkaları: yön levhasında galvaniz takviye çubukları ve kelepçeler, hız levhasında gri arka disk ve bağlantı lamı, giriş levhasında orta dikme.
- Kalan (aşama 3, isteğe bağlı): köprü çevresinde suya düşmüş korkuluk gibi hikâye detayları.

4. aşama tamamlandı. Güncel iş sırası dosyanın başında.

## Derleme ve dağıtım

- Godot 4.8 ile önce `godot --headless --import`, ardından `timeout 120 godot --headless --script res://tests/check.gd` çalıştır. Çıktıda betik hatası olmadığını ve `FAILURES=0` sonucunu kontrol et. Hızlı olsun diye iki yarısı aynı anda çalıştırılabilir: `PART=world` ve `PART=game`. Yeni klasör eklersen `ci/export-ios.sh` kopyalama listesini güncelle.
- Build 16 gönderildi. TestFlight’ta son numara hâlâ 16 ise yeni aday **Build 17**. Göndermeden önce kullanılmamış numarayı doğrula. Onay verilirse GitHub Actions → iOS TestFlight → Run workflow üzerinden güncel dalı ve `macos-26` seç. `revoke_certificate_expiring` alanı boş kalacak. Mevcut sertifikaları silmek için ayrı açık onay gerekir.
- Build 14 bu daldan başarıyla gönderildi. Başka bir daldan imzalama dosyası almaya gerek yok. Geçici sertifika ve anahtar zincirini otomatik temizleyen adımları koru. Apple anahtarlarını veya oturum bilgilerini depoya yazma.
- GitHub’ın yeşil sonucuna ek olarak `Add the build to the internal group` günlüğünde ilgili derleme için `RESULT ok`, `IN_BETA_TESTING` ve doğru dahili grup adını doğrula. `not_ready` durumunda aynı numarayı tekrar yüklemeden önce Apple’ın işleme durumunu kontrol et.

### Projeyi koruma
- `LICENSE` (tüm hakları saklıdır) main'de. Depo hâlâ herkese açık; gizliye almak yalnız oyuncunun GitHub ayarlarından yapılır ve karar onundur. Gizli depoda Mac dakikaları kotadan düşer, build'leri biriktir.
- `ci/seal.py`: uygulamanın içindeki bütün oyun dosyaları ve dosya listesi AES-256 ile şifrelenir. Anahtar her derlemede rastgele üretilir, hiçbir yere yazılmaz ve depo sırlarına da gerek yoktur. Resmî iOS kütüphanesinde anahtar ayrı bir nesne dosyasındadır; aynı adlı tanım uygulamanın `dummy.cpp` dosyasına yazılınca bağlayıcı önce onu bulur, motor derlenmez. Godot sürümü değişirse bunu yeniden denetle.
- Arşivden sonra `seal.py check` anahtarın uygulamada olduğunu, paketi açtığını ve bütün dosyaların şifreli olduğunu kanıtlar; `KIYI_SEALED` yazmazsa yükleme durur. Linux'ta iOS dışa aktarımı, gerçek kütüphaneyle bağlama ve şifreli paketten açılış denendi; Mac derlemesinde ve telefonda **henüz denenmedi**.
- Kesin koruma değildir: uygulama anahtarı içinde taşımak zorunda.
- App Store'dan önce: Godot'un şablonu `ITSAppUsesNonExemptEncryption` değerini `false` yazar. Apple'ın tablosu, işletim sisteminden gelmeyen standart algoritmalar için Fransa'da satışta Fransız şifreleme beyanı ister. Yayından önce oyuncuyla netleştir. Godot'un MIT lisans metni de oyunun içinde bir yerde görünmeli.

### İmzalama geçmişi
- Apple'ın imzası takım adındaki "ö", "ç" yüzünden geçersiz oluyordu: tasarlanan gereksinim (designated requirement) adı ayrıştırılmış Unicode ile yazıyor, sertifikadaki adla eşleşmiyor. Apple hatası, FB24633162.
- Çözüm: `ci/resign_upload.sh` ve `ci/temp_signing.py`. Her derlemede API ile geçici dağıtım sertifikası ve App Store profili oluşturulur, uygulama adı sertifikadaki baytlarla yazılmış açık bir gereksinimle imzalanır, `altool` ile yüklenir. "Remove the temporary certificate and keychain" adımı ikisini de her durumda siler.
