extends RefCounted
# Checks of the dead, run by tests/check.gd (PART=undead): how many are where, what they
# notice, the way around and through walls, fighting, guns, houses, cars and the save.
const L=preload("res://world/land.gd")
const Items=preload("res://life/items.gd")
const Flyover=preload("res://world/flyover.gd")
const Loot=preload("res://life/loot.gd")
const Husk=preload("res://life/husk.gd")
const Field=preload("res://life/field.gd")
const Undead=preload("res://life/undead.gd")
const Fight=preload("res://life/fight.gd")
const Bout=preload("res://life/bout.gd")
const Builds=preload("res://life/builds.gd")
const Body=preload("res://life/body.gd")
const Works=preload("res://life/works.gd")
var t
var by
var wild
var g
var h
var s
var u
var dt:=1./60.
var field:=Vector2.ZERO

func _init(to):
	t=to
	by=load("res://tests/life.gd").new(to)
	wild=load("res://tests/wild.gd").new(to)

func run(tree:SceneTree):
	var kept=Undead.share
	Undead.share=1.
	tables()
	mazes()
	await played(tree)
	Undead.share=kept

# --- Tables -----------------------------------------------------------------------------

func tables():
	var bad=[]
	for id in Fight.HAND.keys()+Fight.GUN.keys()+Undead.POCKETS.keys()+["rounds","shells"]:
		if not Items.DEF.has(id):bad.append(id)
	for id in Fight.HAND.keys()+Fight.GUN.keys():
		if not Items.DEF[id].has("uses"):bad.append(id+" lasts for ever")
	for table in [Loot.HOME,Loot.SHED,Loot.AUTO,Loot.CAR,Loot.COATS,Loot.DRAWER,Loot.PLACE.police[5]]:
		for id in table:
			if not Items.DEF.has(id):bad.append(id)
	t.test(bad.is_empty(),"every weapon is a known thing that wears out: %s"%[bad])
	Husk.make()
	var img=Husk.film.get_image()
	var wide=preload("res://life/figure.gd").BONES*3
	var sound=img.get_width()==wide
	for name in Husk.CLIPS:
		for k in 5:
			for way in Husk.WAYS:
				var f=Husk.frame(name,k/4.,way)
				var c=Husk.clip(name)
				var first=c[0]+way*Husk.long_
				sound=sound and f.x>=first and f.y<first+c[1] and f.z>=0. and f.z<=1.
	# The instances name their rows in half floats, and those are whole only so far.
	sound=sound and img.get_height()==Husk.WAYS*Husk.long_ and img.get_height()<=Husk.HALF+2048 and Husk.gone.size()==img.get_height()
	for y in img.get_height():
		for x in wide:
			var c=img.get_pixel(x,y)
			if is_nan(c.r+c.g+c.b+c.a) or absf(c.a)>4.:sound=false
	for m in Husk.meshes:
		var box=m.get_aabb()
		if box.position.y<-.03 or box.end.y<1.6 or box.end.y>2.05 or m.surface_get_array_index_len(0)/3>3600:
			print("Body ",box," ",m.surface_get_array_len(0)/3)
			sound=false
	t.test(sound,"every movement is kept whole, every body is lifesize")
	# Head down when it lies, up when it walks.
	var head=func(name,k):
		var row=int(Husk.frame(name,k).y)
		return img.get_pixel(3*3+1,row)
	falls(img)
	var city=L.city_of(0,0)
	var town=L.node(8,-8)
	var sum=func(at:Vector2,r:float):
		var n=0
		var cells=0
		for x in range(-int(r/48.),int(r/48.)+1):
			for y in range(-int(r/48.),int(r/48.)+1):
				n+=Undead.crowd(Undead.cell_of(at)+Vector2i(x,y))
				cells+=1
		return n/float(cells)
	var core=sum.call(city.p,200.)
	var edge=sum.call(city.p+Vector2(city.radius*.8,0),200.)
	var small=sum.call(town.p,100.)
	var out=sum.call(Vector2(-3000,2200),900.)
	print("The dead per 48 m square: city centre %.1f, its edge %.1f, a town %.1f, the country %.3f"%[core,edge,small,out])
	t.test(core>3. and core>edge*1.4 and edge>small*.5 and small>.4 and out<.2,"crowds in the city, hardly one in the woods")
	t.test(Undead.crowd(Vector2i(100,101))==Undead.crowd(Vector2i(100,101)),"the same place always holds the same number")

# How it goes down and gets up: from its feet to the ground, never under it, and what bears it
# stays where it is.
func falls(img:Image):
	var F=preload("res://life/figure.gd")
	var spot=func(row:int,bone:int,p:Vector3)->Vector3:
		var v=[]
		for k in 3:
			var c=img.get_pixel(bone*3+k,row)
			v.append(c.r*p.x+c.g*p.y+c.b*p.z+c.a)
		return Vector3(v[0],v[1],v[2])
	var under=0.
	var jump=0.
	var slip=0.
	var tall=[]
	for name in ["front","back","rise","rise_back"]:
		for way in Husk.WAYS:
			var from=int(Husk.frame(name,0.,way).x)
			var n=Husk.CLIPS[name][0]
			var before={}
			for i in n:
				var row=from+i
				var off=Vector3(Husk.gone[row].x,0,Husk.gone[row].y)
				for p in F.TOUCH+Husk.HANDS:
					var at=spot.call(row,p[0],p[1])
					under=minf(under,at.y)
				var hip=spot.call(row,F.HIP,F.JOINT[F.HIP])+off
				if before.has("hip"):jump=maxf(jump,hip.distance_to(before.hip))
				before.hip=hip
				# The foot he gets up on.
				if name=="rise" and i>n*.68:
					var foot=spot.call(row,F.FOOT_L,Vector3(-.1,0,-.05))+off
					if before.has("foot"):slip=maxf(slip,Vector2(foot.x-before.foot.x,foot.z-before.foot.z).length())
					before.foot=foot
				if i==0 or i==n-1:tall.append([name,i>0,spot.call(row,F.HEAD,Vector3(0,1.7,0)).y])
	t.test(under>-.06 and jump<.2 and slip<.03,"it falls and gets up on the ground: %.3f m under it, %.2f m in a step, the foot slips %.3f m"%[under,jump,slip])
	t.test(tall.all(func(v):return v[2]>1. if v[1]==v[0].begins_with("rise") else v[2]<.4),"from its feet to the ground and back up")

func mazes():
	# A room with one door: around the wall, or through it when it is weak.
	for cost in [4,80]:
		var f=Field.new(Vector2.ZERO,20,20,1.)
		for x in 20:
			if x!=18:f.down[9*20+x]=cost
		f.aim(Vector2(2.5,15.5))
		f.solve()
		var p=Vector2(2.5,3.5)
		var through=false
		for i in 60:
			var n=f.next(p)
			if n.is_empty():break
			through=through or n[1]>0
			p=f.middle(n[0])
		t.test(p.distance_to(Vector2(2.5,15.5))<.1 and through==(cost==4),"they go around a strong wall" if cost==80 else "they go through a weak one")
	var f=Field.new(Vector2.ZERO,44,44,1.)
	for i in 60:f.disc(Vector2(fposmod(i*7.3,44.),fposmod(i*13.7,44.)),1.1)
	f.aim(Vector2(22.5,22.5))
	var a=Time.get_ticks_usec()
	f.solve()
	print("A way across 44 x 44 m takes ",(Time.get_ticks_usec()-a)/1000.," ms on the worker")
	var arrived=0
	for k in 20:
		var p=Vector2(1.5+k*2,.5)
		for i in 120:
			var n=f.next(p)
			if n.is_empty():break
			p=f.middle(n[0])
		if p.distance_to(Vector2(22.5,22.5))<1.:arrived+=1
	t.test(arrived>=18,"from everywhere a way leads there: %d of 20"%arrived)

# --- Played -----------------------------------------------------------------------------

func play(seconds:float):by.play(g,seconds)

# A clean slate at a place: nobody but those put there.
func stand(p:Vector2,time:=3.45):
	s.skills.clear()
	wild.stand(p,time)
	u.clear()
	u.show()
	u.many=0.
	s.fight.clear()
	s.began=time-1.
	s.bag=[]
	s.builds.clear()
	s.hunt.arm=""
	g.lights.torch=false
	s.notes.clear()
	g.paint()

# One of them, wide awake or not.
func put(off:Vector2,kind:=0,awake:=true)->Dictionary:
	var z=u.rise(s.here()+off,kind,37+u.list.size())
	z.yaw=Vector2.UP.angle_to(-off)
	z.aim=z.yaw
	z.think=0.
	z.wait=99.
	z.turn=NAN
	if awake:
		z.heat=16.
		z.goal=s.here()
	return z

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
	u=s.undead
	u.at_once=true
	s.dice.seed=4
	u.dice.seed=4
	for q in [wild]:
		q.g=g
		q.h=h
		q.s=s
	g.on_action("life")
	field=wild.bare_field()
	senses()
	chase()
	warned()
	pushing()
	down_and_up()
	blows()
	bouts()
	guns()
	walls()
	houses()
	behind_doors()
	openings()
	creeping()
	cars()
	crowds()
	voices()
	print("Played the dead ",Time.get_ticks_msec()-t0," ms")
	g.hud=null
	g.queue_free()
	await tree.process_frame

