extends RefCounted
# PART=bodies: the bodies of people, the dead and animals, what they wear and how they move.
const L=preload("res://world/land.gd")
const Hurts=preload("res://life/hurts.gd")
const F=preload("res://life/figure.gd")
const Motion=preload("res://life/motion.gd")
const Husk=preload("res://life/husk.gd")
const Items=preload("res://life/items.gd")
const Loot=preload("res://life/loot.gd")
const Fight=preload("res://life/fight.gd")
const Beasts=preload("res://life/beasts.gd")
const Pelts=preload("res://life/pelts.gd")
const Person=preload("res://life/person.gd")
var t
var g
var s

func _init(to):
	t=to

func run(tree:SceneTree):
	steps(tree)
	manners(tree)
	hurts(tree)
	builds(tree)
	sewn(tree)
	ways(tree)
	cloth(tree)
	crowd()
	pelts()
	lines()
	g=load("res://coast.tscn").instantiate()
	tree.root.add_child(g)
	await tree.process_frame
	g.set_physics_process(false)
	s=g.life
	s.file=""
	g.on_action("life")
	people()
	maker()
	blows()
	flock()
	g.queue_free()
	await tree.process_frame

func body(tree:SceneTree,outfit:={},shape:=Callable())->Array:
	var node=Node3D.new()
	tree.root.add_child(node)
	var f=F.new()
	if shape.is_valid():shape.call(f)
	f.build(node,outfit)
	return [f,Motion.new(f),node]

# How far a foot that is down moves over the ground, as a share of the speed.
func slide(f,m,v:float)->Array:
	m.speed=v
	m.snap()
	var step=m.stride_metres()
	var dt=1./120.
	var last=[null,null]
	var sum=0.
	var n=0
	var air=0
	var low=INF
	for i in 300:
		m.stride+=v*dt/step
		m.tick(dt)
		var least=INF
		for side in 2:
			var heel=f.place(F.FOOT_L+side,Vector3(-.1+.2*side,0.,.07))
			var toe=f.place(F.FOOT_L+side,Vector3(-.1+.2*side,0.,-.13))
			var a=heel if heel.y<toe.y else toe
			var end=heel.y<toe.y
			least=minf(least,a.y)
			if a.y<.012 and last[side]!=null and last[side][1]==end:
				sum+=absf((a.z-last[side][0])/dt-v)
				n+=1
			last[side]=[a.z,end] if a.y<.012 else null
		low=minf(low,least)
		if least>.02:air+=1
	return [sum/maxi(n,1)/v,air/300.,low]

func steps(tree):
	var b=body(tree)
	var worst=0.
	var flown=0.
	for v in [.8,1.1,1.3,1.5]:
		var r=slide(b[0],b[1],v)
		worst=maxf(worst,r[0])
		flown=maxf(flown,r[1])
	t.test(worst<.07 and flown==0.,"a walking foot stays where it was put (slides %.1f%%)"%(worst*100.))
	worst=0.
	var least=1.
	for v in [3.8,4.6,5.25]:
		var r=slide(b[0],b[1],v)
		worst=maxf(worst,r[0])
		least=r[1]
	t.test(worst<.45 and least>.05,"and a running one nearly, with both off the ground between (%.1f%%, %.0f%%)"%[worst*100.,least*100.])
	t.test(slide(b[0],b[1],.5)[0]<.25,"creeping along slides hardly either")
	# The walk goes over into the run without a jump of a hand or a foot, whatever the speed.
	var gait=0.
	for x in 20:
		var had=[]
		for k in 90:
			b[1].speed=.6+k*.05
			b[1].snap()
			b[1].stride=x*.05
			b[1].tick(0.)
			var now=[]
			for q in [[F.FOOT_L,Vector3(-.1,0.,0.)],[F.FOOT_R,Vector3(.1,0.,0.)],[F.FORE_L,F.FIST_L],[F.FORE_R,F.FIST_R]]:now.append(b[0].place(q[0],q[1]))
			if not had.is_empty():for q in 4:gait=maxf(gait,now[q].distance_to(had[q]))
			had=now
	t.test(gait<.12,"from a walk to a run every pose lies close to the one before (%.3f m)"%gait)
	slopes(b)
	# From standing to walking and back: no joint jumps.
	var m=b[1]
	m.speed=0.
	m.snap()
	m.tick(0.)
	var was=b[0].place(F.FOOT_L,Vector3(-.1,0.,0.))
	var jump=0.
	for i in 240:
		m.speed=clampf(1.95*(1.-absf(i-120.)/90.),0.,1.95)
		if m.speed<.12:m.speed=0.
		m.stride+=m.speed/60./Motion.stride_length(maxf(.3,m.speed))
		m.tick(1./60.)
		var at=b[0].place(F.FOOT_L,Vector3(-.1,0.,0.))
		jump=maxf(jump,at.distance_to(was))
		was=at
	t.test(jump<.13,"setting off and stopping go over smoothly (%.3f m a frame at most)"%jump)
	b[2].free()

