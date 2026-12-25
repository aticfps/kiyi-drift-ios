extends RefCounted
# Checks of what the army left (PART=army): the base under the ground, what lies in it and
# how seldom, armour, goggles, binoculars, bad air, burst fire and the grenade.
const L=preload("res://world/land.gd")
const Items=preload("res://life/items.gd")
const Loot=preload("res://life/loot.gd")
const Fight=preload("res://life/fight.gd")
const Hunt=preload("res://life/hunt.gd")
const Blast=preload("res://life/blast.gd")
const Kit=preload("res://life/kit.gd")
const Folk=preload("res://life/folk.gd")
const Plans=preload("res://world/plans.gd")
const Rooms=preload("res://world/rooms.gd")
const Undead=preload("res://life/undead.gd")
const FILE:="user://check_army.save"
const NEW:=["helmet","gasmask","nvg","heatgog","plate_vest","camo_top","camo_legs","combat_boots","army_pack","filter","batteries","binoculars","field_radio","medkit","ration","carbine","smg","mil_rounds","grenade","bayonet"]
var t
var g
var s
var base:={}

func _init(to):
	t=to

func run(tree:SceneTree):
	var t0=Time.get_ticks_msec()
	find()
	plan()
	things()
	seldom()
	voices()
	g=load("res://coast.tscn").instantiate()
	tree.root.add_child(g)
	await tree.process_frame
	g.set_physics_process(false)
	g.set_process(false)
	s=g.life
	s.file=FILE
	g.on_action("life")
	await tree.process_frame
	armour()
	goggles()
	binoculars()
	burst()
	grenade()
	care()
	inside()
	saved()
	s.file=""
	for name in [FILE,FILE+".old"]:DirAccess.remove_absolute(name)
	print("Played army ",Time.get_ticks_msec()-t0," ms")
	g.hud=null
	g.queue_free()
	await tree.process_frame

# --- The base ---------------------------------------------------------------------------

func find():
	var all=[]
	for x in range(-6,7):
		for y in range(-6,7):
			for o in L.Landmark.of_square(Vector2i(x,y)):if o.kind=="vault":all.append(o)
	var near=all.filter(func(o):return o.p.length()<1500.)
	t.test(all.size()>=2 and all.size()<30 and near.is_empty(),"underground bases are few and none is at the start (%d)"%all.size())
	base=all[0]
	var steep=0.
	var bad=0
	for o in all:
		var at=func(x:float,z:float)->Vector2:return o.p+Vector2(x,z).rotated(o.yaw)
		var deep=L.y(at.call(0.,-10.))
		if absf(L.y(at.call(0.,25.))-deep-L.Landmark.DEEP)>.5 or absf(L.y(at.call(0.,-1.))-deep)>.5:bad+=1
		for k in 54:steep=maxf(steep,absf(L.y(at.call(0.,25.-k*.5))-L.y(at.call(0.,24.5-k*.5)))*2.)
		if absf(L.road_at(o.p)[0])<20. or L.dist(o.p)<6.:bad+=1
	t.test(bad==0 and steep<.5,"every one lies two floors down, and the way there can be walked (%.2f)"%steep)

func plan():
	var P=base.p+Vector2(0,-11.).rotated(base.yaw)
	var c=load("res://world/chunk.gd").new()
	var house=null
	for x in 3:
		for y in 3:
			if house!=null:continue
			c=load("res://world/chunk.gd").new()
			c.build(Vector2i(floori(P.x/64.)-1+x,floori(P.y/64.)-1+y))
			for q in c.props:if q.kind=="house" and q.plan=="vault":house=q
	t.test(house!=null,"a house stands in the pit")
	if house==null:return
	var b=house.get("build",{})
	if b.is_empty():b=house
	t.test(b.floors==2 and Plans.outs(b).all(func(o):return not o.get("window",false)),"two floors, a door and not one window")
	var kinds={}
	var rooms={}
	for f in 2:
		var p=Plans.plan(b,f)
		for r in p.rooms:rooms[r.k]=true
		for q in p.things:
			kinds[q.k]=true
	t.test(["arsenal","command","quarters","decon","plant"].all(func(k):return rooms.has(k)),"each room has its purpose: %s"%[rooms.keys()])
	t.test(["bunk","console","gunrack","ammo","genset","suits"].all(func(k):return kinds.has(k)),"and what belongs in it: %s"%[kinds.keys()])

# --- What there is ----------------------------------------------------------------------

