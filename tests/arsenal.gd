extends RefCounted
# Checks of what he eats and what he shoots with (PART=arsenal): protein, vitamins and
# weight over the weeks, the guns, what is fixed to them, dirt and jams.
const L=preload("res://world/land.gd")
const Items=preload("res://life/items.gd")
const Body=preload("res://life/body.gd")
const Fight=preload("res://life/fight.gd")
const Loot=preload("res://life/loot.gd")
const Folk=preload("res://life/folk.gd")
const Figure=preload("res://life/figure.gd")
const Undead=preload("res://life/undead.gd")
const Recipes=preload("res://life/recipes.gd")
const FILE:="user://check_arsenal.save"
var t
var by
var dead
var g
var h
var s
var u
var dt:=1./60.

func _init(to):
	t=to
	by=load("res://tests/life.gd").new(to)
	dead=load("res://tests/undead.gd").new(to)

func run(tree:SceneTree):
	var t0=Time.get_ticks_msec()
	diets()
	lacks()
	weights()
	cooked()
	tables()
	var kept=Undead.share
	Undead.share=1.
	await dead_field(tree)
	guns()
	fittings()
	held()
	dirt()
	shortened()
	seen()
	screens()
	eaten()
	saved()
	Undead.share=kept
	for name in [FILE,FILE+".old"]:DirAccess.remove_absolute(name)
	print("Played arsenal ",Time.get_ticks_msec()-t0," ms")
	g.hud=null
	g.queue_free()
	await tree.process_frame

# --- Food -------------------------------------------------------------------------------

# So many days on the same daily meals: [id, how many of it].
func live(days:float,meals:Array,kcal:=-1.)->Body:
	var b=Body.new(4)
	var e=Body.calm()
	for h_ in int(days*24.):
		if h_%24==12:
			for m in meals:
				for k in int(m[1]):b.eat(Items.make(m[0]),0.,true)
				var rest=m[1]-int(m[1])
				if rest>0.:b.eat(Items.make(m[0],1,{"size":rest}),0.,true)
		if kcal>=0.:b.food=kcal
		b.water=.2
		b.tired=.2
		b.gut.clear()
		b.poison=0.
		b.tick(1.,e,Body.STAND)
	return b

func diets():
	var tins=live(12.,[["biscuits",3]],300.)
	var meat=live(12.,[["cooked_meat",.6]],300.)
	var both=live(12.,[["cooked_meat",.4],["cabbage",.35]],300.)
	print("Twelve days: biscuits %.2f %.2f, meat %.2f %.2f, meat and cabbage %.2f %.2f"%[tins.protein,tins.vitamin,meat.protein,meat.vitamin,both.protein,both.vitamin])
	t.test(tins.protein<.35 and tins.vitamin<.2,"biscuits alone lack both")
	t.test(meat.protein>.9 and meat.vitamin<.3,"meat alone lacks the vitamins")
	t.test(both.protein>.8 and both.vitamin>.8,"a little of each is enough")
	t.test(not live(3.,[["biscuits",3]],300.).troubles().any(func(q):return q.id in ["protein","vitamin","thin"]),"three days of biscuits do no harm")
	var ids=tins.troubles().map(func(q):return q.id)
	t.test("vitamin" in ids and "protein" in ids,"both are told, with what helps")
	var pale=live(12.,[["cooked_meat",.6]],300.)
	for i in 3:pale.eat(Items.make("rosehip"),0.)
	t.test(pale.vitamin>meat.vitamin+.5,"a few rosehips make up for it")
	var pill=meat.vitamin
	t.test(meat.dose("vitamins") and meat.vitamin>pill+.1,"so do pills")

