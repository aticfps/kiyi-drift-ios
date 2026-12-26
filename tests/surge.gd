extends RefCounted
# Checks of the nights on which the current comes back (PART=surge): when and where it may
# happen, how the blocks come and go, what is lit and what is told, that nothing is left of it
# afterwards, and that it costs nothing while the towns are dark.
const L=preload("res://world/land.gd")
const Surge=preload("res://life/surge.gd")
const Glimmer=preload("res://world/glimmer.gd")
const Airtime=preload("res://life/airtime.gd")
var t
var g
var s
var e
var place:=Vector2.ZERO
var town={}

func _init(to):t=to

func same(ok:bool,text:String,more:=""):t.test(ok,text if more=="" else "%s: %s"%[text,more])

func night(at:=23.):
	g.climate.jump(floorf(s.time)+at/24.)
	s.time=g.climate.time
	g.weather.rain=0.
	g.weather.snowfall=0.

func stand(p:Vector2):
	g.scene.update(p,999.)
	g.scene.finish()
	g.aim=L.xyz(p)
	g.walker.hero.p=p
	s.at=p

func run(tree:SceneTree):
	g=load("res://coast.tscn").instantiate()
	tree.root.add_child(g)
	for k in 3:await tree.process_frame
	g.set_physics_process(false)
	g.life.file=""
	g.on_action("life_new")
	s=g.life
	e=s.surge
	Surge.share=1.
	for r in range(0,30):
		for x in range(-r,r+1):
			for y in range(-r,r+1):
				if maxi(absi(x),absi(y))!=r or not town.is_empty():continue
				var n=L.node(x,y)
				if not n.is_empty() and n.size==3:town=n
	stand(town.p)
	var many=e.poles(town.p)
	same(many.size()>=4,"a town has lamps for the current to come back to",str(many.size()))
	place=Vector2(many[0].base.x,many[0].base.z)+Vector2(1.5,1.)
	stand(place)
	night()
	g.lights.dark=.9
	when()
	how()
	seen()
	set_()
	kept()
	e.stop()
	Surge.share=0.
	g.queue_free()
	await tree.process_frame

func when():
	e.clear()
	same(not e.town(place).is_empty() and e.town(town.p+Vector2(town.radius+900.,0.)).get("key","")!=e.town(place).key,"it knows in which town he is")
	# Sixty nights in the one town: how often, never by day, never too soon again.
	var starts=[]
	var first=floorf(s.time)
	var by_day=0
	var old=e.dice.seed
	for d in 240:
		for h in 24:
			s.time=first+d+h/24.
			var sun=g.climate.sun
			g.climate.sun=0. if h<6 or h>=20 else .8
			g.lights.dark=.9 if h<6 or h>=20 else 0.
			e.hours(1.)
			if not e.now.is_empty():
				starts.append(s.time)
				if g.climate.sun>.1:by_day+=1
				e.stop()
			g.climate.sun=sun
	var least=1e9
	for i in range(1,starts.size()):least=minf(least,starts[i]-starts[i-1])
	same(starts.size()>=12 and starts.size()<=24,"in one town it comes now and then, not every night",str(starts.size())+" in 240 days")
	same(least>=Surge.SAME-.05,"and at least ten days lie between",str(snappedf(least,.1)))
	same(by_day==0,"never by day")
	# Wandering from town to town: about once in six nights.
	e.clear()
	var n=0
	g.climate.sun=0.
	g.lights.dark=.9
	for d in 300:
		e.last={}
		for h in 9:
			s.time=first+300.+d+h/24.
			e.hours(1.)
			if not e.now.is_empty():
				n+=1
				e.stop()
	same(n>=38 and n<=62,"whoever goes from town to town meets it about every sixth night",str(n)+" in 300")
	Surge.share=0.
	e.due=0.
	e.last={}
	for i in 200:e.hours(1.)
	same(e.now.is_empty(),"switched off it never comes")
	Surge.share=1.
	# In the woods nothing comes on.
	var wild=town.p+Vector2(town.radius+400.,0.)
	for i in 40:
		if e.town(wild).is_empty():break
		wild+=Vector2(120.,40.)
	var was=s.at
	g.walker.hero.p=wild
	s.at=wild
	for i in 200:e.hours(1.)
	same(e.now.is_empty(),"and out in the country neither")
	g.walker.hero.p=was
	s.at=was
	s.time=first+23./24.

