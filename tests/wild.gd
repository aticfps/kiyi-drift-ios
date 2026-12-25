extends RefCounted
# Checks of hunting and fishing, run by tests/check.gd (PART=wild): where animals live, what
# they notice, bow and spear, wolves, snares, tracks, fishing, swimming and food put by.
const L=preload("res://world/land.gd")
const Items=preload("res://life/items.gd")
const Beasts=preload("res://life/beasts.gd")
const Limbs=preload("res://life/limbs.gd")
const Wild=preload("res://life/wild.gd")
const Hunt=preload("res://life/hunt.gd")
const Angling=preload("res://life/angling.gd")
const Larder=preload("res://life/larder.gd")
const Builds=preload("res://life/builds.gd")
const Works=preload("res://life/works.gd")
const Loot=preload("res://life/loot.gd")
const Life=preload("res://life/life.gd")
const Body=preload("res://life/body.gd")
var t
var by
var g
var h
var s
var dt:=1./60.
# Open ground far from everything, dry and flat.
var field:=Vector2.ZERO

func _init(to):
	t=to
	by=load("res://tests/life.gd").new(to)

func run(tree:SceneTree):
	var t0=Time.get_ticks_msec()
	tables()
	places()
	fish_tables()
	body_in_water()
	print("Tables ",Time.get_ticks_msec()-t0," ms")
	await played(tree)

# --- Tables -----------------------------------------------------------------------------

func tables():
	var bad=[]
	for id in Works.RECIPES:
		var r=Works.RECIPES[id]
		for f in r.from:
			if not Items.DEF.has(f[0]) and not Builds.EITHER.has(f[0]) and f[0]!="water":bad.append(f[0])
		if not Items.DEF.has(Works.Recipes.gives(id)):bad.append(id)
	for table in [Larder.ROAST,Larder.SALTED,Larder.DRIED]:
		for id in table:
			for q in [id,table[id]]:
				if not Items.DEF.has(q) or not Items.DEF[q].has("days") or not Items.DEF[q].has("kcal"):bad.append(q)
	for table in [Loot.HOME,Loot.KITCHEN,Loot.SHOP,Loot.PLACE.boat[5]]:
		for id in table:
			if not Items.DEF.has(id):bad.append(id)
	t.test(bad.is_empty(),"every recipe, dish and find is a known thing: %s"%[bad])
	var shapes=true
	for kind in Beasts.WHAT.size():
		for male in [false,true]:
			var b=Beasts.body(kind,male)
			var box=b.mesh.get_aabb()
			var tall=box.end.y
			var tris=b.mesh.surface_get_array_index_len(0)/3
			if box.position.y<-.02 or tall<.2 or tall>2.5 or tris>1600 or absf(box.get_center().x)>.03:
				shapes=false
				print("Body ",Beasts.WHAT[kind].name," ",box," ",tris)
	t.test(shapes,"every animal stands on the ground, is lifesize and light to draw")
	t.test(Larder.pace(-10.)<.2 and is_equal_approx(Larder.pace(15.),1.) and Larder.pace(30.)>2.5,"frost keeps food, heat spoils it")
	var a=Items.make("fish",1,{"size":.4,"name":"Alabalık"})
	var b=Items.make("fish",1,{"size":.9,"name":"Alabalık"})
	var bag=[]
	Items.put(bag,a)
	Items.put(bag,b)
	t.test(bag.size()==2 and absf(Items.weight(bag)-1.3)<.001 and Items.label(a).begins_with("Alabalık"),"fish keep their own size and name")
	t.test(Items.label(Items.make("dried_fish",1,{"size":1.,"name":"Turna"})).begins_with("Kuru turna"),"a dried one is called so")

# --- Where they live --------------------------------------------------------------------

func places():
	var count=[]
	count.resize(Beasts.WHAT.size())
	count.fill(0)
	var same=true
	var fair=true
	var moved=0.
	var herds=0
	for x in range(-13,14):
		for y in range(-13,14):
			var c=Vector2i(x*3,y*3)
			var q=Wild.draw_up(c)
			if q.is_empty():continue
			herds+=1
			count[q.kind]+=1
			if herds%9==0 and var_to_str(Wild.draw_up(c))!=var_to_str(q):same=false
			for p in q.points:
				# Dogs and cats do live between the houses.
				if L.dist(p)<3. or not q.kind in [Beasts.DOG,Beasts.CAT] and not L.nearest_node(p).is_empty() and L.nearest_node(p).p.distance_to(p)<20.:fair=false
			if herds<40:moved+=Wild.route(q,3.1).distance_to(Wild.route(q,3.6))
	print("Herds in 729 cells: ",herds," deer rabbit boar wolf partridge duck ",count," move in 12 h ",roundi(moved/39.)," m")
	t.test(same and fair,"herds follow from the place and keep out of water and houses")
	t.test(herds>140 and herds<340 and count.min()>0 and count[Beasts.WOLF]<count[Beasts.DEER],"game is about but not everywhere, wolves are rare")
	t.test(moved/39.>12.,"they wander")
	t.test(Beasts.awake(Beasts.DEER,6.) and not Beasts.awake(Beasts.DEER,13.) and Beasts.awake(Beasts.BOAR,23.) and not Beasts.awake(Beasts.WOLF,12.),"each has its hours")

func shore(sea:bool)->Vector2:
	for i in 60000:
		var q=Vector2(sin(i*1.3),cos(i*2.1))*(300.+i*.2)
		var d=L.dist(q)
		if d>.5 and d<1.3 and L.salty(q)==sea and L.shore_distance(q)<4. and L.shore_distance(q-L.shore_normal(q)*16.)<-12. and absf(L.road_at(q)[0])>25. and L.slope(q).length()<.3:return q
	return Vector2.INF

func fish_tables():
	var lake=shore(false)
	var sea=shore(true)
	t.test(Angling.water_of(lake)=="lake" and Angling.water_of(sea)=="sea","lake and sea are told apart")
	var name_of=func(p:Vector2,time:float)->String:
		var row=Angling.odds(p,time)
		return Angling.FISH[row.find(row.max())].name
	var seen={}
	for p in [lake,sea]:
		for season in 4:
			for hour in [6.,12.,19.,1.]:seen[name_of.call(p,season*8+3.+hour/24.)]=1
	print("The likeliest fish by water, season and hour: ",seen.keys())
	t.test(seen.size()>=5,"what bites changes with water, season and hour")
	var some=Angling.odds(lake,3.5)
	var row=Angling.odds(sea,3.5)
	var mixed=false
	for k in row.size():mixed=mixed or row[k]>0. and some[k]>0.
	t.test(not mixed and Angling.odds(lake,20.5)[4]<Angling.odds(lake,3.02)[4],"no sea fish in lakes; catfish bite on summer nights")