func lacks():
	var well=Body.new(4)
	var poor=Body.new(4)
	poor.protein=0.
	poor.vitamin=0.
	t.test(poor.power()<well.power()*.8 and well.power()==1.,"without protein he is weaker")
	var days=func(b)->float:
		b.hurt("leg_l","sprain",0.)
		var n=0.
		while not b.wounds.is_empty() and n<900.:
			var p=[b.protein,b.vitamin]
			b.food=200.
			b.water=.2
			b.tired=.2
			b.tick(1.,Body.calm(),100.)
			b.protein=p[0]
			b.vitamin=p[1]
			n+=1.
		return n/24.
	var a=days.call(well)
	var c=days.call(poor)
	t.test(c>a*1.7,"a sprain takes %.1f days instead of %.1f"%[c,a])
	var chill=func(b)->float:
		var e=Body.calm()
		e.air=2.
		var n=0.
		while b.flu<=0. and n<40.:
			b.food=300.
			b.tick(.1,e,Body.STAND)
			n+=.1
		return n
	well=Body.new(4)
	poor=Body.new(4)
	poor.vitamin=0.
	a=chill.call(well)
	c=chill.call(poor)
	t.test(c<a*.9,"without vitamins he catches cold after %.1f hours, not %.1f"%[c,a])

func weights():
	var even=live(20.,[["cooked_meat",.4]],600.)
	t.test(absf(even.kilo-75.)<.1,"eating what he needs he keeps his weight")
	var thin=live(16.,[["cooked_meat",.4]],2000.)
	var fat=live(30.,[["cooked_meat",.4]],0.)
	print("Weight after 16 hungry days %.1f, after 30 fat ones %.1f"%[thin.kilo,fat.kilo])
	t.test(thin.kilo<66. and thin.kilo>50. and thin.power()<1.,"hungry weeks make him thin and weak")
	t.test(fat.kilo>88. and fat.kilo<100.,"always full he grows stout")
	var run_=func(b)->float:
		b.breath=1.
		var n=0.
		while b.breath>.1 and n<200.:
			b.breathe(.1,true,false)
			n+=.1
		return n
	t.test(run_.call(fat)<run_.call(Body.new(4)),"and is out of breath sooner")
	fat.kilo=104.
	thin.kilo=52.
	t.test(fat.warmth()>thin.warmth()+.2,"but he feels the cold less")
	t.test(thin.girth()<0. and fat.girth()>.03 and Body.new(4).girth()==0.,"it shows on him")
	var fig=Figure.new()
	var plain=fig.trunk(1.05)
	fig.girth=.045
	var round_=fig.trunk(1.05)
	t.test(round_[0]>plain[0]+.03 and is_equal_approx(fig.trunk(1.46)[0],Figure.bare_trunk(1.46)[0]),"around the waist, not at the shoulders")
	var old=Body.new(4)
	var from=old.pack()
	for k in ["protein","vitamin","kilo"]:from.erase(k)
	var again=Body.new(5)
	again.unpack(from)
	t.test(again.kilo==75. and again.protein>.8,"an old save starts well fed")

func cooked():
	var known=0
	for id in Items.DEF:
		var d=Items.DEF[id]
		if d.get("prot",0)>0 or d.get("vit",0)>0:known+=1
		# Protein alone has four kilocalories a gram.
		if d.has("kcal") and d.get("prot",0)*4.>d.kcal*1.05:t.test(false,"%s has more protein than it can"%id)
	t.test(known>=45,"%d foods hold protein or vitamins"%known)

func tables():
	var bad=[]
	for id in Fight.GUN:
		if not Items.DEF.has(id) or not Items.DEF.has(Fight.GUN[id].ammo) or not Fight.EMPTY.has(Fight.GUN[id].ammo):bad.append(id)
		if not load("res://life/hunt.gd").ARMS.has(id):bad.append(id)
	for id in Fight.FIT:
		if not Items.DEF.has(id) or not Folk.WORTH.has(id):bad.append(id)
		for gun in Fight.FIT[id]:
			if not Fight.GUN.has(gun):bad.append(gun)
	t.test(bad.is_empty() and Fight.GUN.size()==7,"seven guns and what fits them: %s"%[bad])
	# What a police station holds, over many of them.
	var got={}
	var fitted=0
	var dirty=true
	for i in 600:
		for it in Loot.roll("police",Vector2(i*7.,900.),3.):
			got[it.id]=got.get(it.id,0)+it.n
			if Fight.GUN.has(it.id):
				dirty=dirty and it.dirt>.1 and it.dirt<.7
				if it.has("fit"):fitted+=1
	t.test(got.get("rifle",0)>5 and got.get("revolver",0)>5 and got.get("cartridges",0)>20 and got.get("silencer",0)>2,"police stations hold them: rifle %d, revolver %d, silencer %d in 600"%[got.get("rifle",0),got.get("revolver",0),got.get("silencer",0)])
	t.test(dirty and fitted>2,"guns that lay about are dirty, %d had something on"%fitted)
	t.test(Recipes.ALL.has("strap") and Recipes.ALL.has("gunlamp") and not Recipes.ALL.has("silencer"),"a strap and a lamp are made by hand, a silencer is not")

