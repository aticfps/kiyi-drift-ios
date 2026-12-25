extends SceneTree
# Havanın kendisi: aynı tarif her cihazda aynı hava, eşitleme, pistin iklimi, rekorların yeri ve
# havanın sürüşe etkisi.
#   godot --headless --path . --script tests/weather.gd
var bad:=0
func ok(what:String,good:bool,more:=""):
	if not good:bad+=1
	print(("  tamam  " if good else "  HATA   ")+what+("  "+more if more!="" else ""))

func _init():
	var Skies=load("res://race/sky.gd")
	var L=load("res://world/land.gd")
	var all=load("res://race/tracks.gd").LIST
	var tracks=[]
	for d in all:
		var t=load("res://race/track.gd").new()
		t.build(d)
		tracks.append(t)
	L.use(tracks[0])
	print("Aynı hava")
	for id in ["coming","storm","hail","blizzard"]:
		var two=[]
		for k in 2:
			var s=Skies.new()
			s.begin(all[0],Skies.plan(all[0],{"how":"manual","sky":id,"hour":2,"season":1},99))
			var flashes=[]
			for i in 30*90:
				s.tick(1./30.,true)
				if not s.weather.sky.now.is_empty() and s.weather.sky.age==0.:flashes.append(i)
			two.append([s.state(),flashes,s.weather.sky.count])
		ok(id+": iki cihaz bire bir",two[0]==two[1],"ıslak %.2f, %d çakma"%[two[0][0].wet,two[0][2]])
	# Yarışın ortasında katılan, gelen durumla aynı yere oturur.
	var host=Skies.new()
	var recipe=Skies.plan(all[0],{"how":"manual","sky":"storm","hour":2,"season":1},7)
	host.begin(all[0],recipe)
	for i in 30*40:host.tick(1./30.,true)
	var guest=Skies.new()
	guest.begin(all[0],JSON.parse_string(JSON.stringify(recipe)))
	guest.take(JSON.parse_string(JSON.stringify(host.state())))
	for i in 30*20:
		host.tick(1./30.,true)
		guest.tick(1./30.,true)
	ok("sonradan eşitlenen",absf(host.weather.wetness-guest.weather.wetness)<.001 and absf(host.weather.blind-guest.weather.blind)<.01 and host.gale.distance_to(guest.gale)<.5 and absf(host.grip(20.,1.25)-guest.grip(20.,1.25))<.002)
	print("Pistlerin iklimi")
	for d in all:
		var seen={}
		var home=0
		for i in 600:
			var p=Skies.plan(d,{"how":"track"},i)
			seen[p.sky]=seen.get(p.sky,0)+1
			home+=int(Skies.record(d,p)==d.id)
		var fits=true
		for k in seen:fits=fits and k in d.home.skies
		if d.snow>2.:fits=fits and not "rain" in seen and not "storm" in seen
		ok(d.id,fits and seen.size()==d.home.skies.size() and home>200,"%d çeşit, %%%d eski rekorun yolu"%[seen.size(),home/6])
	var every={}
	for i in 600:every[Skies.plan(all[1],{"how":"random"},i).sky]=true
	ok("rastgele hepsini görür",every.size()==Skies.SKIES.size())
	print("Her hava, her pist, her saat ve mevsim")
	var wrong=[]
	for d in all:
		L.use(tracks[all.find(d)])
		for s in Skies.SKIES:
			for q in 4:
				var p=Skies.plan(d,{"how":"manual","sky":s.id,"hour":q+1,"season":q},q*31+5)
				var sky=Skies.new()
				sky.begin(d,p)
				var w=sky.weather
				var fell=[w.rain,w.snowfall,w.hail,w.dust,w.mist]
				var good=sky.degrees()>=s.air[0]-1. and sky.degrees()<=s.air[1]+1.
				match s.id:
					"clear","cloudy":good=good and fell[0]+fell[1]+fell[2]<.02
					"drizzle","rain","flood","storm":good=good and fell[0]>.15 and fell[1]<.05
					"hail":good=good and fell[2]>.3
					"snow","blizzard":good=good and fell[1]>.3 and sky.lying>6.
					"gale":good=good and (fell[3]>.2 or d.snow>2.)
					"fog":good=good and fell[4]>.4
					"ice":good=good and w.glaze>.5
				if not good:wrong.append("%s/%s/%d %d° %s"%[d.id,s.id,q,sky.degrees(),str(fell)])
	ok("adının dediği yağar, sıcaklığı uyar",wrong.is_empty(),"\n".join(wrong.slice(0,12)))
	print("Sürüş")
	L.use(tracks[0])
	var far={}
	var held={}
	for id in ["clear","rain","flood","hail","ice","snow","gale"]:
		var sky=Skies.new()
		sky.begin(all[0],Skies.plan(all[0],{"how":"manual","sky":id,"hour":2,"season":0},3))
		# Düzlükte frene basınca.
		var sim=load("res://drive/handling.gd").new()
		sim.make("coupe")
		var from=tracks[0].place(-60.)
		sim.reset(from,Vector2.UP.angle_to(tracks[0].heading(-60.)))
		sim.v=Vector2.UP.rotated(sim.yaw)*18.
		sim.snow=sky.snow
		for i in 120*8:
			sim.slick=sky.grip(sim.v.length(),sim.ground.x)
			sim.step(1./120.,-1.,0.,false)
			if sim.v.length()<.5:break
		far[id]=from.distance_to(sim.p)
		held[id]=sky.grip(18.,1.25)
	print("  fren mesafesi 18 m/s: "+", ".join(far.keys().map(func(k):return "%s %.0f m"%[k,far[k]])))
	print("  tutuş: "+", ".join(held.keys().map(func(k):return "%s %.2f"%[k,held[k]])))
	ok("ıslakta daha uzun durur",far.rain>=far.clear and far.flood>=far.rain-.5 and far.ice>far.clear and far.snow>far.clear)
	ok("tutuş sırası",held.clear>held.rain and held.rain>=held.flood-.001 and held.flood>held.ice)
	# Yan rüzgâr yoldan iter.
	var pushed=[]
	for id in ["clear","gale"]:
		var sky=Skies.new()
		sky.begin(all[0],Skies.plan(all[0],{"how":"manual","sky":id,"hour":2,"season":0},3))
		var sim=load("res://drive/handling.gd").new()
		sim.make("van")
		sim.reset(tracks[0].place(-60.),Vector2.UP.angle_to(tracks[0].heading(-60.)))
		sim.v=Vector2.UP.rotated(sim.yaw)*18.
		for i in 180:
			sim.gale=Vector2(0.,sky.gale.length())
			sim.step(1./120.,.6,0.,false)
		pushed.append(absf(tracks[0].seek(sim.p)[7]))
	ok("yan rüzgâr iter",pushed[1]>pushed[0]+.3 and pushed[1]<6.,"1,5 saniyede %.1f m"%(pushed[1]-pushed[0]))
	var s=Skies.new()
	s.begin(all[0],Skies.plan(all[0],{"how":"manual","sky":"storm","hour":2,"season":0},3))
	var t=Time.get_ticks_usec()
	for i in 3000:s.tick(1./30.,true)
	print("  adım %.0f us, saniyede 30 kez"%((Time.get_ticks_usec()-t)/3000.))
	print("%d hata"%bad)
	quit(bad)