func senses():
	stand(field)
	var ahead=put(Vector2(12,0),0,false)
	u.survey(field)
	t.test(u.sees(ahead,field,12.),"by day it sees him twelve metres off")
	ahead.yaw+=PI
	t.test(not u.sees(ahead,field,12.) and u.sees(ahead,field,1.3),"not behind its back")
	stand(field,3.98)
	g.weather.reset(g.climate)
	for i in 5:g.paint()
	var night=put(Vector2(12,0),0,false)
	u.survey(field)
	var dark=u.sees(night,field,12.)
	s.flare=1.
	var lit=u.sees(night,field,12.)
	var far=u.beacon()
	s.flare=0.
	print("In the dark: seen ",dark,", with a torch ",lit,", torch noticed from ",roundi(far)," m, dark ",g.lights.dark)
	t.test(not dark and lit and far>25.,"darkness hides him, a torch gives him away")
	stand(field)
	var deaf=put(Vector2(0,30),0,false)
	deaf.yaw=PI*.5
	s.start("tell","-")
	u.step(.4)
	var quiet=deaf.heat
	s.sound(field,60.)
	t.test(quiet<=0. and deaf.heat>5. and deaf.goal.distance_to(field)<6.,"a noise turns it around")
	stand(field)
	u.many=1.
	# As if a town stood within earshot.
	var c=Undead.cell_of(field+Vector2(200,0))
	u.add(c,8)
	s.sound(field,420.)
	for i in 80:u.ask_around()
	var on_way=0
	for q in u.coming:
		if Undead.cell_of(q.from)==c:on_way+=q.n
	t.test(on_way>=1 and u.count(c)==Undead.crowd(c)+8-on_way and on_way<8,"a shot brings %d of 8 from 200 m off"%on_way)
	# A world with many of them: a place must not grow by itself each time one comes or goes.
	var ordinary=s.person.sums.duplicate()
	var luck=[u.dice.state,s.dice.state]
	var before_=u.shift.duplicate(true)
	var sent=u.coming.duplicate(true)
	for thick in [.5,1.,1.7]:
		s.person.sums.dead=thick
		var worst=0
		for step_ in 6:
			var there=c+Vector2i(step_,3)
			var first=u.count(there)
			for i in 60:
				u.add(there,1)
				u.add(there,-1)
			worst=maxi(worst,absi(u.count(there)-first))
			u.add(there,5)
			u.add(there,-2)
			worst=maxi(worst,absi(u.count(there)-first-3))
		t.test(worst==0,"with a share of %.1f a place holds what came to it: off by %d"%[thick,worst])
	# What an older version let grow is mended on loading, and a shot is over at once.
	var spoilt=str_to_var(var_to_str(u.pack()))
	spoilt.shift={c:[7886604506634312704,s.time],c+Vector2i(0,1):[-7886604506634312704,s.time],c+Vector2i(1,0):[971821364,s.time],c+Vector2i(1,1):[4,s.time]}
	spoilt.coming=[{"n":534501750,"from":field,"to":field,"when":s.time},{"n":3,"from":field,"to":field,"when":s.time+1.}]
	var held=u.list
	u.list=[]
	u.unpack(spoilt)
	t.test(u.shift.size()==1 and u.coming.size()==1 and u.count(c)<=Undead.FULL,"numbers that ran away are mended on loading")
	u.called=0.
	var since=Time.get_ticks_msec()
	s.sound(field,420.)
	for i in 80:u.ask_around()
	t.test(Time.get_ticks_msec()-since<1500,"a shot in a crowded world is over in %d ms"%(Time.get_ticks_msec()-since))
	for z in u.list.duplicate():u.list.erase(z)
	u.list=held
	u.shift=before_
	u.coming=sent
	s.person.sums=ordinary
	u.dice.state=luck[0]
	s.dice.state=luck[1]
	if not u.coming.is_empty():
		u.many=0.
		on_way=0
		for q in u.coming:on_way+=q.n
		s.time+=.1
		u.arrive(field)
		t.test(u.list.size()==on_way and u.list.all(func(z):return z.p.distance_to(field)>20. and z.heat>0.),"they arrive when the time has passed")

# What the screen says of a chase holds still.
func warned():
	stand(field)
	var ring=[put(Vector2(9,0)),put(Vector2(0,10)),put(Vector2(-11,0))]
	u.at_once=true
	var turns=0
	var before=0
	var most=0
	for i in 480:
		s.step(1./120.,Vector2.ZERO,false)
		s.body.health=1.
		if u.after<before:turns+=1
		before=u.after
		most=maxi(most,u.after)
		if i>120:s.body.wounds.clear()
		if i==240:
			for z in ring:z.p=s.here()+(z.p-s.here()).normalized()*9.
	t.test(most==3 and turns==0,"the number after him does not waver: %d falls"%turns)
	var one=ring[0]
	for z in ring:
		z.sees=false
		z.heat=0.
	u.list.clear()
	var gone=0.
	while u.after>0 and gone<9.:
		u.step(1./120.)
		gone+=1./120.
	t.test(gone>2. and gone<5.,"the warning goes %.1f s after the last of them"%gone)
	# One that loses sight of him for a moment.
	u.list=[one]
	one.sees=true
	one.heat=5.
	u.chasing=1
	u.count_on(.1)
	u.chasing=0
	for i in 20:u.count_on(.1)
	var held=u.after==1
	u.chasing=1
	u.count_on(.1)
	t.test(held and u.after==1,"a tree between them does not end it")
	u.clear()
	# Signs of trouble about the edge of a level.
	var k=h.life_screen
	k.shown.clear()
	h.looks.clock=1000.
	var seen={}
	for i in 60:
		h.looks.clock+=.2
		var all=[{"id":"cold","level":i%2+1},{"id":"wet","level":i%2},{"id":"tired","level":2 if i%4<2 else 1}]
		if i>3:seen[str(k.steady(all).map(func(q):return [q.id,q.level]))]=true
		else:k.steady(all)
	t.test(seen.size()==1,"signs stay where they are while the body wavers: %s"%[seen.keys()])
	h.looks.clock+=4.
	k.steady([])
	t.test(k.steady([]).is_empty(),"and go when it is over")

func chase():
	for wear in [["tee"],["sweater","parka","gloves","thermal","boots"]]:
		var hurt=0.
		var held=false
		var time=0.
		for k in 5:
			stand(field)
			s.body.worn={}
			for id in wear:s.body.worn[Items.DEF[id].slot]=Items.make(id)
			var z=put(Vector2(11,3))
			time=0.
			while u.holding==0 and time<16.:
				play(.1)
				time+=.1
			held=held or u.holding>0
			play(10.)
			hurt+=s.body.wounds.size()
			if k==0 and wear.size()==1:t.test(z.p.distance_to(s.here())<1.3 and time>5.,"it walks up to him in %.1f s"%time)
		if wear.size()==1:
			t.test(held and hurt>8.,"it takes hold and bites: %d wounds in 5 x 10 s"%hurt)
			bare=hurt
		else:t.test(hurt<bare*.75 and hurt>0.,"thick clothes keep some teeth out: %d against %d"%[hurt,bare])
	# Walking away is enough for one of the common ones.
	stand(field)
	var slow=put(Vector2(4,0))
	var fast=put(Vector2(4.5,1),2)
	t.touch(h,5,Vector2(136,h.size.y-91),true)
	t.drag(h,5,Vector2(136,h.size.y-91)+Vector2(-52,0))
	play(6.)
	t.touch(h,5,Vector2.ZERO,false)
	var a=slow.p.distance_to(s.here())
	var b=fast.p.distance_to(s.here())
	t.test(a>5. and b<2.5,"he outwalks the slow one, not the quick one: %.1f and %.1f m"%[a,b])
	# Work is dropped when one comes.
	stand(field)
	s.rest()
	put(Vector2(14,0))
	play(1.)
	t.test(not s.resting and s.notes.any(func(n):return n[0].contains("Zombi")),"he does not go on resting while one comes")
	stand(field)
	s.body.tired=1.
	put(Vector2(14,0))
	s.sleep()
	t.test(not s.body.asleep,"nobody falls asleep with one near")
var bare:=0.