# --- Guns -------------------------------------------------------------------------------

func dead_field(tree:SceneTree):
	tree.root.size=Vector2i(896,414)
	g=load("res://coast.tscn").instantiate()
	tree.root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	await tree.process_frame
	h=g.hud
	s=g.life
	u=s.undead
	for name in [FILE,FILE+".old"]:DirAccess.remove_absolute(name)
	s.file=FILE
	s.dice.seed=9
	u.at_once=true
	g.on_action("life")
	g.climate.jump(2.45)
	s.time=g.climate.time
	dead.g=g
	dead.h=h
	dead.s=s
	dead.u=u
	dead.wild.g=g
	dead.wild.h=h
	dead.wild.s=s
	# Open ground with nothing in the line of fire.
	var from=Vector2(1700,-1500)
	for tries in 30:
		dead.field=L.find(from,12.,120,func(q):return t.flat(q) and L.dist(q)>40. and absf(L.road_at(q)[0])>25.)
		dead.stand(dead.field)
		if g.scene.solids_near(dead.field+Vector2(14,0),17.).all(func(o):return absf(o.y-dead.field.y)>o.z+1.2):break
		from=dead.field+Vector2(90,55)

func ready_gun(id:String,extra:={}):
	dead.stand(dead.field)
	var gun=Items.make(id,1,{"load":Fight.GUN[id].holds})
	gun.merge(extra,true)
	s.bag=[gun,Items.make(Fight.GUN[id].ammo,30)]
	s.hunt.arm=id
	s.body.protein=.85
	return s.bag[0]

# Shots until one of them at so many metres lies, over eight of them.
func needs(id:String,far:float,extra:={})->float:
	var n=0
	for k in 8:
		var gun=ready_gun(id,extra)
		var z=dead.put(Vector2(far,0))
		for i in 25:
			if not u.list.has(z):break
			z.mood="idle"
			z.p=dead.field+Vector2(far,0)
			z.pace=0.
			gun.load=2
			gun.dirt=0.
			gun.erase("jam")
			s.fight.rest=0.
			s.fight.filling=0.
			s.fight.fire(Vector2.RIGHT,1.)
			n+=1
	return n/8.

func guns():
	for id in ["revolver","sawn","rifle"]:
		dead.stand(dead.field)
		s.bag=[Items.make(id,1,{"load":0}),Items.make(Fight.GUN[id].ammo,20)]
		s.hunt.take_up(id)
		s.fight.fire(Vector2.RIGHT,1.)
		var empty=s.fight.filling>0.
		dead.play(6.)
		t.test(empty and s.fight.loaded(id)==Fight.GUN[id].holds and s.fight.rounds(id)==20-Fight.GUN[id].holds,"the %s is loaded"%id)
	var near={}
	var away={}
	for id in Fight.GUN:
		near[id]=needs(id,5.)
		away[id]=needs(id,18.)
	print("Shots for one at 5 m ",near," at 18 m ",away)
	# Two shots on the average (400 tries); eight tries stray a little to either side of it.
	t.test(near.sawn<=2.5 and away.sawn>8.,"the short shotgun is for close by")
	t.test(near.rifle<=1.6 and away.rifle<=2.2 and away.rifle<away.pistol,"the rifle for far off")
	t.test(near.revolver<=near.pistol,"a revolver hits harder than a pistol")
	# Two in a row.
	var both=0
	for k in 12:
		var gun=ready_gun("rifle")
		var a=dead.put(Vector2(4,0))
		var b=dead.put(Vector2(5.6,0))
		var was=[a.hp,b.hp]
		s.fight.fire(Vector2.RIGHT,1.)
		if (a.hp<was[0] or not u.list.has(a)) and (b.hp<was[1] or not u.list.has(b)):both+=1
	t.test(both>=5,"a rifle bullet goes through the first: %d of 12"%both)
	ready_gun("rifle")
	s.fight.fire(Vector2.RIGHT,1.)
	var left=s.bag[0].load
	s.fight.fire(Vector2.RIGHT,1.)
	t.test(s.bag[0].load==left and s.fight.bolt>0.,"the bolt is worked before the next shot")
	dead.play(1.5)
	s.fight.fire(Vector2.RIGHT,1.)
	t.test(s.bag[0].load==left-1,"then it shoots again")

