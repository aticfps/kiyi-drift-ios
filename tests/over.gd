extends RefCounted
# Checks of getting over fences and walls, run by tests/check.gd (PART=over): what can be
# crossed and how, that nobody goes through it or floats, what a tired or laden body still
# manages, and which of the dead come after him.
const L=preload("res://world/land.gd")
const Scramble=preload("res://drive/scramble.gd")
const Motion=preload("res://life/motion.gd")
const F=preload("res://life/figure.gd")
const Undead=preload("res://life/undead.gd")
const Items=preload("res://life/items.gd")
var t
var g
var s
var u
var dt:=1./60.

func _init(to):
	t=to

func run(tree:SceneTree):
	var kept=Undead.share
	Undead.share=0.
	var t0=Time.get_ticks_msec()
	g=load("res://coast.tscn").instantiate()
	tree.root.add_child(g)
	await tree.process_frame
	g.set_physics_process(false)
	g.set_process(false)
	await tree.process_frame
	s=g.life
	u=s.undead
	u.at_once=true
	g.on_action("life")
	made_up()
	found()
	by_hand()
	bodies()
	dead_ones()
	print("Went over everything ",Time.get_ticks_msec()-t0," ms")
	Undead.share=kept
	g.hud=null
	g.queue_free()
	await tree.process_frame

# A wall of discs of any height and depth in an open field.
func wall(p:Vector2,way:Vector2,h:float,deep:float)->Dictionary:
	var discs=[]
	var side=way.orthogonal()
	var r=maxf(.16,deep*.5)
	for k in range(-5,6):
		var q=p+way*(.36+r)+side*k*.3
		discs.append(Vector3(q.x,q.y,r))
	return Scramble.ahead(p,way,L.y(p),discs,func(o):return h+L.y(p)-L.y(Vector2(o.x,o.y)),func(_o):return [],func(q):return discs.any(func(o):return q.distance_to(Vector2(o.x,o.y))<o.z+.33))

# Plays it and looks at every moment of it: [deepest into it, highest hand off the edge
# while it should hold, how far off the ground the feet come down].
func play(o:Dictionary)->Array:
	var w=g.walker
	var m=w.motion
	w.hero.p=o.from
	w.lift=o.y-L.y(o.from)
	w.trip=0.
	m.stance=""
	m.snap()
	w.go_over(o,g)
	o.slip=0.
	var into=0.
	var off=0.
	var held=0
	var fastest=0.
	var last=w.hero.p
	var high=o.y
	var n=0
	while not w.over.is_empty() and n<600:
		n+=1
		w.step(dt,g,Vector2.ZERO)
		if w.over.is_empty():break
		m.tick(dt)
		fastest=maxf(fastest,maxf(w.hero.p.distance_to(last),absf(w.lift+L.y(w.hero.p)-high))/dt)
		last=w.hero.p
		high=w.lift+L.y(w.hero.p)
		var at=Scramble.moment(o,o.t)
		for point in F.TOUCH+[[F.SHIN_L,F.JOINT[F.SHIN_L]],[F.SHIN_R,F.JOINT[F.SHIN_R]],[F.CHEST,Vector3(0,1.2,.1)],[F.CHEST,Vector3(0,1.2,-.1)]]:
			var q=m.figure.place(point[0],point[1])
			var along=at.x-q.z
			var y=at.y+q.y
			if along>o.near+.07 and along<o.far-.07 and y<o.h:
				into=maxf(into,minf(minf(along-o.near,o.far-along),o.h-y))
		var how=Scramble.HOW[o.kind]
		# Across a bonnet: once he sits.
		var at_=(o.t-how[5])/(how[6]-how[5])
		if o.kind!="step" and (at_>.4 and at_<.8 if o.kind=="slide" else o.t>how[5]*.85 and at_<.45):
			held+=1
			var gap=1e9
			for side in 2:
				if o.kind=="hop" and (side*2-1)!=o.hand:continue
				var q=m.palm(side)
				gap=minf(gap,absf(at.y+q.y-o.h))
			off=maxf(off,gap)
	return [into,off,held,absf(w.lift-g.scene.raised(w.hero.p)),n*dt,fastest,w.hero.p.distance_to(o.to)]

func open_field()->Vector2:
	for i in 4000:
		var p=Vector2(900.+i*37.,-700.-(i%50)*61.)
		var x=L.sample(p)
		if x[3]<.2 and L.dist(p)>30. and L.slope(p).length()<.02 and absf(L.road_at(p)[0])>30.:return p
	return Vector2.INF

