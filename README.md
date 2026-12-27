# The Silence: The Last Broadcast

Godot 4.8 Standard ile çalışan, çevrimdışı ve tek oyunculu bir açık dünya hayatta kalma oyunu. Eski adı Kıyı Drift'ti; uygulama kimliği, kayıt dosyaları ve iş akışlarının adları o yüzden hâlâ öyledir. Hikâyenin tamamı `STORY_BIBLE.md` içindedir (sonları da anlatır). Hikâye metinleri koddan ayrı durur: `life/tale.gd` okur, Türkçesi `life/tale_tr.gd` içindedir. Oyunun dili Türkçe, kişi ve yer adları yabancıdır. Projeyi içe aktarıp F5 ile başlat.

Dünya sınırsızdır ve tamamı üretilir. Elle çizilmiş bir harita yoktur. Aynı tohum (`L.SEED`) her açılışta aynı dünyayı verir. Kıyılar, göller, ovalar, tarlalar, bozkır, ormanlar, bataklıklar, dağlar ve karlı yaylalar birbirine geçer. Mezralar, köyler ve kasabalar seyrektir, şehirler nadirdir ama yaklaşık 2 km genişliğindedir; hepsi toprak, çakıl ve parke yollarla bağlanır. Sağ üstte bulunduğun yerin adı yazar, örneğin "ASHFORD" ya da "HOLLOWAY MARSHES".

İlk açılışta kısa bir sinematik oynar (dokununca geçilir). Menüde **Devam et** (kayıt varsa), **Yeni oyun**, **Serbest mod**, **Ayarlar** ve **Jenerik** var; arkasında oyunun kendi dünyasından canlı bir manzara durur. Yeni oyun, yedi yıl sonra fırtınalı bir gecede boş bir evde başlar: soba sönmek üzeredir ve eski radyo ilk yayını çalar. Kontrol hep sendedir, hiçbir görev zorunlu değildir; duyduğun yayınlar mola ekranındaki **KAYITLAR** sayfasında durur. Karakter ekranındaki ZORLUK bölümünden eski usul, ormanda başlamayı da seçebilirsin. Hikâyesiz modlar **Serbest mod** sayfasındadır: Yaratıcı mod, Serbest sürüş, Karda sürüş. Yaratıcı mod ayrı kayıtlı bir deneme dünyasıdır: üstteki değnek düğmesi bütün eşyaları, araçları, canlıları, yapıları, havayı ve kuralları açar. Hayatta kalma modunda araban yoktur; soğuk, ıslaklık, açlık, susuzluk, yorgunluk, yaralar ve hastalıklar gerçek saatlerle ilerler (aşağıya bak).

Serbest sürüş ve karda sürüş aynı canlı dünyada, çalışan bir arabada başlar; değnek düğmesi orada da vardır, kayıt tutulmaz. Araba neredeyse durduğunda sağ üstte **İN** düğmesi çıkar, arabadan inip her yerde yürüyebilirsin. Arabanın yanında **BİN** düğmesi çıkar. Duraklatma menüsündeki **Araca dön** seni doğrudan arabaya bindirir. **Aracı toparla** arabayı onarır, uzaktaysa yanına getirir.

Hikâye modu ve Dereköy çatışması kaldırıldı, çünkü elle çizilmiş haritaya bağlıydılar. Eski hâli git geçmişinde `b22cfa8` commit'inde duruyor.

Bir tam gün 60 dakika, bir mevsim 8 gündür. Yazın hiçbir yerde kar olmaz, kışın her yere yağar ve dağda daha çok birikir. Kış geceleri uzun, yaz geceleri kısadır; gece zifiri karanlıktır, yalnız farlar ve el feneri aydınlatır. Şiddetli fırtınadan önce hava sararır ve rüzgâr hamleleri başlar; fırtına görüşü kapatır, arabayı ve yayayı iter, ağaç ve direk devirir. Duraklatma ekranındaki **+6 saat**, **Mevsim** ve **Fırtına** düğmeleri zamanı ileri alır. Evlerde darbe noktasına yakın yüzey parçaları kırılır. Direkler ve fidanlar çarpışma yönüne göre devrilir, odun yığınları dağılır.

Solda yuvarlak bir harita durur; dokununca bütün ekranı kaplar ve oyun bekler. Gezdiğin yerler görünür, gerisi sis altındadır. Haritaya dokunarak işaret koyabilirsin. `drive/atlas.gd` neyin görüldüğünü tutar ve paftaları tohumdan çizer, `drive/chart.gd` gösterir. Her karakterin ve serbest sürüşün haritası ayrıdır.

## Hayatta kalma