# What is heard of them: whose, from where, and what walls leave of it.
func voices():
	var h_=u.throats
	stand(field)
	u.list.clear()
	h_.clear()
	var here=s.here()
	var x=g.camera.basis.x
	var right=Vector2(x.x,x.z).normalized()
	# Each throat its own.
	var tones={}
	var kinds={}
	for k in 24:
		var z=put(Vector2(300.+k,0),0,false)
		z.who=k*37
		z.look=k%Husk.LOOKS.size()
		tones[snappedf(h_.pitch(z),.01)]=true
		kinds[h_.voice(z)]=true
	var lady=put(Vector2(340,0),2,false)
	lady.look=Husk.LOOKS.size()+2
	t.test(range(9).all(func(k):return put(Vector2(350.+k,0),2,false).look>=Husk.LOOKS.size()) and h_.voice(lady) in ["high","dry"],"those that run look like none of the others, and have voices")
	t.test(tones.size()>=14 and kinds.size()==4 and h_.recordings().size()==49 and not h_.recordings().values().has(null),"the dead have throats of their own: %d pitches, %d voices, %d recordings"%[tones.size(),kinds.size(),h_.recordings().size()])
	u.list.clear()
	# Nearer is louder and brighter, and it comes from its side.
	var rows=[]
	for d in [3.,10.,20.,28.]:
		var w=h_.way(here+right*d,-1)
		w[0]=1.
		w[1]=20000.
		rows.append(h_.heard(w,.42,30.))
	t.test(range(1,4).all(func(k):return rows[k][0]<rows[k-1][0]*.75 and rows[k][2]<rows[k-1][2]),"farther off they are softer and duller: %s"%[rows.map(func(r):return "%.3f/%d"%[r[0],r[2]])])
	var sides=[h_.side(here+right*12.),h_.side(here-right*12.),h_.side(here+right.orthogonal()*12.),h_.side(here+right*.4)]
	t.test(sides[0]>.6 and sides[1]<-.6 and absf(sides[2])<.05 and absf(sides[3])<.2,"they are heard on the side they are on: %s"%[sides.map(func(v):return snappedf(v,.01))])
	# What it is up to sets the sort of sound, and how often.
	var z=put(Vector2(9,0),0,false)
	z.stay=1e6
	var count={}
	var told={}
	for state in ["calm","hunt"]:
		h_.clear()
		z.mute=0.
		z.cry=""
		var n=0
		var twice=false
		var last=""
		for k in 18000:
			z.p=here+right*9.
			z.heat=20. if state=="hunt" else 0.
			z.mood="idle"
			h_.said.clear()
			h_.tick(1./60.)
			for c in h_.said:
				n+=1
				twice=twice or c[1]==last
				last=c[1]
				told[c[0]]=true
		count[state]=n
		t.test(not twice,"never the same recording twice running (%s)"%state)
	t.test(count.calm>=12 and count.calm<=48 and count.hunt>=count.calm*1.5 and told.has("calm") and told.has("pant") and told.has("hunt") and not told.has("see"),"in 300 s one that wanders is heard %d times, one that hunts %d times"%[count.calm,count.hunt])
	# Struck, and struck dead.
	h_.clear()
	z.hp=5.
	z.mood="idle"
	u.wound(z,.1,right,0.)
	var ow=h_.said.back()[0]
	z.hp=.01
	u.wound(z,1.,right,0.)
	t.test(ow=="pain" and h_.said.back()[0]=="end" and h_.mouths.filter(func(m):return m.left>0.).size()==1,"a blow makes it cry out, its last cry cuts that short: %s, %s"%[ow,h_.said.back()[0]])
	# A crowd does not fill the ears.
	u.list.clear()
	h_.clear()
	for k in 40:put(Vector2.from_angle(k*.7)*(8.+k*.5),0,false)
	var heard_=0
	var most=0
	for k in 1800:
		h_.said.clear()
		h_.tick(1./60.)
		heard_+=h_.said.size()
		most=maxi(most,h_.mouths.filter(func(m):return m.left>0.).size())
	t.test(heard_>=10 and heard_<=66 and most<=h_.MOUTHS,"forty that wander: %d sounds in 30 s, at most %d at once"%[heard_,most])
	var steps_=0
	for k in 40:
		u.list[k].pace=.5
		u.list[k].clip="drag"
	for k in 600:
		for one in u.list:one.t=fposmod(one.t+.012,1.)
		h_.tick(1./60.)
		steps_=maxi(steps_,h_.feet.filter(func(m):return m.left>0.).size())
	t.test(steps_>0 and steps_<=h_.FEET,"the nearest are heard walking")
	# The far horde comes from its own side.
	h_.clear()
	h_.far_off(right,.6)
	var r_=h_.said.back()
	h_.far_off(-right,.6)
	t.test(r_[3]>.4 and h_.said.back()[3]<-.4 and r_[4]<=1500.,"a horde far off rumbles on its own side")
	u.list.clear()
	h_.clear()

# In a house: through the wall next to nothing, through an open door plainly and from there.
func behind_doors():
	if home_with_window()<0:return
	var house=s.house
	var h_=u.throats
	var way=house.ways[0]
	for k in house.ways.size():house.set_door(k,false)
	be(Vector2(way.x,way.z-1.4))
	t.test(house.inside,"inside, behind the front door")
	var p=house.to_world(Vector2(way.x+2.,way.z+5.))
	var shut=h_.heard(h_.way(p,-1),.6,44.)
	house.set_door(0,true)
	var w=h_.way(p,-1)
	var open=h_.heard(w,.6,44.)
	var door=house.to_world(Vector2(way.x,way.z))
	house.set_door(0,false)
	t.test(open[0]>shut[0]*1.4 and open[2]>shut[2]*2. and w[3].distance_to(door)<w[3].distance_to(p),"behind a shut door it is %.2f at %d Hz, through the open one %.2f at %d Hz and from the door"%[shut[0],shut[2],open[0],open[2]])
	if house.s.floors>1:
		var up=h_.heard(h_.way(s.here(),1),.6,44.)
		t.test(up[0]<.35 and up[0]>.02 and up[2]<1300.,"steps overhead come dull through the ceiling: %.2f at %d Hz"%[up[0],up[2]])
	h_.clear()

func pushing():
	stand(field)
	var z=put(Vector2(.8,0))
	play(2.2)
	t.test(u.holding==1 and s.fight.freedom()<.5 and s.fight.close()=="push","held, he hardly gets away")
	var breath=s.body.breath
	by.press(h,9,h.life_screen.shove_at())
	t.test(z.mood in ["reel","down"] and s.body.breath<breath and s.game.walker.motion.gesture=="push","the button pushes it off")
	play(.3)
	t.test(u.holding==0,"he is free")
	var down=0
	for k in 40:
		stand(field)
		z=put(Vector2(.9,0))
		s.fight.shove()
		if z.mood=="down":down+=1
	t.test(down>8 and down<28,"now and then one goes down: %d of 40"%down)
	stand(field)
	z=put(Vector2(.7,0))
	u.topple(z,Vector2.RIGHT)
	t.test(s.fight.close()=="stomp","one that lies can be trodden on")
	var n=0
	while u.list.has(z) and n<9:
		z.stay=9.
		s.fight.rest=0.
		by.press(h,9,h.life_screen.shove_at())
		n+=1
	t.test(not u.list.has(z) and u.bodies.size()==1 and n>=3,"after %d kicks it is over"%n)

# Down it goes with its whole length, and up again in its own time; one that dies lies where it fell.
func down_and_up():
	var took=[]
	for kind in [0,2]:
		for way in [Vector2.RIGHT,Vector2.LEFT]:
			stand(field)
			var z=put(Vector2(9.,0),kind,false)
			z.yaw=Vector2.UP.angle_to(Vector2.LEFT)
			z.think=99.
			u.topple(z,way)
			z.stay=.2
			var from=z.p
			var secs=0.
			while z.mood=="down" and secs<9.:
				u.go(z,1./60.,s.here())
				secs+=1./60.
			var far=(z.p-from).dot(way)
			while z.mood=="rise" and secs<9.:
				u.go(z,1./60.,s.here())
				secs+=1./60.
			took.append([z.clip,snappedf(secs,.1),snappedf(far,.01)])
	t.test(took.all(func(v):return v[2]>.6 and v[2]<1.7) and absf(took[0][1]-3.6)<.15 and absf(took[2][1]-2.45)<.15,"it falls its length and gets up, the quick one sooner: %s"%[took])
	stand(field)
	u.bodies.clear()
	var z=put(Vector2(9.,0),0,false)
	z.yaw=Vector2.UP.angle_to(Vector2.LEFT)
	var from=z.p
	u.fell(z,Vector2.RIGHT)
	u.list.erase(z)
	var b=u.bodies[0]
	var ends=b.p
	for k in 90:u.draw(1./60.)
	t.test(b.clip=="back" and b.t>=1. and not b.has("from") and b.p==ends and (ends-from).dot(Vector2.RIGHT)>.6,"a dead one lies where it fell")
	u.bodies.clear()