func things():
	var bad=[]
	for id in NEW:
		var d=Items.DEF.get(id,{})
		if d.is_empty() or not Folk.WORTH.has(id):bad.append(id)
		if d.has("slot") and not d.slot in Items.SLOTS:bad.append(id)
	for table in [Loot.VAULT,Loot.ARMY,Loot.GUNS,Loot.SUITS,Loot.WARD,Loot.SIGNALS]:
		for id in table:if not Items.DEF.has(id):bad.append(id)
	for kind in ["bunk","console","maptable","genset","cistern","gunrack","ammo","suits"]:
		if not Plans.SIZE.has(kind):bad.append(kind)
	t.test(bad.is_empty(),"everything new is known everywhere: %s"%[bad])
	for id in ["carbine","smg"]:
		var gun=Fight.GUN[id]
		t.test(Hunt.ARMS.has(id) and Fight.EMPTY.has(gun.ammo) and gun.holds>=20,"%s loads %d"%[id,gun.holds])

# A sound that is not there only shows on a phone: without one nothing is played here.
func voices():
	var bank=load("res://drive/effects.gd").BANK
	var feet=load("res://drive/tread.gd").bank()
	var find_=RegEx.create_from_string("fx\\.(play_sound|layer)\\(")
	# Any word in the first argument that is no key of a table and nothing compared with.
	var word=RegEx.create_from_string("(==|!=|in \\[[^\\]]*|get\\()?\"([a-z_0-9]+)\"(:)?")
	var bad=[]
	var n=0
	for dir in ["res://","res://drive","res://life","res://world"]:
		for f in DirAccess.get_files_at(dir):
			if not f.ends_with(".gd"):continue
			var text=FileAccess.get_file_as_string(dir.path_join(f))
			for m in find_.search_all(text):
				var end=m.get_end()
				var deep=0
				while end<text.length() and (deep>0 or not text[end] in [",",")"]):
					deep+=int(text[end] in ["(","[","{"])-int(text[end] in [")","]","}"])
					end+=1
				for w in word.search_all(text.substr(m.get_end(),end-m.get_end())):
					if w.get_string(1)!="" or w.get_string(3)!="":continue
					n+=1
					if not bank.has(w.get_string(2)) and not feet.has(w.get_string(2)):bad.append(f+":"+w.get_string(2))
	t.test(n>120 and bad.is_empty(),"every sound that is asked for exists (%d): %s"%[n,bad])
	# The names a gun puts together or keeps in a table.
	var blast=Blast.new()
	var names=["tail_room","tail_town","tail_wood","tail_open","case0","case1","case2"]
	for id in Fight.GUN:names.append(blast.voice(id))
	for kind in ["blade","wood","iron","point","fist","kick"]:names.append(Fight.knock(kind))
	for table in [blast.LAND,blast.LOAD]:
		for row in table.values():
			for x in row:
				if x is String:names.append(x)
				elif x is Array and x[1]!="":names.append(x[1])
	blast.free()
	names=names.filter(func(x):return not bank.has(x) and not feet.has(x))
	t.test(names.is_empty(),"every gun has all of its sounds: %s"%[names])

# How many of a thing so many searched places hold.
func count(kind:String,n:int)->Dictionary:
	var got={}
	for k in n:
		for i in Loot.roll(kind,Vector2(k*37.,k*11.),20.):got[i.id]=got.get(i.id,0)+1
	return got

func seldom():
	var rare=["nvg","heatgog","carbine","smg","grenade","plate_vest","gasmask"]
	var homes={}
	for kind in ["house","car","BAKKAL","garage","police","school"]:
		var got=count(kind,400)
		for id in got:homes[id]=homes.get(id,0)+got[id]
	t.test(rare.all(func(id):return not homes.has(id)),"none of it lies in homes, cars and shops")
	var truck=count("army_truck",800)
	t.test(rare.all(func(id):return not truck.has(id)) and truck.has("ration") and truck.has("helmet"),"an army truck has the plain things only")
	var vault=count("vault",800)
	var sum=0.
	for id in vault:sum+=vault[id]
	t.test(rare.all(func(id):return vault.has(id)) and vault.heatgog/sum<.03 and vault.nvg/sum<.04 and vault.ration/sum>.05,"a base has all of it, the best seldom (%.1f%% night glasses)"%(100.*vault.nvg/sum))
	var worn=0
	var empty=0
	var n=0
	for k in 1500:
		for i in Loot.roll("vault",Vector2(k*31.,-k*7.),20.):
			if i.id=="gasmask":
				n+=1
				if i.filter<=0.:empty+=1
			if i.id=="plate_vest" and i.get("hole",0.)>.05:worn+=1
	t.test(n>20 and empty>0 and empty<n and worn>0,"some filters are used up, some plates cracked (%d of %d, %d)"%[empty,n,worn])

