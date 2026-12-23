extends RefCounted
# PART=skies: the kinds of storm, spells of heat, cold and fog, frost, and what they do.
const L=preload("res://world/land.gd")
const Climate=preload("res://world/climate.gd")
const Weather=preload("res://world/weather.gd")
const Exposure=preload("res://world/exposure.gd")
const Creative=preload("res://life/creative.gd")
const Items=preload("res://life/items.gd")
var t
var g
var s

func _init(to):
	t=to

func run(tree:SceneTree):
	calendar()
	g=load("res://coast.tscn").instantiate()
	tree.root.add_child(g)
	await tree.process_frame
	g.set_physics_process(false)
	places()
	tyres()
	s=g.life
	s.file=""
	preload("res://life/undead.gd").share=0.
	g.on_action("life")
	outside()
	told()
	await seen(tree)
	creative()
	g.queue_free()
	await tree.process_frame

func calendar():
	var home=L.SEED
	var kinds={}
	var again=0
	var spells={}
	var wrong=[]
	for seed in [home,11,777,90210]:
		L.SEED=seed
		var last=-1
		for h in 48:
			var w=Climate.wild_start(h)
			var k=Climate.kind_of(h)
			if h%8!=0 and k==last:again+=1
			last=k
			if w[0]>0.:
				kinds[k]=kinds.get(k,0)+1
				var season=Climate.season_of(w[0])
				if k==Climate.HAIL and season in [1,2]:wrong.append(["hail in",season])
		for n in 24:
			var q=Climate.spell_of(n)
			if not q[3]:continue
			spells[q[2]]=spells.get(q[2],0)+1
			var due=[Climate.HEAT,Climate.FOG,Climate.COLD,Climate.FOG][n%4]
			if q[2]!=due or Climate.days_at(q[0]+q[1]*.5)[due]<.5 or Climate.days_at(q[0]-.05)[due]>0. or q[0]+q[1]>(n+1)*Climate.SEASON_DAYS:wrong.append(q)
	L.SEED=home
	print("Storms by kind in 24 years ",kinds,", spells ",spells)
	t.test(kinds.size()==4 and again==0,"four kinds of storm, and none follows itself")
	t.test(wrong.is_empty() and spells.size()==3,"heat in summer, bitter cold in winter, fog between: %s"%[wrong])
	# The hottest and the coldest of eight years, and frost.
	var c=Climate.new()
	c.jump(0.)
	var hottest=-99.
	var coldest=99.
	var mornings=0
	var noons=0
	var summer=0.
	for k in int(Climate.YEAR*24.*4.):
		c.time=k/24.
		c.refresh()
		c.settle(1.)
		hottest=maxf(hottest,c.air)
		coldest=minf(coldest,c.air)
		if k%24==7 and c.rime[3]>.3:mornings+=1
		if k%24==14 and c.rime[3]>.3 and c.air>0.:noons+=1
		if c.season()==0:summer=maxf(summer,c.rime[3])
	print("Four years: %.1f to %.1f degrees, %d white mornings"%[coldest,hottest,mornings])
	t.test(hottest>31. and hottest<41. and coldest>-24. and coldest<-8.,"a heat wave is hot, a bitter spell is cold, neither beyond reason")
	t.test(mornings>=4 and noons==0 and summer==0.,"frost whitens some mornings and is gone by a mild noon")
	t.test(c.white()[3]>=c.depth[3] and c.white(1.)[3]>c.white()[3]+1.,"it is seen, and the snow that is waded through is not touched by it")
	var twice=Climate.new()
	twice.jump(18.3)
	c.jump(18.3)
	t.test(c.rime==twice.rime and c.kind==twice.kind,"the same date brings the same frost")

func made(kind:int,air:=22.,days:=[0.,0.,0.])->Array:
	var c=Climate.new()
	c.time=4.55
	c.forced=Creative.SKIES[4+kind] if kind<4 else [0.,0.,0.,0.,0]+days
	c.refresh()
	c.air=air
	return [c,Weather.new()]

func minutes(q:Array,m:float,damp:=.4,open:=.5)->Dictionary:
	var most={"rain":0.,"hail":0.,"dust":0.,"shove":0.,"mist":0.,"flash":0}
	for i in int(m*600.):
		q[1].tick(.1,q[0],Climate.MIDDLE,damp,open)
		for k in ["rain","hail","dust","mist"]:most[k]=maxf(most[k],q[1][k])
		most.shove=maxf(most.shove,q[1].shove.length())
	most.flash=q[1].sky.count
	return most