func ran(why:String)->Dictionary:
	e.begin(e.town(place),why)
	var out={"long":e.now.long,"lamps":0,"most":0.,"on":PackedInt32Array([0,0,0,0,0,0]),"starts":{},"halos":0,"boxes":0,"told":0,"steps":0,"turns":0}
	var was=e.level.duplicate()
	while not e.now.is_empty() and out.steps<3000:
		e.step(1./30.)
		if e.now.is_empty():break
		e.draw(1./30.)
		out.steps+=1
		for c in 6:
			if e.level[c]>.1:
				out.on[c]+=1
				if not out.starts.has(c):out.starts[c]=out.steps/30.
			if (e.level[c]>.1)!=(was[c]>.1):out.turns+=1
		was=e.level.duplicate()
		out.lamps=maxi(out.lamps,e.lamps.size())
		out.halos=maxi(out.halos,e.halos.multimesh.visible_instance_count)
		if g.lights.town.box.w>0.:out.boxes+=1
	return out

func how():
	night()
	g.lights.dark=.9
	e.clear()
	var lens=[]
	for why in ["grid","backup","strange"]:
		for k in 12:
			e.dice.seed=100+k
			e.begin(e.town(place),why)
			lens.append(e.now.long)
			same(not e.now.runs[Surge.circuit(place)].is_empty(),"%s %d reaches the block he is in"%[why,k]) if e.now.runs[Surge.circuit(place)].is_empty() else null
			e.stop()
	same(lens.min()>=4. and lens.max()<=40.,"it lasts between four and forty seconds","%.1f..%.1f"%[lens.min(),lens.max()])
	e.dice.seed=4
	var grid=ran("grid")
	same(e.now.is_empty() and grid.steps<44*30,"the old grid comes and goes by itself",str(grid.steps))
	same(grid.starts.size()>=3 and grid.starts.values().max()-grid.starts.values().min()>1.,"block after block, not all at once",str(grid.starts))
	same(grid.turns>16,"with stabs and gaps",str(grid.turns))
	same(grid.halos>3 and grid.boxes>60,"lamps burn and light the street",str([grid.halos,grid.boxes]))
	var one=ran("backup")
	same(one.starts.size()<=2,"a generator carries one block or two",str(one.starts))
	var odd=ran("strange")
	same(odd.starts.size()==6 and odd.starts.values().max()-odd.starts.values().min()<.05 and odd.turns==12,"and on some nights all of it in the same instant",str([odd.starts,odd.turns]))
	same(not Surge.SAYS.has("numbers") and Airtime.LINES.has("numbers"),"the numbers are heard only then")
	for id in Surge.SAYS:same(Airtime.LINES[id].size()>4,"%s has a sentence to cut short"%id) if Airtime.LINES[id].size()<=4 else null

