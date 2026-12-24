extends RefCounted
# What people left in writing, in Turkish: [title, text]. {town}, {next}, {a}, {b} and the like
# are filled in by life/papers.gd with the names of this world. Only words, no code.
const WORDS:={
# --- What became of a town (world/chronicle.gd): three steps, two ways to tell each.
"town.evacuation":[[
	["Tahliye bildirisi","{town} sakinlerine: Otobüsler sabah altıda meydandan kalkacaktır. Kişi başı bir çanta. Sıra kâğıdınızı kaybetmeyiniz."],
	["Sıra kâğıdı","{town}, meydan. Sıra: 412. Arkasına kurşun kalemle yazılmış: 'Önümüzde dört yüz kişi var. Meydanda iki otobüs.'"]],[
	["Şoförün notu","Üç sefer yaptım. Dördüncüde {next} yolu kapalıydı, geri çevirdiler. Depoda on litre kaldı. Meydandakilere ne diyeceğimi bilmiyorum."],
	["Meydandan mektup","Altı geçti, dokuz geçti. Kimse eve dönmüyor, sırasını kaybetmekten korkuyor. Çocuklar çantaların üstünde uyudu."]],[
	["Kâtibin defteri","Listeye göre {town} boşaltıldı. Listeyi ben imzaladım, imzalamam istendi. Pencereden bakıyorum: meydan dolu."],
	["Valizdeki kâğıt","Yürüyerek çıkıyoruz. {a} ile {b} önden gitti, yolda işaret bırakacaklar. Varış: {next}. Otobüsü bekleyen beklesin, biz gelmeyeceğini anladık."]]],
"town.spread":[[
	["Sınıf yoklaması","Pazartesi 24 mevcut. Salı 19. Çarşamba 11. Perşembe 4. Cuma: okul kapalı. İmza: {a}."],
	["Reçete defteri","Aynı reçeteden on yedi tane, hepsi iki günde. Ateş düşürücü bitti. {next} deposu telefona çıkmıyor."]],[
	["Nöbetçi doktorun notu","Dün üç kişiydi, bu sabah kırk. Yarısı hasta yakını olarak gelmişti. Kapıyı içeriden kilitledim. Dışarıda {a} var, sesini tanıyorum."],
	["Telefonun yanındaki not","Annem aradı, 'Gelme' dedi. Bir saat sonra ben aradım. Açtı ama konuşmadı. Yalnızca nefes sesi."]],[
	["Duvar takvimi","Dokuzu: {b} hasta. Onu: sokak sessiz. On biri: komşunun köpeği havlamıyor. On ikisi boş. Sonrası hep boş."],
	["Kepenkteki yazı","Dört gün. {town} dört günde bitti. Haberlerde hâlâ 'tek tük vakalar' diyorlar."]]],
"town.quarantine":[[
	["Karantina emri","{town} giriş ve çıkışa kapatılmıştır. Süre: yirmi bir gün. Gıda her salı kasaba girişine bırakılacaktır. Çizgiyi geçmeyiniz."],
	["Kapı boyası talimatı","Kırmızı: hasta var. Beyaz: yok. Boyayı belediyeden alınız. Altında çocuk yazısı: 'Biz beyazı sürdük ama kardeşim öksürüyor.'"]],[
	["Erzak çizelgesi","Birinci salı: geldi. İkinci salı: yarısı geldi. Üçüncü salı: gelmedi. Dördüncü salı: {a} çizgiye kadar gitti. Çizgide kimse yokmuş."],
	["Askerin mektubu","Yirmi bir gün dediler, kırk gündür buradayız. İçeridekiler bize el sallıyor. Dün {next} birliği çekildi. Bize emir gelmedi."]],[
	["Belediye kapısındaki ilan","Tel arkadan bağlanmamış bile. Kırk gün boyunca kimse itip bakmamış. Şimdi baktık. Dışarısı da susmuş."],
	["Pencere notları","Karşı pencereyle kâğıt tutarak konuşuyoruz. {b} dün 'iyiyim' yazdı. Kâğıt hâlâ camda, kendisi yok."]]],
"town.scarcity":[[
	["Karne","{town} dağıtım yeri. Ekmek: 1. Süt: çocuklu eve. Karne başkasına verilemez. {a} adı silinmiş, üstüne başka bir isim yazılmış."],
	["Su nöbeti listesi","Kuyu saat sekizde açılır, onda kapanır. Ev başına iki kova. Nöbetçi: {a}. Kilidi kıran olursa kuyu kapanır, herkes susar."]],[
	["Ambar tutanağı","Kayıtta 61 çuval var, sayımda 48 çıktı. Kimse kimseye bakmıyor. Takas için yola çıkanlar dönmedi. Gittikleri yer: {next}."],
	["Günlük sayfası","Kemere iki delik daha açtım. {b} kendi payını çocuklara veriyor, gördüğümü bilmiyor. Kediyi üç gündür görmedik. Kimse sormadı."]],[
	["Ambar kapısındaki yazı","Boş. Gerçekten boş. Kapıyı kırmayın, kış gelince o da lazım olur."],
	["Son karar","Tohumluk buğdayı yedik. Yiyelim diyenler de yemeyelim diyenler de aynı masadaydı. Baharda ne ekeceğimizi kimse sormadı."]]],
"town.conflict":[[
	["Toplantı tutanağı","Soru: Dışarıdan gelenler alınsın mı? Evet: 43. Hayır: 44. Bir oy okunamadı. {a} salonu terk etti."],
	["Duvardan sökülmüş kâğıt","Caddenin bu yanı bizim, o yanı sizin. Kuyu ortak. Silah taşıyan kuyuya yaklaşmaz."]],[
	["Buruşturulmuş mektup","{b}, biz yirmi yıllık komşuyuz. Depoyu kim yaktıysa benim evimden çıkmadı. Barikatı kaldırın, çocuklar birbirini soruyor."],
	["Nöbet emri","Karşı taraftan gelen olursa önce uyar. İkinci kez uyarma. Üstüne kalemle yazılmış: 'O benim kardeşim.'"]],[
	["İki sütunlu liste","Solda onların kayıpları, sağda bizimkiler. Aynı soyadı iki sütunda da var."],
	["Barikattaki not","Ölüler geldiğinde iki taraf da barikatın arkasındaydı. Kapıları birbirimize karşı kilitlemiştik. Onlar hangi taraftan olduğumuzu sormadı."]]],
"town.disaster":[[
	["Seviye defteri","06:00, bir kırk. 09:00, bir doksan beş. 12:00, iki altmış. Barajdaki görevli telefona çıkmıyor. 13:00, defteri üst kata taşıdım."],
	["Belediye duyurusu","{town} sakinleri: Kapakları açacak ekip tahliye edildi. Su bu gece yükselecek. Üst katlara çıkınız."]],[
	["Çatıdan mektup","Üç gündür çatıdayız. {a} kapıyı sal yapıp gitti, {next} tarafından yardım getirecek. Su durgun. İçindekilere bakmamayı öğrendik."],
	["Fotoğrafın arkası","Burası mutfağımızdı. Su, çizginin olduğu yere kadar geldi. Çizgiyi {b} çekti, çocukların boyunu ölçtüğümüz duvara."]],[
	["Kurumuş sayfa","Su çekildi. Getirdiklerini geri götürmedi. Kapıları kapalı tutun."],
	["Hasar dosyası","Sebep: doğal afet. Memurun notu: 'Doğal değil. Kapakların başında kimse kalmamıştı, o kadar.'"]]],
"town.defence":[[
	["Görev dağılımı","Yol girişi: {a}, altı kişi. Meydan: {b}, dört kişi. Çan bir kez çalarsa toplan. İki kez çalarsa geri çekil."],
	["Cephane sayımı","Pazartesi 212. Çarşamba 140. Cuma 61. Not: Ses onları çağırıyor, baltayla idare edin."]],[
	["Barikat defteri","Beşinci gece. Kum torbaları dayanıyor. Biz dayanamıyoruz. {a} nöbette uyudu, kimse kızamadı."],
	["Cepten çıkan mektup","{b}, çocukları al, yürü. Varış: {next}. Biz onları burada oyalayacağız. Arkana bakma. Bakarsan dönmek istersin."]],[
	["Son emir","Çan üç kez çaldı. Üç kez ne demekti, hiç konuşmamıştık."],
	["Duvar dibindeki defter","Duvar dayandı, kapı dayandı. İçeride ateşi çıkan biri vardı, söylemeye utandı. {town} içeriden düştü."]]],
"town.migration":[[
	["Kafile listesi","{town}: 31 aile, 9 el arabası, 2 at. Yaşlılar arabada. İlk durak: {next}. Sonra kuzey."],
	["Kalanlar listesi","Dolap açık. Buğday ekili, biçen yesin. Mezarlığın kapısını kapalı tutun, keçi giriyor."]],[
	["Yol günlüğü","Onuncu gün. Boş bir kasabadayız, kuyusu iyi. {a} burada kalmak istedi. Yarımız kaldı, yarımız yürüyor."],
	["Taşa bağlanmış not","Arkadan gelenlere: Ana yoldan gitmeyin. Gece ışık yakan çadırlara sokulmayın. Biz iyiyiz. İmza: {b}."]],[
	["Geri dönenin notu","Dönen bir tek ben oldum. Kuzeyde bir kapı vardı, önünde biz. 'Listede yoksunuz' dediler. Evi bıraktığımız gibi buldum."],
	["Boş evdeki mektup","Buğdayı biçtim, sağ olun. Keçiyi de buldum. Kapıyı kilitlemedim, belki dönersiniz diye. Adımı bilmeniz gerekmez."]]],
# Of a town that was never meant to be fetched.
"town.left":[
	["İade edilmiş dilekçe","{town} için tahliye aracı istedik. Dördüncü kez geri geldi. Üstünde hep aynı damga: 'Kapsam dışı.'"],
	["Telefon notu","Merkez: '{town} listede yok.' Ben: 'Bir yanlışlık olmalı.' Merkez: 'Yanlışlık yok.' Kapattı."]],
# The board at the way into it: what is painted on it, then what stands underneath.
"notice":{
	"evacuation":["TOPLANMA YERİ","Girişteki levha","Ok meydanı gösteriyor. Altında onlarca el yazısı: 'Geldiler mi?' 'Hayır.' 'Hâlâ hayır.'"],
	"spread":["HASTALIK VAR","Girişteki levha","{town} kapalı. Boya akmış; yazan acele etmiş. Altında küçük harflerle: 'İçeride hâlâ insan var. Vardı.'"],
	"quarantine":["KARANTİNA","Girişteki levha","{town}. Yirmi bir gün. Yirmi bir çizik atılmış, sonra yirmi bir çizik daha. Üçüncü sıra yarım."],
	"scarcity":["EKMEK YOK","Girişteki levha","{town} kimseyi alamıyor. Kendimize yetmiyoruz. Kuyudan bir kova alın, yolunuza gidin. Ayıplamayın."],
	"conflict":["GEÇMEYİN","Girişteki levha","İki ayrı elden iki ayrı yazı. Biri: 'Burası bizim.' Öteki, üstünü çizerek: 'Burası herkesindi.'"],
	"disaster":["SU GELDİ","Girişteki levha","Çamur çizgisi levhanın yarısına kadar çıkmış. Üstünde kalan tek satır: '{town}. Nüfus:' Sayı silinmiş."],
	"defence":["GİRİŞ YOK","Girişteki levha","Silahlıyız. Yaklaşırken ellerinizi gösterin. Altında başka bir kalem: 'Ellerini gösterenler artık onlar değil.'"],
	"migration":["KUZEYE GİTTİK","Girişteki levha","{town} yola çıktı. Bizi arayan varsa ilk durağımız: {next}. Sağ olun, hoşça kalın."]},
# --- Places -------------------------------------------------------------------------------
"place.airport":[
	["Uçuş panosu dökümü","06:10 iptal. 07:45 iptal. 08:30 iptal. 09:00 'yalnız davetli yolcu'. 09:00 kalktı. 10:15 iptal. Listenin geri kalanı da iptal."],
	["Kayıp eşya defteri","Bir oyuncak tavşan. Bir işitme cihazı. Bir nikâh yüzüğü, içinde '{a}'. Hepsi aynı gün, aynı kapının önünde."],
	["Yer görevlisinin notu","Uçakta yer var mı dediler, var dedim. Bir subay gelip elimdeki kâğıdı aldı: 'Yer yok.' Uçak yarısı boş kalktı."],
	["Bavuldaki mektup","{b}, biletler dolapta. Ben havaalanında bekliyorum. Son uçak kalkmadan gelirsen beni üçüncü kapıda bulursun. Hangisi son uçak bilmiyorum."]],
"place.rail":[
	["Hareket cetveli","Son sefer 23:05. Varış hanesi boş bırakılmış. Makinist imzası: 'Nereye gittiğimi raylar biliyor.'"],
	["Bekleme salonu notu","İki gecedir buradayız. Her düdükte herkes ayağa kalkıyor. Artık çocuklar kalkmıyor."],
	["Kondüktör defteri","Vagon 4: 88 kişi, 60 koltuk. Vagon 5: mühürlü, soru sorulmayacak. İçeriden çocuk sesi geliyordu, konserve değildi."],
	["Biletin arkası","Tek gidiş. Gişedeki kadın dönüş bileti istediğimde bana uzun uzun baktı."]],
"place.port":[
	["Liman defteri","Aurora: 1.900 kişi, çıktı. Meridian: 2.400 kişi, çıktı. St. Helier: 1.150 kişi, çıktı. Varış sütunu üçünde de aynı: '—'."],
	["Vinççinin notu","Kuzeye giden konteynerleri yolculardan önce yükledik. Üstlerinde tohum, yatak, ilaç yazıyordu. Yolcular rıhtımda oturuyordu."],
	["Rıhtımda bulunan mektup","Gemi ışıklarını söndürüp açıldı. {a} güvertedeydi, el salladı. Sonra ufukta bir şey yandı ya da güneş doğdu, emin olamadım."]],
"place.ship":[
	["Seyir defteri","Verilen koordinata vardık. Derinlik 900 metre, kara yok. Merkeze soruldu. Cevap: 'Bekleyin.' Üç gündür bekliyoruz."],
	["Kamara kapısındaki yazı","Suyu ölçerek içiyoruz. Kaptan motoru kapattı, karanlıkta daha az korkuyormuşuz gibi yapıyoruz."]],
"place.hospital":[
	["Hasta kaydı","Yatış tarihi: mart. Ateş 41, hatırlamıyor, eşini ısırdı. Tanı: 'bilinmiyor'. Üstü çizilip yazılmış: 'grip'. Duyuru eylülde yapıldı."],
	["Doktorun günlüğü","{a} bugün adını unuttu. Yarın beni unutacak, öbür gün saldıracak. Üç gün. Hepsinde üç gün. Bunu yazmamam söylendi."],
	["Nöbet değişimi","Alt kattaki sesleri duymazdan gelin. Yemekleri kapının önüne bırakın. Tabaklar boş dönüyorsa iyi, hiç dönmüyorsa bize haber verin."],
	["Yarım kalmış rapor","Bağışıklığı olan olabilir: ısırılan 200 hastadan 9'u altıncı günde hâlâ kendisiydi. Dosyaları askerî araçla aldılar. Hastaları da."]],
"place.road":[
	["Torpido gözündeki not","Kuyruk üç gündür kıpırdamadı. Önümüzdeki arabada kimse kalmamış, arkamızdakinde de. Yarın yürüyoruz."],
	["Yol haritası","Kırmızı kalemle çizilmiş yol {next} üzerinden geçiyor, sonra kuzeye dönüyor. Kâğıdın kenarında bitiyor. Çizgi kâğıttan sonra koltuğa devam etmiş."],
	["Çocuk oyunu","Plaka saymaca. {a}: 41. {b}: 38. Altında büyük yazısı: 'Artık yeni araba geçmiyor, berabere bitirdik.'"],
	["Kontrol noktası fişi","Geçiş: reddedildi. Sebep: listede yok. Aynı fişten torpidoda altı tane var, altı ayrı noktadan."],
	["Direksiyondaki kâğıt","Anahtar üstünde. Depo dörtte bir. Radyo çalışıyor ama açmayın, hep aynı cümle. Yolunuz açık olsun."]],
"place.fair":[
	["Şeritli fotoğraf","Dört kare. İlk üçünde iki çocuk dil çıkarıyor. Dördüncüde ikisi de aynı yöne, kadrajın dışına bakıyor."],
	["Bilet koçanı","Dönme dolap, iki kişi. Arkasında: 'Yukarıda durunca sorarım.' Altına başka bir yazı: 'Evet.'"],
	["Bakım defteri","Atlıkarıncanın müziği cuma günü takıldı, aynı dört notayı çalıyor. Pazartesi bakacağım. Pazar günü kapattık."],
	["Büfe hesabı","Son gün: 214 pamuk şeker. En iyi günümüzdü. Hava güzeldi. Kimse eve gitmek istemedi."]],
"place.army":[
	["Telsiz kaydı","03:12 Dört numara cevap vermiyor. 03:40 İki numara cevap vermiyor. 04:05 Merkez cevap vermiyor. 04:06 Burası kim?"],
	["Er mektubu","{b}, halkı koruyoruz diye yazmıştım. Bugün kapının önünde durduk, halk dışarıdaydı. Neyi koruduğumuzu sormadım."],
	["Depo sayımı","Gaz maskesi: 40. Personel: 220. Not: 'Dağıtım listesi yukarıdan gelecek.' Liste gelmiş, 40 isim."]],
"place.mast":[
	["Verici bakım kartı","Yedek frekans 4,625. Yetki: K-7. Kime ait olduğunu sorduk, 'Sizi aşar' dediler. Kart iki imzalı, imzalar okunmuyor."],
	["Teknisyenin notu","Kuzeyden bir taşıyıcı geliyor. Kimse konuşmuyor ama biri düğmeye basıp nefes alıyor. Her gece aynı saatte."],
	["Yayın akışı","19:00 haberler. 19:20 tahliye duyurusu. 19:30 müzik. Sonra her satırda: tahliye duyurusu, tahliye duyurusu, tahliye duyurusu."]],
"place.school":[
	["Kompozisyon ödevi","Konu: Büyüyünce. '{a} pilot olacakmış. Ben de onu bekleyen kişi olacağım, çünkü biri beklemeli.' Not: 95."],
	["Tahtadan kopya","Yarın gelmeyenler ödevi arkadaşından alsın. Altında aynı el: 'Yarın gelen olursa kapıyı çalsın, ben buradayım.'"]],
"place.police":[
	["İfade tutanağı","Şahıs, yatak odasında duran adamın babası olduğunu, ancak babası olmadığını beyan etmiştir. Tekrar sorulmuş, aynı cevabı vermiştir."],
	["Nöbet defteri","112 ihbar, 2 ekip. İhbarların 90'ı aynı sokaktan. O sokağa artık bakmıyoruz."]],
"place.hall":[
	["Belediye zarfı","Gizli. {town} için ayrılan otobüs: 0. Altına kâtip yazmış: 'Basım hatası mı?' Cevap başka mürekkeple: 'Değil.'"],
	["Nüfus defteri","Son kayıt bir doğum. Adı yazılmamış, 'yarın karar verecekler' denmiş."]],
"place.library":[
	["Ödünç fişi","'Kuzey Dağları Jeolojisi', dört yıldır aynı kişide. Üç uyarı mektubu gitmiş, üçü de 'adres askerî bölge' diye dönmüş."],
	["Okuma salonu notu","Burası sessiz diye seçtik. Şimdi bütün şehir sessiz. Kitap çevirirken bile utanıyorum."]],
"place.stay":[
	["Oda defteri","Oda 12, üç gece ödenmiş, altı yıl kalınmış. Anahtar bırakılmamış. Yastığın altında: 'Hâlâ manzaralı.'"],
	["Resepsiyon notu","Otobüsü bekleyenlere oda ücretsiz. Otobüs sormayın."]],
# --- What was kept secret, in the order in which it makes sense: life/papers.gd DOCS.
"doc.memo":["Bakanlık yazısı","Tarih: altı mayıs. 'Vakaların halka duyurulması uygun görülmemiştir. Hastaneler dosyaları grip olarak kapatacaktır.' Radyodaki ilk duyuru eylül sonundaydı."],
"doc.plan":["Tahliye planı, ek 3","'Öncelik dışı yerleşimler' başlığı altında uzun bir liste. Altı çizilenler: {l1}, {l2}, {l3}. Gerekçe sütununda tek kelime: 'Kapasite.'"],
"doc.manifest":["Yolcu listesi","Elli iki isim. Yanlarında meslekleri: cerrah, tohum uzmanı, kaynakçı, viyolonsel. Kalkış: burası. Varış: 'K-7'. Haritalarda K-7 diye bir yer yok."],
"doc.supply":["Sevk irsaliyesi","420 yatak, 9 ton tohum, 6 jeneratör, 60 çocuk ayakkabısı. Alıcı: PROJE EDEN. Teslim tarihi salgından on bir ay önce."],
"doc.convoy":["Konvoy emri","Mühürlü konvoy hiçbir noktada durmayacaktır. Yoldakilere yardımın arkadan geldiği söylenecektir. Arkadan gelen bir şey olmadığını sorarlarsa cevap verilmeyecektir."],
"doc.ashcroft":["Dr. Helen Ashcroft'un mektubu","Herkesi kurtaramayız. Bunu yazarken elim titriyor ama hesap doğru: dört yüz kişiye yirmi yıl. Sekiz yüz kişiye yedi. Benden nefret edecekler. Edecek kimse kalırsa iyi bir iş yaptım demektir."],
"doc.voss":["Emre itiraz","Binbaşı Elias Voss. 'Kapıdaki 312 kişinin içeri alınmasını talep ediyorum.' Ret. 'Çocukların alınmasını talep ediyorum.' Ret. 'Görevden affımı talep ediyorum.' Bu da ret."],
"doc.gate":["Kapı defteri","İçeri alınan: 403. Geri çevrilen: sayılmadı. Son satır başka bir elden: 'Üç gün kapıyı çaldılar. Dördüncü gün biz konuşmayı bıraktık.'"],
"doc.map":["Jeoloji paftası","Damgalı: GİZLİ. Yer altı tesisi K-7 kurşun kalemle işaretlenmiş. En yakın kasaba {e}. Kenarda ölçü: '{north} {n} km, {east} {m} km.'"],
"papers":"KÂĞITLAR",
"papers.air":"YAYINLAR",
"papers.none":"Henüz okuduğun bir kâğıt yok.",
"papers.kept":"Okuduğun kâğıtlar MOLA ekranındaki KAYITLAR'da durur",
"papers.read":"OKU",
"papers.board":"Levha",
}