# Every move of every tool, played out: hands, reach, the moment of the harm and what it does to him.
func bouts():
	var m=g.walker.motion
	var f=g.walker.figure
	var loose=[]
	var short=[]
	var early=[]
	var stiff=[]
	var clips={}
	for id in Bout.WAYS:
		var way=Bout.WAYS[id]
		for turn in way.moves.size():
			stand(field)
			if id!="fist":
				s.bag=[Items.make(id)]
				s.hunt.take_up(id)
			g.walker.face(Vector2.RIGHT)
			s.body.breath=1.
			var off=Vector2(.95 if id=="fist" else minf(1.4,Fight.HAND[id].reach*.92),0)
			var z=put(off,0)
			z.hp=50.
			s.fight.chain=id
			s.fight.since=0.
			s.fight.turn_=turn-1
			s.fight.strike()
			if s.fight.blow.is_empty():
				short.append(id+" did not strike")
				continue
			var move=s.fight.blow.move
			var still=0
			var n=0
			while not s.fight.blow.is_empty() and n<240:
				n+=1
				z.think=9.
				if not s.fight.blow.done:
					z.p=s.here()+off
					z.yaw=Vector2.UP.angle_to(Vector2.LEFT)
					z.stay=1.
				var was=s.fight.blow.done
				var t0=s.fight.blow.t
				s.fight.step(dt)
				s.show_body(dt)
				f.hold(id if id!="fist" else "")
				m.tick(dt)
				if s.fight.blow.is_empty():break
				if s.fight.blow.t==t0:still+=1
				if not s.fight.blow.done and z.hp<50.:early.append(id+" "+move)
				if id!="fist" and n>12:
					if way.has("left"):
						var gap=f.place(5,f.FIST_L-Vector3(f.span,0,0)).distance_to(f.gun_at*Vector3(0,0,way.left))
						if gap>.05:loose.append("%s %s %.2f"%[id,move,gap])
				if s.fight.blow.done and not was:
					if z.hp>=50.:short.append("%s %s missed"%[id,move])
					# Now and then a kick lays him flat at once.
					if not z.clip in ["back","front"]:clips[move]=z.clip
			if absf(still*dt-way.hold-(.025 if move=="kick" else 0.))>.04:stiff.append("%s %s %.3f"%[id,move,still*dt])
	t.test(loose.is_empty(),"through every blow both hands stay on the tool %s"%[loose.slice(0,6)])
	t.test(short.is_empty() and early.is_empty(),"the harm is done when the tool arrives, not before %s %s"%[short.slice(0,6),early.slice(0,4)])
	t.test(stiff.is_empty(),"and it stops there for as long as the tool is heavy %s"%[stiff.slice(0,6)])
	t.test(clips.has("sweep") and not clips.sweep.ends_with("_l") and clips.has("sweep_back") and not clips.sweep_back.ends_with("_r") and not clips.values().any(func(c):return c in ["arch","lurch","trip"]),"he goes the way the blow sends him %s"%[clips])
	# At nothing the arm does not stop.
	stand(field)
	s.bag=[Items.make("bat")]
	s.hunt.take_up("bat")
	s.fight.strike()
	var held_=0
	for k in 90:
		if s.fight.blow.is_empty():break
		var t0=s.fight.blow.t
		s.fight.step(dt)
		if not s.fight.blow.is_empty() and s.fight.blow.t==t0:held_+=1
	t.test(held_==0 and not m.met,"a blow at nothing goes through")
	stand(field)
	s.fight.strike()
	t.test(s.fight.blow.is_empty(),"with nobody near the bare hands stay down")

func blows():
	var need={}
	for id in Fight.HAND:
		var n=0
		for k in 10:
			stand(field)
			s.bag=[Items.make(id)]
			s.hunt.take_up(id)
			var z=put(Vector2(1.,0))
			while u.list.has(z) and n<400:
				# Standing up to be hit: only the count matters here.
				s.body.breath=1.
				z.mood="idle"
				z.p=field+Vector2(1.,0)
				z.stay=0.
				s.fight.blow={"id":id,"t":.7,"secs":1.,"way":Vector2.RIGHT,"done":true}
				s.fight.land()
				n+=1
		need[id]=n/10.
	print("Blows for one of them: ",need)
	t.test(need.axe<2.2 and need.stone_axe<2.8 and need.stone_knife>need.knife and need.club>need.bat and need.stone_knife<6.,"an axe takes one or two blows, a stone knife four or so")
	stand(field)
	s.bag=[Items.make("axe")]
	by.press(h,8,h.life_screen.arm_button().get_center())
	t.test(s.hunt.arm=="axe" and h.life_screen.at_ready() and s.works.in_hand()=="axe" and h.life_screen.arm_name()=="BALTA","the axe is taken in hand")
	var z=put(Vector2(1.3,0))
	z.think=9.
	var left=s.bag[0].left
	t.touch(h,8,h.life_screen.main_button(),true)
	play(.3)
	t.test(not s.fight.blow.is_empty() and z.hp>=1.,"the blow takes time to land")
	play(4.5)
	t.touch(h,8,h.life_screen.main_button(),false)
	t.test(not u.list.has(z) and s.bag[0].left<left and s.body.breath<.9 and s.fight.killed==1,"holding the button goes on striking till it falls")
	var b=u.bodies[0]
	g.walker.hero.p=b.p+Vector2(.5,0)
	s.feel()
	t.test(s.offers.any(func(o):return o.do=="frisk"),"the body can be searched")
	by.take_offer(g,h,"frisk")
	play(3.2)
	t.test(b.has("things"),"and is, once")
	h.life_screen.close()
	stand(field)
	s.bag=[Items.make("stick",2),Items.make("stone_knife")]
	t.test(by.make(g,h,"Sopa yont") and s.has("club"),"a club is whittled")
	stand(field)
	s.bag=[Items.make("bow"),Items.make("fletched",9)]
	s.hunt.arm="bow"
	z=put(Vector2(9,0))
	var shot=0
	while u.list.has(z) and shot<9:
		z.mood="idle"
		z.p=field+Vector2(9,0)
		z.pace=0.
		s.hunt.pull=1.
		s.hunt.aiming=true
		s.hunt.way=Vector2.RIGHT
		s.hunt.loose()
		for i in 40:s.hunt.step(dt)
		shot+=1
	t.test(not u.list.has(z) and shot<=5,"arrows bring one down: %d"%shot)

func guns():
	for id in ["pistol","shotgun"]:
		stand(field)
		s.bag=[Items.make(id,1,{"load":0}),Items.make(Fight.GUN[id].ammo,20)]
		s.hunt.take_up(id)
		s.fight.fire(Vector2.RIGHT,1.)
		var empty=s.fight.filling>0.
		play(3.6)
		var full=s.fight.loaded(id)==Fight.GUN[id].holds and s.fight.rounds(id)==20-Fight.GUN[id].holds
		var n=0
		# Many of them: with a few the dice alone decide. A fresh gun now and then, or it wears out.
		for k in 120:
			if k%24==0:s.bag[0]=Items.make(id,1,{"load":2})
			var z=put(Vector2(7,0))
			while u.list.has(z) and n<1200:
				z.mood="idle"
				z.p=field+Vector2(7,0)
				z.pace=0.
				s.bag[0].load=2
				s.fight.rest=0.
				s.fight.filling=0.
				s.fight.fire(Vector2.RIGHT,1.)
				n+=1
		print("Shots for one of them with the ",id," at 7 m: ",n/120.)
		t.test(empty and full and n<=(396 if id=="pistol" else 210),"the %s is loaded, shoots and kills"%id)
	stand(field)
	s.bag=[Items.make("pistol",1,{"load":3}),Items.make("rounds",2)]
	by.press(h,8,h.life_screen.arm_button().get_center())
	t.touch(h,8,h.life_screen.main_button(),true)
	play(.8)
	t.touch(h,8,h.life_screen.main_button(),false)
	t.test(s.bag[0].load==2 and s.undead.throats.hush>0. and s.wild.din>200.,"aim, let go, and everyone hears it")

func build(k:Vector3i,kind:String):
	s.builds.pieces[k]={"kind":kind,"at":k,"n":Builds.steps(kind),"hp":1.,"daub":0,"level":snappedf(s.builds.level_at(k),.01),"open":false,"turn":0,"day":s.time}
	s.builds.touch(k)

func walls():
	# Four walls around him, one of wattle.
	stand(field)
	var c=Builds.cell_of(field)
	var ring=[Vector3i(c.x,c.y,0),Vector3i(c.x,c.y+1,0),Vector3i(c.x,c.y,1),Vector3i(c.x+1,c.y,1)]
	for i in 4:build(ring[i],"wattle" if i==0 else "palisade")
	g.walker.hero.p=(Vector2(c)+Vector2(.5,.5))*Builds.CELL
	s.at=s.here()
	s.sense=0.
	s.feel()
	var gang=[]
	for k in 4:gang.append(put(Vector2.from_angle(k*1.4)*7.))
	u.look=0.
	var time=0.
	while s.builds.pieces.has(ring[0]) and time<120.:
		for z in gang:
			z.heat=16.
			z.goal=s.here()
		play(1.)
		time+=1.
		if time==20.:t.test(gang.any(func(z):return z.mood=="bang") and u.holding==0,"they beat on what keeps them out")
	t.test(not s.builds.pieces.has(ring[0]) and s.builds.pieces.has(ring[1]) and s.builds.pieces.has(ring[2]) and time>20.,"the weakest wall gives way, after %d s"%time)
	time=0.
	while u.holding==0 and time<20. and s.over=="":
		play(1.)
		time+=1.
	t.test(u.holding>0 or not s.body.wounds.is_empty(),"and they come through the gap")