# Every build in every kind of clothes: whole, and what it holds lies in its hand.
func builds(tree):
	var off=0.
	var whole=true
	var least=9.
	var most=0.
	for what in F.BUILDS:
		for her in [false,true]:
			var worn={}
			for id in ["shirt","parka","cargo","boots","cap"]:worn[Items.DEF[id].slot]=Items.make(id)
			var b=body(tree,{},func(f):
				f.woman=her
				f.form(what))
			var f=b[0]
			for outfit in [{},Items.outfit(worn)]:
				f.dress(outfit)
				f.hold("")
				f.hold("axe")
				for part in [f.node.mesh,f.tool.mesh]:
					var a=part.surface_get_arrays(0)
					var box=AABB(a[Mesh.ARRAY_VERTEX][0],Vector3.ZERO)
					for v in a[Mesh.ARRAY_VERTEX]:
						whole=whole and v.is_finite()
						box=box.expand(v)
					for v in a[Mesh.ARRAY_NORMAL]:whole=whole and v.is_finite()
					if part==f.node.mesh:
						least=minf(least,box.size.x)
						most=maxf(most,box.size.x)
				var hand=0.
				var n=0
				var a=f.node.mesh.surface_get_arrays(0)
				for i in a[Mesh.ARRAY_VERTEX].size():
					if a[Mesh.ARRAY_TEX_UV][i].x!=F.FORE_R or absf(a[Mesh.ARRAY_VERTEX][i].y-.79)>.01:continue
					hand+=a[Mesh.ARRAY_VERTEX][i].x
					n+=1
				off=maxf(off,absf(hand/n-F.FIST_R.x-f.span))
			b[2].free()
	t.test(whole and least>.42 and most<.8,"five builds of men and women, dressed and bare (%.2f to %.2f m wide)"%[least,most])
	t.test(off<.012,"the handle lies in the hand of each (%.3f m off)"%off)

# What is sewn on lies on the garment, not in it, whoever wears it.
func sewn(tree):
	var under=0
	var n=0
	for what in F.BUILDS:
		for her in [false,true]:
			var b=body(tree,{},func(f):
				f.woman=her
				f.form(what))
			var f=b[0]
			for loose in [.01,.028]:
				f.begin()
				f.patch(.04,.13,.96,1.33,loose,Color.RED)
				for v in f.verts:
					var s=f.trunk(v.y)
					var off=f.room(v.y,loose)
					n+=1
					if pow(v.x/(s[0]+off),2.)+pow((v.z-s[2])/(s[1]+off),2.)<1.04:under+=1
			b[2].free()
	t.test(n>300 and under==0,"pockets lie on the cloth of every build (%d of %d points under it)"%[under,n])

# Left alone he stands in ways of his own, and gives them up as soon as there is something to do.
func ways(tree):
	var seen={}
	var jump=0.
	var armed=true
	var gone=true
	var at_once=true
	for who in 6:
		var b=body(tree)
		var f=b[0]
		var m=b[1]
		m.manner(who*77,who==2,who%2==1)
		if who==5:f.hold("axe")
		var had=[]
		for i in 60*40:
			m.tick(1./60.)
			if i<60*2:at_once=at_once and m.weight.ease==0.
			if m.weight.ease>.9:seen[m.pose_]=true
			if who==5:armed=armed and (m.weight.ease<.01 or not m.pose_ in m.HANDS)
			var now=[]
			for q in [[F.FORE_L,F.FIST_L],[F.FORE_R,F.FIST_R],[F.FOOT_L,Vector3(-.1,0,0)],[F.FOOT_R,Vector3(.1,0,0)],[F.HEAD,Vector3(0,1.7,0)]]:now.append(f.place(q[0],q[1]))
			if not had.is_empty():for k in 5:jump=maxf(jump,now[k].distance_to(had[k]))
			had=now
		for i in 60:
			m.travel(1.4,1./60.)
			m.tick(1./60.)
		gone=gone and m.weight.ease<.01
		b[2].free()
	t.test(seen.size()>=4 and at_once and jump<.05,"standing about, each in his own way (%s, %.3f m a frame at most)"%[", ".join(seen.keys()),jump])
	t.test(armed and gone,"not with an axe in the hand, and no longer when he walks")