func made_up():
	var p=open_field()
	g.stand_at(p)
	p=g.walker.hero.p
	var kinds={}
	var bad=[]
	var rows=[]
	for h in [.3,.5,.8,1.,1.35,1.6,2.2]:
		for deep in [.2,.6,1.4]:
			var o=wall(p,Vector2(1,0),h,deep)
			if not o.has("kind"):
				if h<=1.35 or deep<1.:bad.append([h,deep,o])
				continue
			kinds[o.kind]=true
			var r=play(o)
			rows.append("%s %.1f/%.1f in %.2f hand %.2f %.1f s"%[o.kind,h,deep,r[0],r[1],r[4]])
			if r[0]>.09 or r[1]>.15 or r[3]>.02 or r[6]>.01 or r[5]>9.:bad.append([o.kind,h,deep,r])
	print("Over: ",rows)
	t.test(kinds.size()==5 and bad.is_empty(),"five ways over, never through it and never adrift: %s"%[bad])
	t.test(wall(p,Vector2(1,0),2.6,.3).has("no") and wall(p,Vector2(1,0),.05,.3).is_empty(),"what is higher than he can reach stops him, a kerb he does not notice")
	var slow=Scramble.HOW
	t.test(slow.step[1]<slow.hop[1] and slow.hop[1]<slow.vault[1] and slow.vault[1]<slow.climb[1],"the higher the longer")

# What really stands in the world.
func found():
	var seen={}
	var none={}
	var bad=[]
	var tried=0
	for at in [L.node(8,-8).p,L.node(3,4).p,Vector2(1500,-1200),Vector2(-1367,-3652)]:
		g.scene.update(at,130.)
		g.scene.finish()
		for key in g.scene.chunks:
			for part in g.scene.chunks[key].parts:
				if seen.get(part.stuff,0)>=5 or part.solids.is_empty():continue
				var a=part.solids[0]
				var b=part.solids[-1]
				var mid=Vector2(a.x+b.x,a.y+b.y)*.5
				var row=Vector2(b.x-a.x,b.y-a.y)
				var way=row.normalized().orthogonal() if row.length()>.3 else Vector2.RIGHT
				for sign_ in [-1.,1.]:
					var p=mid-way*sign_*(a.z+.36)
					var disc=part.solids[part.solids.size()/2]
					p=Vector2(disc.x,disc.y)-way*sign_*(disc.z+.36)
					g.walker.lift=0.
					g.walker.gather(p,g.scene.version)
					if g.walker.inside(p,.3):continue
					g.walker.hero.p=p
					g.walker.lift=g.scene.raised(p)
					var o=g.walker.obstacle(g,way*sign_)
					if not o.has("kind"):
						none[part.stuff+(" "+o.no if o.has("no") else "")]=none.get(part.stuff+(" "+o.no if o.has("no") else ""),0)+1
						continue
					tried+=1
					seen[part.stuff]=seen.get(part.stuff,0)+1
					var r=play(o)
					g.walker.trip=0.
					if r[0]>.12 or r[3]>.02 or g.walker.inside(g.walker.hero.p,.3) or (g.walker.hero.p-mid).dot(way*sign_)<=0.:bad.append([part.stuff,o.kind,snappedf(o.h,.01),r])
					break
	t.test(tried>=25 and seen.size()>=5 and bad.is_empty(),"over %d real ones and standing free behind them: %s, not %s %s"%[tried,seen,none,bad])
	t.test(not Scramble.NEVER.any(func(k):return seen.has(k)),"nobody climbs a lamp post or a bus shelter")

# Running at a fence he takes it; walking he stops and gets a button.
func by_hand():
	var p=open_field()
	g.stand_at(p)
	p=g.walker.hero.p
	var w=g.walker
	var fence=[]
	for k in range(-6,7):
		var disc=Vector3(p.x+1.6,p.y+k*.3,.17)
		fence.append(disc)
		g.scene.tops[disc]=.95
	var got=[]
	for way in 3:
		w.hero.p=p
		w.lift=0.
		w.trip=0.
		w.velocity=Vector2.ZERO
		w.motion.stance=""
		s.at=p
		s.body=s.Body.new()
		w.gather(p,g.scene.version)
		w.blocks=fence.duplicate()
		var stick=Vector2(1,0).rotated(w.YAW)
		if way<2:
			for k in 200:
				if w.hero.p.x>p.x+2.2 and w.over.is_empty():break
				w.step(dt,g,stick,way==0)
		else:
			w.hero.p=p+Vector2(1.05,0)
			w.hero.aim=Vector2(1,0)
			var all=s.find_offers().filter(func(o):return o.do=="over")
			if all.is_empty():break
			s.start("over")
			for k in 200:w.step(dt,g,Vector2.ZERO)
		got.append(snappedf(w.hero.p.x-p.x,.01))
		w.trip=0.
		w.over={}
		w.motion.over={}
	t.test(got.size()==3 and got[0]>2. and got[1]<1.2 and got[2]>2.,"running he goes over a fence by himself, walking he stops, and the button takes him over: %s"%[got])
	var t0=Time.get_ticks_usec()
	for k in 200:w.obstacle(g,Vector2(1,0))
	print("Looking for an obstacle %.0f us among %d discs"%[(Time.get_ticks_usec()-t0)/200.,w.blocks.size()])
	for d in fence:g.scene.tops.erase(d)
	w.gather(p,g.scene.version)
	# In a crowded town.
	var town=L.node(8,-8)
	g.scene.update(town.p,130.)
	g.scene.finish()
	g.stand_at(town.p)
	w.gather(w.hero.p,g.scene.version)
	t0=Time.get_ticks_usec()
	for k in 200:w.obstacle(g,Vector2.from_angle(k*.3))
	print("Looking for an obstacle %.0f us among %d discs"%[(Time.get_ticks_usec()-t0)/200.,w.blocks.size()])