func body_in_water():
	var hours=[]
	for warm in [4.,12.,23.]:
		var b=by.person(["tee","jeans","sneakers"])
		var e=Body.calm()
		e.air=warm
		e.sea=warm
		e.deep=.92
		var hour=0.
		while b.core>35. and hour<6.:
			b.tick(.02,e,560.)
			hour+=.02
		hours.append(snappedf(hour,.01))
	print("Hours swimming until 35 degrees in water of 4, 12 and 23: ",hours)
	t.test(hours[0]>.1 and hours[0]<.7 and hours[0]<hours[1] and hours[2]>2.5,"icy water chills through in minutes, summer water hardly")

# --- Played -----------------------------------------------------------------------------

func play(seconds:float):by.play(g,seconds)

func stand(p:Vector2,time:=-1.):
	for part in [s.wild,s.hunt,s.angling]:part.clear()
	s.wild.show()
	s.hunt.show()
	if time>=0.:
		g.climate.jump(time)
		s.time=time
	g.weather.reset(g.climate)
	g.weather.wind=Vector2.ZERO
	s.stop()
	s.home={}
	s.swimming=false
	s.wet_to=0.
	s.numb=0.
	s.under=0.
	s.over=""
	s.fires.clear()
	s.body=Body.new(4)
	for id in ["shirt","jeans","boots"]:s.body.worn[Items.DEF[id].slot]=Items.make(id)
	g.walker.motion.stance=""
	g.walker.lift=0.
	g.walker.hero.p=p
	g.walker.velocity=Vector2.ZERO
	g.walker.going=0.
	g.hud.reset_input()
	g.view_on_foot(0.,true)
	g.scene.update(p,70.)
	s.wild.look=99.
	s.sense=0.
	s.feel()

# One herd of so many at this place, alive.
func herd(kind:int,at:Vector2,n:=1)->Dictionary:
	var q={"kind":kind,"n":n,"points":[at,at,at,at,at,at],"seed":5}
	s.wild.herds.clear()
	s.wild.plans[Vector2i(7000,kind)]=q
	return s.wild.raise(Vector2i(7000,kind),q,n,at)

func bare_field()->Vector2:
	for i in 5000:
		var q=Vector2(sin(i*1.3),cos(i*2.1))*(1500.+i*1.7)
		var v=L.sample(q)
		if v[1]>90. and v[3]<.15 and v[9]<.05 and v[4]<.05 and absf(v[7])>90. and L.slope(q).length()<.08 and L.nearest_node(q).p.distance_to(q)>500.:return q
	return Vector2.ZERO

func played(tree:SceneTree):
	var t0=Time.get_ticks_msec()
	tree.root.size=Vector2i(896,414)
	g=load("res://coast.tscn").instantiate()
	tree.root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	await tree.process_frame
	h=g.hud
	s=g.life
	s.dice.seed=4
	g.on_action("life")
	field=bare_field()
	senses()
	gaits()
	films()
	falls()
	deeds()
	struck()
	at_the_bank()
	day_out()
	engines()
	bow()
	spear_and_boar()
	wolves()
	traps_and_tracks()
	fishing()
	swimming()
	food()
	keeping()
	print("Played hunting ",Time.get_ticks_msec()-t0," ms")
	g.hud=null
	g.queue_free()
	await tree.process_frame

func senses():
	stand(field,3.3)
	var a=herd(Beasts.DEER,field+Vector2(30,0)).list[0]
	a.yaw=-PI*.5
	var w=s.wild
	var still=w.notice(a,field)
	g.walker.going=2.3
	var walking=w.notice(a,field)
	g.walker.going=5.
	var running=w.notice(a,field)
	g.walker.going=.8
	var slow=w.notice(a,field)
	g.weather.wind=Vector2(1.,0.)
	var smelt=w.notice(a,field)
	g.weather.wind=Vector2(-1.,0.)
	var upwind=w.notice(a,field)
	g.weather.wind=Vector2.ZERO
	print("A deer 30 m off notices him at: still ",roundi(still)," slow ",roundi(slow)," walking ",roundi(walking)," running ",roundi(running)," down the wind ",roundi(smelt)," against it ",roundi(upwind)," m")
	t.test(still<slow and slow<walking and walking<running and running>55.,"standing still hides, running is heard far off")
	t.test(smelt>50. and upwind<smelt*.75,"the wind carries his scent")
	# Behind it, stalking against the wind, he comes within bow range.
	var close=0
	for k in 8:
		stand(field,3.3)
		var q=herd(Beasts.DEER,field+Vector2(24,0)).list[0]
		q.yaw=PI*.5
		q.aim=q.yaw
		q.neck=-1.
		g.walker.going=.8
		var fled=false
		for i in 40:
			w.mind(w.herds.values()[0],q,field)
			q.yaw=PI*.5
			if q.mood=="flee":fled=true
		if not fled:close+=1
	t.test(close>=6,"creeping up from behind works: %d of 8"%close)
	stand(field,3.3)
	var pack=herd(Beasts.DEER,field+Vector2(18,4),3)
	t.touch(h,5,Vector2(136,h.size.y-91),true)
	t.drag(h,5,Vector2(136,h.size.y-91)+Vector2(80,0))
	play(3.)
	t.touch(h,5,Vector2.ZERO,false)
	t.test(pack.scared and pack.list.all(func(q):return q.mood=="flee" and q.p.distance_to(field)>28.),"running at them, the whole herd bolts")
	stand(field,3.3)
	pack=herd(Beasts.PARTRIDGE,field+Vector2(5,0),4)
	w.alarm(pack,pack.list[0],field)
	play(1.)
	t.test(pack.list.all(func(q):return q.air>1.5),"birds take off")
	# Taken away: nothing comes out of thin air in sight, and a scared herd stays away.
	w.look=0.
	var c=Vector2i((field/Wild.CELL).floor())
	for k in w.cells(field,200.):w.plans[k]={"kind":Beasts.RABBIT,"n":2,"points":[field,field,field,field,field,field],"seed":1}
	w.herds.clear()
	w.gather(field)
	t.test(w.herds.values().all(func(q):return q.list.all(func(b):return b.p.distance_to(field)>Wild.UNSEEN)),"nothing appears in plain sight")
	w.herds.clear()
	for k in w.cells(field,200.):w.shy[k]=s.time
	w.gather(field)
	t.test(w.herds.is_empty(),"a place just scared empty stays empty")
	w.plans.clear()
	# What a busy place costs.
	stand(field,3.3)
	pack=herd(Beasts.DEER,field+Vector2(40,0),4)
	for k in [Beasts.BOAR,Beasts.RABBIT,Beasts.DUCK]:
		var q={"kind":k,"n":5,"points":[field,field,field,field,field,field],"seed":k}
		w.plans[Vector2i(7001,k)]=q
		w.raise(Vector2i(7001,k),q,5,field+Vector2(30,k*7))
	var spent=[]
	for i in 400:
		var t1=Time.get_ticks_usec()
		w.step(dt)
		spent.append(Time.get_ticks_usec()-t1)
	spent.sort()
	print("A step with 19 animals: median ",spent[200]," us, p99 ",spent[396]," us, max ",spent[399]," us")
	w.herds.clear()
	w.plans.clear()