func places():
	var storm=minutes(made(Climate.STORM),10.)
	var hail=minutes(made(Climate.HAIL),10.)
	var gale=minutes(made(Climate.GALE),10.)
	var flood=minutes(made(Climate.FLOOD),10.)
	print("Ten minutes of each: ",storm,hail,gale,flood)
	t.test(hail.hail>.8 and storm.hail==0. and gale.hail==0. and flood.hail==0.,"hail falls in a hailstorm only")
	t.test(gale.dust>.5 and gale.rain<.15 and gale.flash==0 and storm.dust==0.,"a dry gale brings dust, no rain and no lightning")
	t.test(gale.shove>storm.shove and storm.shove>flood.shove*2.,"it blows hardest, a downpour hardly blows")
	t.test(minutes(made(Climate.HAIL,-8.),4.).hail<.01,"in frost there is no hail")
	var wet=made(Climate.HAIL)
	minutes(wet,3.)
	var lies=wet[1].pellets
	wet[0].forced=[0.,0.,0.,0.]
	wet[0].refresh()
	minutes(wet,12.)
	t.test(lies>.5 and wet[1].pellets<.05,"the stones lie for some minutes and melt: %.2f, %.2f"%[lies,wet[1].pellets])
	var fog=made(9,12.,[0.,0.,1.])
	var dry=made(9,12.,[0.,0.,0.])
	t.test(minutes(fog,3.).mist>.45 and minutes(dry,3.).mist<.05,"days of fog are thick at noon as well")
	t.test(Exposure.plain(fog[1])<.85 and Exposure.plain(dry[1])>.98,"and hide people and the dead from each other")
	# The land has its say.
	var damp=made(Climate.STORM)
	var arid=made(Climate.STORM)
	var a=minutes(damp,2.,1.,.1)
	var b=minutes(arid,2.,0.,1.)
	t.test(a.rain>=b.rain*1.05 and b.shove>a.shove and arid[1].moist<damp[1].moist and arid[1].speed>damp[1].speed,"damp valleys get more rain, open heights more wind")
	var shore=L.find(L.camps[0],40.,200,func(q):return L.shore_distance(q)>6. and L.shore_distance(q)<30.)
	var wood=L.find(L.camps[0],40.,200,func(q):return L.sample(q)[3]>.8 and L.shore_distance(q)>300. and L.sample(q)[9]<.1)
	var open=[]
	for p in [shore,wood]:
		g.felt_at=Vector2.INF
		g.feel(p)
		open.append(g.felt_open)
	t.test(shore!=Vector2.INF and wood!=Vector2.INF and open[0]>open[1]+.2,"the coast lies in the wind, a forest does not: %s"%[open])

func tyres():
	var w=Weather.new()
	var dry=Exposure.grip(w,20.,1.)
	w.wetness=1.
	var slow=Exposure.grip(w,8.,1.)
	var fast=Exposure.grip(w,34.,1.)
	var field=Exposure.grip(w,34.,0.)
	w.glaze=1.
	var ice=Exposure.grip(w,8.,1.)
	t.test(dry==1. and slow<.95 and slow>.8 and fast<slow-.15 and field==1. and ice<slow*.6 and ice>=.38,"wet roads grip less, at speed the tyres float, ice is worst: %s"%[[dry,slow,fast,field,ice]])
	var Handling=preload("res://drive/handling.gd")
	var kept=[]
	for slick in [1.,.5]:
		var sim=Handling.new()
		sim.slick=slick
		var p=L.camps[0]
		sim.reset(p,0.)
		sim.v=Vector2.UP*16.
		for i in 60:sim.step(1./120.,0.,1.,false)
		kept.append(absf(sim.v.angle_to(Vector2.UP)))
	t.test(kept[0]>kept[1]*1.1,"on ice the car goes straight on where it turned before: %s"%[kept])
	var c=made(Climate.STORM,-3.)
	c[1].wetness=.9
	c[0].forced=[0.,0.,0.,0.]
	c[0].refresh()
	c[0].air=-4.
	minutes(c,2.)
	t.test(c[1].glaze>.6,"a wet road freezes over")

func here(on:Vector2):
	g.aim=L.xyz(on)
	g.scene.update(on,90.)
	g.scene.finish()
	g.walker.hero.p=on
	s.at=on