# --- On him -----------------------------------------------------------------------------

func place(ids:Array=[]):
	s.bag=[]
	s.body.worn={}
	s.body.wounds=[]
	s.body.health=1.
	s.body.breath=1.
	s.over=""
	s.home={}
	s.doing={}
	s.hunt.arm=""
	for id in ids:s.body.worn[Items.DEF[id].slot]=s.creative.thing(id)
	s.dress()

func armour():
	place(["tee"])
	var bare=s.fight.covered("chest")
	var open=s.kit.stopped("chest")
	place(["camo_top","plate_vest","helmet","camo_legs","combat_boots"])
	t.test(bare<.1 and s.fight.covered("chest")>.7 and s.fight.covered("head")>.7 and s.fight.covered("arm_l")<.3,"plates keep teeth from the chest, not from the arms")
	var shot=s.kit.stopped("chest")
	t.test(open==1. and shot<.4 and s.kit.stopped("leg_l")==1.,"a bullet loses two thirds in them (%.2f)"%shot)
	for k in 5:s.kit.stopped("chest")
	t.test(s.body.worn.coat.hole>.7 and s.kit.stopped("chest")>.7,"and every hit cracks them more")
	place(["camo_top","camo_legs"])
	g.walker.going=0.
	var still=s.kit.camouflage()
	g.walker.going=2.
	t.test(still<s.kit.camouflage() and s.kit.camouflage()<1.,"spotted cloth hides him, most when he stands still")
	place(["army_pack"])
	var with=s.room()
	place(["pack"])
	t.test(with>s.room()+4.,"the army's pack holds the most")

func goggles():
	place(["nvg"])
	g.hud.mode="foot"
	t.test("goggles" in g.hud.looks.row("foot"),"goggles have their switch")
	g.on_action("goggles")
	t.test(s.kit.sight()==Kit.NIGHT and s.lamplit(),"on: he sees in the dark")
	s.creative.on=false
	var was=s.body.worn.face.charge
	for k in 60:s.kit.step(1.)
	t.test(s.body.worn.face.charge<was,"they use their charge")
	g.pixel_style=false
	g.paint()
	t.test(g.pixel.visible and g.sight==Kit.NIGHT,"their picture shows whatever style he chose")
	s.body.worn.face.charge=.0001
	for k in 60:s.kit.step(1.)
	g.paint()
	t.test(s.kit.sight()==Kit.PLAIN and not s.kit.lit and not g.pixel.visible,"empty: dark again")
	g.pixel_style=true
	g.show_pixels()
	s.bag=[Items.make("batteries"),{"id":"nvg","n":1,"charge":0.}]
	t.test(s.kit.uses(s.bag[1]).size()==1,"new batteries go in")
	s.kit.act(s.bag[1])
	t.test(s.bag.size()==1 and s.bag[0].charge==1.,"and they are full")
	place(["heatgog"])
	s.kit.toggle()
	g.paint()
	t.test(s.kit.sight()==Kit.WARM and g.walker.figure.material.get_shader_parameter("warm")==1.,"the others show what is warm")
	s.kit.toggle()
	g.paint()
	t.test(g.walker.figure.material.get_shader_parameter("warm")==0.,"and it ends with them")

func binoculars():
	place([])
	s.bag=[Items.make("binoculars")]
	s.start("kit","gaze")
	t.test(s.kit.gazing,"he raises the glasses")
	var from=g.walker.hero.p
	for k in 120:s.step(1./60.,Vector2(1.,0.),false)
	t.test(g.walker.hero.p.distance_to(from)<.05 and s.kit.lead(1.).length()>Kit.FAR-.5,"looks %d m farther, and stands still"%Kit.FAR)
	t.test(s.kit.heard!="","and is told what is there: %s"%s.kit.heard)
	s.start("kit","gaze")
	for k in 60:s.kit.lead(1./60.)
	t.test(not s.kit.gazing and s.kit.gaze==0.,"puts them down again")

func burst():
	place([])
	s.bag=[s.creative.thing("smg"),s.creative.thing("rounds")]
	s.creative.on=false
	s.hunt.take_up("smg")
	var gun=s.find("smg")
	gun.load=7
	gun.dirt=0.
	s.hunt.aiming=true
	for k in 3:
		s.fight.rest=0.
		s.fight.fire(Vector2.UP,1.)
	t.test(gun.load==0 and gun.left==Items.DEF.smg.uses-7,"three leave it at a pull, then what is left")
	s.fight.filling=0.
	s.hunt.arm=""