# What they do with their legs: no faster than their kind, gathering speed, turning in an arc,
# feet that stay where they are put.
func gaits():
	var w=s.wild
	var told=[]
	var fast=true
	var smooth=true
	var tires=true
	var slides=true
	for kind in Beasts.WHAT.size():
		if Beasts.flies(kind):continue
		stand(field,12.45)
		var q=herd(kind,field+Vector2(12,0))
		var a=q.list[0]
		a.size=1.
		a.yaw=-PI*.5
		a.aim=a.yaw
		var what=Beasts.WHAT[kind]
		var pace=Beasts.PACE[kind]
		w.alarm(q,a,field)
		var top=0.
		var late=0.
		var up=0.
		var hardest=0.
		var gone=0.
		for i in 20*120:
			var v=a.speed
			var yaw=a.yaw
			var from=a.p
			a.wait=6.
			# Always just behind it.
			w.clock+=1./120.
			a.think=fposmod(a.think-1./120.,.2)
			a.off=a.p-Vector2.UP.rotated(a.zig)*5. if i>360 else field
			w.go(q,a,1./120.)
			top=maxf(top,a.speed)
			gone=maxf(gone,from.distance_to(a.p)*120.)
			hardest=maxf(hardest,(a.speed-v)*120.)
			if up==0. and a.speed>what.run*.8:up=i/120.
			if absf(angle_difference(yaw,a.yaw))*120.*v>pace.grip*1.15 and v>1.:
				if smooth:print(what.name," turns too hard ",absf(angle_difference(yaw,a.yaw))*120.*v," at ",v," step ",i," road ",L.drive_dist(a.p))
				smooth=false
			if i>17*120:late=maxf(late,a.speed)
		if top>what.run*1.01 or top<what.run*.75 or gone>what.run*1.05:fast=false
		if hardest>pace.push*1.02 or up<.4:
			smooth=false
			print(what.name," gathers speed by ",hardest,", 80% after ",up)
		if late>what.run*.92 and pace.burn<12.:tires=false
		# At a walk and a trot the foot goes back as fast as the body goes on.
		var form=Beasts.body(kind).form
		form.stride=pace.stride
		Limbs.ready_(form)
		for n in ["walk","trot"]:
			form.miss=0.
			for i in 24:Limbs.moment(form,n,i/24.)
			# Hopping it lands where it can.
			if form.miss>form.hip*(.08 if n=="walk" else .2) and kind!=Beasts.RABBIT:
				slides=false
				print(what.name," slides at a ",n,": ",form.miss/form.hip)
		told.append("%s %d km/h (80%% after %.1f s, later %d)"%[what.name,roundi(top*3.6),up,roundi(late*3.6)])
	print("In flight: ",", ".join(told))
	t.test(fast,"no animal runs faster than its kind")
	t.test(smooth,"they gather speed and turn in an arc")
	t.test(tires,"nobody runs flat out for long")
	t.test(slides,"their feet do not slide over the ground")
	t.test(Beasts.WHAT.all(func(o):return o.run<=13. and o.walk<=1.4) and Beasts.gait(0,1.1)==1. and Beasts.gait(0,3.3)<1.3 and Beasts.gait(0,9.)==2.,"walk, trot and run are three gaits")

# How low the lowest corner of an animal is in one row of its film.
func lowest(im:Image,ar:Array,row:int)->float:
	var rows=[]
	for j in Limbs.JOINTS:rows.append(im.get_pixel(j*3+1,row))
	var low=9.
	for i in ar[0].size():
		var v=ar[0][i]
		var a=rows[int(ar[4][i].x+.01)]
		var y=a.r*v.x+a.g*v.y+a.b*v.z+a.a
		var w=ar[5][i].x
		if w<.999:
			a=rows[int(ar[4][i].y+.01)]
			y=y*w+(a.r*v.x+a.g*v.y+a.b*v.z+a.a)*(1.-w)
		low=minf(low,y)
	return low

# What lies ready in life/gaits.res is what life/limbs.gd would work out.
func films():
	var ready_=Limbs.ready_made()
	var stale=[]
	var sunk=[]
	for kind in Beasts.WHAT.size():
		for male in ([false,true] if kind in Wild.SEXED else [false]):
			var body=Beasts.body(kind,male)
			var form=body.form
			form.stride=Beasts.PACE[kind].stride
			Limbs.ready_(form)
			var im=Limbs.picture(ready_,Limbs.key(kind,male))
			var one=PackedFloat32Array()
			one.resize(Limbs.JOINTS*12)
			for n in Limbs.CLIPS:
				if n.trim_suffix("_") in ["fall","tumble"]:continue
				var i=Limbs.CLIPS[n][1]/3
				var q=Limbs.still_of(form,n,i)
				Limbs.write(form,q,Limbs.place(form,q),one,0)
				for x in range(0,Limbs.JOINTS*3,7):
					var c=im.get_pixel(x,Limbs.CLIPS[n][0]+i)
					for k in 4:if absf(c[k]-one[x*4+k])>.004+absf(c[k])*.002:stale.append([form.name,n,x])
			var ar=body.mesh.surface_get_arrays(0)
			for n in ["stand","graze","walk","alert"]:
				var low=lowest(im,ar,Limbs.CLIPS[n][0])
				if absf(low)>.035:sunk.append([form.name,n,snappedf(low,.001)])
	t.test(stale.is_empty(),"the films that lie ready are up to date (deney/v3_hayvan/yaz.gd) %s"%[stale.slice(0,5)])
	t.test(sunk.is_empty(),"whoever stands stands on the ground %s"%[sunk.slice(0,5)])
	t.test(s.wild.mats.all(func(m):return m==null or m.next_pass!=null and m.next_pass.get_shader_parameter("film")==m.get_shader_parameter("film")),"the dark line moves with the animal")

