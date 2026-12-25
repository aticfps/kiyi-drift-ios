# APEX: Sideways — yol haritası (V3)

Gerekçeler ve önizlemeler `DENETIM_V3.md` dosyasında. Bu dosya oyuncunun V3 belgesine göre yazıldı.
**Durum: 1. aşama bitti ve `main`'de (HUD: C, Piksel Kadran); telefonda 60 FPS ölçümü build 5 ile bekleniyor. 2. aşama onaylandı (parça ekranı A) ve `main`'de. 3. aşama onaylandı (A göstergesi, Hava ve Lastik ekranı), çalışma dalında bitti, `main` onayı bekliyor. 4–7 onay bekliyor.**

## Her aşamanın kuralları
- Başlamadan önce geri dönüş noktası: `main` üzerindeki son onaylı sürüm (1. aşamadan önceki `50241f5`).
- Görünen her büyük değişiklik önce görüntü ya da video olarak gösterilir, onaydan sonra oyuna girer.
- Bitince rapor: ne yapıldı, testler, kalan sorunlar. `DEVIR.md` güncellenir.
- `main` ve TestFlight için her seferinde ayrı onay. Oyuncu "gönder" demeden derleme gitmez.
- Drift hissi kilitli: her aşamanın sonunda `tests/steer.gd` ve 100 araba denetimi.
- Eski kayıtlar açılmaya devam eder. Açık dünya oyununa dokunulmaz.

## Belgedeki sıradan farkım
1. **Kamera, HUD'dan ve modifiyeden önce.** Görünen her iş (plaka, parça, seyirci) yeni kamerada anlam kazanıyor. Sonra yapılırsa hepsi iki kez ayarlanır.
2. **Başarımların sayaçları erken, ekranı geç.** İstatistik baştan tutulsun ki oynadığın boşa gitmesin.
3. **Büyük pist önce tek örnekle.** Yükleme sistemi telefonda kanıtlanmadan ikinci büyük pist yapılmaz.
4. **Çok oyunculunun verisi 2. aşamada hazırlanır,** ağın kendisi en sonda. Parça ve plaka baştan ağa uygun yazılır.

## Aşamalar

### 1. Bakış ve ölçüm (P0)
- Piksel ayarı kaldırılır, piksel görünüm kalıcı olur.
- Ölçüm turu: beş ağır pist, tek sonuç ekranı.
- Takip, yakın ve tepeden kamera; gökyüzü ve uzak silüet; dumanın yakından görünüşü.
- Seçilen HUD; üç ayrıntı düzeyi; yer, boyut ve saydamlık ayarı.
- **Bitti sayılması için:** telefonda takip kamerasıyla beş pistte 60 FPS ölçülmesi; olmazsa kamera isteğe bağlı kalır ve uzak görüş kısılır.
- **Telefon gerekir:** evet, build 4. Ölçüm turu: Brickhaven, Holloway (gece fırtına), Lumengate (gece yağmur), Jadeterrace, Frostholm (tipi); Ayarlar > Ölçüm turu, yaklaşık üç dakika.

### 2. Garaj, modifiye ve sınıflar (P1)
- Parça tablosu, yuvalar, kayıt profilleri (drift, yarış, yağmur, kar, Armageddon).
- İlk dalga: çamurluk, dudak, kanat, jant, lastik, yükseklik, kamber, açı, diferansiyel, turbo, egzoz, boya türleri, basit kaplama.
- Garaj sahnesi, önce/sonra farkı, motor sesi, far denemesi, favoriler.
- Yarış, Drift ve Armageddon puanı; D–X sınıfları. Plaka ve süzgeci. Başarım sayaçları.
- **Bitti sayılması için:** her parça 100 arabada iç içe geçme testinden geçer; her mekanik parçanın farkı sürüşte ölçülür.

### 3. Zemin ve hava (P1)
- Yüzey haritası: birikinti, kuruyan çizgi, ezilmiş kar, gizli buz, yağ, lastik izi.
- Yağmur ve kar lastiği, çamur ve kum. Yarış içinde değişen hava.
- **Bitti sayılması için:** aynı virajda kuru, ıslak, karlı ve buzlu fren mesafesi ayrı ölçülür; odadaki herkeste harita aynı çıkar.

### 4. Büyük pist (P1)
- Parça parça yükleme, 5 km'lik tek deneme pisti, alternatif yol ve kestirme.
- Telefonda onaylanınca 9–11 büyük pist daha, 2–3 uzun yol.
- **Bitti sayılması için:** bellek bugünkü en yüksek değeri (Sugarloft, 229 MB) aşmaz, yükleme sırasında kare takılmaz.

### 5. Armageddon (P2)
- Çekirdek: can, bölgesel hasar, driftle dolan enerji, 6 ekipman, 2 arena, Son Araç modu, savaşan rakipler.
- Eğlenceli bulunursa: 15 ekipman, 6 arena, Arenanın Kralı, Dalgalar, Takım, Juggernaut, Sudden Death.
- Boss, Infection ve Chaos sona kalır.
- **Bitti sayılması için:** 200 otomatik maçta hiçbir ekipman kazananların yarısından çoğunda bulunmaz.

### 6. Tekrar oynanabilirlik (P3–P4)
- Fotoğraf, tekrar, Yankı (kendinle tandem), hayalet.
- 12 rakip karakteri, yeni modlar, seyirciler, ekonomi, sezon takvimi.
- Başarım ekranı ve bildirimi; önce 120, modlar tamamlanınca en az 300.
- En zayıf arabaların ve pistlerin yenilenmesi.

### 7. Çok oyunculu ve son denetim (P5)
- Önce bugünkü Wi-Fi oyununun iki telefonda denenmesi.
- Game Center ile davet ve internet; tandem ve takım; Armageddon en son.
- Bütün cihaz testleri, uzun oturum, mağaza hazırlığı (Sturm GT deseni, içerik kuralları).

## Büyüklük ve risk

| Aşama | İş | Risk | Senin yapacağın |
|---|---|---|---|
| 1 | orta | orta | HUD seçimi, telefonda ölçüm |
| 2 | büyük | orta | parça ve garaj görünüşü onayı |
| 3 | orta | orta | sürüş onayı |
| 4 | büyük | yüksek | telefonda deneme |
| 5 | büyük | yüksek | eğlence onayı |
| 6 | büyük | düşük | görünüş onayı |
| 7 | orta | yüksek | iki telefon |