func houses():
	var town=L.node(8,-8)
	stand(town.p)
	g.scene.update(town.p,215.)
	g.scene.finish()
	s.house.scan=0.
	var it=null
	for k in g.scene.chunks:
		for q in g.scene.chunks[k].items:
			if q.get("build")!=null and q.build.use=="house" and (it==null or q.build.p.distance_to(town.p)<it.build.p.distance_to(town.p)):it=q
	t.test(it!=null,"a house in the test town")
	if it==null:return
	var house=s.house
	house.take(it)
	house.collect(0,true)
	house.set_door(0,false)
	var way=house.ways[0]
	var out=house.to_world(Vector2(way.x,way.z+2.2))
	var within=house.to_world(Vector2(way.x,way.z-1.))
	u.many=1.
	u.housed={}
	var found=0
	for f in 1:
		u.indoors()
		found=u.housed[house.key_of(house.s)][0]
	t.test(found>=0 and u.list.filter(func(z):return z.floor==0).size()<=found,"who is in the house follows from the place: %d"%found)
	var seen=0
	var full=0
	for k in 200:
		var r=Loot.dice(Vector2(k*31,k*17),700)
		if r.randf()<Undead.TENANTS.home:full+=1
		seen+=1
	t.test(full>50 and full<120,"somebody waits in every second or third home")
	u.many=0.
	u.list=[]
	u.housed={}
	# He shuts himself in; two of them beat the door down.
	g.walker.hero.p=within
	s.at=within
	play(.5)
	t.test(house.inside and not house.is_open(0),"he stands inside behind a shut door")
	var pair=[]
	for k in 2:
		var z=u.rise(out+Vector2(k*.7,0).rotated(house.s.yaw),0,40+k)
		pair.append(z)
	var time=0.
	while not house.is_broken(0) and time<130.:
		for z in pair:
			z.heat=16.
			z.goal=s.here()
		play(1.)
		time+=1.
	t.test(house.is_broken(0) and house.is_open(0) and time>25.,"the door holds two of them for %d s"%time)
	time=0.
	while s.over=="" and s.body.wounds.is_empty() and u.holding==0 and time<25.:
		play(.5)
		time+=.5
	t.test(pair.any(func(z):return z.floor==0) and (u.holding>0 or not s.body.wounds.is_empty()),"then they are in the room")
	u.list=[]
	u.holding=0
	s.over=""
	s.body=Body.new(4)
	s.bag=[Items.make("stick",4),Items.make("cord")]
	play(.3)
	g.walker.hero.p=house.to_world(Vector2(way.x,way.z-.7))
	s.feel()
	t.test(s.offers.any(func(o):return o.do=="fix"),"a broken door can be mended")
	by.take_offer(g,h,"fix")
	play(11.)
	t.test(not house.is_broken(0) and not house.is_open(0) and not s.has("cord"),"and shuts again")
	house.drop()
	g.walker.room=house

# A house of the test town with a window he fits through.
func home_with_window()->int:
	var town=L.node(8,-8)
	stand(town.p,1.45)
	g.scene.update(town.p,215.)
	g.scene.finish()
	var house=s.house
	for k in g.scene.chunks:
		for q in g.scene.chunks[k].items:
			if q.get("build")==null or q.build.use!="house" or q.build.p.distance_to(town.p)>90.:continue
			house.take(q)
			house.collect(0,true)
			for w in house.gaps:
				if not w.window or g.walker.inside(house.to_world(w.out),.3):continue
				u.survey(house.to_world(w.out))
				if u.blocked({"floor":-1},house.to_world(w.out+w.n*4.)) or not u.clear_between(house.to_world(w.out),house.to_world(w.out+w.n*5.),-1):continue
				return w.id
	return -1

func be(own:Vector2):
	g.walker.hero.p=s.house.to_world(own)
	s.at=g.walker.hero.p
	play(.3)

func openings():
	var id=home_with_window()
	t.test(id>=0,"a window he fits through")
	if id<0:return
	var house=s.house
	var w=house.gap(id)
	for k in house.ways.size():house.set_door(k,false)
	be(w.out)
	house.touch(id).free=false
	house.touch(id).curtain=0
	var locked=house.is_locked_window(id)
	house.touch(id).free=true
	s.feel()
	t.test(not house.inside and s.offers.any(func(o):return o.do=="sash") and not house.passable(id),"a window that is not locked opens from outside")
	by.take_offer(g,h,"sash")
	s.feel()
	t.test(house.passable(id) and s.offers.any(func(o):return o.do=="vault"),"an open one lets him in")
	s.start("vault",id,"GİR")
	play(.7)
	var mid=s.astride() and g.walker.lift>house.height+.3
	play(1.6)
	t.test(mid and house.inside and s.doing.is_empty() and not g.walker.inside(s.here(),.27),"he climbs over the sill and stands in the room")
	# Out again when he is stopped on the way.
	s.start("vault",id,"ÇIK")
	play(.3)
	s.stop()
	t.test(house.inside and not s.astride() and not g.walker.inside(s.here(),.27),"stopped on the sill he is back in the room")
	by.take_offer(g,h,"sash")
	# Breaking glass is loud and leaves shards.
	house.touch(id).free=false
	house.fits[house.key_of(house.s)].gaps[id].open=false
	be(w.out)
	s.wild.din=0.
	s.feel()
	if locked:t.test(s.offers.any(func(o):return o.do=="smash"),"a locked one has to be broken")
	s.start("smash",id,"KIR")
	while not s.doing.is_empty():play(.05)
	t.test(house.passable(id) and house.state(id).broken and s.wild.din>20.,"breaking it is heard")
	be(w.in)
	s.feel()
	s.start("shards",id,"")
	while not s.doing.is_empty():play(.05)
	t.test(house.state(id).clear,"the shards can be cleared away")
	# Curtains: who stands outside sees in, or not.
	var z=u.rise(house.to_world(w.out+w.n*3.),0,41)
	z.yaw=Vector2.UP.angle_to(s.here()-z.p)
	u.survey(s.here())
	var d=z.p.distance_to(s.here())
	var plain=u.sees(z,s.here(),d)
	s.low=true
	var under=u.sees(z,s.here(),d)
	s.low=false
	s.bag=[Items.make("cloth")]
	s.start("curtain",id,"")
	while not s.doing.is_empty():play(.05)
	t.test(plain and not under and house.hung(id)==1 and not s.has("cloth") and not u.sees(z,s.here(),d),"through a bare window he is seen, below the sill or behind a curtain not")
	for o in house.gaps:
		if o.window:house.touch(o.id).curtain=1
	var dim=house.shown()
	house.touch(id).curtain=2
	t.test(dim<.2 and house.shown()==1.,"with every curtain drawn hardly any light gets out")
	# Boards.
	u.list=[]
	s.feel()
	t.test(not s.offers.any(func(o):return o.do in ["nailup","unboard"]),"no boards without board and hammer")
	s.bag=[Items.make("plank",4),Items.make("nail",12),Items.make("hammer")]
	for k in 3:
		s.feel()
		s.start("nailup",id,"")
		while not s.doing.is_empty():play(.05)
	t.test(house.state(id).boards==3 and Items.count(s.bag,"plank")==1 and Items.count(s.bag,"nail")==6 and not house.passable(id),"three boards close it")
	s.feel()
	t.test(not s.offers.any(func(o):return o.do in ["vault","nailup"]) and s.offers.any(func(o):return o.do=="unboard"),"then nobody climbs through")
	s.start("unboard",id,"")
	while not s.doing.is_empty():play(.05)
	t.test(house.state(id).boards==2 and Items.count(s.bag,"plank")==2,"a board taken down is kept")
	# A leaf does not swing through somebody who stands in the doorway.
	u.list=[]
	var gap=house.ways[0]
	be(Vector2(gap.x,gap.z-2.))
	house.set_door(0,true)
	u.rise(house.to_world(Vector2(gap.x+.1,gap.z+.1)),0,41)
	house.use_door(0)
	var jammed=house.is_open(0)
	u.list[0].p=house.to_world(Vector2(gap.x,gap.z+.8))
	house.use_door(0)
	t.test(jammed and not house.is_open(0),"with one of them in the doorway it does not close, with it a step outside it does")
	u.list=[]
	# The door too.
	var way=house.ways[0]
	be(Vector2(way.x,way.z-.7))
	house.set_door(0,false)
	s.start("nailup",0,"")
	while not s.doing.is_empty():play(.05)
	s.feel()
	t.test(house.state(0).boards==1 and not s.offers.any(func(o):return o.do=="door"),"a boarded door stays shut")
	be(Vector2(way.x,way.z+.7))
	s.feel()
	t.test(s.offers.any(func(o):return o.do=="tell" and o.name=="Tahta çakılı"),"from outside as well")
	# Kept in the save, and drawn.
	house.fittings.scan=0.
	house.fittings.draw(.1)
	var there=house.fittings.shown.size()
	var kept=bytes_to_var(var_to_bytes(s.pack()))
	t.test(there>=1 and kept.fits[house.key_of(house.s)].gaps[id].boards==2,"boards are drawn and saved")
	# How long glass and boards hold one of them.
	var hits=[]
	for boards in [0,2]:
		var o=house.touch(id)
		o.erase("broken")
		o.erase("open")
		o.boards=boards
		var n=0
		while n<400:
			n+=1
			if house.pound(id,1./Undead.DOOR_HITS):break
		hits.append(n)
	t.test(hits[0]<20 and hits[1]>90 and house.passable(id),"glass holds %d blows, two boards %d"%hits)
	# One of them comes through the window.
	be(w.in)
	house.set_door(0,false)
	house.touch(id).curtain=2
	z=u.rise(house.to_world(w.out+w.n*3.),0,42)
	var time=0.
	var over=false
	while time<30. and z.floor<0:
		z.heat=16.
		z.goal=s.here()
		over=over or not z.vault.is_empty()
		play(.25)
		time+=.25
	t.test(over and z.floor==0 and not house.hits_on(0,z.p,.1),"through the broken window one climbs in after %.1f s"%time)
	s.over=""
	u.list=[]
	u.holding=0
	z=u.rise(house.to_world(w.out),0,43)
	z.vault=[id,-1.,.6]
	z.p=house.to_world(w.out.lerp(w.in,.6))
	u.topple(z,w.n)
	t.test(z.vault.is_empty() and not house.hits_on(maxi(0,z.floor),z.p,.1),"struck on the sill it falls to one side")
	u.list=[]
	s.body=Body.new(4)
	house.drop()
	g.walker.room=house

