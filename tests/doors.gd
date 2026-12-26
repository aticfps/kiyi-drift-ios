extends RefCounted
# Doors above a slope, run by tests/check.gd (PART=doors): steps lead down from every one of
# them, he walks up and down on them, nothing stands in the way and no balcony hides a sign.
const L=preload("res://world/land.gd")
const Plans=preload("res://world/plans.gd")
const Building=preload("res://world/building.gd")
const Stoop=preload("res://world/stoop.gd")
var t
var g
func _init(to):t=to

func run(tree:SceneTree):
	var t0=Time.get_ticks_msec()
	steps()
	signs()
	await climbs(tree)
	await leaves(tree)
	print("Tried the doors ",Time.get_ticks_msec()-t0," ms")

func made(use:int,rng:RandomNumberGenerator)->Dictionary:
	match use:
		0:return Building.flats(rng,13.,11.4,3,.9,false,false)
		1:return Building.house(rng,"plain",.8,9.,8.4)
		2:return Building.house(rng,"timber",.1,7.,7.)
		3:return Building.hall(rng,"garage",12.8,9.)
	return Building.civic(rng,"police",19.5,13.)

func steps():
	var rng=RandomNumberGenerator.new()
	rng.seed=11
	# A town on a hillside.
	var at=Vector2(-1367.,-3652.)
	var worst=0.
	var jump=0.
	var kinds={}
	var deep=true
	var most=0
	var at_all=0
	for i in 90:
		var s=made(i%5,rng)
		var o=Building.raise(s,at+Vector2(i%9-4,i/9-5)*13.,i*TAU/40.,200.)
		# No town builds where the ground falls away more.
		if s.fall>1.7:continue
		at_all+=1
		var low=INF
		for v in o.batch.verts:low=minf(low,v.y)
		deep=deep and low<s.y-s.fall-.2
		for st in s.stoops:
			kinds[st.n]=true
			most=maxi(most,st.n)
			var down=func(out:float)->float:
				var q=Vector2(st.x,st.z+out)
				return maxf(s.y+Stoop.top(st,q),L.y(s.p+q.rotated(s.yaw)))
			# From the sill to the ground, a hand's breadth at a time.
			var k=0.
			while k<st.long+.6:
				var by=absf(down.call(k)-down.call(k+.1))
				jump=maxf(jump,by)
				k+=.1
			if st.n<Stoop.MOST:worst=maxf(worst,absf(st.drop-(st.n+1)*st.rise) if st.n>0 else st.drop)
	print("Buildings ",at_all,", steps ",kinds.keys()," most ",most,", highest first step ",snappedf(worst,.01)," jump ",snappedf(jump,.01))
	t.test(at_all>20 and most>=3 and worst<.32 and jump<.4,"on a slope steps lead from every door to the ground")
	t.test(deep,"its foot reaches below the lowest ground around it")

# From the street the eye looks down on the front: a slab right over a sign hides it.
func signs():
	var rng=RandomNumberGenerator.new()
	rng.seed=5
	var clear=true
	var others=0
	for i in 60:
		var s=Building.flats(rng,13.,11.4,4,.6,false,false)
		for f in range(1,4):
			for w in Plans.windows(s,Plans.rooms(s,f)):
				if w.k!="balcony" or w.side!=0:continue
				var part=0 if w.u<Plans.core(s) else 1
				if f==1 and s.shops[part]!="":clear=false
				else:others+=1
	t.test(clear and others>40,"no balcony hangs right before the sign of a shop: %d elsewhere"%others)