# Struck down it comes to lie with its back to the viewer and not in what stands there.
func falls():
	stand(field)
	var eye=Vector2(g.camera.basis.z.x,g.camera.basis.z.z).normalized()
	var good=true
	for k in 8:
		for ran in [false,true]:
			var pack=herd(Beasts.DEER,field+Vector2(9,0))
			var a=pack.list[0]
			a.yaw=k*TAU/8.+.1
			a.speed=8. if ran else 0.
			var from=a.p
			s.wild.fell(pack,a)
			var c=s.wild.dead.back()
			# The legs point the way it did not fall.
			var legs=Vector2.RIGHT.rotated(a.yaw)*(1. if not c.how.ends_with("_") else -1.)
			if legs.dot(eye)>.02 or c.how.begins_with("tumble")!=ran:good=false
			var far=c.p.distance_to(from)
			if far<.2 or far>2.6 or (c.p-from).dot(Vector2.UP.rotated(a.yaw))<(.8 if ran else -.4):good=false
			# At first it is drawn where it stood.
			var off=s.wild.gones[Beasts.DEER*2+(1 if c.male else 0)][c.how].rotated(c.yaw)*c.size
			if (c.p+s.wild.falling[c.p][1]-off).distance_to(from)>.02:good=false
	var same=true
	for kind in Beasts.COATS:
		for k in 12:
			s.wild.dead.clear()
			var pack=herd(kind,field+Vector2(9,0))
			var a=s.wild.beast(kind,field+Vector2(9,0),k*31+kind)
			pack.list=[a]
			var coat=Beasts.tint(kind,a.tone)*a.tone
			s.wild.fell(pack,a)
			var c=s.wild.dead.back()
			var now=s.wild.coat_of(c)
			if absf(now.r-coat.r)+absf(now.g-coat.g)+absf(now.b-coat.b)>.001 or Wild.seed_of(c.tone)!=Wild.seed_of(a.tone):same=false
	t.test(same,"dead it wears the coat it had alive")
	t.test(good,"it falls over with its back to the viewer, at a run over its own legs")
	s.wild.dead.clear()
	var pack=herd(Beasts.DEER,field+Vector2(9,0))
	var a=pack.list[0]
	a.speed=8.
	a.yaw=0.
	var old=g.scene.chunks.values()[0]
	var wall=Vector3(a.p.x,a.p.y-1.7,.9)
	for c in g.scene.chunks.values():
		if g.scene.solids_near(a.p,30.).any(func(o):return c.solids.has(o)):old=c
	var kept=old.solids.duplicate()
	old.solids.append(wall)
	var seen=g.scene.solids_near(a.p,4.).has(wall)
	s.wild.fell(pack,a)
	var c=s.wild.dead.back()
	t.test(not seen or c.p.distance_to(Vector2(wall.x,wall.y))>.95,"but not into a tree")
	old.solids=kept
	s.wild.unpack({"dead":[{"kind":Beasts.DEER,"male":true,"p":field+Vector2(5,0),"yaw":1.,"day":s.time,"size":1.}]})
	s.wild.draw(0.)
	t.test(s.wild.sheets[1].visible_instance_count==1,"one from an old save still lies there")
	s.wild.clear()

# What only some of them do.
func deeds():
	stand(field)
	var pack=herd(Beasts.WOLF,field+Vector2(30,0),3)
	for a in pack.list:
		a.mood="calm"
		a.lie=0.
	s.wild.howls(pack)
	var n=pack.list.filter(func(a):return a.has("act")).size()
	var a=pack.list[0]
	s.wild.go(pack,a,1.)
	var row=Wild.stance(a,5.)
	var clip=Limbs.CLIPS.act
	var up=row.r>clip[0] and row.r<clip[0]+clip[1] and row.b<.01 and a.speed<.5
	for i in 40:s.wild.go(pack,a,.1)
	t.test(n==2 and up and not a.has("act"),"two of a pack howl, standing, and go on")
	pack=herd(Beasts.DOG,field+Vector2(30,0))
	a=pack.list[0]
	a.mood="calm"
	a.goal=a.p
	a.look=8.
	a.lie=0.
	s.time=floorf(s.time)+.5
	for i in 30:s.wild.go(pack,a,.05)
	var sat=a.sit
	a.mood="flee"
	for i in 20:s.wild.go(pack,a,.05)
	t.test(sat>.99 and a.sit<.01 and a.speed>2.,"a dog that looks round sits down, and is up again when it runs")
	pack=herd(Beasts.BEAR,field+Vector2(6,0))
	a=pack.list[0]
	a.size=1.
	a.fear=.9
	for i in 200:
		a.think=0.
		s.wild.mind(pack,a,s.here())
		if a.mood=="charge":break
		a.fear=.9
	t.test(a.mood=="charge" and a.has("act") and a.act[0]=="act","a bear rears up before it comes")
	s.wild.clear()

# At the water they turn off along the shore and stay dry.
# How they take a blow: each its own way, and none is held up by it for long.
func struck():
	var w=s.wild
	var field=bare_field()
	stand(field)
	w.luck.seed=4
	var seen={}
	var twice=0
	var long=0.
	var turned=[]
	for kind in [Beasts.DEER,Beasts.WOLF,Beasts.BOAR,Beasts.BEAR,Beasts.DOG]:
		var h=herd(kind,field+Vector2(4.,0.))
		var a=h.list[0]
		var before=""
		for i in 60:
			a.erase("act")
			a.speed=0. if i<40 else Beasts.WHAT[kind].run
			a.lie=0.
			var side=[0.,PI,PI*.5,-PI*.5][i%4]
			w.flinch(a,.2+.8*(i%3)/2.,Vector2.UP.rotated(a.yaw+side))
			var clip=a.act[0]
			long=maxf(long,a.act[2])
			if clip==before:twice+=1
			before=clip
			seen[clip]=seen.get(clip,0)+1
			if side==PI*.5 and clip.ends_with("_l") or side==-PI*.5 and clip.ends_with("_r"):turned.append([kind,clip,side])
		a.speed=0.
		# On the run it goes on while it still feels it.
		w.flinch(a,.3)
		a.mood="flee"
		a.erase("rest")
		a.rest=0.
		w.go(h,a,.05)
		if not a.has("act"):turned.append([kind,"cut off"])
	w.herds.clear()
	t.test(seen.size()==Limbs.HURTS.size() and twice<30,"an animal has %d ways to take a blow and seldom the same twice (%d of 300)"%[seen.size(),twice])
	t.test(turned.is_empty(),"it goes the way it is sent %s"%[turned.slice(0,4)])
	t.test(long<1.25,"and is on its way again within %.2f s"%long)

func at_the_bank():
	var w=s.wild
	var wet=0
	var turned=0.
	var ran=0.
	for sea in [true,false]:
		var p=shore(sea)
		if p==Vector2.ZERO:continue
		var inland=L.shore_normal(p)
		stand(p+inland*3.,12.45)
		var q=herd(Beasts.DEER,p+inland*30.)
		var a=q.list[0]
		a.yaw=Vector2.UP.angle_to(-inland)
		w.alarm(q,a,a.p+inland*4.)
		a.off=a.p+inland*4.
		var from=a.p
		for i in 5*120:
			w.clock+=1./120.
			a.wait=6.
			a.think=fposmod(a.think-1./120.,.2)
			var yaw=a.yaw
			var v=a.speed
			w.go(q,a,1./120.)
			if v>1.:turned=maxf(turned,absf(angle_difference(yaw,a.yaw))*120.*v)
			if L.drive_dist(a.p)<-.2:wet+=1
		ran+=from.distance_to(a.p)
	print("Two deer driven at the water: ",wet," steps in it, turned with ",snappedf(turned,.1)," m/s², ",roundi(ran)," m away")
	t.test(wet==0 and turned<Beasts.PACE[0].grip*1.15,"at the water it bends away and stays dry")