func creeping():
	stand(field)
	var v0=g.walker.going
	by.press(h,9,h.life_screen.low_button().get_center())
	t.test(s.low,"the button takes him down")
	t.touch(h,5,Vector2(136,h.size.y-91),true)
	t.drag(h,5,Vector2(136,h.size.y-91)+Vector2(-52,0))
	play(1.5)
	var slow=g.walker.going
	var hushed=s.wild.loudness()
	var bent=g.walker.motion.weight.low
	s.low=false
	play(1.5)
	var fast=g.walker.going
	var loud=s.wild.loudness()
	t.touch(h,5,Vector2.ZERO,false)
	t.test(slow>.7 and slow<fast*.62 and hushed<loud*.2 and bent>.5,"bent low he is slow, %.1f against %.1f m/s, and quiet, %.0f against %.0f m"%[slow,fast,hushed,loud])
	# How near he gets before one that looks his way knows.
	var near=[]
	for low in [false,true]:
		stand(field)
		s.low=low
		var z=put(Vector2(9,0),0,false)
		var time=0.
		while z.heat<=0. and time<8.:
			play(.1)
			time+=.1
		near.append(time)
	t.test(near[0]<1.2 and near[1]>near[0]*2.,"upright he is seen at once, low after a while: %.1f and %.1f s"%near)
	# It wonders first, and loses interest.
	stand(field)
	s.low=true
	var z=put(Vector2(6,0),0,false)
	play(.8)
	var wonder=u.alert()
	z.yaw+=PI
	z.aim=z.yaw
	play(4.)
	t.test(wonder>.1 and wonder<1. and z.heat<=0. and u.alert()<wonder,"one that wonders turns away again: %.2f, then %.2f"%[wonder,u.alert()])
	# From behind, with a knife.
	var blows=[]
	var din=[]
	for low in [false,true]:
		var n=0
		for k in 12:
			stand(field)
			s.bag=[Items.make("knife")]
			s.hunt.take_up("knife")
			s.low=low
			z=put(Vector2(1.,0),0,false)
			z.yaw+=PI
			z.aim=z.yaw
			s.wild.din=0.
			if low and k==0:t.test(s.fight.mark() or not g.walker.hero.aim.is_equal_approx(Vector2.RIGHT),"the button says it will be silent")
			while u.list.has(z) and n<200:
				s.body.breath=1.
				z.p=field+Vector2(1.,0)
				s.fight.blow={"id":"knife","t":.7,"secs":1.,"way":Vector2.RIGHT,"done":true}
				s.fight.land()
				n+=1
				if n==1:din.append(s.wild.din)
		blows.append(n/12.)
	t.test(blows[1]<1.4 and blows[0]>blows[1]*1.5 and din[1]<din[0]*.4,"from behind one stab is enough, and hardly heard: %.1f against %.1f"%[blows[1],blows[0]])
	# The spear as well: it used to stop short there.
	stand(field)
	s.bag=[Items.make("spear")]
	s.hunt.arm="spear"
	s.low=true
	z=put(Vector2(1.5,0),0,false)
	z.yaw+=PI
	z.aim=z.yaw
	s.hunt.jab=0.
	s.hunt.way=Vector2.RIGHT
	s.hunt.thrust()
	t.test(z.hp<=0. or z.hp<.2,"a spear from behind goes home too: %.2f left"%z.hp)
	s.hunt.arm=""
	s.low=false
	# It is learned by doing.
	stand(field)
	z=put(Vector2(9,0),0,false)
	z.yaw+=PI
	z.aim=z.yaw
	s.low=true
	g.walker.going=1.
	for i in 600:u.stealing(dt,s.here())
	t.test(s.skills.hours.get("sneak",0.)>.1,"creeping past them teaches it")
	s.low=true
	s.body.tired=1.
	u.list=[]
	s.rest()
	play(.3)
	t.test(not s.low,"resting ends it")
	s.stop()

func cars():
	stand(field)
	s.cars.list.clear()
	var z=put(Vector2(0,-14),0,false)
	g.sim.reset(field,0.)
	g.sim.v=Vector2(0,-11.)
	var before=g.sim.v.length()
	var sim=g.sim
	for i in 90:
		sim.p+=sim.v*dt
		u.run_over()
	t.test(not u.list.has(z) and u.bodies.size()==1 and sim.v.length()<before and sim.v.length()>before*.7,"a car runs one down and feels it: %.1f to %.1f m/s"%[before,sim.v.length()])
	z=put(Vector2(0,-2.),0,false)
	sim.p=field
	sim.v=Vector2(0,-3.)
	u.run_over()
	t.test(u.list.has(z) and z.mood=="down","slowly it only knocks it over")
	sim.v=Vector2.ZERO
	z=put(Vector2(.3,-2.),0,false)
	z.mood="idle"
	u.run_over()
	t.test(absf(z.p.y-sim.p.y)>=sim.body.y+.29 or absf(z.p.x-sim.p.x)>=sim.body.x+.29,"none of them stands inside a car that has stopped")
	limp()
	dirt()
	parts()

