extends RefCounted
# Yarıştan önce: hava yarış boyunca nasıl gidecek ve hangi lastik daha iyi. Uydurma yoktur: tahmin
# yarışın kendi tarifini baştan oynatır (race/sky.gd ahead), öneri lastikleri pistin kendi
# ızgarasında dener (race/skin.gd).
const Kit=preload("res://cars/kit.gd")
const Makes=preload("res://drive/makes.gd")
const Crust=preload("res://race/skin.gd")
const L=preload("res://world/land.gd")
# Dört yolun ızgaradaki ve havadaki karşılığı.
const ROADS:=[["Kuru",{}],["Islak",{"wet":.95,"rain":.7}],["Kar",{"lying":9.}],["Toprak",{"soil":true,"wet":.35}]]
# Ortalama yarış hızı, m/s: bir turun kaç saniye süreceği.
const PACE:=15.

static func build(car:String,code:String,tyre:int)->String:
	var b=Kit.read(car+"#"+code)
	b.tyre=tyre
	return Kit.write(car,b)

# Bir lastiğin bir yerdeki tutuşu; drive/handling.gd ile aynı sayılar, tek satırda.
static func hold(m:Dictionary,skin,c:Color,speed:float,ground:float)->float:
	var got=skin.touch(c,speed,m.get("rain",0.),m.get("winter",0.),m.get("loose",0.))
	var snow=L.covered(skin.lying)*(1.-m.get("winter",0.))*(1.-.38*got[1])
	var x=ground*(1.+m.get("loose",0.)*(1.-smoothstep(1.06,1.25,ground)))
	var g=m.get("grip",[1.,1.])
	return (g[0]+g[1])*.5*(1.-.44*snow)*lerpf(x,1.,snow)*lerpf(got[0],1.,snow*.4)*(1.-.012*got[3])

static func like(of:Dictionary)->Object:
	var s=Crust.new()
	s.hard=not of.get("soil",false)
	s.wet=of.get("wet",0.)
	s.rain=of.get("rain",0.)
	s.glaze=of.get("glaze",0.)
	s.lying=of.get("lying",0.)
	return s

static func sky_word(k:Dictionary)->String:
	if k.hail>.15:return "Dolu"
	if k.fall>.5 and k.blind>.35:return "Tipi"
	if k.fall>.05:return "Kar yağışı"
	if k.rain>.88:return "Sağanak"
	if k.rain>.42:return "Yağmur"
	if k.rain>.05:return "Hafif yağmur"
	if k.mist>.4:return "Sis"
	return "Bulutlu" if k.cloud>.45 else "Açık"
# Yolun hali ve göstergedeki rengi.
static func road_word(k:Dictionary,hard:bool)->Array:
	if k.lying>1.5:return ["karlı yol",Crust.SNOW]
	if k.glaze>.3:return ["buzlu yol",Crust.ICY]
	if k.wet>.6:return ["birikintiler" if hard else "çamur",Crust.WATER if hard else Crust.MUDDY]
	if k.wet>.18:return ["ıslak yol",Crust.DAMP]
	return ["kuru yol" if k.glaze<.1 else "yer yer buz",Crust.DRY if k.glaze<.1 else Crust.ICY]

static func moments(d:Dictionary,long:float,free:bool)->Array:
	var out=[["ŞİMDİ",0.]]
	if free:
		for i in 3:out.append(["%d. DAKİKA"%(i+1),60.*i+30.])
	elif d.get("sprint",false):out.append_array([["YOLUN ORTASI",long/PACE*.5],["YOLUN SONU",long/PACE]])
	else:
		for i in d.laps:out.append(["%d. TUR"%(i+1),long/PACE*(i+.5)])
	return out

# {"slots": [ad, gök, yol, renk], "tyres": [{"marks","score"}...], "best": önerilen}
static func advise(game)->Dictionary:
	var data=game.track_data()
	var store=game.store
	var car=Kit.base(game.mine())
	var code=Kit.code(game.mine())
	var track=game.circuit.track
	var times=moments(data,track.lap,store.d.mode=="free")
	var sky=game.sky.ahead(times.map(func(w):return w[1]))
	var out={"slots":[],"tyres":[],"best":0}
	var skins=[]
	for i in times.size():
		var k=sky[i]
		k.glaze=maxf(k.glaze,.2*smoothstep(-1.,-5.,k.air))
		var road=road_word(k,data.kind==3)
		out.slots.append([times[i][0],sky_word(k),road[0],road[1]])
		if i==0:continue
		var s=like(k)
		for p in ["track","rows","step","cells","groove","stain"]:s.set(p,game.skin.get(p))
		s.hard=data.kind==3
		skins.append(s)
	# Pistten örnek yerler: virajlar daha çok sayılır.
	var spots=[]
	for i in 40:
		var r=int((i+.5)*game.skin.rows/40.)
		var along=track.first+r*game.skin.step
		var bend=absf(track.bend_at(along))
		spots.append([game.skin.read(along,clampf(game.skin.groove[r]/track.half_at(along),-.9,.9)),smoothstep(.004,.02,bend)+.25,lerpf(24.,14.,smoothstep(.004,.03,bend))])
	var count=Kit.SLOTS.tyre.opts.size()
	var ground=L.GROUND[data.kind].x
	var table=[]
	for v in count:
		var m=Makes.kind(build(car,code,v))
		var sum=0.
		var all=0.
		for s in skins:
			for p in spots:
				sum+=sqrt(hold(m,s,p[0],p[2],ground))*p[1]
				all+=p[1]
		out.tyres.append({"score":sum/all,"marks":[]})
		table.append(ROADS.map(func(r):return hold(m,like(r[1]),Color(.5,.1,0.,0.),17.,L.GROUND[1].x if r[1].has("soil") else L.GROUND[3].x)))
	for k in ROADS.size():
		var column=table.map(func(row):return row[k])
		for v in count:out.tyres[v].marks.append(1+roundi(4.*inverse_lerp(column.min(),column.max(),column[v])))
	var on=int(Kit.read(car+"#"+code).get("tyre",0))
	for v in count:if out.tyres[v].score>out.tyres[out.best].score:out.best=v
	# Takılı olan ya da fabrika lastiği hemen hemen aynıysa değiştirmeye değmez.
	for v in [0,on]:if out.tyres[v].score>out.tyres[out.best].score*.994:out.best=v
	return out