# On a slope the soles lie on the ground that is there, and stay where they were put.
func slopes(b):
	var f=b[0]
	var m=b[1]
	for rise in [.25,-.25,.45,0.]:
		for v in [0.,1.4,5.25]:
			var ground=func(p:Vector2)->float:return -p.y*rise
			m.ground=ground
			m.speed=v
			m.snap()
			b[2].position=Vector3.ZERO
			for i in 40:m.tick(1./60.)
			var off=0.
			var slid=0.
			var n=0
			var last=[null,null]
			for i in 240:
				m.travel(v,1./60.)
				b[2].position.z-=v/60.
				b[2].position.y=-b[2].position.z*rise
				m.tick(1./60.)
				var low=INF
				for s in 2:
					var best=INF
					var at=Vector3.ZERO
					var which=0
					for k in 2:
						var q=b[2].position+f.place(F.FOOT_L+s,Vector3(-.1+.2*s,0.,[.07,-.13][k]))
						var over=q.y+q.z*rise
						if over<best:
							best=over
							at=q
							which=k
					low=minf(low,best)
					if best<.012 and last[s]!=null and last[s][1]==which:
						slid+=absf(at.z-last[s][0])*60.
						n+=1
					last[s]=[at.z,which] if best<.012 else null
				off=maxf(off,absf(low) if v<4. else -low)
			var share_=slid/maxi(1,n)/maxf(v,.1)
			t.test(off<.02 and share_<((.08 if absf(rise)<.4 else .15) if v<4. else .4),"slope %d%%, %.1f m/s: soles on the ground (%.1f cm off, slides %.1f%%)"%[roundi(rise*100.),v,off*100.,share_*100.])
	m.ground=Callable()
	b[2].position=Vector3.ZERO

# How they take blows (life/hurts.gd): not twice the same way, on feet that stay where they are,
# and never so that he cannot get out of it.
func hurts(tree):
	var b=body(tree)
	var f=b[0]
	var m=b[1]
	var dt=1./60.
	var slides=[]
	var jumps=[]
	var ends=[]
	for name in Hurts.ALL:
		for s in [1.,-1.]:
			var p=Vector2.ZERO
			var was=[]
			var last=[]
			var slid=0.
			var quick=0.
			var time=0.
			while time<=Hurts.ALL[name][0]+.05:
				var q=F.stand()
				Hurts.put(q,name,s,time)
				f.settle(q)
				var now=[]
				for side in 2:
					for z in [.07,-.13]:
						var a=f.place(F.FOOT_L+side,Vector3(-.1+.2*side,0.,z))
						now.append(Vector3(a.x+p.x,a.y,a.z+p.y))
				if was.size():
					var best=9.
					for k in 4:
						if now[k].y<.012 and was[k].y<.012:best=minf(best,Vector2(now[k].x-was[k].x,now[k].z-was[k].z).length())
					if best<9.:slid+=best
				# A foot swings forward at up to this speed; the first and the last moment are slow.
				var most=8.5 if time<.02 or time>Hurts.ALL[name][0] else 16.
				for k in F.BONES:if last.size():quick=maxf(quick,(f.at[k]-last[k]).length()/dt/most)
				last=f.at.duplicate()
				was=now
				p+=Hurts.travel(name,s,time)*dt
				time+=dt
			if slid>.09+.05*p.length():slides.append("%s %.2f"%[name,slid])
			if quick>1.:jumps.append("%s %.1f"%[name,quick])
			f.settle(F.stand())
			var off=0.
			for k in F.BONES:off=maxf(off,(f.at[k]-last[k]).length())
			if off>.02:ends.append("%s %.3f"%[name,off])
	t.test(slides.is_empty(),"thrown about, the feet on the ground stay where they are %s"%[slides])
	t.test(jumps.is_empty() and ends.is_empty(),"no joint jumps, and all come back to where they were %s %s"%[jumps,ends])
	# Which one it is.
	var dice=RandomNumberGenerator.new()
	dice.seed=5
	var tell=func(hit:Dictionary,state:Dictionary)->Dictionary:
		var out={"twice":0}
		var known=[]
		var before=""
		for i in 400:
			var how=Hurts.choose(hit,state,known,dice)
			if how[0]==before:out.twice+=1
			before=how[0]
			out[how[0]]=out.get(how[0],0)+1
		return out
	var poor=[]
	var same=0
	for way in [0.,PI,PI*.5,-PI*.5]:
		for hard in [.25,.9]:
			for kind in ["fist","wood","blade","point","shot"]:
				var got=tell.call({"way":way,"hard":hard,"kind":kind},{})
				same=maxi(same,got.twice)
				if got.keys().filter(func(k):return k!="twice" and got[k]>=8).size()<3:poor.append([kind,way,hard,got])
	t.test(poor.is_empty(),"at least three ways to take every kind of blow from every side %s"%[poor.slice(0,2)])
	t.test(same<80,"seldom the same one twice running (%d of 400 at worst)"%same)
	var light=tell.call({"way":PI,"hard":.15,"kind":"fist"},{})
	var heavy=tell.call({"way":PI,"hard":1.,"kind":"wood"},{})
	var falls=func(d):return d.get("stagger",0)+d.get("reel",0)+d.get("knee",0)+d.get("lurch",0)
	t.test(falls.call(heavy)>falls.call(light)*2+20,"a heavy blow staggers him where a light one only makes him flinch %s %s"%[light,heavy])
	# A pack at him for ten seconds.
	m.speed=0.
	m.snap()
	m.tick(dt)
	var many=0
	var far=0.
	for i in 600:
		if i%22==0:m.struck(Vector2.from_angle(i*2.4)*2.,.6)
		m.tick(dt)
		many=maxi(many,m.blows.size())
		far=maxf(far,m.carried().length())
	for i in 90:m.tick(dt)
	t.test(many<=3 and m.blows.is_empty(),"blow upon blow does not pile up, and it is over soon after the last")
	m.speed=4.
	for i in 60:m.tick(dt)
	m.struck(Vector2(2.,0.),1.)
	var held=0.
	for i in 40:
		m.tick(dt)
		held=maxf(held,m.carried().length())
	t.test(held<.15,"whoever runs from it keeps his own steps (%.2f m/s)"%held)
	b[2].queue_free()