func climbs(tree:SceneTree):
	tree.root.size=Vector2i(896,414)
	g=load("res://coast.tscn").instantiate()
	tree.root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	await tree.process_frame
	g.on_action("life")
	var life=g.life
	# A street of flats on a slope.
	var town=Vector2(-464.8751,735.5186)
	g.scene.update(town,70.)
	g.scene.finish()
	var best=[]
	var blocked=0
	var all=0
	for k in g.scene.chunks:
		for it in g.scene.chunks[k].items:
			if it.get("build")==null or it.build.p.distance_to(town)>70.:continue
			for i in it.build.stoops.size():
				var st=it.build.stoops[i]
				all+=1
				var foot=it.build.p+Vector2(st.x,st.z+st.long+.1).rotated(it.build.yaw)
				if g.scene.solids_near(foot,3.).any(func(o):return not it.solids.has(o) and Vector2(o.x,o.y).distance_to(foot)<o.z+.2):
					blocked+=1
				elif best.is_empty() or st.drop>best[1].drop:best=[it,st,i,foot]
	print("Doors ",all,", blocked ",blocked,", highest ",snappedf(best[1].drop,.01) if not best.is_empty() else 0.)
	t.test(all>20 and blocked<all*.08,"next to nothing stands before the doors")
	t.test(not best.is_empty() and best[1].drop>.6,"one of them lies high above its street")
	var s=best[0].build
	var st=best[1]
	var w=g.walker
	w.hero.p=best[3]
	w.gather(best[3],g.scene.version)
	life.house.take(best[0])
	life.house.collect(0,true)
	life.house.set_door(best[2],true)
	w.gathered_version=-2
	var step=1./60.
	var up=s.p+Vector2(st.x,st.z-1.6).rotated(s.yaw)
	var m={"most":0.,"sunk":0.,"last":NAN,"time":0.}
	var go=func(to:Vector2):
		m.time=0.
		while w.hero.p.distance_to(to)>.3 and m.time<6.:
			w.step(step,g,(to-w.hero.p).normalized().rotated(w.YAW)*.8,false)
			m.time+=step
			var y=L.y(w.hero.p)+w.lift
			if not is_nan(m.last):m.most=maxf(m.most,absf(y-m.last))
			m.last=y
			var floor_=s.y+Plans.FLOOR if life.house.inside else L.y(w.hero.p)+g.scene.raised(w.hero.p)
			m.sunk=maxf(m.sunk,floor_-y)
	go.call(up)
	t.test(life.house.inside and absf(w.lift-(s.y+Plans.FLOOR-L.y(w.hero.p)))<.02,"he walks up the steps and in: %.1f s"%m.time)
	go.call(best[3])
	print("Highest change in a step ",snappedf(m.most,.001)," deepest in the stone ",snappedf(m.sunk,.01))
	t.test(not life.house.inside and absf(w.lift)<.25 and m.most<.09 and m.sunk<.2,"and down again, on the steps and not in them")
	# From the side the landing is too high.
	var side=s.p+Vector2(st.x+st.w*.5+1.1,st.z+.5).rotated(s.yaw)
	w.hero.p=side
	for i in 90:w.step(step,g,(s.p+Vector2(st.x,st.z+.5).rotated(s.yaw)-w.hero.p).normalized().rotated(w.YAW),false)
	t.test(absf(life.house.to_own(w.hero.p).x-st.x)>st.w*.5,"nobody walks through the side of them")
	# The dead stand on them as well.
	var dead=life.undead
	var z=dead.rise(s.p+Vector2(st.x,st.z+.4).rotated(s.yaw),0,3)
	z.y_at=Vector2.INF
	dead.settle_floor(z)
	t.test(absf(z.y-(s.y+Plans.FLOOR))<.03,"nor do the dead sink into them")
	var cells=g.scene.stoops.cells.size()
	g.scene.unload_all(g.scene.chunks.keys())
	t.test(cells>10 and g.scene.stoops.cells.is_empty(),"steps are forgotten with their land")
	g.hud=null
	g.queue_free()
	await tree.process_frame

# The leaves themselves: they turn, his hand is on them, and nobody is run through.
const Leaf=preload("res://life/leaf.gd")
const F=preload("res://life/figure.gd")
const DT:=1./60.
func leaves(tree:SceneTree):
	tree.root.size=Vector2i(896,414)
	g=load("res://coast.tscn").instantiate()
	tree.root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	await tree.process_frame
	g.on_action("life")
	g.life.file=""
	for one in [["house",Vector2(-464.8751,696.5186)],["public",Vector2(-542.8751,696.5186)],["flat",Vector2(-503.8751,735.5186)]]:
		await work(one[0],one[1])
	g.hud=null
	g.queue_free()
	await tree.process_frame

func quiet_here():
	g.life.undead.list.clear()
	g.life.folk.list.clear()
	g.life.wild.herds.clear()
	g.life.undead.after=0

func beat(stick:=Vector2.ZERO):
	var life=g.life
	life.step(DT,stick,false)
	g.walker.motion.tick(DT)

func flat_(v:Vector3)->float:return Vector2(v.x,v.z).length()

func fist(i:int)->Vector3:
	var f=g.walker.figure
	return f.node.global_transform*f.place(F.FORE_L if i==0 else F.FORE_R,F.FIST_L if i==0 else F.FIST_R)