func seen():
	e.stop()
	same(g.lights.town.box==Vector4.ZERO and g.lights.town.render_target_update_mode==SubViewport.UPDATE_DISABLED and not e.halos.visible,"in the dark nothing of it is drawn")
	same(not e.lamp_near(place,9.),"and no lamp shows him")
	var before=g.lights.lit(place.x,place.y)
	e.dice.seed=4
	e.begin(e.town(place),"strange")
	for i in 90:
		e.step(1./30.)
		e.draw(1./30.)
	same(e.lamps.any(func(l):return e.glow_of(l)==0.) and e.lamps.any(func(l):return e.glow_of(l)>.5),"some lamps are dead for good, others burn")
	var burning=e.lamps.filter(func(l):return l[3]=="lamp" and e.glow_of(l)>.5)
	var q=Vector2(burning[0][0].x,burning[0][0].z)
	same(e.lamp_near(q,7.) and g.lights.lit(q.x,q.y)>before,"under one that burns he can be seen",str(g.lights.lit(q.x,q.y)))
	same(burning[0][0].y-L.y(q)>3. and burning[0][0].y-L.y(q)<5.,"the light sits in the head of the lamp",str(burning[0][0].y-L.y(q)))
	# The dead turn to it.
	s.undead.list=[]
	var z=s.undead.rise(q+Vector2(14.,0.),0,31)
	z.heat=0.
	z.sees=false
	e.call_in=0.
	e.step(1./30.)
	same(z.heat>0.,"and the dead come to the light")
	s.undead.list=[]
	# The sheet is drawn again only when something has changed.
	var n=0
	for i in 60:
		g.lights.town.render_target_update_mode=SubViewport.UPDATE_DISABLED
		e.clock=8.
		e.draw(0.)
		n+=int(g.lights.town.render_target_update_mode==SubViewport.UPDATE_ONCE)
	same(n<=1,"while nothing changes its sheet is not drawn again",str(n))
	# The same block in the script and in the shader.
	var bad=0
	for i in 400:
		var p=Vector2(sin(i*1.7)*3000.,cos(i*2.3)*3000.)
		if Surge.circuit(p)!=int(fposmod(floorf(p.x/52.)*2.+floorf(p.y/52.)*3.,6.)+.5):bad+=1
	same(bad==0,"windows and lamps of one block belong together",str(bad))
	var code=FileAccess.get_file_as_string("res://world/house.gdshader")
	same(code.contains("/52.)*2.") and code.contains("/52.)*3.,6.)"),"in the shader too")
	# Day breaks into it.
	g.climate.sun=.5
	e.step(1./30.)
	same(e.now.is_empty(),"at daybreak it is over")
	g.climate.sun=0.

# A television in a room: its glass shows snow, turned the way the set is, and lights the wall.
func set_():
	var Plans=load("res://world/plans.gd")
	var h=s.house
	var found=null
	for o in g.scene.settlement.structures:
		if o.kind!="house" or o.get("build")==null or found!=null:continue
		var plan_=Plans.plan(o.build,0)
		for k in plan_.things.size():
			if plan_.things[k].k=="tv" and e.jump(k*5.+o.build.p.y,o.build.p.x)<=.7 and found==null:found=[o.build,plan_,plan_.things[k]]
	same(found!=null,"there is a house with a television that was left on")
	if found==null:return
	var was=[h.s,h.storeys,h.floor_,h.inside]
	var node=Node3D.new()
	g.add_child(node)
	var b=found[0]
	node.transform=Transform3D(Basis(Vector3.UP,-b.yaw),Vector3(b.p.x,b.y,b.p.y))
	h.s=b
	h.floor_=0
	h.storeys={0:{"plan":found[1],"node":node}}
	h.inside=true
	e.level.fill(1.)
	e.room()
	var at=h.to_world(found[2].p)
	same(e.screen.visible and Vector2(e.screen.global_position.x,e.screen.global_position.z).distance_to(at)<.03,"its glass snows where it stands",str(e.screen.global_position))
	same(e.lit.any(func(l):return l.size()>2 and l[0].distance_to(at)<.01),"and throws its blue on the room")
	found[2].gone=true
	e.room()
	same(not e.screen.visible,"taken apart it shows nothing")
	h.inside=false
	e.room()
	same(not e.screen.visible and e.lit.is_empty(),"nor does it from outside")
	h.s=was[0];h.storeys=was[1];h.floor_=was[2];h.inside=was[3]
	node.free()
	e.stop()

func kept():
	e.clear()
	e.due=12.5
	e.last={"1,2":9.}
	var d=JSON.parse_string(JSON.stringify(e.pack()))
	e.clear()
	same(e.due<0. and e.last.is_empty(),"a new world knows nothing of it")
	e.unpack(d)
	same(e.due==12.5 and e.last.get("1,2")==9.,"what was goes into the save")
	e.unpack({})
	same(e.due<0.,"an old save without it is read")