func fittings():
	var gun=ready_gun("rifle")
	var parts=["scope","silencer","gunlamp","strap","choke"]
	for id in parts:s.bag.append(Items.make(id))
	var before=Items.weight([gun])
	var plain=s.fight.stats("rifle")
	for id in parts:
		var part=s.find(id)
		if not s.fight.home_of(id).is_empty():s.fight.attach(part)
	t.test(gun.fit.size()==4 and s.has("choke") and not s.has("scope"),"scope, silencer, lamp and strap go on a rifle, a choke does not")
	var with=s.fight.stats("rifle")
	t.test(with.far>plain.far+15. and with.spread<plain.spread and with.loud<plain.loud*.3 and s.fight.slow("rifle")>1.2,"farther, finer, quieter, slower to aim")
	t.test(s.fight.lamp() and g.has_lamp(),"the lamp on it lights the way")
	t.test(Items.weight([gun])<before,"on a strap it weighs less")
	s.wild.din=0.
	s.fight.fire(Vector2.RIGHT,1.)
	t.test(gun.fit.silencer==Items.DEF.silencer.uses-1 and s.wild.din<200.,"the silencer wears, and few hear it")
	gun.fit.silencer=1
	dead.play(1.6)
	s.fight.fire(Vector2.RIGHT,1.)
	t.test(not gun.fit.has("silencer"),"until it falls apart")
	s.fight.detach(gun)
	t.test(not gun.has("fit") and s.has("scope") and s.has("gunlamp") and s.has("strap") and not s.fight.lamp(),"off again, and in the bag")
	var wide=needs("shotgun",20.)
	var tight=needs("shotgun",20.,{"fit":{"choke":1}})
	t.test(tight<wide,"a choke tells at 20 m: %.1f shots, not %.1f"%[tight,wide])
	# Through the glass.
	gun=ready_gun("rifle",{"fit":{"scope":1}})
	s.fight.ahead=0.
	s.hunt.aiming=true
	s.hunt.way=Vector2.RIGHT
	for i in 60:s.fight.look_ahead(dt)
	t.test(s.fight.ahead>12. and s.outlook()>1.5,"he sees farther the way he aims")
	s.hunt.aiming=false
	for i in 60:s.fight.look_ahead(dt)
	t.test(s.fight.ahead==0. and s.outlook()==1.,"and back")

func dirt():
	var gun=ready_gun("pistol",{"dirt":0.})
	for i in 40:
		gun.load=8
		s.fight.rest=0.
		s.fight.filling=0.
		s.fight.fire(Vector2.RIGHT,1.)
	t.test(gun.dirt>.35 and gun.dirt<.6 and not gun.has("jam"),"forty shots leave dirt: %.2f"%gun.dirt)
	t.test(s.fight.jam_chance({"id":"pistol","dirt":.3,"left":500})==0. and s.fight.jam_chance({"id":"pistol","dirt":.95,"left":500})>.2,"only a dirty one jams")
	t.test(s.fight.jam_chance({"id":"revolver","dirt":1.,"left":10})==0.,"a revolver never does")
	gun.dirt=1.
	for i in 60:
		if gun.has("jam"):break
		gun.load=8
		s.fight.rest=0.
		s.fight.fire(Vector2.RIGHT,1.)
	var n=gun.load
	t.test(gun.has("jam"),"it jams")
	s.fight.rest=0.
	s.fight.fire(Vector2.RIGHT,1.)
	t.test(not gun.has("jam") and gun.load==n and s.fight.rest>1.,"clearing it costs time, not a round")
	gun.dirt=.8
	t.test(not s.fight.can_clean(gun),"nothing to clean it with")
	s.bag.append_array([Items.make("rag",2),Items.make("fat")])
	s.fight.clean(gun)
	t.test(gun.dirt<.25 and gun.dirt>.1 and not s.has("fat"),"tallow does it halfway")
	s.bag.append(Items.make("gun_oil"))
	gun.dirt=.8
	s.fight.clean(gun)
	t.test(gun.dirt<.05 and s.find("gun_oil").left==Items.DEF.gun_oil.uses-1 and not s.has("rag"),"oil does it well")