func grenade():
	place([])
	s.bag=[Items.make("grenade",3)]
	s.hunt.take_up("grenade")
	t.test("grenade" in s.fight.arms() and s.hunt.ready(),"a grenade in hand")
	var far=0.
	s.hunt.hold()
	s.hunt.pull=1.
	s.hunt.loose()
	t.test(s.hunt.flying.size()==1 and s.bag[0].n==2,"thrown")
	if s.hunt.flying.is_empty():return
	var f=s.hunt.flying[0]
	# Over open ground: it springs back from a tree, and his aim wavers by chance.
	f.solids=[]
	var secs=0.
	while not s.hunt.flying.is_empty() and secs<8.:
		s.hunt.fly(f,1./60.)
		secs+=1./60.
		far=Vector2(f.p.x,f.p.z).distance_to(s.here())
	t.test(absf(secs-Hunt.FUSE)<.2 and far>5.,"goes off after %.1f s, %d m away"%[secs,far])
	var at=s.here()+Vector2(6.,0.)
	s.body.health=1.
	s.kit.blast(at,L.y(at))
	var hurt=1.-s.body.health
	s.body.health=1.
	s.body.wounds=[]
	s.kit.blast(s.here()+Vector2(1.5,0.),L.y(s.here()))
	t.test(hurt<.15 and 1.-s.body.health>.35,"near him it tears him apart (%.2f), at six metres hardly"%(1.-s.body.health))
	s.over=""
	s.blaze.clear()

func care():
	place([])
	s.bag=[Items.make("medkit")]
	s.body.hurt("arm_l","deep",.4)
	s.kit.act("heal")
	t.test(s.body.wounds[0].dirt<=.01 and s.body.wounds[0].band==1 and s.body.cures.painkiller>0. and s.bag[0].left==3,"the army's kit cleans, wraps and eases")

# --- Under the ground -------------------------------------------------------------------

func inside():
	place([])
	s.creative.on=false
	var p=base.p+Vector2(0,-8.).rotated(base.yaw)
	g.scene.update(p,90.)
	g.scene.finish()
	g.walker.start(g,p)
	for k in 200:
		OS.delay_msec(10)
		s.house.step(.25,p)
		if s.house.inside:break
	t.test(s.house.inside and s.kit.buried(),"he stands in the base")
	if not s.house.inside:return
	g.climate.jump(1.5)
	s.time=g.climate.time
	for k in 40:s.kit.shade(.1)
	g.lights.torch=false
	g.paint()
	t.test(g.lights.dark>.9 and s.mind.in_the_dark(),"at noon it is night in there")
	# One whose air went bad.
	var key=s.house.key_of(s.house.s)
	var seed_=0
	for k in 60:
		if hash([key,L.SEED])%100>=30:break
		seed_+=1
		s.house.s=s.house.s.duplicate()
		s.house.s.p+=Vector2(1.,0.)
		key=s.house.key_of(s.house.s)
	s.kit.aired.clear()
	s.house.floor_=1
	var bad=s.kit.air()
	s.house.floor_=0
	t.test(bad>.9 and s.kit.air()>.2 and s.kit.air()<bad,"the air is foul, below less than above")
	s.house.floor_=1
	s.body.health=1.
	for k in 100:s.kit.suffer(.1)
	var hurt=1.-s.body.health
	t.test(hurt>.05 and hurt<.2,"ten seconds of it cost %.2f"%hurt)
	place(["gasmask"])
	for k in 100:s.kit.suffer(.1)
	t.test(s.body.health==1. and s.body.worn.face.filter<1.,"not with a mask, which uses its filter")
	s.body.worn.face.filter=0.
	s.kit.suffer(.1)
	t.test(s.body.health<1.,"an empty one is none")
	s.time+=Kit.AIRING[1]/24.+.01
	t.test(s.kit.air()==0.,"hours after the door was opened one can breathe")
	s.house.drop()
	t.test(not s.kit.buried() and s.kit.air()==0.,"outside all is well")

func saved():
	place(["gasmask"])
	s.body.worn.face.filter=.37
	s.bag=[s.creative.thing("field_radio")]
	s.kit.aired={"x":1.25}
	s.kit.lit=true
	var kept=bytes_to_var(var_to_bytes(s.pack()))
	s.kit.clear()
	s.unpack(kept)
	t.test(s.kit.aired=={"x":1.25} and s.kit.lit and s.body.worn.face.filter==.37 and s.has("field_radio"),"all of it is kept")
	s.kit.clear()