func manners(tree):
	var b=body(tree)
	var m=b[1]
	var head=func()->Vector3:return b[0].place(F.HEAD,Vector3(0.,1.6,0.))
	m.snap()
	m.tick(0.)
	var up=head.call()
	m.struck(Vector2(2.,0.),1.)
	t.test(m.blows.size()==1,"a blow sets off one reaction")
	# Every one of them, not only the one the dice gave.
	var weak=[]
	var bent=[]
	for name in Hurts.ALL:
		m.blows=[[name,1.,1.,0.]]
		var most=0.
		for i in int(Hurts.ALL[name][0]*60.)+6:
			m.tick(1./60.)
			most=maxf(most,head.call().distance_to(up))
		if most<.04:weak.append([name,most])
		if not m.blows.is_empty() or head.call().distance_to(up)>.03:bent.append([name,head.call().distance_to(up)])
	t.test(weak.is_empty() and bent.is_empty(),"each of %d blows throws him and he is upright again: %s %s"%[Hurts.ALL.size(),weak,bent])
	# Into the wind, back, and inward.
	m.speed=0.
	m.snap()
	m.tick(1./60.)
	for i in 20:
		m.speed+=.15
		m.tick(1./60.)
	var on=m.push
	for i in 60:m.tick(1./60.)
	for i in 14:
		m.speed-=.15
		m.tick(1./60.)
	t.test(on>.1 and m.push<-.1,"he leans into it gathering speed and back braking")
	m.speed=4.
	m.snap()
	for i in 20:
		b[2].rotation.y+=.05
		m.tick(1./60.)
	var one=m.bank
	for i in 40:
		b[2].rotation.y-=.05
		m.tick(1./60.)
	t.test(absf(one)>.05 and one*m.bank<0.,"and into a bend, to the side it goes")
	m.speed=0.
	m.snap()
	var lifted=0.
	for i in 60:
		b[2].rotation.y+=.05
		m.tick(1./60.)
		lifted=maxf(lifted,absf(b[0].place(F.FOOT_L,Vector3(-.1,0.,0.)).y-b[0].place(F.FOOT_R,Vector3(.1,0.,0.)).y))
	t.test(lifted>.03,"turning on the spot he takes small steps (%.2f m)"%lifted)
	m.rung=.15
	for i in 60:m.tick(1./60.)
	var hand=b[0].place(F.FOOT_L,Vector3(-.1,0.,0.)).y
	m.rung=.45
	for i in 60:m.tick(1./60.)
	t.test(m.weight.ladder>.95 and absf(b[0].place(F.FOOT_L,Vector3(-.1,0.,0.)).y-hand)>.1,"up a ladder one foot goes after the other")
	m.rung=-1.
	m.manner(5,true)
	var old=[m.stoop_of,m.shuffle]
	m.manner(5)
	t.test(old[0]>.5 and old[1]>.3 and m.stoop_of<.4 and m.shuffle==0.,"the old go bent and with short steps")
	b[2].free()