# Hit by the car they fall as they are hit (life/limp.gd).
func limp():
	var sim=g.sim
	g.board_car(preload("res://drive/mechanic.gd").blank(field,0.))
	g.doorway.stop(g)
	var ways=[]
	var bad=[]
	var deep=0.
	var where=[]
	var met=0
	for v in [5.,9.,14.,22.]:
		for side in [-.7,0.,.6]:
			u.list=[]
			u.bodies.clear()
			u.loose.clear()
			sim.reset(field,0.)
			var z=put(Vector2(side,-7.),0,false)
			sim.v=Vector2(0.,-v)
			var body=null
			var high=0.
			var torn=0.
			var last=0.
			for i in 1000:
				sim.p+=sim.v*dt
				if i>150:sim.v=sim.v.move_toward(Vector2.ZERO,8.*dt)
				u.run_over()
				if body==null and not u.loose.is_empty():body=u.loose[0].limp
				u.fall_on(dt)
				if body==null:continue
				var h=body.hips()
				high=maxf(high,h.y-L.y(Vector2(h.x,h.z)))
				for k in body.STICKS.size():
					var s_=body.STICKS[k]
					torn=maxf(torn,absf(body.p[s_[0]].distance_to(body.p[s_[1]])-body.long_[k]))
				if not body.under and body.beat<body.TICK:
					if body.on_car:met+=1
					var car=u.car_now()
					var back=car.frame.affine_inverse()
					for k in body.N:
						# Under its floor is not in it.
						var in_=body.out_of(car.shell,back*(body.base+body.p[k]),0.).length() if (back*(body.base+body.p[k])).y>.36 else 0.
						if in_>deep:
							deep=in_
							where=[v,side,k,snappedf(body.age,.01),(back*(body.base+body.p[k])).snappedf(.01)]
				if body.rest_:break
				last=body.age
			if body==null or not body.rest_ or high>3.4 or torn>.3 or last>5.1:bad.append([v,side,snappedf(high,.01),snappedf(torn,.01),snappedf(last,.01)])
			if body!=null:ways.append(snappedf(body.middle().distance_to(field+Vector2(side,-7.)),.1))
	t.test(bad.is_empty(),"whoever the car hits falls, comes to rest and stays whole %s"%[bad])
	t.test(met>100 and deep<.05,"nobody sinks into the metal: %.3f m %s"%[deep,where])
	# What they fall on is the car one sees, mirrors and rails aside.
	var off_=[]
	for kind in u.Makes.KINDS:
		var m=u.Makes.KINDS[kind]
		var shell=u.Limp.shell_of(m.rings,m.get("walls",[]))
		var out_=0.
		var most_=null
		for w in g.car.body_of(kind).verts:
			if w.y<.45 or absf(w.x)>m.half.x+.03 or kind!="coupe" and w.y>m.rings[1].back()[0] or kind=="pickup" and w.y>1.25 and w.z>.5:continue
			var far=INF
			for piece in shell:
				var by=-INF
				for plane in piece:by=maxf(by,plane.distance_to(Vector3(absf(w.x),w.y,w.z)))
				far=minf(far,by)
			if far>out_:
				out_=far
				most_=w.snappedf(.01)
		if out_>.11:off_.append([kind,snappedf(out_,.01),most_])
	t.test(off_.is_empty(),"the car they meet is the one that is drawn %s"%[off_])
	var kinds={}
	for w in ways:kinds[w]=true
	t.test(kinds.size()>=9,"no two of them alike: %s m"%[ways])
	t.test(u.bodies.size()==1 and u.bodies[0].has("pose") and not u.bodies[0].has("limp"),"a dead one keeps the pose it came to lie in")
	var kept=u.pack().bodies[0]
	t.test(kept.pose.size()==39 and not kept.has("slot") and var_to_bytes(kept).size()<1400,"the save has it in %d bytes"%var_to_bytes(kept).size())
	u.draw(dt)
	var row=u.bodies[0].slot
	var before=u.limp_rows.slice(row*204,(row+1)*204)
	u.unpack(u.pack())
	u.draw(dt)
	row=u.bodies[0].get("slot",0)
	var after_=u.limp_rows.slice(row*204,(row+1)*204)
	var off=0.
	for i in 204:off=maxf(off,absf(before[i]-after_[i]))
	t.test(off<.03,"and lies the same way when it is loaded: %.3f"%off)
	# Saved while it is still in the air.
	u.list=[]
	u.bodies.clear()
	u.loose.clear()
	sim.reset(field,0.)
	put(Vector2(0,-3.),0,false)
	sim.v=Vector2(0.,-15.)
	for i in 20:
		sim.p+=sim.v*dt
		u.run_over()
		u.fall_on(dt)
	t.test(u.loose.size()==1 and var_to_bytes(u.pack()).size()<4000 and not u.pack().bodies[0].has("limp"),"one saved on its way down is saved lying")
	# Slowly: alive, down, up again by itself.
	u.list=[]
	u.bodies.clear()
	u.loose.clear()
	sim.reset(field,0.)
	var z=put(Vector2(0,-3.2),0,false)
	z.hp=1.
	sim.v=Vector2(0.,-4.4)
	for i in 700:
		sim.p+=sim.v*dt
		sim.v=sim.v.move_toward(Vector2.ZERO,5.*dt)
		u.run_over()
		u.fall_on(dt)
	t.test(u.list.has(z) and z.hp<.8 and z.mood=="down" and not z.has("limp"),"at walking pace it lives and lies there")
	# The film it gets up by begins where it lies.
	var film=u.Husk.held(z.row,0,0.)
	var lying=u.limp_rows.slice(z.slot*204,(z.slot+1)*204)
	var gap=0.
	for b in [u.Husk.F.HIP,u.Husk.F.CHEST]:
		var a=u.Limp.row(film,b)*u.Husk.F.JOINT[b]
		var c=u.Limp.row(lying,b)*u.Husk.F.JOINT[b]
		gap=maxf(gap,Vector2(a.x-c.x,a.z-c.z).length())
	t.test(gap<.2,"it gets up from where it lies: %.2f m"%gap)
	for i in 900:u.step(dt)
	t.test(not z.mood in ["down","rise"] or z.low,"and gets up again: %s"%z.mood)
	# A whole crowd: no more than so many at a time.
	u.list=[]
	u.bodies.clear()
	sim.reset(field,0.)
	for i in 20:put(Vector2(-1.+.1*i,-3.-.2*i),0,false)
	sim.v=Vector2(0.,-16.)
	var most=0
	for i in 200:
		sim.p+=sim.v*dt
		u.run_over()
		u.fall_on(dt)
		most=maxi(most,u.loose.size())
	t.test(most<=u.LOOSE and most>=3,"in a crowd %d of them at a time"%most)
	u.list=[]
	u.bodies.clear()
	u.loose.clear()
	sim.v=Vector2.ZERO

# What stays on the car and on the ground.
func dirt():
	var sim=g.sim
	g.grime.clear()
	s.stains.clear()
	sim.reset(field,0.)
	put(Vector2(.6,-3.2),0,false)
	sim.v=Vector2(0.,-13.)
	for i in 120:
		sim.p+=sim.v*dt
		u.run_over()
		u.fall_on(dt)
	var b=g.grime.blood
	t.test(b.size()>0 and b[0][0].z<-1.8 and absf(b[0][0].x-.6)<.35,"blood where it was hit: %s"%[b[0][0] if b.size()>0 else null])
	t.test(s.stains.list.size()>=2,"and on the road: %d"%s.stains.list.size())
	s.cars.store()
	var kept=s.cars.driving.grime.duplicate(true)
	g.grime.clear()
	g.grime.unpack(kept)
	t.test(g.grime.blood.size()==b.size() and g.grime.pack()==kept,"the car keeps it")
	var dry={"rain":0.,"wet":0.,"soft":false,"ford":0.}
	var rain={"rain":1.,"wet":1.,"soft":false,"ford":0.}
	g.grime.mud=.9
	for i in 60:g.grime.step(1.,.02,dry)
	var still=g.grime.blood.size()
	var much=g.grime.blood[0][2]
	for i in 60:g.grime.step(1.,.02,rain)
	t.test(still==b.size() and (g.grime.blood.is_empty() or g.grime.blood[0][2]<much*.6) and g.grime.mud<.6,"dry it stays, rain washes it bit by bit")
	for i in 400:g.grime.step(1.,.02,rain)
	t.test(g.grime.blood.is_empty() and g.grime.mud<.01,"until nothing is left")
	for i in 60:g.grime.step(1.,.0,{"rain":0.,"wet":1.,"soft":true,"ford":0.},14.)
	t.test(g.grime.mud>.5,"a wet field makes it muddy: %.2f"%g.grime.mud)
	var n=s.stains.list.size()
	s.stains.rained+=9.
	s.stains.fresh=true
	s.stains.draw(dt)
	t.test(n>0 and s.stains.list.is_empty(),"rain takes it from the road")
	s.stains.lay(field,s.stains.POOL,.5)
	var again=s.stains.pack()
	s.stains.unpack(again)
	t.test(s.stains.list.size()==1,"pools are saved")
	for i in 400:s.stains.lay(field+Vector2(i%20,i/20)*1.3,s.stains.DROP,.1)
	t.test(s.stains.list.size()<=s.stains.MOST and s.stains.list[0][3]==s.stains.POOL,"never more than %d, the drops go first"%s.stains.MOST)
	s.stains.clear()
	g.gore=0
	s.stains.lay(field,s.stains.POOL,.5)
	u.marked(field,.7,.3,.5)
	t.test(s.stains.list.is_empty() and g.grime.blood.is_empty(),"none at all for who wants none")
	g.gore=2
	g.grime.clear()
	s.stains.clear()
	u.bodies.clear()
	u.loose.clear()
	sim.v=Vector2.ZERO
	if s.driving():g.change_seat(false)
	g.doorway.stop(g)