# Left alone they feed, stand, look about and lie down; they do not run around.
func day_out():
	var w=s.wild
	var said=[]
	var fine=true
	for kind in [Beasts.DEER,Beasts.RABBIT,Beasts.BOAR,Beasts.SHEEP]:
		stand(field,12.75 if kind!=Beasts.BOAR else 12.85)
		var q=herd(kind,field+Vector2(400,0),4)
		var moving=0.
		var down=0.
		var feeding=0.
		var quick=0.
		var n=0.
		for i in 300*20:
			w.clock+=.05
			for a in q.list:
				a.think-=.05
				if a.think<=0.:
					a.think+=.2
					w.mind(q,a,field)
				w.go(q,a,.05)
				n+=1.
				if a.speed>.1:moving+=1.
				elif a.lie>.5:down+=1.
				elif a.neck<-.5:feeding+=1.
				quick=maxf(quick,a.speed)
		if moving/n>.5 or moving/n<.04 or feeding/n<.2 or down<=0. or quick>Beasts.PACE[kind].trot*1.02:fine=false
		said.append("%s %d%% on the move, %d%% feeding, %d%% lying, at most %.1f m/s"%[Beasts.WHAT[kind].name,moving/n*100.,feeding/n*100.,down/n*100.,quick])
	print("Five minutes in peace: ","; ".join(said))
	t.test(fine,"in peace they feed, look about and rest")

# A car far off is a noise they know; one that comes fast sends them out of its way.
func engines():
	var w=s.wild
	stand(field,12.45)
	var a=herd(Beasts.DEER,field+Vector2(0,-30)).list[0]
	a.neck=-1.
	a.yaw=0.
	s.cars.driving={"on":true}
	g.sim.p=field
	g.sim.v=Vector2.ZERO
	var idle=w.notice(a,field)
	g.sim.v=Vector2(0,-22)
	var racing=w.notice(a,field)
	print(s.here().distance_to(field)," m from the field")
	t.test(idle<30. and racing>50.,"an engine idling %d m, one going fast %d m"%[roundi(idle),roundi(racing)])
	w.alarm(w.herds.values()[0],a,field)
	for i in 240:w.go(w.herds.values()[0],a,1./120.)
	t.test(absf(a.p.x-field.x)>4.,"it gets off the road: %.1f m aside"%absf(a.p.x-field.x))
	g.sim.v=Vector2.ZERO
	s.cars.driving=null

func aim_at(p:Vector2,seconds:float,drag:=true):
	var c=h.life_screen.main_button()
	t.touch(h,8,c,true)
	if drag:t.drag(h,8,c+(p-s.here()).rotated(g.walker.YAW).normalized()*40.)
	play(seconds)
	t.touch(h,8,c,false)

func bow():
	stand(field,3.3)
	s.skills.hours.craft=9.
	s.bag=[Items.make("stick",4),Items.make("cord",8),Items.make("stone_knife"),Items.make("flint",2),Items.make("stone"),Items.make("feather",3)]
	var at=Builds.cell_of(s.here())
	var desk=Vector3i(at.x,at.y,Builds.STAND)
	s.builds.pieces[desk]={"kind":"bench","at":desk,"n":2,"hp":1.,"daub":0,"level":s.builds.level_at(desk),"open":false,"turn":0,"day":s.time}
	s.builds.touch(desk)
	var made=[by.make(g,h,"Yay yont"),by.make(g,h,"3 ok yont"),by.make(g,h,"3 oka tüy bağla")]
	t.test(not made.has(false) and s.has("bow") and Items.count(s.bag,"fletched")==3 and not s.has("feather"),"bow, shafts and fletching are made at the bench: %s"%[made])
	s.builds.clear()
	stand(field,3.3)
	by.press(h,8,h.life_screen.arm_button().get_center())
	t.test(s.hunt.arm=="bow" and s.works.in_hand()=="bow0" and h.life_screen.at_ready(),"the bow is taken in hand")
	var hits=[]
	for far in [9.,20.,31.]:
		var n=0
		for k in 14:
			stand(field,3.3)
			s.hunt.arm="bow"
			s.bag=[Items.make("bow"),Items.make("fletched",4)]
			var a=herd(Beasts.DEER,field+Vector2(far,0)).list[0]
			a.yaw=0.
			a.size=1.
			a.hp=1.
			# It looks away and does not stir.
			a.think=99.
			s.hunt.pull=1.
			s.hunt.aiming=true
			s.hunt.way=Vector2.RIGHT
			s.hunt.loose()
			for i in 90:s.hunt.step(dt)
			if a.hp<1.:n+=1
		hits.append(n)
	print("Hits out of 14 on a standing deer at 9, 20 and 31 m: ",hits)
	t.test(hits[0]>=12 and hits[1]>=7 and hits[2]>=3 and hits[2]<hits[0],"close shots hit, far ones often miss")
	# One good arrow is deadly more often than not, though never at once for sure.
	var fallen=0
	for k in 12:
		stand(field,3.3)
		s.hunt.arm="bow"
		s.bag=[Items.make("bow"),Items.make("fletched",4)]
		var q=herd(Beasts.DEER,field+Vector2(12,0))
		q.list[0].think=99.
		q.list[0].size=1.
		q.list[0].yaw=0.
		q.list[0].aim=0.
		s.hunt.pull=1.
		s.hunt.aiming=true
		s.hunt.way=Vector2.RIGHT
		s.hunt.loose()
		for i in 60*40:
			s.hunt.step(dt)
			s.wild.step(dt)
			if not s.wild.dead.is_empty():break
		if not s.wild.dead.is_empty():fallen+=1
	print("Deer down within 40 s of one arrow from 12 m: ",fallen," of 12")
	t.test(fallen>=6,"one arrow from close by mostly brings a deer down")
	# Behind a trunk it is safe.
	var trunk=Vector2.INF
	for o in g.scene.solids_near(field,60.):
		if o.z>.15 and o.z<.6 and Vector2(o.x,o.y).distance_to(field)>6.:trunk=Vector2(o.x,o.y)
	if trunk!=Vector2.INF:
		stand(trunk+Vector2(-15.,0.),3.3)
		s.hunt.arm="bow"
		s.bag=[Items.make("bow"),Items.make("fletched",4)]
		var a=herd(Beasts.DEER,trunk+Vector2(6.,0.)).list[0]
		a.think=99.
		s.hunt.pull=1.
		s.hunt.aiming=true
		s.hunt.way=Vector2.RIGHT
		s.hunt.loose()
		var arrow=s.hunt.flying[0]
		arrow.v=Vector3(30.,arrow.v.y,0.)
		for i in 90:s.hunt.step(dt)
		t.test(a.hp==1. and s.hunt.flying.is_empty(),"a trunk 15 m off stops the arrow")
	# A whole hunt with the finger.
	stand(field,3.3)
	s.hunt.arm="bow"
	s.bag=[Items.make("bow"),Items.make("fletched",4),Items.make("stone_knife"),Items.make("pack")]
	s.body.worn.back=Items.make("pack")
	var pack=herd(Beasts.DEER,field+Vector2(14,0),2)
	for a in pack.list:
		a.think=99.
		a.size=1.
		a.yaw=0.
	aim_at(pack.list[0].p,1.3)
	t.test(Items.count(s.bag,"fletched")==3 and s.hunt.flying.size()==1,"held and let go, the arrow flies")
	play(1.)
	var deer=pack.list[0]
	var blood=s.wild.blood.size()
	t.test(blood>0 or s.hunt.stuck.size()>0,"it hits or sticks in the ground")
	if s.wild.dead.is_empty():s.wild.wound(pack,deer,.95,.1)
	for a in pack.list:a.think=0.
	for i in 60:
		if s.wild.dead.is_empty():play(.5)
	t.test(s.wild.dead.size()==1 and s.wild.dead[0].p.distance_to(field)<140. and s.wild.blood.size()>2,"a hit deer runs, bleeds and drops %.0f m off"%s.wild.dead[0].p.distance_to(field) if not s.wild.dead.is_empty() else "a hit deer dies")
	if s.wild.dead.is_empty():return
	var c=s.wild.dead[0]
	s.wild.herds.clear()
	g.walker.hero.p=g.walker.safe(c.p+Vector2(.7,.5))
	g.scene.update(c.p,70.)
	var before=s.time
	print("Beside it: ",s.find_offers().map(func(o):return o.text)," ",s.wet_to," ",s.doing," ",c.p.distance_to(s.here()))
	t.test(by.take_offer(g,h,"skin"),"it can be skinned")
	var heap=s.piles[-1].things if not s.piles.is_empty() else []
	var all=heap+s.bag
	print("A deer gives ",heap.map(func(i):return Items.label(i))," in ",snappedf((s.time-before)*24.,.1)," h")
	t.test(Items.count(all,"meat")>=14 and Items.count(all,"hide")>=1 and Items.count(all,"bone")>=2 and s.wild.dead.is_empty() and (s.time-before)*24.>1.,"meat, hide and bone, after more than an hour's work")
	s.piles.clear()