func cloth(tree):
	var odd=[]
	var cuts={}
	for id in Items.DEF:
		var d=Items.DEF[id]
		if not d.has("slot") or d.slot=="back":continue
		cuts[d.cut]=true
		for woman in [false,true]:
			var b=body(tree,Items.outfit({d.slot:Items.make(id)}),func(f):f.woman=woman)
			var box=b[0].node.mesh.get_aabb()
			if box.size.y<1.6 or box.size.y>2.15 or box.position.y<-.03 or box.size.x>1.2:odd.append(id)
			b[2].free()
	t.test(odd.is_empty() and cuts.size()>=26,"every garment fits a man and a woman (%d cuts) %s"%[cuts.size(),odd])
	var found={}
	for table in [Loot.CLOTHES,Loot.COATS,Loot.WORKWEAR,Loot.HOME,Loot.KITCHEN,Loot.WARD]:
		for id in table:
			found[id]=true
			if not Items.DEF.has(id):odd.append(id)
	for id in ["hoodie","blazer","long_coat","skirt","track","hivis","lab_coat","apron","hard_hat","flat_cap","kerchief"]:
		if not found.has(id):odd.append("nowhere "+id)
		var d=Items.DEF[id]
		if d.slot!="hat" and not Fight.COVER.has(d.cut):odd.append("cover "+id)
	t.test(odd.is_empty(),"the new clothes are found and protect %s"%[odd])
	var r=RandomNumberGenerator.new()
	r.seed=4
	var woven=0
	for i in 80:
		for item in Loot.draw(r,Loot.CLOTHES,3,8.):
			if item.has("weave"):woven+=1
	t.test(woven>8,"some shirts and sweaters have a pattern (%d)"%woven)
	t.test(Items.outfit({"legs":Items.make("jeans")}).legs.weave==6 and Items.outfit({"top":Items.make("shirt",1,{"weave":2})}).top.weave==2,"and wear it")

func crowd():
	var odd=[]
	for i in Husk.LOOKS.size()+Husk.RUNS.size():
		var look=Husk.look(i)
		for k in look:
			if look[k] is Array and k!="lacks" and look[k].size()>3:odd.append([i,k])
		for id in look.get("has",{}):if not Items.DEF.has(id):odd.append([i,id])
	t.test(Husk.LOOKS.size()>=19 and odd.is_empty(),"%d kinds of the dead, with what they carry %s"%[Husk.LOOKS.size(),odd])
	var seen={}
	for where in Husk.CROWD:
		for who in 400:
			var n=Husk.pick(where,who)
			if n<0 or n>=Husk.LOOKS.size():odd.append(where)
			seen[n]=true
	t.test(odd.is_empty() and seen.size()==Husk.LOOKS.size(),"every one of them is met somewhere (%d)"%seen.size())
	var n=0
	for who in 200:if Husk.pick("army",who)==10:n+=1
	t.test(n>90,"soldiers about a base (%d of 200)"%n)

func pelts():
	var odd=[]
	for kind in Beasts.WHAT.size():
		for male in [false,true]:
			var box=Beasts.body(kind,male).mesh.get_aabb()
			if box.position.y<-.03 or box.position.y>.06:odd.append([Beasts.WHAT[kind].name,snappedf(box.position.y,.001)])
	t.test(odd.is_empty(),"animals stand on the ground %s"%[odd])