func crowds():
	stand(field)
	for k in 60:
		var z=put(Vector2.from_angle(k*2.4)*(4.+k*.55),0 if k%3 else 1)
		z.think=k%18/60.
	var spent=[]
	s.body.health=1.
	for i in 420:
		var a=Time.get_ticks_usec()
		u.step(dt)
		spent.append(Time.get_ticks_usec()-a)
		s.over=""
		s.body.health=1.
		s.body.wounds.clear()
	spent.sort()
	print("A step with 60 of them after him: median ",spent[210]," us, p99 ",spent[415]," us, max ",spent[419]," us")
	var crushed=0
	for a in u.list:
		for b in u.list:
			if not is_same(a,b) and a.p.distance_to(b.p)<.2:crushed+=1
	t.test(crushed<8,"they do not stand in one another: %d"%crushed)
	t.test(u.holding>=2,"the first ones have him")
	# Saved and loaded.
	u.bodies.append({"p":field,"y":0.,"yaw":0.,"look":1,"who":3,"clip":"back","day":s.time,"home":Vector2i.ZERO,"floor":-1,"size":1.,"gore":.5,"t":1.})
	u.add(Vector2i(3,4),-1)
	var many=u.list.size()
	var kept=str_to_var(var_to_str(s.pack()))
	u.unpack(kept.undead)
	t.test(u.list.size()==many and u.bodies.size()==1 and u.shift.has(Vector2i(3,4)),"the save keeps them")
	u.show()
	# Drawn, each once.
	u.draw(dt)
	var shown=0
	for m in u.sheets:shown+=m.visible_instance_count
	t.test(shown==u.list.size()+1,"every one of them is drawn: %d"%shown)
	# Death at their hands.
	stand(field)
	for k in 5:put(Vector2.from_angle(k*1.25)*1.2)
	var time=0.
	while s.over=="" and time<90.:
		play(.25)
		time+=.25
	# Measured over 24 tries: 5 to 7.75 s.
	t.test(s.over!="" and time>4.4,"five of them kill him in %.1f s: %s"%[time,s.over])
	# The free drive knows nothing of them.
	g.on_action("home")
	g.on_action("start")
	t.test(not s.on and u.list.is_empty() and not u.visible,"the free drive is as it was")

# --- Where it lands (life/parts.gd) -----------------------------------------------------

const Parts=preload("res://life/parts.gd")
func parts():
	# A line at the middle of a part meets that part, whatever the body does.
	var wrong=[]
	var n=0
	for clip in ["idle","reach","claw","run","crawl","back","rise"]:
		for part in Parts.COUNT:
			stand(field)
			var z=put(Vector2(5.,0),0,false)
			z.clip=clip
			z.t=.4
			var k=u.bones(z)
			var at=Parts.middle(k[0],k[1],k[2],part)
			# Seen from where nothing of itself is before it.
			var met_=0
			for turn in 12:
				var from=at+Vector3.RIGHT.rotated(Vector3.UP,turn*TAU/12.)*1.2+Vector3(0.,.5,0.)
				var on=u.touch(z,from,at)
				if not on.is_empty() and on[0]==part:met_+=1
			n+=1
			if met_==0:wrong.append([clip,part])
	t.test(wrong.is_empty(),"every one of %d parts is where the body has it: %s"%[n,wrong])
	var other=stand_with(Vector2(4.,0))
	var up=u.touch(other,L.xyz(s.here(),2.4),L.xyz(other.p+Vector2(.5,0),2.4))
	t.test(up.is_empty() and u.met(L.xyz(other.p-Vector2(.6,1.),1.3),L.xyz(other.p-Vector2(.6,-1.),1.3)).is_empty(),"what passes over it or beside it does not touch it")
	# He means the head, the arms, the legs, and it is what he mostly gets; not always.
	s.hunt.arm=""
	s.bag=[Items.make("rifle"),Items.make("axe")]
	var share=[]
	for aim in 4:
		var got=0
		for i in 40:
			var z=stand_with(Vector2(8.,0))
			# A fresh start means the body.
			s.fight.aim_=aim
			z.t=i/40.
			z.hp=9.
			s.fight.told_part=[-1,0.]
			var line=s.fight.line_up(s.here(),Vector2.RIGHT,40.)
			s.fight.trace(s.here(),line[0].rotated(s.dice.randfn(0.,.02)),s.fight.GUN.rifle,{},line[1]+s.dice.randfn(0.,.012))
			if s.fight.told_part[0] in Parts.AIMS[aim]:got+=1
		share.append(got)
	t.test(share.min()>=16 and share[1]<40,"aimed at the body, head, arms and legs from 8 m, so many of 40 land there: %s"%[share])
	# What it does to them.
	var z=stand_with(Vector2(4.,0))
	var whole_=u.quick(z)
	u.wound(z,.1,Vector2.RIGHT,0.,{"kind":"shot","part":Parts.LEG_L,"raw":.6})
	t.test(u.lame(z) and u.quick(z)<whole_*.7 and not z.low and not u.climbs(z,s.here()),"shot in the leg it limps and climbs over nothing")
	u.wound(z,.1,Vector2.RIGHT,0.,{"kind":"shot","part":Parts.LEG_L,"raw":.6})
	t.test(z.low and z.mood=="down","the second time the leg no longer carries it")
	z=stand_with(Vector2(4.,0))
	u.wound(z,.1,Vector2.RIGHT,0.,{"kind":"wood","part":Parts.HAND_R,"raw":.8})
	t.test(u.armless(z)==1 and Parts.hangs(z.code,Parts.ARM_R) and not Parts.off(z.code,Parts.ARM_R),"a club breaks an arm, it does not take it off")
	z=stand_with(Vector2(4.,0))
	z.hp=3.
	u.pieces.clear()
	s.game.gore=2
	for part in [Parts.ARM_L,Parts.ARM_R,Parts.LEG_R]:u.wound(z,.1,Vector2.RIGHT,0.,{"kind":"blade","part":part,"raw":.9})
	t.test(u.armless(z)==2 and Parts.off(z.code,Parts.LEG_R) and z.low and u.pieces.size()==3 and z.code<36,"steel takes both arms and a leg, and it crawls on: %d, %d pieces"%[z.code,u.pieces.size()])
	for k in 240:u.fly_off(1./60.)
	t.test(u.pieces.all(func(o):return o.lies and absf(o.p.y-Flyover.y(Vector2(o.p.x,o.p.z),o.p.y+.5))<.12 and Vector2(o.p.x,o.p.z).distance_to(z.p)<4.),"the pieces come to lie on the ground near by")
	# Three of four when it comes from the side.
	for k in 40:
		u.dice.seed=k
		if u.dice.randf()<.7:
			u.dice.seed=k
			break
	z.parts[Parts.HEAD]=.9
	z.hp=0.
	u.hurt_part(z,Vector2.RIGHT,{"kind":"blade","part":Parts.HEAD,"raw":.9})
	t.test(z.code>=36 and u.pieces.size()==4,"and at last its head")
	u.wound(z,9.,Vector2.RIGHT,0.,{"kind":"blade","part":Parts.TRUNK,"raw":.9})
	# A bullet breaks, a charge of shot from close by tears off.
	var torn=[]
	for how in [[1.7,false],[.42,false],[.42,true]]:
		var o=u.rise(s.here()+Vector2(5.,2.),0,40)
		o.hp=9.
		for k in 3:u.hurt_part(o,Vector2.RIGHT,{"kind":"shot","part":Parts.ARM_L,"raw":how[0],"close":how[1]})
		torn.append(Parts.off(o.code,Parts.ARM_L))
		u.list.erase(o)
	u.pieces.resize(4)
	t.test(torn==[false,false,true],"bullets break an arm, shot from close by takes it off: %s"%[torn])
	u.draw(.016)
	# Saved and loaded.
	var kept=str_to_var(var_to_str(u.pack()))
	var code=u.bodies.back().code
	z=stand_with(Vector2(4.,0))
	u.unpack(kept)
	t.test(u.bodies.back().code==code and u.pieces.size()==4,"it stays so in the save")
	for q in kept.up:q.resize(11)
	kept.erase("pieces")
	u.unpack(kept)
	u.draw(.016)
	t.test(u.pieces.is_empty() and u.list.all(func(q):return q.code==0),"one from before knows nothing of it and loads")
	# With less blood in the picture it goes the same way, only nothing comes off.
	s.game.gore=1
	z=stand_with(Vector2(4.,0))
	z.hp=3.
	u.pieces.clear()
	u.wound(z,.1,Vector2.RIGHT,0.,{"kind":"blade","part":Parts.ARM_L,"raw":.9})
	t.test(u.armless(z)==1 and u.pieces.is_empty() and int(u.told(z.code,.5))==Parts.HANGS[Parts.ARM_L],"with the blood turned down an arm only hangs")
	s.game.gore=2
	# A number and the time between two moments share one half float.
	var fits=true
	for c in 36:
		for k in [0.,.3,.7,1.]:
			var v=u.told(c,k)
			var half=roundf(v*pow(2.,10-floorf(log(maxf(v,.001))/log(2.))))/pow(2.,10-floorf(log(maxf(v,.001))/log(2.)))
			fits=fits and int(half)==c
	t.test(fits,"what is off and the time between two moments do not mix")
	# The button.
	stand(field)
	s.bag=[Items.make("axe")]
	s.hunt.arm="axe"
	s.fight.aim_=0
	h.life_screen.close()
	var seen=[]
	for k in 4:
		by.press(h,9,h.life_screen.aim_button().get_center())
		seen.append(s.fight.aim_)
	t.test(seen==[1,2,3,0],"the button beside the big one goes round head, arms, legs and body")
	s.hunt.arm=""
	s.bag=[]
	u.pieces.clear()

func stand_with(at:Vector2)->Dictionary:
	stand(field)
	return put(at,0,false)