func spear_and_boar():
	stand(field,3.9)
	s.bag=[Items.make("spear")]
	s.hunt.take_up("spear")
	var pack=herd(Beasts.BOAR,field+Vector2(1.9,0))
	var a=pack.list[0]
	a.think=99.
	a.size=1.
	var hp=a.hp
	aim_at(a.p,.08)
	t.test(a.hp<hp and s.has("spear") and s.find("spear").left<60,"a short press stabs what is close")
	s.wild.herds.clear()
	play(.8)
	aim_at(field+Vector2(10,0),1.)
	t.test(not s.has("spear") and s.hunt.flying.size()==1,"a long press throws it")
	play(1.5)
	t.test(s.hunt.stuck.size()==1 and s.hunt.arm=="","it sticks in the ground")
	if not s.hunt.stuck.is_empty():
		g.walker.hero.p=s.hunt.stuck[0].p+Vector2(.6,0)
		t.test(by.take_offer(g,h,"pluck") and s.has("spear") and s.hunt.stuck.is_empty(),"and is picked up again")
	stand(field,3.9)
	pack=herd(Beasts.BOAR,field+Vector2(8,0))
	a=pack.list[0]
	a.size=1.
	a.mood="charge"
	a.wait=4.
	play(2.5)
	t.test(not s.body.wounds.is_empty() and a.mood!="charge","a charging boar gores him")

func wolves():
	var night=20.02
	stand(field,night)
	s.body.worn.coat=Items.make("parka")
	g.paint()
	s.dice.seed=2
	s.wild.dice.seed=2
	var pack=herd(Beasts.WOLF,field+Vector2(30,0),3)
	pack.bold=.3
	var bitten=-1
	for i in 100*10:
		play(.1)
		if s.body.wounds.size()>0:
			bitten=i
			break
	print("Wolves bite after ",bitten/10.," s at night, boldness ",snappedf(pack.bold,.01))
	t.test(bitten>100,"wolves circle first and bite when bold")
	t.test(pack.list.all(func(a):return a.p.distance_to(field)<30.),"they keep around him")
	stand(field,night)
	s.body.worn.coat=Items.make("parka")
	g.paint()
	pack=herd(Beasts.WOLF,field+Vector2(24,0),3)
	pack.bold=.8
	s.fires.start(field+Vector2(1.2,0),9.)
	s.fires.list[0].heat=1.
	for i in 40:play(.5)
	var near=1e9
	for a in pack.list:near=minf(near,a.p.distance_to(field))
	t.test(s.body.wounds.is_empty() and near>7.,"fire keeps them off, the nearest at %.0f m"%near)
	pack.bold=.6
	s.wild.wound(pack,pack.list[0],.9,.1)
	play(1.)
	t.test(pack.bold==0. and pack.list.all(func(a):return a.mood=="flee"),"one hit and the pack runs")
	# Asleep in the open.
	stand(field,night)
	var c=Vector2i((field/Wild.CELL).floor())
	s.wild.plans[c]={"kind":Beasts.WOLF,"n":3,"points":[field,field,field,field,field,field],"seed":1}
	s.body.tired=1.
	s.body.asleep=true
	var hours=0.
	while s.body.asleep and hours<60.:
		s.wild.night(.1)
		hours+=.1
	t.test(not s.body.asleep and not s.wild.herds.is_empty(),"a pack finds who sleeps in the open, after %.0f h"%hours)
	s.wild.plans.clear()
	# In front of the car.
	stand(field,3.4)
	herd(Beasts.DEER,field+Vector2(0,-2.),1)
	g.sim.p=field
	g.sim.yaw=0.
	g.sim.v=Vector2(0,-14.)
	var whole=g.sim.damage
	s.wild.run_over()
	t.test(s.wild.dead.size()==1 and g.sim.v.length()<13.5 and g.sim.damage>whole,"a deer hit by the car is dead, and the car dented")
	# What it weighs decides what a slow car does to it.
	for q in [[Beasts.COW,5.,false],[Beasts.COW,18.,true],[Beasts.DEER,5.,false],[Beasts.BEAR,6.,false],[Beasts.HEN,5.,true]]:
		stand(field,3.4)
		var hit=herd(q[0],field+Vector2(.3,-2.),1)
		var one=hit.list[0]
		var at=one.p
		g.sim.p=field
		g.sim.yaw=0.
		g.sim.v=Vector2(0,-q[1])
		for k in 3:s.wild.run_over()
		var gone=hit.list.is_empty()
		t.test(gone==q[2],"%s at %.0f km/h: %s"%[Beasts.WHAT[q[0]].name,q[1]*3.6,"killed" if gone else "gets away hurt"])
		if not gone:
			g.sim.p=field+Vector2(0,60.)
			for k in 60:s.wild.go(hit,one,1./60.)
			t.test(one.p.distance_to(at)>.6 and one.p.distance_to(at)<9. and not one.has("thrown") and one.mood=="flee","pushed aside %.1f m, then it runs"%one.p.distance_to(at))
	g.sim.v=Vector2.ZERO
	g.sim.damage=whole

