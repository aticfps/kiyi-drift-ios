# "Sessizlikten Önce" Uygulama Planı

> **Uygulayan:** bu oturum, görev görev, alt ajan olmadan. Adımlar `- [ ]` ile işaretlenir.

**Hedef:** Oyunun hikâyesinden yedi yıl önce geçen, ana menüden açılan, isteğe bağlı altı bölümlük mod.

**Yapı:** Mod, hayatta kalma çekirdeği kapalıyken (`life.on==false`) çalışır; bu yüzden ana kaydı bozamaz. `life/once.gd` akışı, `once_place.gd` yeri, `once_days.gd` sahneleri, `once_page.gd` ekranı tutar. `world/era.gd` aynı tohumdan yıpranmamış kasabayı kurdurur. Seçimler `user://once.save` içinde durur; `life/echo.gd` onları ana oyunda okur, ana kayda bir şey yazmaz.

**Araçlar:** Godot 4.8, GDScript, GL Compatibility.

**Tasarım:** kullanıcının 27 Aralık 2026'da onayladığı 8. aşama; hikâye `STORY_BIBLE.md` 46-90.

## Değişmeyen koşullar

- Bölümler: 1, 12, 19, 28, 46, 47. gün; sonunda aynı sokak yedi yıl sonra.
- Zorunlu değil, ana oyunun kaydına yazmaz. Jenerik, Ayarlar'ın içinde.
- Her bölümde süreli bir seçim. Oyuncu salgını durduramaz.
- PROJE EDEN yalnızca sezdirilir; 403 sayısı ve kapı şifresi söylenmez.
- Dil Türkçe, kişi ve yer adları Türkçe değil, cami yok. Ses yalnız CC0 ya da kendi üretimimiz.
- En çok 45 insan, 12 araç. iOS sınırı: en çok 10 varying.

## En olası sorunlar (her birinin testi var)

1. Oyuncunun dünyasında uygun kasaba yok: ilk dünyadaki Ashhaven kullanılır.
2. Mod yarıda kapatılır: aynı bölümün başından sürer.
3. Menüye dönülünce kasaba yıpranmamış kalır: `Era` ve bütün dünya belleği silinir.
4. Süre dolar, kimse dokunmaz: en çekingen seçenek kendiliğinden seçilir.
5. Yeni oyun başka bir dünyada başlar: izler yalnız modun oynandığı dünyada görünür.

## Görevler

- [x] **1. Yer.** `once_place.gd`: `find()->Dictionary` `{"town","o","turn","side","jx"}`; `Frame.v(x,y)->Vector2`. Test: beş tohumda bulunur, ana cadde iki yana 60 m düz ve parke.
- [x] **2. Çağ.** `Genesis.era(whole,day)`. Test: mod açılıp kapanınca aynı parçanın baskısı (`print`) ilk hâliyle bir.
- [x] **3. Akış ve kayıt.** `once.gd`: `begin() leave() step(dt) draw(dt) choose(i) waiting()->String`. Test: altı bölüm baştan sona, kayıt, yarıda bırakma, ana kayıt bayt bayt aynı.
- [x] **4. Sahneler.** `once_days.gd`: altı gün, konuşmalar, nesneler, çarpışmalar. Test: kimse duvarın içinde değil, sayı sınırı, her seçimin sonucu var.
- [x] **5. Ekran ve menü.** `once_page.gd`, `drive/title.gd`. Test: düğmeler 59 px çentik payında, en az 32 px, üst üste binmiyor.
- [x] **6. Yedi yıl sonra ve izler.** `echo.gd`. Test: her seçimin izi var, başka tohumda yok, ana kayda yazılmıyor.
- [x] **7. Sesler.** Kalabalık, trafik, siren, anons; kaynakları README'de.
- [ ] **8. Denetim.** Tam test takımı, Apple graphics, belgeler, video; `ci/preview8` silinir.