func shortened():
	var gun=ready_gun("shotgun",{"fit":{"choke":1,"gunlamp":1},"load":1})
	t.test(not s.fight.can_saw(gun),"not without a saw")
	s.bag.append(Items.make("saw"))
	s.start("sawoff",gun)
	t.test(not s.doing.is_empty(),"sawing takes a while")
	s.doing.left=0.
	s.finish()
	t.test(gun.id=="sawn" and gun.load==1 and gun.fit.keys()==["gunlamp"] and s.has("choke") and s.hunt.arm=="sawn","the barrel is short, what does not fit is in the bag")

# A gun stays where it is between two shots, both hands on it, and no throat comes into the bang.
func held():
	var m=g.walker.motion
	var f=g.walker.figure
	var restless=[]
	var loose=[]
	var mixed=[]
	for id in Fight.GUN:
		var gun=ready_gun(id)
		gun.load=99
		f.hold(id)
		var z=dead.put(Vector2(6,0))
		var low=INF
		var high=-INF
		var off=0.
		for shot in 3:
			gun.dirt=0.
			gun.erase("jam")
			s.fight.rest=0.
			z.hp=60.
			s.hunt.hold()
			s.hunt.point(Vector2.RIGHT)
			for k in 90:
				if k==30:
					s.hunt.pull=1.
					s.hunt.point(Vector2.RIGHT)
					u.throats.said.clear()
					s.hunt.loose()
					for sort in ["see","pain"]:u.throats.cry(z,sort)
					if not u.throats.said.is_empty():mixed.append(id)
				s.hunt.poised=maxf(0.,s.hunt.poised-dt)
				if s.hunt.aiming:s.hunt.poised=8.
				s.show_body(dt)
				m.tick(dt)
				u.throats.tick(dt)
				if shot==0 and k<30:continue
				var hand=f.place(6,f.FIST_R+Vector3(f.span,0,0))
				low=minf(low,hand.y)
				high=maxf(high,hand.y)
				off=maxf(off,f.place(5,f.FIST_L-Vector3(f.span,0,0)).distance_to(f.spot("fore")))
			if u.throats.said.is_empty():mixed.append(id+" never")
		if high-low>.14:restless.append("%s %.2f"%[id,high-low])
		if off>.03:loose.append("%s %.2f"%[id,off])
	t.test(restless.is_empty(),"between two shots the gun stays up %s"%[restless])
	t.test(loose.is_empty(),"and both hands stay on it %s"%[loose])
	t.test(mixed.is_empty(),"the dead cry out behind the bang, not into it %s"%[mixed])
	s.hunt.poised=0.
	u.throats.clear()

# --- On the screen ----------------------------------------------------------------------

func seen():
	var fig=g.walker.figure
	var built=0
	for id in Fight.GUN:
		for up in ["","_up"]:
			fig.hold(id+up)
			var bare=fig.tool.mesh.surface_get_array_len(0)
			var fits=Fight.FIT.keys().filter(func(f):return id in Fight.FIT[f])
			fig.hold(id+up+"+"+"+".join(fits))
			if fig.tool.mesh.surface_get_array_len(0)>bare and bare>20:built+=1
	t.test(built==Fight.GUN.size()*2,"every gun is seen in hand, with what is on it")
	ready_gun("rifle",{"fit":{"scope":1}})
	t.test(s.hunt.look()=="rifle+scope","the figure knows it")
	s.show_body(dt)
	t.test(g.walker.motion.arm=="shotgun","held like a long gun")
	s.body.kilo=104.
	s.dress()
	t.test(fig.girth>.03,"a stout man looks it")
	s.body.kilo=75.
	s.dress()
	t.test(fig.girth==0.,"and slim again")

