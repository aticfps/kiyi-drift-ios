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