func traps_and_tracks():
	stand(field,3.8)
	s.bag=[Items.make("snare",2),Items.make("stone_knife")]
	var c=Vector2i((field/Wild.CELL).floor())
	for k in s.wild.cells(field,200.):s.wild.plans[k]={}
	s.wild.plans[c]={"kind":Beasts.RABBIT,"n":3,"points":[field+Vector2(5,0),field+Vector2(-9,3),field+Vector2(3,8),field+Vector2(0,-7),field+Vector2(9,9),field+Vector2(-5,-5)],"seed":1}
	t.test(s.wild.rabbits(field)>.9 and s.wild.rabbits(field+Vector2(90,0))<.1,"a snare wants a place where rabbits run")
	t.test(by.make(g,h,"Tuzağı buraya kur") and s.hunt.traps.size()==1,"the snare is set")
	var trap=s.hunt.traps[0]
	g.walker.hero.p=field+Vector2(80,0)
	var hours=0.
	var caught=0
	for k in 20:
		trap.caught=null
		while trap.caught==null and hours<900.:
			s.time+=.25/24.
			s.hunt.set_traps(.25)
			hours+=.25
		caught+=1
	print("A snare on a rabbit run takes one in ",snappedf(hours/20./24.,.01)," days")
	t.test(hours/480.>.2 and hours/480.<1.2,"about one rabbit a night or two")
	s.time=3.8
	trap.caught={"kind":Beasts.RABBIT,"day":3.79,"size":1.}
	g.walker.hero.p=trap.p+Vector2(.5,.2)
	t.test(by.take_offer(g,h,"empty") and s.wild.dead.size()==1 and trap.caught==null,"the catch is taken out")
	t.test(by.take_offer(g,h,"skin") and s.has("meat") and s.has("pelt"),"a rabbit gives meat and fur")
	# Prints lie where they went.
	var q=s.wild.plans[c]
	var time=3.05
	while Wild.route(q,time).distance_to(Wild.route(q,time+.03))<6.:time+=.01
	s.time=time+.03
	g.climate.jump(s.time)
	var at=Wild.route(q,time+.015)
	var found=s.wild.prints_near(at,20.)
	var newest=found.filter(func(v):return v[3]<1.5)
	t.test(found.size()>6 and not newest.is_empty() and newest.all(func(v):return v[2].dot((Wild.route(q,time+.03)-Wild.route(q,time)).normalized())>.7),"prints lead the way the herd went")
	s.wild.near_prints=found
	var told=s.wild.read_ground(newest[0][1]) if not newest.is_empty() else ""
	t.test(told.begins_with("Tavşan izi, taze"),"he reads them: %s"%told)
	s.wild.blood=[[field,s.time,1.],[field+Vector2(2,0),s.time+.001,1.]]
	t.test(s.wild.read_ground(field).begins_with("Kan izi, taze"),"and a blood trail: %s"%s.wild.read_ground(field))
	s.wild.plans.clear()

func fishing():
	var lake=shore(false)
	stand(lake,3.25)
	s.bag=[Items.make("rod"),Items.make("worm",3)]
	t.test(by.find_offer(s,"cast")>=0,"at the shore the rod is offered")
	by.take_offer(g,h,"cast")
	t.test(s.angling.stage=="cast" and L.drive_dist(s.angling.spot)<-1. and s.works.in_hand()=="rod","the line goes out over the water")
	play(1.2)
	var from=s.time
	var i=0
	while s.angling.stage=="wait" and i<200:
		play(.5)
		i+=1
	print("The first bite after ",snappedf((s.time-from)*24.,.1)," h, ",i*.5," s")
	t.test(s.angling.stage=="bite" and Items.count(s.bag,"worm")==2,"something takes the worm")
	var c=h.life_screen.main_button()
	s.angling.fish={"k":1,"size":1.8}
	t.touch(h,8,c,true)
	t.test(s.angling.stage=="fight","pulled in time it is on the hook")
	var held=true
	i=0
	while s.angling.stage=="fight" and i<1200:
		if held and s.angling.strain>.72:
			t.touch(h,8,c,false)
			held=false
		elif not held and s.angling.strain<.35:
			t.touch(h,8,c,true)
			held=true
		play(.05)
		i+=1
	if held:t.touch(h,8,c,false)
	var fish=s.find("fish")
	print("Landed after ",i*.05," s: ",Items.label(fish) if not fish.is_empty() else "lost")
	t.test(not fish.is_empty() and fish.name=="Sazan" and absf(fish.size-1.8)<.01 and i>60,"giving and taking line lands it")
	# Only pulling breaks the line, never pulling loses it.
	var ends=[]
	for pull in [true,false]:
		s.bag=[Items.make("rod"),Items.make("worm",3)]
		s.angling.cast()
		s.angling.stage="bite"
		s.angling.fish={"k":2,"size":4.5}
		s.angling.press()
		s.angling.reeling=pull
		i=0
		while s.angling.stage=="fight" and i<3000:
			s.angling.step(dt)
			i+=1
		ends.append(s.has("fish"))
	t.test(ends==[false,false],"a big one is lost by brute force or by doing nothing")
	s.bag=[Items.make("basket")]
	stand(lake,3.25)
	s.bag=[Items.make("basket")]
	t.test(by.make(g,h,"Sepeti suya bırak") and s.hunt.traps.size()==1,"a basket goes into the water")
	var hours=0.
	while s.hunt.traps[0].caught==null and hours<200.:
		s.hunt.set_traps(.25)
		hours+=.25
	t.test(hours>.2 and hours<60. and by.take_offer(g,h,"empty") and s.has("fish"),"and holds a fish after %.0f h"%hours)

func swimming():
	var lake=shore(false)
	stand(lake,3.5)
	s.bag=[Items.make("matches"),Items.make("stone")]
	var way=-L.shore_normal(lake)
	var stick=way.rotated(g.walker.YAW)
	var c=Vector2(136,h.size.y-91)
	t.touch(h,5,c,true)
	t.drag(h,5,c+stick*46.)
	var waded=false
	for i in 80:
		play(.25)
		waded=waded or s.wet_to>.4 and not s.swimming and g.walker.lift<-.3
		if s.swimming:break
	print("In the water: ",waded," ",s.swimming," ",g.walker.motion.stance," depth ",s.wet_to," lift ",g.walker.lift," bag ",s.bag)
	t.test(waded and s.swimming and g.walker.motion.stance=="swim" and not s.has("matches"),"he wades in, then swims; the matches are spoilt")
	var from=g.walker.hero.p
	play(3.)
	var gone=g.walker.hero.p.distance_to(from)
	t.test(gone>1.8 and gone<4. and s.body.worn.top.wet>.9 and s.body.breath<1.,"swimming is slow, wet and tiring: %.1f m in 3 s"%gone)
	t.drag(h,5,c-stick*46.)
	for i in 60:
		play(.5)
		if s.wet_to<=0. and not s.swimming:break
	t.touch(h,5,Vector2.ZERO,false)
	play(.3)
	t.test(not s.swimming and g.walker.lift==0. and g.walker.motion.stance=="","and wades out again")
	# How long strength lasts.
	var lasted=[]
	for q in [[3.5,2],[3.5,22],[27.5,2]]:
		stand(lake,q[0])
		s.bag=[Items.make("stone",q[1])]
		s.body.worn.back=Items.make("pack")
		g.walker.hero.p=lake+way*16.
		s.wade(dt)
		var secs=0.
		while s.over=="" and secs<400.:
			g.walker.going=.9
			s.struggle(.25)
			secs+=.25
		lasted.append(secs)
	print("Swimming until drowned, s: light in summer ",lasted[0],", 15 kg ",lasted[1],", early spring ",lasted[2])
	t.test(lasted[0]>110. and lasted[0]<300. and lasted[1]<lasted[0]*.65 and lasted[2]<lasted[0]*.8,"a load and cold water drown him sooner")
	t.test(s.over=="Boğulma" and L.drive_dist(s.at)>0.,"the shore gets the body back")
	s.over=""
	stand(lake,20.5)
	s.bag=[]
	if s.frozen(lake+way*6.):
		g.walker.hero.p=lake+way*12.
		s.wade(dt)
		t.test(s.wet_to==0. and not s.swimming,"on ice he walks")
	# From a bridge nobody falls in.
	var over=true
	var pts=0
	for i in 40000:
		var p=Vector2(sin(i*1.3),cos(i*2.1))*(300.+i*.25)
		if L.shore_distance(p)<-3. and L.on_bridge(p):
			pts+=1
			var road=L.road_at(p)
			for a in 16:
				var q=p+Vector2.from_angle(a*TAU/16.)*(L.BRIDGE_HALF+3.)
				if L.drive_dist(q)<-.5 and L.drive_dist(p)>-.5 and not g.walker.ledge(p,q):over=false
			if pts>5:break
	t.test(pts>0 and over,"bridges and water are kept apart (%d looked at)"%pts)