func screens():
	var gun=ready_gun("rifle",{"dirt":.6})
	s.bag.append_array([Items.make("scope"),Items.make("rag"),Items.make("gun_oil"),Items.make("vitamins")])
	var scr=h.life_screen
	var words=func(i):return scr.uses(i).map(func(q):return q[0])
	t.test("TEMİZLE" in words.call(gun) and "SİLAHA TAK" in words.call(s.find("scope")) and "KULLAN" in words.call(s.find("vitamins")),"cleaning, fitting and pills have their buttons")
	var glass=s.find("scope")
	s.start("attach",glass)
	s.doing.left=0.
	s.finish()
	t.test(gun.get("fit",{}).has("scope") and "PARÇALARI SÖK" in words.call(gun) and scr.worth(gun).contains("dürbün") and scr.worth(gun).contains("kirli"),"the card says what is on it and how dirty it is")
	t.test(scr.worth(Items.make("beans")).contains("24 g protein") and scr.worth(Items.make("rosehip")).contains("vitamin %260"),"food says what is in it")
	t.test(scr.worth(Items.make("cooked_meat",1,{"size":.4})).contains("78 g"),"by its size")
	var wide=true
	for id in Fight.GUN:
		var all=ready_gun(id,{"dirt":.6,"fit":{"gunlamp":1}})
		s.bag.append_array([Items.make("rag"),Items.make("gun_oil"),Items.make("saw")])
		if scr.uses(all).size()>6:wide=false
	t.test(wide,"at most six buttons on a gun")
	s.body.vitamin=.1
	s.body.protein=.1
	s.body.kilo=54.
	var ids=s.troubles().map(func(q):return q.id)
	t.test("vitamin" in ids and "protein" in ids and "thin" in ids,"the signs come up")
	scr.open="body"
	t.test(scr.lines().any(func(l):return l.get("bars",false)) and scr.lines().filter(func(l):return l.has("sign")).size()>=3,"and stand on the body page")
	scr.close()

func eaten():
	ready_gun("pistol")
	s.body.protein=.3
	s.body.vitamin=.3
	s.body.food=1500.
	var stew_bag=[Items.make("meat",1,{"born":s.time}),Items.make("cabbage",1,{"born":s.time}),Items.make("clean_water",1,{"full":1.})]
	s.bag=stew_bag
	var n=s.larder.stew()
	var pot=s.find("stew")
	t.test(n>0 and pot.prot>20 and pot.vit>25,"a stew keeps what went into it: %d g, %%%d a bowl"%[pot.get("prot",0),pot.get("vit",0)])
	var was=[s.body.protein,s.body.vitamin]
	s.start("eat",pot)
	s.doing.left=0.
	s.finish()
	t.test(absf(s.body.protein-was[0]-pot.prot/50./8.)<.02 and s.body.vitamin>was[1]+.02,"and gives it back")
	var milk=Items.make("milk",1,{"full":.9,"born":s.time})
	s.bag=[milk]
	s.body.water=1.5
	was=s.body.protein
	s.sip(milk)
	t.test(s.body.protein>was+.05,"milk counts too")
	s.body.kilo=82.
	s.body.protein=.2
	s.revive()
	t.test(s.body.kilo==82. and s.body.protein>=.45,"after a fall he is who he was, a little fed")

func saved():
	var gun=ready_gun("rifle",{"dirt":.31,"fit":{"scope":1,"silencer":17}})
	s.body.kilo=68.5
	s.body.vitamin=.42
	s.save()
	s.body.kilo=75.
	s.body.vitamin=.9
	s.bag=[]
	s.unpack(s.read())
	gun=s.find("rifle")
	t.test(not gun.is_empty() and is_equal_approx(gun.dirt,.31) and gun.fit.silencer==17 and s.body.kilo==68.5 and s.body.vitamin==.42,"guns and body are kept in the save")