func people():
	var styles={}
	var women=0
	var old=0
	var wear={}
	var weaves={}
	var shapes=[0,0,0,0,0]
	var bent=true
	var least=9.
	var most=0.
	for i in 160:
		var w=s.folk.who("bodies",i,"loner")
		styles[w.look.style]=true
		if w.look.woman:
			women+=1
			if w.look.style==5:styles.bad=true
		if w.old:old+=1
		shapes[w.look.build]+=1
		bent=bent and (w.look.build==4)==w.old
		var tall=1.78*w.size*F.BUILDS[Person.SHAPES[w.look.build]][4]
		least=minf(least,tall)
		most=maxf(most,tall)
		var worn=s.folk.dressed(w)
		for slot in worn:
			wear[worn[slot].id]=true
			if worn[slot].has("weave"):weaves[worn[slot].weave]=true
	t.test(styles.size()>=6 and not styles.has("bad") and women>45 and women<115 and old>8,"men and women, young and old, six kinds of hair (%d women, %d old)"%[women,old])
	t.test(shapes.min()>=8 and bent and least>1.5 and most<1.96,"slim, broad and heavy ones, the old bent (%s, %.2f to %.2f m)"%[shapes,least,most])
	t.test(wear.size()>=14 and weaves.size()>=2,"no two dressed the same (%d garments)"%wear.size())
	var w=s.folk.who("bodies",7,"loner")
	var a=s.folk.dressed(w)
	var b=s.folk.dressed(w)
	t.test(str(a)==str(b),"and each always dresses alike")

# A shader that sets only POSITION gets the unbent mesh in the shadow map: whoever lay on the
# ground had the shadow of somebody standing.
func lines():
	for file in ["ink","husk_ink","beast_ink"]:
		var code=load("res://life/%s.gdshader"%file).code
		t.test(code.contains("VERTEX=v;") and code.contains("POSITION=IN_SHADOW_PASS"),"the dark line (%s) throws no shadow of its own"%file)

func maker():
	var p=s.person
	p.look=Person.plain_look()
	p.unpack({"look":{"skin":1,"hair":0,"long":true,"beard":0,"top":0}})
	t.test(p.look.style==1 and not p.look.woman,"an old save keeps its long hair")
	p.look.woman=true
	p.look.style=3
	var f=F.new()
	Person.colour(f,p.look)
	t.test(f.woman and f.style==3,"the figure is as it was made")
	t.test(p.look.build==0 and Person.SHAPES.all(func(k):return F.BUILDS.has(k)) and F.BUILDS.size()==Person.SHAPES.size(),"and an ordinary build, as every kind has its name")
	p.look.build=2
	p.look.beard=2
	Person.colour(f,p.look)
	var her=f.broad
	p.look.woman=false
	Person.colour(f,p.look)
	t.test(f.broad>her and f.bearded,"a broad man, with a full beard")
	Person.plain(f)
	t.test(f.broad==0. and not f.bearded and f.stoop==0.,"and the driver is his plain self again")
	# The line round somebody is as dark as the hour.
	g.knows.clear()
	g.paint()
	var m=g.walker.figure.material
	t.test(m.next_pass==g.walker.figure.ink and m.next_pass.get_shader_parameter("daylight")==m.get_shader_parameter("daylight") and m.next_pass.get_shader_parameter("bones")==m.get_shader_parameter("bones"),"the line round him moves and darkens with him")
	p.look=Person.plain_look()
	# On that page nothing may stand between him and the camera.
	var hidden=0
	var c=g.scene.chunks.values().filter(func(c):return c.shrubs.size()>3)
	for i in mini(12,c.size()):
		var b=c[i].shrubs[0]
		var q=g.open_view(Vector2(b.x,b.y))
		for o in c[i].shrubs:
			var d=Vector2(o.x,o.y)-q
			if absf(d.x)<o.z*.5+.3 and d.y>0. and d.y<2.5:hidden+=1
	t.test(c.size()>0 and hidden==0,"nothing hides him on the page of his looks (%d thickets)"%mini(12,c.size()))

func blows():
	g.walker.motion.blows.clear()
	s.body.health=1.
	var z=s.undead.rise(s.here()+Vector2(.8,0.),0,3)
	for i in 30:
		s.fight.bitten(z)
		if not g.walker.motion.blows.is_empty():break
	t.test(not g.walker.motion.blows.is_empty(),"teeth make him flinch")
	s.undead.list.clear()

func flock():
	var stock=s.stock
	var odd=[]
	for kind in [stock.GOAT,stock.COW]:
		var way=stock.WAY[kind]
		if not way.has("milk") or way.milk<=0. or way.udder<=0:odd.append(kind)
	t.test(odd.is_empty() and stock.WAY[stock.COW].milk>stock.WAY[stock.GOAT].milk,"goats and cows give milk, a cow more")
	t.test(Beasts.tame(stock.COW) and not Beasts.tame(Beasts.WOLF),"a cow is tame, a wolf is not")
