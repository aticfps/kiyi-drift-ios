extends RefCounted
# Pistler. "path": köşeler [x, z, yarıçap]; araları düz, köşeleri yaydır. İlk köşeden
# ikinciye giden düzlük başlangıç düzlüğüdür. "half": yolun yarı genişliği, "wall": duvarın
# yol ortasından uzaklığı, "hills": tepelerin yüksekliği. "sea": deniz bu z değerinin
# kuzeyinde başlar. "sun": güneşin [açısı, yüksekliği]; "light": gün ışığının rengi.
# "home": pistin kendi havası: mevsimi, günü, saati ve hangi hava ne sıklıkta (race/sky.gd).
# "damp": havanın nemi, "open": rüzgâra ne kadar açık, "chill": ne kadar soğuk bir yer.
# "show": menünün arkasında kameranın durduğu metre.
# "stars": Drift Puanı kipinde bir, iki ve üç yıldızın puanı. "skill": rakiplerin düzeyi.
const PAVING:=3
const DIRT:=1
const GRAVEL:=2
const LIST:=[
	{"id":"ashford","home":{"season":0,"day":4.,"hour":12.5,"skies":{"clear":6.,"cloudy":3.,"drizzle":2.,"rain":2.,"after":2.,"coming":2.,"storm":1.,"fog":1.,"heat":1.}},"damp":.5,"open":.9,"show":190.,"name":"ASHFORD KIYISI","about":"Asfalt · Öğle · Deniz kenarı","kind":PAVING,"laps":3,"half":5.8,"wall":9.,
		"path":[[-60.,62.,20.],[92.,62.,21.],[92.,8.,17.],[36.,8.,16.],[36.,-44.,18.],[112.,-52.,20.],[108.,-98.,20.],[-14.,-98.,24.],[-34.,-34.,22.],[-78.,-74.,22.],[-128.,-40.,24.],[-120.,62.,26.]],
		"hills":1.1,"sea":-114.5,"seed":11,"forest":.12,"dry":.35,"chill":180.,"snow":0.,
		"sun":Vector2(-.35,.95),"light":Vector3(1.,.99,.96),"soft":0.,"dark":0.,"pay":[900,550,320,180],"stars":[4000,9000,16000],"skill":.0},
	{"id":"holloway","home":{"season":1,"day":3.,"hour":17.4,"skies":{"clear":5.,"cloudy":3.,"fog":2.5,"drizzle":2.,"rain":2.,"after":2.,"coming":1.5,"flood":1.,"gale":1.}},"damp":.7,"open":.3,"show":195.,"name":"HOLLOWAY ORMANI","about":"Toprak · Gün batımı · Sık orman","kind":DIRT,"laps":3,"half":5.4,"wall":8.4,
		"path":[[40.,74.,20.],[-96.,74.,24.],[-112.,22.,18.],[-62.,4.,17.],[-98.,-48.,20.],[-52.,-88.,24.],[8.,-60.,20.],[4.,-6.,18.],[52.,12.,18.],[64.,-70.,24.],[118.,-60.,22.],[108.,64.,30.]],
		"hills":2.6,"sea":-9999.,"seed":27,"forest":1.,"dry":.1,"chill":215.,"snow":0.,
		"sun":Vector2(.75,.72),"light":Vector3(1.06,.86,.66),"soft":0.,"dark":0.,"fall":.75,"pay":[1300,800,460,260],"stars":[5000,11000,20000],"skill":.35},
	{"id":"blackmoor","home":{"season":3,"day":4.,"hour":23.,"skies":{"clear":5.,"after":3.,"rain":3.,"drizzle":2.,"fog":2.,"storm":1.5,"flood":1.,"hail":1.}},"damp":.65,"open":.8,"show":169.,"name":"BLACKMOOR LİMANI","about":"Asfalt · Gece · Konteynerler","kind":PAVING,"laps":3,"half":5.6,"wall":8.2,
		"path":[[-40.,58.,16.],[70.,58.,16.],[70.,18.,15.],[8.,18.,14.],[8.,-22.,14.],[96.,-22.,15.],[96.,-72.,17.],[22.,-72.,16.],[-10.,-50.,18.],[-44.,-78.,18.],[-104.,-78.,20.],[-104.,-26.,17.],[-44.,-20.,16.],[-52.,14.,14.],[-106.,20.,15.],[-106.,58.,17.]],
		"hills":0.,"sea":-87.,"seed":5,"forest":0.,"dry":0.,"chill":190.,"snow":0.,"yard":true,
		"sun":Vector2(.4,.85),"light":Vector3(.15,.18,.275),"soft":1.,"dark":.86,"pay":[1800,1100,640,360],"stars":[5000,11000,20000],"skill":.7},
	{"id":"ravenhill","home":{"season":2,"day":4.,"hour":9.6,"skies":{"clear":5.,"cloudy":2.,"snow":4.,"blizzard":1.5,"fog":1.}},"damp":.35,"open":.9,"show":415.,"name":"RAVENHILL GEÇİDİ","about":"Kar · Kış sabahı · Dağ yolu","kind":GRAVEL,"laps":3,"half":5.8,"wall":9.,
		"path":[[-50.,80.,24.],[74.,80.,28.],[120.,34.,24.],[56.,6.,18.],[104.,-40.,20.],[62.,-92.,26.],[4.,-62.,22.],[14.,-4.,20.],[-34.,16.,20.],[-44.,-78.,26.],[-112.,-70.,26.],[-100.,-4.,22.],[-132.,40.,22.],[-104.,80.,20.]],
		"hills":4.2,"sea":-9999.,"seed":43,"forest":.55,"dry":0.,"chill":420.,"snow":16.,
		"sun":Vector2(-.7,.75),"light":Vector3(.96,1.,1.05),"soft":.1,"dark":0.,"winter":1.,"pay":[2400,1500,900,500],"stars":[15000,30000,50000],"skill":1.}]