func bodies():
	var p=open_field()
	g.stand_at(p)
	p=g.walker.hero.p
	s.body=s.Body.new()
	var high=wall(p,Vector2(1,0),2.1,.3)
	var low_=wall(p,Vector2(1,0),.8,.3)
	t.test(Scramble.why_not(high,s)=="" and Scramble.why_not(low_,s)=="","rested and whole he climbs two metres")
	s.body.tired=1.6
	var worn=Scramble.tallest(Scramble.fit(s))
	s.body.tired=0.
	s.body.hurt("arm_l","deep")
	var lame=Scramble.why_not(high,s)
	s.body=s.Body.new()
	var bag=s.bag
	s.bag=bag.duplicate()
	for k in 60:s.bag.append({"id":"stone","n":1})
	var full=[s.load_share(),Scramble.why_not(high,s),Scramble.why_not(low_,s)]
	s.bag=bag
	s.body.breath=.03
	var out_of=Scramble.why_not(low_,s)
	s.body.breath=1.
	t.test(worn<2.05 and lame!="" and full[1]!="" and full[2]=="" and out_of!="","tired %.2f m; with a bad arm: %s; laden (%.2f): %s; out of breath: %s"%[worn,lame,full[0],full[1],out_of])
	var before=s.body.breath
	g.walker.hero.p=p
	g.walker.go_over(low_,g)
	t.test(s.body.breath<before-.03 and s.wild.din>=8.,"it takes breath and makes a noise")
	while not g.walker.over.is_empty():g.walker.step(dt,g,Vector2.ZERO)
	g.walker.trip=0.
	g.walker.motion.stance=""

# A ring of fence around him: who gets in, and who does not.
func dead_ones():
	var p=open_field()
	g.stand_at(p)
	p=g.walker.hero.p
	s.at=p
	s.body=s.Body.new()
	s.creative.on=false
	var came={}
	var through=false
	var highest=0.
	for h in [.5,1.,1.3,1.6]:
		var ring=[]
		for k in 40:
			var q=p+Vector2.from_angle(TAU*k/40.)*4.
			var disc=Vector3(q.x,q.y,.33)
			ring.append(disc)
			g.scene.tops[disc]=h
		for kind in 3:
			u.clear()
			var n=0
			var all=[]
			for k in 6:
				var z=u.rise(p+Vector2.from_angle(k*TAU/6.+.1)*7.,kind,k*31)
				z.size=1.
				all.append(z)
			u.stops={}
			u.stops_at=p
			for d in ring:u.stop(d)
			var over_=0
			for step in 60*18:
				for z in all:
					if z.mood=="dead":continue
					z.heat=20.
					z.sees=true
					z.think=9.
					z.goal=p
					var was=z.p
					u.go(z,dt,p)
					if z.p.distance_to(p)<3.4 and not z.get("in",false):
						z.in=true
						n+=1
					if not z.over.is_empty():
						over_+=1
						highest=maxf(highest,z.y-L.y(z.p))
						z.crossed=true
					elif was.distance_to(p)>4. and z.p.distance_to(p)<3.7 and not z.get("crossed",false):through=true
			came["%s %.1f"%[["walker","limper","runner"][kind],h]]=n
		for d in ring:g.scene.tops.erase(d)
	print("Over the fence: ",came)
	t.test(came["walker 0.5"]>=4 and came["limper 0.5"]>=3 and came["runner 0.5"]>=5,"over a low wall they all come")
	t.test(came["walker 1.0"]>=3 and came["limper 1.0"]==0 and came["runner 1.0"]>=5,"a fence keeps the lame ones out")
	t.test(came["walker 1.3"]==0 and came["runner 1.3"]>=4 and came["walker 1.6"]+came["runner 1.6"]+came["limper 1.6"]==0,"only runners get over a high wall, nobody over a higher one")
	t.test(not through and highest>1.2,"none of them goes through it")
	# Struck off the top it falls to one side.
	u.clear()
	var z=u.rise(p+Vector2(3,0),0,5)
	z.over={"from":p+Vector2(3,0),"to":p+Vector2(1.6,0),"way":Vector2.LEFT,"near":.4,"far":.9,"h":1.,"y":L.y(p),"fall":0.,"kind":"hop","secs":2.7,"t":.5}
	z.hp=1.
	u.wound(z,.1,Vector2.RIGHT,1.)
	t.test(z.over.is_empty() and z.mood=="down" and z.p==p+Vector2(3,0),"a blow knocks one off the fence")
	u.clear()