- Karakter kendi tarihinde, kendi kaydıyla yaşar (`user://life.save`); serbest sürüşün tarihine ve ağaçlarına karışmaz. Oyun dakikada bir, uyanınca, arka plana geçince ve çıkarken kaydeder. Ölünce karakter gitmez: ertesi sabah halsiz ama becerileri ve kıyafetiyle kendi yatağında, barınağında ya da düştüğü yerin yakınında uyanır; çantası düştüğü yerde kalır ve yönü ekranda yazar. Menüdeki **YENİ** ile baştan biri başlatılabilir.
- `life/body.gd` bedeni hesaplar: iç sıcaklık, üşüme ve terleme, giysi ıslaklığı, su, kalori, uykusuzluk, nefes, yaralar, soğuk algınlığı, zatürre, zehirlenme ve yara iltihabı. Her derdin nedeni ve çaresi VÜCUT panelinde yazar.
- Karakter eşyasız başlar. `life/works.gd` uzun el işlerini yürütür: çakmaktaşından bıçak ve balta yontma, ottan ip, ateş çubuğu, meşale, ağaç kesme ve doğrama, dal kırma, eğreti barınak. İş oyun saatiyle ölçülür (20 cm'lik gövde taş baltayla yarım saatten uzun sürer), sürerken zaman hızlanır; yarım kalan kesik gövdede durur. Kesilen ağacın kütüğü kalır, on gün sonra yerinde fidan çıkar, otuz dört günde büyür.
- **ÇÖMEL** düğmesiyle sessizce yürünür; farkında olmayan zombiye arkadan tek vuruş yeter. Bulunan evlerin pencerelerinden girilir, kapı ve pencerelere tahta çakılır, perde çekilir (`life/indoors.gd`, `life/fittings.gd`).
- `life/person.gd` kişiyi tutar: meslek, özellikler, görünüş, zorluk; `life/maker.gd` seçim ekranını, `life/lesson.gd` ilk adımları çizer.
- `life/folk.gd` başka insanları tutar: kamplar, takas, yardım, haydutlar; `life/talk.gd` konuşma ve takas ekranını çizer.
- `drive/doorway.gd` araca binip inmeyi, `life/grip.gd`, `life/leaves.gd` ve `life/leaf.gd` kapıları yürütür: eli kolda, kanat araya girende durur, çarpılan kapı duyulur.
- `life/limp.gd` arabanın çarptığı bedeni, `life/stains.gd` yerdeki kanı, `drive/grime.gd` araçtaki çamuru, tozu ve kanı tutar. Kan ana menünün ayarlarından azaltılır ya da kapatılır.
- `life/parts.gd` bedenin on bir bölgesini tutar: isabet o anki duruşta neresi varsa oraya sayılır. Vuruş düğmesinin yanındaki figür nişanı gövde, baş, kollar ve bacaklar arasında değiştirir. Bacağından vurulan zombi topallar ya da sürünür, kolu kırılan zor tutar; uzuv kaybı yalnız zombilerdedir.
- `drive/makes.gd` araç türlerinin sayılarını tutar (araba, kamyonet, minibüs), `life/tow.gd` halatla araç çekmeyi yürütür.
- `life/blaze.gd` yayılan yangını, `life/events.gd` helikopteri, sandıkları ve büyük sürüyü yürütür.
- `life/surge.gd` bazı gecelerde bir kasabaya birkaç saniyeliğine geri gelen elektriği yürütür; ışığını `world/glimmer.gd` toplar.
- `life/once.gd` "Sessizlikten Önce" modudur: salgının ilk günleri, kendi kaydıyla. Günler `life/once_days.gd`, kalabalık `life/citizens.gd`, trafik `life/traffic.gd`, bozulmamış kasaba `world/era.gd`. Seçimlerin ana oyundaki izlerini `life/echo.gd` tutar.
- `life/lasso.gd` kementtir: ipin hareketi, kimin kimi çektiği, ağaca ya da arabaya bağlama. İlmek hayvanın boynunu, zombinin ayak bileğini takip eder.
- `life/mind.gd` ruh hâlini tutar: panik, stres, can sıkıntısı, mutsuzluk; nedenleri ve çareleri VÜCUT panelinde yazar.
- `life/shelter.gd` barınağı kurar: çatısı kapandıkça yağmur ve rüzgâr kesilir, önündeki ateşin ısısını geri yansıtır, zamanla ve fırtınada seyrelir.
- `life/cards.gd` YAP ve ÇANTA ekranlarıdır: sayfalar, liste ve seçilenin kartı. Bazı tarifler çalışma masası ister; masa başında yakındaki sandık ve yığınlar da sayılır. Yapıların küçük resimleri `art/builds.png` içindedir, `tests/icons.gd` onları oyunun modellerinden çizer.
- `life/recipes.gd` bütün tarifleri, `life/stations.gd` kendi başına süren işleri (sepi teknesi, kömür çukuru, çömlek fırını) ve demirci ocağını tutar. `life/salvage.gd` mobilyadan ne çıkacağını yazar. Giysi yırtılır ve yamanır, demir aletler bilenir; şifalı otlardan lapa, çay ve yağ yapılır.
- `life/builds.gd` inşaatı yürütür: çit, örme ve kütük duvar, kapı, çatı, taş ocak, sedir, taş duvar, kazık sur ve gözcü kulesi. Her yapı adım adım yükselir; malzeme çantadan ve yakındaki yığınlardan harcanır. Duvarla ve çatıyla kapanan yer ev olur: yağmur ve rüzgâr girmez, ocağın ısısını tutar. Yapılar zamanla ve fırtınada yıpranır, bakımsız kalan çöker.
- `life/cars.gd` ve `drive/mechanic.gd` arabaları yürütür. Çoğu hurdadır ve parça verir; çok azı onarılabilir. Akü, kayış, yağ, su, yakıt, dört lastik ve farlar **KAPUT** panelinden tek tek sökülür ve takılır, her biri ayrı eskir. Soğukta marş zor basar, açık unutulan far aküyü bitirir.
- `life/wild.gd` ve `life/beasts.gd` geyik, tavşan, yaban domuzu, kurt, keklik ve ördek sürülerini tohumdan üretir. Hayvan görür, duyar ve rüzgârla gelen kokuyu alır; ürkünce kaçar, yaralanınca kan izi bırakır. Domuz yakınına girene saldırır, kurtlar gece cesaretlenir, ateşten çekinir. İzleri yerde görünür ve **İZE BAK** ile okunur. Bedenleri `life/pelts.gd`, hareketleri `life/limbs.gd` içindedir; hazır hareketler `life/gaits.res` dosyasında durur (hepsi kendi kodumuz, düşüşler oyunun fizik motorunda üretildi).
- `life/undead.gd` zombileri tohumdan dağıtır: şehir merkezinde kalabalık, köyde birkaç, ormanda yok denecek kadar az. Sese ve ışığa gelirler, evlerin içinde de bulunurlar; kapıyı, çiti ve suru vura vura kırarlar. `life/fight.gd` yakın dövüşü ve ateşli silahları yürütür: **VUR**, **İT**, yerdekine **EZ**. Vuruş nefes harcar ve aleti yıpratır, silah sesi yüzlerce metreden sürü çeker, kalın giysi ısırığın bir kısmını tutar. Vuruşların kendisi `life/bout.gd` içindedir: her silahın hazırlığı, teması ve toparlanması; el boşken yumruk ve tekme (**YUMRUK**).
- `life/skills.gd` becerileri tutar: on dal, her biri on basamak. İş yaptıkça ve kitap okudukça ilerler, işi hızlandırır, yeni tarif ve yapıların kilidini açar; ölünce kaybolmaz.
- `life/farm.gd` tarlayı yürütür: sekiz ürün, ekim mevsimi, sulama, gübre, ot, don. Çiti olmayan tarlayı hayvanlar yer. Buğday un olur, un bazlama; tencerede yemek pişer.
- `life/stock.gd` kümes hayvanı ve koyunu yürütür: köy yakınındaki başıboş hayvanlar yakalanır, çitli yerde beslenir; yumurta, süt, yün ve gübre verirler.
- `life/power.gd` elektriği yürütür: jeneratör benzin yakar, 16 metre içindeki lambayı, buzdolabını ve sobayı besler, akü ve telsiz doldurur. Sesi zombi çeker, kapalı yerde egzozu öldürür.
- `life/story.gd` telsizi ve hikâyeyi yürütür: üç günlük hava raporu, akşamları bir ses, tepedeki verici ve kıyıya inen bir deniz uçağı. Uçağa binmek de kalmak da mümkündür.
- `life/saga.gd` ve `life/dial.gd` radyo kadranını yürütür: istasyonlar yere, havaya, saate ve telsize göre duyulur; önemli yayınlar saklanıp yeniden okunur.
- `life/feats.gd` 50 başarımı ve kaydını, `life/deeds.gd` hepsinin koşullarını tutar; `drive/plaque.gd` bildirimi, `drive/honours.gd` sayfayı çizer. İleride Steam aynı kimliklerle bağlanabilir.
- `life/hush.gd` ne kadar uzaktan duyulduğunu hesaplar: gök gürültüsü, yağmur ve rüzgâr sesi örter, durgun gece uzağa taşır.
- `world/kin.gd` ve `life/lastday.gd` evlerde kimin yaşadığını, son günlerini ve sakladıklarını anlatır.
- `life/onair.gd` onarılan rölede oyuncunun kendi akşam yayınını ve gelen cevapları yürütür.
- `world/chronicle.gd`, `world/entrance.gd` ve `life/papers.gd` kasabaların başına geleni levhalarla, sahnelerle ve kâğıtlarla anlatır. Hikâyeyi izlemek isteğe bağlıdır.
- `life/fate.gd`, `life/ends_tr.gd` ve `drive/closing.gd` üç sonu, kapanış filmlerini ve dünyadaki izlerini yürütür.
- `life/depths.gd`, `world/eden_rooms.gd` ve `life/eden_tr.gd` PROJE EDEN'i, kapısını, katlarını ve insanlarını kurar.
- `life/creed.gd` nadir toplulukların geçmişini, kuralını, eksiklerini ve dışarıya bakışını belirler.
- `life/hunt.gd` yay, mızrak ve tuzağı yürütür. Silahı ele almak için sağ üstteki **YAY** ya da **MIZRAK** düğmesine dokun; büyük düğmeye basılı tutup çekerek nişan al, bırakınca atılır. Vurulan hayvan yüzülür: et, yağ, kemik, deri.
- `life/angling.gd` balığı yürütür: 11 tür suya, mevsime ve saate göre vurur. Şamandıra batınca düğmeye bas, misina gerilince bırak. Suya girilebilir; derinde yüzülür, soğuk su ve yük yorar, kibrit ile kâğıt ıslanır.
- `life/larder.gd` yiyeceğin bozulmasını hesaplar: sıcak hızlandırır, don durdurur. Et ve balık közlenir, tuzlanır ya da kurutma sehpasında kurutulur.
- `life/forage.gd` yerdeki dalları, taşları, çakmaktaşını, kuru otu, böğürtleni, kuşburnuyu, mantarı, fındığı ve su gözlerini tohumdan üretir; meyveler mevsimine göre çıkar, toplanan bir süre sonra yeniden biter. `life/loot.gd` evlerin, dükkânların, arabaların ve çöplerin içini belirler.
- `life/fires.gd` ateşi yakar: odun yer, yağmurda söner, yakınını ısıtır ve kurutur, gece ağaçların gölgesini yere düşürür.
- `life/figure.gd` ve `life/motion.gd` 17 eklemli insan modelini ve hareketlerini kurar: yürüme, koşma, nefes nefese kalma, titreme, topallama, oturma, yatma, düşme. Kıyafet modelde görünür. Beş vücut yapısı, boşta duruşlar ve `life/ink.gdshader` ile bir piksellik dış çizgi vardır. `life/corpse.gd` zombilerin eski bedenini tutar.

## Dünya nasıl üretilir

- `world/land.gd` bütün sorguları yapar. Her şey noktanın konumundan hesaplanır, bu yüzden dünyanın kenarı yoktur.
- `world/ranks.gd` yolların neye yaradığını planlar: kasabalar arası ana yol, dar köy asfaltı, çakıl, toprak. `world/road.gdshaderinc` onları boyar. `world/ledger.gd` bulunan yolları dünya başına cihaza yazar.
  - Kıta, göl, tepe, dağ ve sırt, sıcaklık ve nem için ayrı gürültü katmanları vardır. Deniz ve göller kıta ve göl katmanlarından çıkar. Dağlar yükseklik ve "chill" (soğukluk) değeriyle kar tutar.
  - Nem ormanı, tarlayı ve bozkırı belirler. Alçak ve nemli yerlerde bataklık havuzları ve çamur oluşur.
  - Her 1,1 km'lik hücrede kuru ve düz bir yer bulunursa bir düğüm olur: kavşak, mezra, köy, kasaba ya da nadiren şehir. Komşu düğümler kıvrımlı yollarla bağlanır. Derin yarma gerektiren yollar atlanır. Kasabaların içinde kısa sokaklar vardır.
- `world/cityplan.gd` şehrin sokaklarını, `world/city.gd` bloklarını kurar: ortada bitişik apartmanlar, dışarı doğru ayrık bloklar, toplu konut, sanayi ve bahçeli evler.
- `world/building.gd` binanın dışını, `world/plans.gd` odalarını ve eşyasını, `world/rooms.gd` iç görünüşünü aynı tariften üretir. Hayatta kalma modunda `life/indoors.gd` ile içeri girilir, kat kat gezilir, dolaplar aranır, yatakta uyunur. `life/sight.gd` içeride ne görüldüğünü hesaplar: görülmemiş oda karanlık, bilinen oda loş kalır, yalnız içinde durulan odanın ön duvarı alçalır.
- `world/chunk.gd` 64 m'lik parçaları iş parçacıklarında üretir: zemin ağı, ağaçlar, kayalar, sazlar, saman balyaları, yol kenarındaki evler, direkler, fenerler ve odun yığınları. `world/world.gd` arabanın çevresindeki 150 m'yi yükler, 215 m'den uzaktakileri siler.
- Zemin rengi `world/coast.gdshader` içinde, köşe verilerinden okunan su mesafesi, yol mesafesi, yol türü, soğukluk, orman, bataklık, tarla ve kuruluk değerleriyle çizilir.

Oyun her zaman piksel görünümdedir, kapatılamaz. Sahne 80 renklik sabit bir paletle, yere sabitlenmiş hafif bir titreşim deseniyle çizilir. Palet, oyunun bölge, gün saati ve mevsim görüntülerinden OKLab uzayında kümelenerek çıkarıldı ve `art/palette_lut.png` içinde 32×32×32 arama tablosu olarak durur. Kamera piksel ızgarasına oturtulur; kalan kesir filtrede kaydırılır, böylece duran nesneler kayarken titremez. Güneş ışığı sıcak, gölge dolgusu serindir; görüşün uzak kenarı hafif pusa karışır. Ekran düğmeleri tam çözünürlükte kalır.

## Karda sürüş

**Karda sürüş** seni en yakın karlı yola götürür. Yolun sıkışmış karında hızlanmak açıklıktaki derin kara göre daha kolaydır. Gaz verirken dönüşe gir, kısa süre el frenine dokun ve arka aks kayarken ters yöne kısa bir düzeltme yap.

Ön ve arka aksın yanal kayması, gazla patinaj, fren yükü ve zemin tutuşu ayrı hesaplanır. Kum, toprak, çakıl, parke, çim ve çamur zeminleri farklı tutuş, yuvarlanma direnci ve çekiş verir. Beş vitesli otomatik şanzıman binek araç gibi uzun viteslidir: sert hızlanmada yaklaşık 5200 devirde, sabit seyirde 3300 devirde vites büyütür; düz yolda son hızda motor 4000 devir civarındadır. Virajda ve kayarken vites tutulur. Panelde vites ve devir çubuğu görünür. Tepe sırtlarında hızlı giden araba kısa süre havalanır; havadayken tutuş, iz ve toz kesilir, inişte süspansiyon çöker. Çarpışmada gövde, köşeleri hafif yuvarlatılmış bir dikdörtgendir; köşeden sürtünme arabayı döndürür. Dijital kontroller için dönüş desteği bulunur. Kar sıkışması 12,5 cm aralıklı hücrelere işlenir. Derinlik, teker direncini, süspansiyonu ve savrulan kar miktarını etkiler. Oluklar zeminde gölgelendirmeyle çizilir. Yakındaki 9 alan ekrana aktarılır, son 40 alan bellekte kalır. Yeniden başlatma veya ana menüye dönüş izleri temizler.

## Saha kayıtları

Aşağıdaki Freesound kayıtları [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) ile paylaşılmıştır. Dağıtılan Ogg Vorbis dosyaları yüksek kaliteli önizlemelerden dönüştürüldü. Rüzgâr kaydının ses düzeyi ve döngü uçları düzenlendi.

- [Rmutt – oceanwaves-1.wav](https://freesound.org/people/Rmutt/sounds/145213/)
- [Lydmakeren – Seagulls_short.wav](https://freesound.org/people/Lydmakeren/sounds/510917/)
- [se2001 – ES Seagulls from Window 01.wav](https://freesound.org/people/se2001/sounds/510204/)
- [modusmogulus – Wooden Structure Breaking](https://freesound.org/people/modusmogulus/sounds/794523/)

### Motor, lastik ve gece kayıtları

Aşağıdaki Freesound kayıtları [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) ile paylaşılmıştır. Yüksek kaliteli önizlemelerden kesitler alındı, döngü uçları çapraz geçişle birleştirildi, ses düzeyleri eşitlendi ve Ogg Vorbis olarak paketlendi. Motor sesi sakin bir binek araç sesidir: uzun bir rölanti döngüsü ve uzun bir sürüş döngüsü devre göre yumuşak perdelenip karıştırılır, gaz açıldıkça alçak geçiren süzgeç açılır.

- [AndrewAlexander – car_idle_loop.wav](https://freesound.org/people/AndrewAlexander/sounds/369053/) rölanti döngüsü (`engine_idle`)
- [Dmitry_mansurev64 – Sedan engine loop](https://freesound.org/people/Dmitry_mansurev64/sounds/748027/) sürüş döngüsü (`engine_drive`)
- [OBXJohn – Tires on Gravel Road 2](https://freesound.org/people/OBXJohn/sounds/251662/) zemine göre perdelenen lastik yuvarlanması (`tyre_gravel`)
- [audible-edge – Chrysler LHS tire squeal 04](https://freesound.org/people/audible-edge/sounds/71739/) parkede kayma ciyaklaması (`tyre_squeal`)
- [snakebarney – Car Start](https://freesound.org/people/snakebarney/sounds/138099/) marş (`starter`)
- [Therancher01 – Crown Victoria Startup and idle](https://freesound.org/people/Therancher01/sounds/610774/) kamyonet rölantisi (`pickup_idle`)
- [deleted_user_1995570 – Jeep-CJ5-1965-final](https://freesound.org/people/deleted_user_1995570/sounds/234902/) kamyonet sürüş döngüsü (`pickup_drive`)
- [C-V – Diesel idle 1](https://freesound.org/people/C-V/sounds/565598/) minibüs rölantisi (`van_idle`)
- [Evilmikie – vw diesel engine](https://freesound.org/people/Evilmikie/sounds/448217/) minibüs sürüş döngüsü (`van_drive`)
- [craigsmith – Car gear shift lever](https://freesound.org/people/craigsmith/sounds/675264/) vites (`gear0`–`gear2`)
- [MPierluissi – VEHCar_NISSAN SENTRA-TURNING SIGNAL](https://freesound.org/people/MPierluissi/sounds/446322/) sinyal rölesi ve kolu (`relay_tick`, `relay_tock`, `stalk`)
- [craigsmith – Car with Squeaky Brakes](https://freesound.org/people/craigsmith/sounds/481702/) fren gıcırtısı (`brake_squeak`)
- [greatsoundstube – handbrake on](https://freesound.org/people/greatsoundstube/sounds/629323/) el freni (`handbrake`)
- [soundman9826 – car stop muffler 2](https://freesound.org/people/soundman9826/sounds/410142/) kontak kapanması (`engine_off`)
- [sengjinn – AMBIENCE NIGHT FIELD CRICKET 01](https://freesound.org/people/sengjinn/sounds/175020/) gece cırcır böcekleri (`night_crickets`)

### Elektrik kayıtları

Aşağıdaki Freesound kayıtları [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) ile paylaşılmıştır. Yüksek kaliteli önizlemelerden kesildi, süzüldü ve ses düzeyleri eşitlendi.

- [chungus43A – 50Hz electrical mains hum](https://freesound.org/people/chungus43A/sounds/733736/) ve [ThabzMalik – Fluorescent lights turning on and off](https://freesound.org/people/ThabzMalik/sounds/767055/) şebeke uğultusu (`mains_hum`)
- [Qvantor – Fluorescent Light Flicker On](https://freesound.org/people/Qvantor/sounds/881763/) lambaların yanması (`mains_on`)
- [Qvantor – Big Switch Off with Hum](https://freesound.org/people/Qvantor/sounds/886834/) elektriğin gitmesi (`mains_off`)
- [kyles – switch breaker flip on off click close various](https://freesound.org/people/kyles/sounds/637863/) şalter (`breaker0`, `breaker1`)

### "Sessizlikten Önce" kayıtları

Aşağıdaki Freesound kayıtları [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) ile paylaşılmıştır. Yüksek kaliteli önizlemelerden kesildi, süzüldü ve ses düzeyleri eşitlendi.

- [tferrino – Crowd / Chatter / 30 people / Exterior / Restaurant Terrace](https://freesound.org/people/tferrino/sounds/640630/) (`once_crowd`)
- [Tom_Kaszuba – Light traffic passing by.](https://freesound.org/people/Tom_Kaszuba/sounds/669415/) (`once_traffic`)
- [brunoboselli – Distant Ambulance Siren](https://freesound.org/people/brunoboselli/sounds/469363/) (`once_siren`)
- [bikesnbassboi – Bus Engine Idling](https://freesound.org/people/bikesnbassboi/sounds/540398/) (`once_bus`)
- [Beetlemuse – Telephone Busy Signal](https://freesound.org/people/Beetlemuse/sounds/620218/) (`once_line`)
- [IENBA – Crowd in panic](https://freesound.org/people/IENBA/sounds/491405/) (`once_panic`)

### Kement kayıtları

Aşağıdaki Freesound kayıtları [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) ile paylaşılmıştır. Yüksek kaliteli önizlemelerden kesildi, süzüldü ve ses düzeyleri eşitlendi (`deney/b5_kement/sesler.py`).

- [Vrymaa – Lasso - Rope](https://freesound.org/people/Vrymaa/sounds/794213/) ipin dönüşü (`rope_turn0`–`3`) ve fırlatma (`rope_throw`)
- [ValentinPetiteau – Rope - leash - slide - tie - swoosh - movement - handle](https://freesound.org/people/ValentinPetiteau/sounds/624488/) fırlatma, yakalama, yere düşme, çekme (`rope_haul0`–`2`), sürünme (`rope_drag`), düğüm (`rope_knot`)
- [Vrymaa – Rope - Quick snatch](https://freesound.org/people/Vrymaa/sounds/802697/) ilmeğin sıkışması (`rope_catch`) ve düğüm
- [MWsfx – Rope Pulling:Handling](https://freesound.org/people/MWsfx/sounds/574153/) yere düşme (`rope_land`)
- [6polnic – hamp rope creaks](https://freesound.org/people/6polnic/sounds/231438/) gerilen ip (`rope_creak0`–`3`)

### Kapı kayıtları

[Kenney](https://kenney.nl) kayıtları, [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/): [RPG Audio](https://kenney.nl/assets/rpg-audio) ve [Impact Sounds](https://kenney.nl/assets/impact-sounds). Kapı sesleri (`door_open0`, `1`, `door_handle`, `door_shut0`–`2`, `door_slam`, `door_rattle`, `door_groan`, `door_boom`, `door_slide`) bunlardan, araba kapısı (`car_open`, `car_shut`) `panel` ve `stalk` kayıtlarından kesildi (`deney/b5_kapi/sesler.py`).

### Ortam kayıtları

Aşağıdaki Freesound kayıtları [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) ile paylaşılmıştır. Yüksek kaliteli önizlemelerden kesitler alındı, dip gürültüsü azaltıldı, düzeyleri eşitlendi.

- [OllieUsher1970 – Babbling Brook 1 Batford Springs](https://freesound.org/people/OllieUsher1970/sounds/757969/) dere (`amb_brook`)
- [kvgarlic – Summer Wind Through Oak Leaves](https://freesound.org/people/kvgarlic/sounds/435206/) yaprak hışırtısı (`amb_leaves`)
- [robotjay – Small Waves Lapping on Lake Ontario](https://freesound.org/people/robotjay/sounds/518467/) göl kıyısı (`amb_lap`)
- [spiritvegetable – Frogs at night](https://freesound.org/people/spiritvegetable/sounds/391437/) kurbağalar (`amb_frogs`)
- [harryScary – cicadas](https://freesound.org/people/harryScary/sounds/268964/) ağustos böcekleri (`amb_cicadas`)
- [SamsterBirdies – Coniferous forest dawn chorus](https://freesound.org/people/SamsterBirdies/sounds/745273/) sabah korosu (`amb_dawn`)
- [kvgarlic – Wind howl mix Two](https://freesound.org/people/kvgarlic/sounds/846102/) uğultu (`amb_howl`)
- [gropkcor – Giant Covered Scaffold](https://freesound.org/people/gropkcor/sounds/392241/) gevşek saclar (`amb_scrap`)
- [richwise – Blackbird (isolated)](https://freesound.org/people/richwise/sounds/811988/) karatavuk (`call_blackbird0`–`2`)
- [Breviceps – Owl Hoot](https://freesound.org/people/Breviceps/sounds/465697/) baykuş (`call_owl`)
- [JKata – Courtship Drumming Of Woodpecker](https://freesound.org/people/JKata/sounds/620236/) ağaçkakan (`call_peck0`)
- [naturenotesuk – Great Spotted Woodpecker](https://freesound.org/people/naturenotesuk/sounds/428146/) ağaçkakan (`call_peck1`)
- [Mish7913 – Hooded Crow: Cawing](https://freesound.org/people/Mish7913/sounds/741366/) leş kargası (`call_crow0`, `1`)
- [IENBA – Distant Dogs](https://freesound.org/people/IENBA/sounds/820267/) uzak köpekler (`call_dog0`, `1`)
- [hoshisato – Nightingale Singing](https://freesound.org/people/hoshisato/sounds/853566/) bülbül (`call_nightingale0`, `1`)
- [Artemis_R_Swann – Cuckoo Call](https://freesound.org/people/Artemis_R_Swann/sounds/517480/) guguk (`call_cuckoo`)
- [straget – House sparrow](https://freesound.org/people/straget/sounds/404663/) serçe (`call_sparrow0`, `1`)
- [TRP – Red Tailed Hawk, isolated calls](https://freesound.org/people/TRP/sounds/616926/) şahin (`call_hawk0`, `1`)
- [JoMungus – Ducks quacking](https://freesound.org/people/JoMungus/sounds/717648/) ördek (`call_duck`)
- [naturenotesuk – Eurasian Magpie Calling](https://freesound.org/people/naturenotesuk/sounds/555096/) saksağan (`call_magpie0`, `1`)
- [Department64 – tree_creak_05](https://freesound.org/people/Department64/sounds/95263/) dal gıcırtısı (`call_creak0`, `1`)

### Hayatta kalma kayıtları

Aşağıdaki Freesound kayıtları [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) ile paylaşılmıştır. Yüksek kaliteli önizlemelerden kesitler alındı, düzeyleri eşitlendi ve Ogg Vorbis olarak paketlendi.

- [ahriik – fire ambience, flames, crackles, pops, burning](https://freesound.org/people/ahriik/sounds/508110/) kamp ateşi döngüsü (`fire_loop`)
- [qubodup – Strong Double Cough](https://freesound.org/people/qubodup/sounds/743360/) öksürük (`cough`)
- [Koolwhip – Gulping Water.](https://freesound.org/people/Koolwhip/sounds/328010/) içme (`gulp`)
- [miekyj – Lighting A Match OWI.wav](https://freesound.org/people/miekyj/sounds/326463/) kibrit (`match`)
- [Rookster – Apple Crunching](https://freesound.org/people/Rookster/sounds/723609/) yeme (`bite`)
- [DDT197 – Rustling foliage.WAV](https://freesound.org/people/DDT197/sounds/445788/) toplama ve arama (`rustle`)
- [JesterWhoo – Chopping a tree trunk with an Axe. OWI.wav](https://freesound.org/people/JesterWhoo/sounds/706978/) balta (`chop0`, `chop1`)
- [Kinoton – Big Tree Fall in Forest](https://freesound.org/people/Kinoton/sounds/494071/) devrilen ağaç (`tree_fall`)
- [kyles – branch break snap crunch nice.wav](https://freesound.org/people/kyles/sounds/452109/) kırılan dal (`snap`)
- [Za-Games – Flint Strike](https://freesound.org/people/Za-Games/sounds/539973/) taş yontma (`knap`)
- [dvandevorst – rubbed wood on wood.wav](https://freesound.org/people/dvandevorst/sounds/568914/) ateş çubuğu (`rub`)

- [Cloud-10 – Heartbeat 97 BPM](https://freesound.org/people/Cloud-10/sounds/688735/) kalp atışı (`heart`), CC0
- [treesound1951 – harmonica, organ, melody](https://freesound.org/people/treesound1951/sounds/786105/) mızıka (`harmonica`), CC0
- [NaturesTemper – Wolf howl](https://freesound.org/people/NaturesTemper/sounds/398430/) kurt uluması (`howl`)
- [sofial1224 – 32-Perro gruñido-consolidated-02.wav](https://freesound.org/people/sofial1224/sounds/446928/) hırlama (`growl`)
- [checholio – 40 Soltar Flecha.wav](https://freesound.org/people/checholio/sounds/443819/) bırakılan ok (`bow`)
- [EminYILDIRIM – Bow Impact](https://freesound.org/people/EminYILDIRIM/sounds/536066/) saplanan ok (`thud`)
- [qubodup – Small Water Splash](https://freesound.org/people/qubodup/sounds/737233/) suya düşme (`splash`)
- [swordofkings128 – water swimming 3](https://freesound.org/people/swordofkings128/sounds/398042/) yüzme (`swim`)
- [1bob – Fishing reel winding](https://freesound.org/people/1bob/sounds/831928/) misina sarma (`reel`)

- Zombi sesleri (`art/z_*`), hepsi CC0, kesilip seviyesi eşitlendi: [Darsycho](https://freesound.org/people/Darsycho/sounds/442123/) `deep_calm`, [Darsycho](https://freesound.org/people/Darsycho/sounds/442767/) `deep_see, deep_hunt`, [Xfrtrex](https://freesound.org/people/Xfrtrex/sounds/769200/) `rasp_calm, rasp_see, rasp_hunt`, [xSylviaMoonx](https://freesound.org/people/xSylviaMoonx/sounds/377337/) `dry_calm0`, [giddster](https://freesound.org/people/giddster/sounds/394941/) `dry_calm1, pant2`, [mrh4hn](https://freesound.org/people/mrh4hn/sounds/426637/) `dry_see0`, [tonsil5](https://freesound.org/people/tonsil5/sounds/555417/) `dry_see1, dry_hunt1`, [Vaporpup](https://freesound.org/people/Vaporpup/sounds/565792/) `dry_hunt0`, [indieground](https://freesound.org/people/indieground/sounds/235797/) `high_calm, high_see, high_hunt`, [Wakerone](https://freesound.org/people/Wakerone/sounds/435651/) `scream0`, [Hoxton_Freeman](https://freesound.org/people/Hoxton_Freeman/sounds/640217/) `scream1`, [haratman](https://freesound.org/people/haratman/sounds/437134/) `bite0-2, pain3, end1`, [lolamadeus](https://freesound.org/people/lolamadeus/sounds/181068/) `bite3`, [angelkunev](https://freesound.org/people/angelkunev/sounds/560590/) `bite4`, [angelkunev](https://freesound.org/people/angelkunev/sounds/560591/) `bite5`, [tonsil5](https://freesound.org/people/tonsil5/sounds/555426/) `pain0`, [rendensh](https://freesound.org/people/rendensh/sounds/115887/) `pain1`, [VHBC](https://freesound.org/people/VHBC/sounds/633193/) `pain2, end0`, [Devcatt](https://freesound.org/people/Devcatt/sounds/840351/) `end2`, [derjuli](https://freesound.org/people/derjuli/sounds/426229/) `pant0, pant1`, [mrh4hn](https://freesound.org/people/mrh4hn/sounds/426628/) `dry_calm2`, [kathol](https://freesound.org/people/kathol/sounds/58626/) `dry_calm3`
- [Gitanki – 172712](https://freesound.org/people/Gitanki/sounds/172712/) koyun (`bleat`)
- [Breviceps – 456803](https://freesound.org/people/Breviceps/sounds/456803/) tavuk (`cluck`)
- [BenjaminNelan – 435508](https://freesound.org/people/BenjaminNelan/sounds/435508/) horoz (`crow`)
- [KVV_Audio – MOTRComb_Diesel Generator 03](https://freesound.org/people/KVV_Audio/sounds/748274/) jeneratör (`generator`)
- [quantumriver – Radio tuning-static-interference](https://freesound.org/people/quantumriver/sounds/552160/) telsiz cızırtısı (`radio`)
- [Breviceps – Propeller plane](https://freesound.org/people/Breviceps/sounds/515293/) deniz uçağı (`plane`)
- [magnuswaker – GROSS IMPACT](https://freesound.org/people/magnuswaker/sounds/641040/) isabet eden darbe (`hack`)
- [LunaFarrowe – Heavy Wall Pounding](https://freesound.org/people/LunaFarrowe/sounds/448374/) kapıya ve sura vurma (`pound`)

### Darbe ve çatışma kayıtları

Aşağıdaki CC0 seslerin bölümleri seçildi, ses seviyeleri düzenlendi ve Ogg Vorbis olarak paketlendi. Araç sesi için darbe açısına, şiddetine ve malzemeye göre farklı kayıtlar çalınır. Cam kırılması onarıma kadar yalnızca bir defa tetiklenir.

- [monotraum – car door close.wav](https://freesound.org/people/monotraum/sounds/208695/) her darbedeki tok kaporta sesi (`panel`)
- [Helikopter kaydı, 71489](https://freesound.org/s/71489/), hesabı silinmiş bir kullanıcı, CC0, döngü olacak biçimde kesildi (`heli`)
- [Walking.With.Microphones](https://freesound.org/s/802675/) gerçek Mauser 98k atışı (`report_c`) ve [sürgü sesi](https://freesound.org/s/802673/) (`bolt`), CC0
- [Qvantor – Empty Weapon Dry Fire](https://freesound.org/s/881271/) boş tetik (`click`), CC0; susturuculu atış (`report_soft`) `report_a` kaydından süzülerek yapıldı
- Silahların kendi sesleri (`shot_*`), yankıları (`tail_*`), kovan, şarjör, sürgü ve merminin çarptığı yer (`case*`, `mag_*`, `slide`, `drum`, `breech`, `land_*`) bu listedeki `report_a`, `report_b`, `report_c`, `bolt` ve `click` kayıtlarından ve hesapla üretilen tonlardan yapıldı; yeni bir dış kayıt eklenmedi
- Yakın dövüş vuruşları (`blow_*`) ve savurma sesleri (`swing0-2`) oyundaki `hack`, `thud` ve `dent` kayıtlarından ve hesapla üretilen seslerden yapıldı; yeni bir dış kayıt eklenmedi
- [craigsmith – S37-14 Two cars crash foley](https://freesound.org/people/craigsmith/sounds/675466/) orta darbede ezilme (`dent`)
- [PauliusI – Car Crash_EXT.wav](https://freesound.org/people/PauliusI/sounds/346299/) gerçek bir Peugeot 406 ile Ford KA çarpışması, sert darbede (`buckling`)
- [craigsmith – S36-09](https://freesound.org/people/craigsmith/sounds/675475/) sürtünme (`grind`)
- [magnuswaker – Car Crash (with Glass)](https://freesound.org/people/magnuswaker/sounds/592388/) ve [squareal – Car Crash](https://freesound.org/people/squareal/sounds/237375/) ağır çarpma ve cam
- [The Free Firearm Sound Library](https://opengameart.org/content/the-free-firearm-sound-library) kayıtları Ben Jaszczak, Brian Nelson, Kevin Heras ve Matthew Nanney. [Kaynak kesit listesi](https://github.com/yegors/hard-lines/blob/main/public/audio/README.md) içindeki PPQ ve M45 yakın sesleri, açık hava yankılarıyla eşleştirildi.
- Ayak sesleri, her zemin için dört kesit (`step_*`), hepsi CC0: [HenKonen](https://freesound.org/people/HenKonen/sounds/682128/) çim, [SecureSubset](https://freesound.org/people/SecureSubset/sounds/813621/) toprak, [savataivanov](https://freesound.org/people/savataivanov/sounds/384082/) kum, [Letterborne](https://freesound.org/people/Letterborne/sounds/744710/) yaprak, [serøutōnin--deprivəd](https://freesound.org/people/ser%C3%B8ut%C5%8Dnin--depriv%C9%99d/sounds/854495/) çakıl, [jmayoff](https://freesound.org/people/jmayoff/sounds/255149/) kar, [audioninja001](https://freesound.org/people/audioninja001/sounds/455056/) asfalt ve beton, [ChloePieterse](https://freesound.org/people/ChloePieterse/sounds/764473/) tahta, [Nox_Sound](https://freesound.org/people/Nox_Sound/sounds/548384/) çamur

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
| Koş (yayayken) | Parmağı halkanın dışına çek | Shift |
| Arabaya bin | BİN | E veya Enter |
| Nişan al ve at | Büyük düğmeye basılı tut, çek, bırak | Fare ile aynısı |
| Hayatta kalmada işlem | Sağdaki yuvarlak düğme, ÇANTA, YAP, durum simgeleri | E, fare |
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
- `world/land.gd` ve `world/chunk.gd` dünyayı üretir (yukarıya bak). Derin suya doğru yaklaşık 2,5 metrelik sınır ve düşük hızda kıyıya dönüş yardımı bulunur. Bataklık havuzları sığdır, arabayı yavaşlatır ama tutmaz.
- `world/flora.gd` çam, yapraklı ağaç ve kaya modellerini düz yüzlü olarak üretir. Kar örtüsü, sonbahar rengi, kışın yaprağını döken ağaçlar ve kayalardaki yosun `world/objects.gdshader` içinde mevsime ve yüzeyin yukarı bakışına göre hesaplanır. Kış vadiye indiğinde ağaçlar da karlanır.
- Yağan kar `drive/touch.gd` içinde ekrana düz taneler olarak çizilir. Taneler üç derinlikte düşer, rüzgârla salınır ve kamera kayınca dünyada yerinde kalır. Piksel ızgarasına oturur, gece sönükleşir.
- `world/climate.gd` takvimi, güneşi, sıcaklığı, yağışları ve kar derinliğini tek bir tarihten hesaplar; aynı tarih hep aynı havayı verir. `world/weather.gd` bunun oyuncunun bulunduğu yerdeki etkisini yürütür: yağmur ya da kar, ıslak zemin, sis, rüzgâr, şimşek. Teker izleri dolar, park halindeki arabanın tavanı ve kaputu kar tutar, araba hızlanınca kar savrulur. Kar derinliği tutuşu ve izleri fizikte de değiştirir. `world/windfall.gd` fırtınada ağaç devirir; gövde yolda kalır ve kaydedilir.
- `drive/cloud.gd` ön ve arka teker izleri ile iki ayrı toz kaynağını yönetir. Bellek kullanımı için eski izler sırayla silinir. Kum yüzeyi kalıcı olarak oyulmaz.
- `tests/` altındaki dosyalar birlikte 575 kontrol içerir. Yerleri sabit koordinatla değil, üretici sorgularıyla bulur: biyom dağılımı, yol ağı, parça yükleme ve silme, belirlenimcilik, zeminler, yürüyüş, kırılabilir nesneler ve hava. Linux üzerinde Godot ile çalıştırıldı. Dokunma olayları yazılımla üretildi. Bu testler gerçek iPhone performansını ölçmez.

## Performans

- 3D sahne tam olarak filtrenin satır sayısında çizilir; her çizim pikseli bir palet pikselidir. iPhone XS Max’te bu ekran yüksekliğinin yaklaşık dörtte biridir. Arayüz tam çözünürlükte kalır. MSAA kullanılmaz; deniz parıltısı eşiği düşük çözünürlüğe göre ayarlanır.
- Kaporta ezikleri `drive/car.gdshader` içinde hesaplanır. Bir darbe yalnızca ezik listesini günceller, araç modeli yeniden kurulmaz.
- Ev duvarı hasarı `world/house.gdshader` içinde hesaplanır. Hasarsız evler ortak bir malzeme kullanır, böylece shader açılışta derlenir. Bir darbe yalnızca o evin iz listesini günceller.
- Dünya parçaları `WorkerThreadPool` ile arka planda üretilir, ana iş parçacığında karede en fazla iki parça sahneye eklenir. Bu makinede bir parça yaklaşık 50 ms sürer, sahne açılışı yaklaşık 0,3 sn.
- Lastik izlerinin her parçası tek çizim çağrısıdır. Açık iz karede en fazla bir kez kurulur. Toz ve kar parçacıkları tek arabellekle güncellenir. En fazla 352 toz bulutu tutulur.
- Ot öbekleri, küçük taşlar ve yol kenarı süsleri gölge düşürmez. Kamera 20 m’den başlar ve gölge alanı 76 m’de biter.
- Işık ve mevsim değerleri fizik adımında ilerler. Shader değerleri her çizilen karede bir kez gönderilir.

## Bağlantılar

[Godot 4.8 ve şablonlar](https://godotengine.org/download/archive/4.8-stable/) · [iOS dışa aktarma](https://docs.godotengine.org/en/4.8/tutorials/export/exporting_for_ios.html) · [Godot lisansı](https://godotengine.org/license/)

### Hava kayıtları

Aşağıdaki Freesound kayıtları [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) ile paylaşılmıştır. Yüksek kaliteli önizlemelerden kesitler alındı, düzeyleri eşitlendi, döngü uçları çapraz geçişle birleştirildi ve Ogg Vorbis olarak paketlendi.

- [CraigSnedeker – Light rain to drizzle](https://freesound.org/people/CraigSnedeker/sounds/192441/) (`rain_soft`)
- [TRP – 220607 Rain, heavy concrete street](https://freesound.org/people/TRP/sounds/717571/) (`rain_hard`)
- [JW_Audio – RAIN_Garden, Evening, Residential](https://freesound.org/people/JW_Audio/sounds/848030/) (`rain_soil`)
- [newlocknew – RAINVege_Forest](https://freesound.org/people/newlocknew/sounds/865323/) (`rain_leaves`)
- [jsoccer99 – rain falling into small puddle](https://freesound.org/people/jsoccer99/sounds/556320/) (`rain_water`)
- [Cinetony – Rain on the roof of car inside 5](https://freesound.org/people/Cinetony/sounds/672703/) (`rain_car`)
- [Tristan – tg_on windshield from inside car.wav](https://freesound.org/people/Tristan/sounds/18413/) (`rain_glass`)
- [Sassaby – Medium rain on a tin roof](https://freesound.org/people/Sassaby/sounds/771981/) (`rain_tin`)
- [soundofsong – hail outside.wav](https://freesound.org/people/soundofsong/sounds/679953/) dolu, yerde (`hail_ground`)
- [nicotep – Hail_car_indoor](https://freesound.org/people/nicotep/sounds/849019/) dolu, arabanın içinde (`hail_car`)
- [Urkki69 – Hail Shower](https://freesound.org/people/Urkki69/sounds/822760/) dolu, çatıda (`hail_roof`)
- [ivolipa – freesound 328729](https://freesound.org/people/ivolipa/sounds/328729/) köpek (`bark`)
- [JarredGibb – freesound 233128](https://freesound.org/people/JarredGibb/sounds/233128/) inek (`moo`)
- [lextrack – freesound 333916](https://freesound.org/people/lextrack/sounds/333916/) kedi (`meow`)
- [xkeril – Light rain on roof](https://freesound.org/people/xkeril/sounds/669484/) (`rain_house`)
- [CalebLopez – Sleet falls on a snow covered street](https://freesound.org/people/CalebLopez/sounds/844824/) (`snow_hush`)
- [martypinso – DMP013016 HEAVY SNOW STORM MS.wav](https://freesound.org/people/martypinso/sounds/35480/) (`blizzard`)
- [jpnien – Wind strong JPN.wav](https://freesound.org/people/jpnien/sounds/97397/) (`wind_storm`)
- [Globofonia – wind open field](https://freesound.org/people/Globofonia/sounds/553733/) (`wind_open`)
- [silencyo – Wind Mistral_Strong_pine trees.aif](https://freesound.org/people/silencyo/sounds/81797/) (`wind_trees`)
- [YannSauvin – Strong wind in courtyard](https://freesound.org/people/YannSauvin/sounds/377153/) (`wind_town`)
- [khenshom – Strong Winds inside house 01](https://freesound.org/people/khenshom/sounds/623604/) (`wind_inside`)
- [loganzsound – Closeup Thunder Strike 01](https://freesound.org/people/loganzsound/sounds/840628/) (`thunder_near0`)
- [TRP – Thunder big crack explosive close](https://freesound.org/people/TRP/sounds/574412/) (`thunder_near1`)
- [TRP – 230713 Thunder, close crack crash big](https://freesound.org/people/TRP/sounds/717907/) (`thunder_near2`)
- [parabolix – thunder boomer_raw.wav](https://freesound.org/people/parabolix/sounds/394959/) (`thunder_mid0`)
- [AyaDrevis – Thunder strike](https://freesound.org/people/AyaDrevis/sounds/652690/) (`thunder_mid1`)
- [TRP – 230405 Thunder DRY rolling crash big cracks](https://freesound.org/people/TRP/sounds/717844/) (`thunder_mid2`)
- [xUMR – thunder.rumble.ogg](https://freesound.org/people/xUMR/sounds/486557/) (`thunder_far0`)
- [Fission9 – Distant Thunder 4](https://freesound.org/people/Fission9/sounds/581125/) (`thunder_far1`)
- [Fission9 – Thunderclap](https://freesound.org/people/Fission9/sounds/534023/) (`thunder_far2`)

### Alet sesleri

Aşağıdaki Freesound kayıtları [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) ile paylaşılmıştır. Yüksek kaliteli önizlemelerden tek tek vuruşlar ve kısa çalışma kesitleri alındı, ses düzeyleri eşitlendi ve Ogg Vorbis olarak paketlendi.

- [RdmnPrd – Crosscut hand saw cutting 2x4](https://freesound.org/people/RdmnPrd/sounds/841708/) (`tool_saw0`, `tool_saw1`)
- [craigsmith – S04-30 Digging with shovel; poking ground](https://freesound.org/people/craigsmith/sounds/675977/) (`tool_spade0`, `tool_spade1`)
- [LiezelDippenaar – Shovel in dirt (calm)](https://freesound.org/people/LiezelDippenaar/sounds/707536/) (`tool_soil`)
- [Sadiquecat – Garden pickaxe hitting rock](https://freesound.org/people/Sadiquecat/sounds/855629/) (`tool_pick0`, `tool_pick1`)
- [aidansamuel – Hitting nails with Hammer](https://freesound.org/people/aidansamuel/sounds/540139/) (`tool_nail0`, `tool_nail1`)
- [ldezem – Ratchet drill - Unbranded - Tighten](https://freesound.org/people/ldezem/sounds/386208/) (`tool_ratchet`)
- [Wax_vibe – Metal pliers](https://freesound.org/people/Wax_vibe/sounds/635867/) (`tool_screw`)
- [Sadiquecat – Knipex 41 04 180 locking pliers (Wood bite)](https://freesound.org/people/Sadiquecat/sounds/815427/) (`tool_snip`)
- [kyles – chainsaw start and idle](https://freesound.org/people/kyles/sounds/453259/) (`tool_chainsaw_start`)
- [pblzr – ChainsawCutting_Close_4824](https://freesound.org/people/pblzr/sounds/512878/) (`tool_chainsaw`)
- [deleted_user_7146007 – Cordless Drill Drilling Wood](https://freesound.org/people/deleted_user_7146007/sounds/383446/) (`tool_drill`)
- [Kinoton – Angle grinder on/off grinding](https://freesound.org/people/Kinoton/sounds/347446/) (`tool_grinder`)
- [blukotek – mowing with a scythe](https://freesound.org/people/blukotek/sounds/251660/) (`tool_scythe0`, `tool_scythe1`)
- [markbolden – Raking leaves](https://freesound.org/people/markbolden/sounds/421790/) (`tool_rake0`, `tool_rake1`)
- [Tiagorlp – Hammer breaking concrete](https://freesound.org/people/Tiagorlp/sounds/700981/) (`tool_sledge0`, `tool_sledge1`)

## Lisans

Müzik (`music_*`) ve radyodaki sesler (`cast_*`) yalnız bu oyun için yazılan programlarla üretildi; içlerinde başkasının kaydı, bestesi, hazır döngüsü ya da sesi yoktur.

Yürüyüş hareketinin sayıları Quaternius – Universal Animation Library (Standard, CC0 1.0; [alındığı depo](https://github.com/IAFahim/humanoid-clips)) içindeki bir yürüyüşten ölçüldü (`life/motion.gd`). Zombilerin sırtüstünden kalkışı aynı kaynağın Universal Animation Library 2 (Standard, CC0 1.0) paketindeki "LayToIdle" animasyonundan uyarlandı; düşmeler oyunun kendi fizik motorunda üretildi (`life/falls.res`).

Tüm hakları saklıdır, ayrıntı `LICENSE` dosyasında. Yukarıda adı geçen ses kayıtları CC0, Godot Engine MIT lisanslıdır.