func work(use:String,at:Vector2):
	var life=g.life
	g.scene.update(at,60.)
	g.scene.finish()
	var it=null
	for k in g.scene.chunks:
		for j in g.scene.chunks[k].items:
			if j.get("build")!=null and j.build.p.distance_to(at)<1.:it=j
	t.test(it!=null,"%s stands where it stood"%use)
	if it==null:return
	var h=life.house
	quiet_here()
	h.drop()
	h.take(it)
	h.collect(0,true)
	var w=h.ways[0]
	var stand=func(z:float):
		g.walker.hero.p=h.to_world(Vector2(w.x+.1,w.z+z))
		life.at=g.walker.hero.p
		g.walker.gather(life.at,g.scene.version)
		g.walker.face(Vector2(0,-signf(z)).rotated(h.s.yaw))
		life.grip.clear()
		for i in 4:beat()
	if not g.walker.active:g.walker.start(g,h.to_world(Vector2(w.x+.1,w.z+.75)))
	for how in ["plain","quiet","haste"]:
		for opens in [true,false]:
			for z in [.75,-.95]:
				h.set_door(0,not opens)
				t_leaf_still(h,opens)
				stand.call(z)
				life.low=how=="quiet"
				life.undead.after=1 if how=="haste" else 0
				h.use_door(0)
				var all=h.leaves.all[0]
				var worst=0.
				var held=0
				var last=all[0].turn
				var jump=0.
				var secs=0.
				# How far his soles are dragged: the one that moves least carries him.
				var soles=[]
				var dragged=0.
				while all.any(func(o):return o.moving()) and secs<4.:
					quiet_here()
					life.undead.after=1 if how=="haste" else 0
					life.low=how=="quiet"
					beat()
					secs+=DT
					jump=maxf(jump,absf(all[0].turn-last)*all[0].most)
					last=all[0].turn
					var now=[0,1].map(func(i):return g.walker.figure.node.global_transform*g.walker.figure.at[F.FOOT_L+i])
					if not soles.is_empty():dragged+=minf(flat_(now[0]-soles[0]),flat_(now[1]-soles[1]))
					soles=now
					var task=life.grip.task
					if task.is_empty():continue
					var m=g.walker.motion
					for i in 2:
						if minf(m.grips[i][1],m.grips[i][2])>.98:
							held+=1
							worst=maxf(worst,fist(i).distance_to(m.grips[i][0]))
				var name_="%s %s %s from %s"%[use,how,"open" if opens else "shut","outside" if z>0. else "inside"]
				t.test(secs<2.6 and all.all(func(o):return is_equal_approx(o.turn,1. if opens else 0.)) and h.is_open(0)==opens,"%s: %.1f s"%[name_,secs])
				t.test(jump<.32 and (how=="haste" or held>8) and worst<.05,"it turns and does not leap, his hand is on it: %d frames, %.3f off"%[held,worst])
				t.test(dragged<.06,"he steps and does not slide: %.3f m"%dragged)
				# Through it or against it.
				for i in 20:beat()
				life.low=false
	# He may go on at once: nothing holds him.
	h.set_door(0,false)
	stand.call(.75)
	h.use_door(0)
	var from=g.walker.hero.p
	var along=Vector2.RIGHT.rotated(h.s.yaw)
	for i in 30:
		quiet_here()
		beat(along.rotated(g.walker.YAW))
	t.test(g.walker.hero.p.distance_to(from)>.6,"he need not wait for the door: %.2f m in half a second"%g.walker.hero.p.distance_to(from))
	# And in, once it is open.
	h.set_door(0,false)
	stand.call(.75)
	h.use_door(0)
	var secs=0.
	while secs<4. and not (h.inside and h.to_own(g.walker.hero.p).y<w.z-1.):
		quiet_here()
		beat((h.to_world(Vector2(w.x,w.z-1.6))-g.walker.hero.p).normalized().rotated(g.walker.YAW)*.8)
		secs+=DT
	t.test(h.inside and secs<3.5,"he opens and walks in: %.1f s"%secs)
	# Somebody stands where it swings: the leaf takes him along or stops at him.
	var o=h.leaves.all[0][0]
	for angle in [.5,1.,1.4]:
		h.set_door(0,false)
		stand.call(-.95 if o.out.dot(Vector2.DOWN.rotated(h.s.yaw))>0. else .75)
		o=h.leaves.all[0][0]
		var z=life.undead.rise(o.hinge+(o.along*cos(angle)+o.out*sin(angle))*.55,0,41)
		var here=z.p
		h.set_door(0,true)
		h.leaves.snap(0)
		o.jump(0.)
		o.work(1.,0.,.6,"plain")
		var least=9.
		for i in 60:
			h.leaves.tick(DT)
			least=minf(least,o.gap(z.p))
		t.test(least>.1 and z.p.distance_to(here)<1.3 and z.p.is_finite(),"%s: a leaf never goes through one who stands in its way: %.2f, pushed %.2f"%[use,least,z.p.distance_to(here)])
		quiet_here()
	# Shut and bolted, it does not give.
	h.set_door(0,false)
	stand.call(.75)
	life.grip.rattle(h.leaves.all[0])
	h.leaves.shake(0)
	for i in 110:
		quiet_here()
		beat()
	t.test(not h.is_open(0) and h.leaves.all[0].all(func(q):return q.turn==0.) and life.grip.task.is_empty() and g.walker.motion.grips[0][1]==0.,"a locked one is only rattled, and he lets go of it")

func t_leaf_still(h,opens:bool):
	var still=h.leaves.all[0].all(func(o):return o.turn==(0. if opens else 1.) and not o.moving())
	if not still:t.test(false,"what is set stands there at once")