func outside():
	var c=g.climate
	here(Creative.field())
	c.jump(4.5)
	s.time=c.time
	c.forced=Creative.SKIES[5]
	c.refresh()
	g.weather.reset(c)
	g.exposure.clear()
	g.weather.hail=1.
	s.body.wounds.clear()
	s.canopy=0.
	for i in 6000:
		g.weather.hail=1.
		g.exposure.tick(.1)
	var hurt=s.body.wounds.size()
	t.test(hurt>=1 and hurt<=3 and s.body.wounds.all(func(q):return q.kind=="bruise"),"hail leaves bruises, but no more than three: %d"%hurt)
	s.body.wounds.clear()
	g.exposure.clear()
	s.body.worn.hat=Items.make("helmet")
	for i in 3000:
		g.weather.hail=1.
		g.exposure.tick(.1)
	t.test(s.body.wounds.is_empty(),"none through a steel helmet")
	s.body.worn.erase("hat")
	g.exposure.clear()
	s.builds.cover_at(s.here())
	var free=Exposure.on_crop(g.weather,1.,0.)
	t.test(free>.3 and Exposure.on_crop(g.weather,1.,1.)==0.,"it shreds a crop in the open, not one under glass")
	# The car: small dents, hardly any harm.
	g.walker.active=false
	g.car.panels.repair()
	var harm=g.sim.damage
	for i in 2400:
		g.weather.hail=1.
		g.exposure.tick(.1)
	t.test(g.car.panels.dents.size()>2 and g.car.panels.dents.all(func(q):return q[2]<.81) and g.sim.damage-harm<.15,"the car gets dents, not a wreck: %d, %.2f"%[g.car.panels.dents.size(),g.sim.damage-harm])
	g.car.panels.repair()
	g.sim.damage=harm
	g.walker.active=true
	c.forced=[]
	c.refresh()
	g.weather.reset(c)

func told():
	var c=g.climate
	var names={}
	var hot=false
	for h in 60:
		var w=Climate.wild_start(h)
		if w[0]<1. or names.has(w[4]):continue
		c.jump(w[0]-.2)
		s.time=c.time
		names[w[4]]=" ".join(s.story.forecast())
	for n in 12:
		var q=Climate.spell_of(n)
		if q[3] and q[2]==Climate.HEAT:
			c.jump(q[0]+.4)
			s.time=c.time
			hot="SICAK DALGASI" in " ".join(s.story.forecast())
			g.weather.reset(c)
			s.notes.clear()
			g.exposure.clear()
			g.exposure.notice()
			g.exposure.notice()
			t.test(s.notes.size()==1 and "Sıcak" in s.notes[0][0],"the beginning of a heat wave is told once")
			break
	t.test(names.size()==4 and "dolu" in names[Climate.HAIL] and "kuru" in names[Climate.GALE] and "sağanak" in names[Climate.FLOOD] and hot,"the radio names what is coming")

func seen(tree:SceneTree):
	var c=g.climate
	var Sound=preload("res://world/skysound.gd")
	var place=Sound.survey(s.here(),c)
	place.merge({"rain":.4,"snow":0.,"severe":.6,"gust":.5,"wind":.4,"car":0.,"roof":0.,"tin":false,"drafty":false,"hail":1.},true)
	var out=Sound.mix(place)
	place.car=1.
	var car=Sound.mix(place)
	place.hail=0.
	t.test(out.hail>.2 and out.stones==0. and car.stones>.3 and Sound.mix(place).stones==0.,"hail is heard on the ground and on the roof of a car")
	var counts=[]
	for k in [4,5,6,7]:
		c.forced=Creative.SKIES[k]
		c.refresh()
		g.weather.reset(c)
		for i in 400:g.weather.tick(.1,c,Climate.MIDDLE,.3)
		g.hud.mode="foot"
		g.hud.refresh()
		counts.append([g.hud.rain_count(),g.hud.hail_count(),g.hud.air.visible])
		await tree.process_frame
		t.test(g.outlook().contains(["Şiddetli fırtına","Dolu","Kuru","Sağanak"][k-4]),"it is called by its name: "+g.outlook())
	t.test(counts.all(func(q):return q[2]) and counts[1][1]>40 and counts[0][1]==0 and counts[3][0]>counts[0][0],"each storm has its own look: %s"%[counts])
	c.forced=[]
	c.refresh()
	g.weather.reset(c)

func creative():
	var r=s.creative
	r.on=true
	var bad=[]
	for k in Creative.SKIES.size():
		r.rules.sky=k
		r.apply()
		var want=Creative.SKIES[k]
		if k>0 and (g.climate.severe!=want[2] or want.size()>4 and (g.climate.kind!=want[4] or [g.climate.heat,g.climate.bitter,g.climate.fog]!=want.slice(5,8))):bad.append(k)
	t.test(bad.is_empty() and Creative.SKY_NAMES.size()==Creative.SKIES.size(),"every sky can be had in the creative mode: %s"%[bad])
	r.rules.sky=0
	r.apply()
	r.on=false
	t.test(g.climate.forced.is_empty(),"and the calendar comes back")