func food():
	stand(field,3.4)
	s.fires.start(field+Vector2(1.2,0),9.)
	s.fires.list[0].heat=1.
	s.bag=[Items.make("meat",2,{"born":3.4}),Items.make("fish",1,{"size":1.4,"name":"Sazan","born":3.4}),Items.make("mushroom",2,{"born":3.4}),Items.make("pot"),Items.make("bone"),Items.make("clean_water",1,{"full":1.}),Items.make("salt")]
	t.test(by.make(g,h,"Közle") and Items.count(s.bag,"cooked_meat")==2 and s.find("cooked_fish").name=="Sazan" and s.has("grilled") and not s.has("meat"),"everything raw goes over the fire")
	t.test(by.make(g,h,"Kemik suyu") and s.has("broth") and not s.has("bone"),"bones make a soup")
	s.body.food=1500.
	var kg=Items.weight(s.bag)
	s.start("eat",s.find("cooked_meat"))
	by.wait_done(g)
	t.test(s.body.food<1000. and s.body.food>700. and Items.weight(s.bag)<kg and Items.weight(s.bag)>kg-.5,"a portion is eaten, the rest stays")
	var ill=[0,0]
	for k in 200:
		for q in 2:
			var b=Body.new(k*2+q)
			b.eat(Items.make(["meat","cooked_meat"][q],1,{"size":.4,"born":3.4}),3.4)
			if not b.gut.is_empty():ill[q]+=1
	print("Ill from meat out of 200: raw ",ill[0],", roasted ",ill[1])
	t.test(ill[0]>50 and ill[1]<10,"raw meat makes ill, roasted hardly ever")

func keeping():
	stand(field,3.4)
	s.bag=[Items.make("stick",6),Items.make("cord",2),Items.make("salt")]
	t.test(by.make(g,h,"Kurutma sehpası") and s.larder.racks.size()==1 and not s.has("cord"),"a rack is built")
	if s.larder.racks.is_empty():return
	var r=s.larder.racks[0]
	t.test(g.walker.extra.size()>=2 or s.larder.discs().size()==2,"it stands in the way")
	s.bag=[Items.make("meat",4,{"born":3.4}),Items.make("fish",1,{"size":1.2,"name":"Turna","born":3.4}),Items.make("salt")]
	g.walker.hero.p=g.walker.safe(r.p+Vector2(.4,.8))
	t.test(by.take_offer(g,h,"hang") and r.things.size()==2 and not s.has("meat"),"meat and fish are hung")
	# Two days of summer, then the same in rain, and with a smoking fire beside it.
	var ends=[]
	for how in ["fair","rain","smoke"]:
		r.things=[{"item":Items.make("meat",4,{"born":3.4}),"done":0.}]
		g.weather.reset(g.climate)
		g.weather.rain=.6 if how=="rain" else 0.
		s.fires.clear()
		if how=="smoke":
			s.fires.start(r.p+Vector2(1.5,0),9.)
			s.fires.list[0].heat=1.
		var hours=0.
		while hours<96. and r.things[0].item.id=="meat" and Items.rot(r.things[0].item,3.4+hours/24.)<2:
			s.time=3.4+hours/24.
			if how=="smoke":s.fires.list[0].lit=true
			s.larder.dry(r,1.,20.)
			hours+=1.
		ends.append([r.things[0].item.id,hours])
	print("Four kilos of meat on the rack at 20 degrees: fair, rain, smoke ",ends)
	t.test(ends[0][0]=="jerky" and ends[0][1]>18. and ends[0][1]<72. and ends[1][0]=="meat" and ends[2][0]=="jerky" and ends[2][1]<ends[0][1],"it dries in a day or two, faster in smoke, rots in the rain")
	t.test(absf(Items.weight([Items.make("jerky",4)])-1.04)<.01 and Items.rot(Items.make("jerky",1,{"born":0.}),30.)==0,"four kilos become one, and keep for weeks")
	g.weather.reset(g.climate)
	s.fires.clear()
	s.time=3.4
	s.bag=[Items.make("fish",1,{"size":1.2,"name":"Turna","born":3.4}),Items.make("salt")]
	t.test(by.make(g,h,"Et ve balık tuzla") and s.find("salted_fish").name=="Turna" and s.find("salt").left==9,"salt keeps it too")
	# Cold keeps, warmth spoils.
	var old=[]
	for air in [-8.,28.]:
		var list=[Items.make("meat",1,{"born":0.})]
		for k in 40:s.larder.keep(list,.1,Larder.pace(air))
		old.append(Items.rot(list[0],4.))
	t.test(old==[0,2],"four days in frost it is fresh, in heat rotten")
	# The save keeps all of it.
	s.hunt.traps=[{"p":field,"kind":"snare","day":3.,"caught":null}]
	s.wild.lay(Beasts.BOAR,true,field,1.,1.)
	s.wild.thin(Vector2i(3,4))
	var kept=bytes_to_var(var_to_bytes(s.pack()))
	s.blank()
	t.test(s.larder.racks.is_empty() and s.wild.dead.is_empty() and s.hunt.traps.is_empty(),"a new world is empty")
	s.unpack(kept)
	t.test(s.larder.racks.size()==1 and s.wild.dead.size()==1 and s.hunt.traps.size()==1 and s.wild.thinned.has(Vector2i(3,4)),"racks, traps, the dead and thinned herds are saved")
	var older=kept.duplicate()
	for k in ["wild","hunt","larder","numb"]:older.erase(k)
	s.unpack(older)
	t.test(s.larder.racks.is_empty() and s.hunt.arm=="","an older save still loads")
	# Free drive has none of it.
	g.on_action("home")
	t.test(not s.on and g.walker.reach==.5 and s.wild.herds.is_empty(),"free driving is as it was")
