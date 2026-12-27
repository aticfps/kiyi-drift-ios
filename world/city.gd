extends RefCounted
# What stands on the blocks of a city (streets: world/cityplan.gd). In the middle houses
# share their side walls and close every block around a courtyard; further out they stand
# apart, and at the edge small houses keep their gardens. Every quarter has a character of
# its own (offices, trade, the old town, estates, villas, works), its park and some of its
# school, library, market and other public buildings. Blocks are laid out on the straight
# drawing; settle() then puts every piece where the bent streets have it.
# A quarter is decided once and kept; each chunk builds the pieces whose centre it holds.
const L=preload("res://world/land.gd")
const Plan=preload("res://world/cityplan.gd")
const Building=preload("res://world/building.gd")
const Stoop=preload("res://world/stoop.gd")
const Lots=preload("res://world/lots.gd")
const Street=preload("res://world/street.gd")
const Story=preload("res://world/aftermath.gd")
const Fleet=preload("res://world/fleet.gd")
const Flora=preload("res://world/flora.gd")
const Decay=preload("res://world/decay.gd")
const Identity=preload("res://world/identity.gd")
const Sights=preload("res://world/sights.gd")
const Facade=preload("res://world/facade.gd")
const Gear=preload("res://world/gear.gd")
const DEEP:=11.5
const BAY:=3.25
static var lock:=Mutex.new()
static var cache:={}

# Pieces of a quarter, in the city's frame: {"k","p","turn",...}. turn: quarter turns of the
# front, 0 toward +z.
static func pieces(town:Dictionary,x:int,y:int)->Array:
	var key=Vector4i(town.cell.x,town.cell.y,x,y)
	lock.lock()
	var hit=cache.get(key)
	lock.unlock()
	if hit!=null:return hit
	var out=lay_out(town,x,y)
	lock.lock()
	if cache.size()>90:cache.clear()
	cache[key]=out
	lock.unlock()
	return out

const FACE:=[Vector2(0,1),Vector2(-1,0),Vector2(0,-1),Vector2(1,0)]

static func lay_out(town:Dictionary,x:int,y:int)->Array:
	var q=Plan.quarter(town,x,y)
	if q.is_empty():return []
	var rng=RandomNumberGenerator.new()
	rng.seed=hash(Vector4i(town.cell.x*8+x,town.cell.y*8+y,L.SEED,51))
	var out=[]
	var blocks=Plan.blocks(town,q)
	var uses=special(town,q)
	var grand=Plan.grand(town).get(Vector2i(x,y),[])
	if not grand.is_empty():uses=grand
	# The most central block takes the first use, the others are spread around.
	var order=range(blocks.size())
	for k in range(order.size()-1 if grand.is_empty() else 0,0,-1):
		var j=rng.randi_range(0,k)
		var t=order[k]
		order[k]=order[j]
		order[j]=t
	if x==0 and y==0:
		order.sort_custom(func(a,b):return blocks[a][0].get_center().length()<blocks[b][0].get_center().length())
	var rich=(.35+.5*Plan.h(town,x,y,6))+{"villa":.3,"cbd":.25,"trade":.15,"old":-.12}.get(q.kind,0.)
	for n in order.size():
		var r:Rect2=blocks[order[n]][0]
		var m=blocks[order[n]][1]
		var plot=Rect2(r.position+Vector2(m[0],m[2]),r.size-Vector2(m[0]+m[1],m[2]+m[3]))
		var s={"out":out,"angle":town.angle,"rng":rng,"plot":plot,"m":m,"n":n,"metro":Plan.metro(town),"avenue":[m[3]>Plan.FRONT+.1,m[0]>Plan.FRONT+.1,m[2]>Plan.FRONT+.1,m[1]>Plan.FRONT+.1],"kind":q.kind,"rich":clampf(rich+rng.randf_range(-.18,.18),0.,1.),"style":town.style,"sharp":sharp(town,plot),"squeeze":Vector2(Plan.lean(town,plot.get_center(),0).y,Plan.lean(town,plot.get_center(),1).y)}
		var use=uses[n] if n<uses.size() else ""
		if use!="":public(s,use)
		else:
			match q.kind:
				"cbd":offices(s)
				"trade":arcades(s)
				"old":lanes(s)
				"core","mid":closed(s)
				"outer":apart(s) if rng.randf()<.62 else terraces(s)
				"estate":[slabs,points,ring_of_flats][int(Plan.h(town,x,y,17)*3.)].call(s)
				"villa":villas(s)
				"works":halls(s)
				_:gardens(s,q.ring)
	settle(town,out)
	clear(out)
	stroll(town,q,out,rng)
	avenues(town,q,out,rng)
	return out

# Where two streets meet at less than a right angle the last house of a row stands back from
# the corner: [left, right] for each side of the plot.
static func sharp(town:Dictionary,plot:Rect2)->Array:
	var bite=func(p:Vector2,way:float)->float:
		return DEEP*tan(clampf(-(Plan.lean(town,p,1).x-Plan.lean(town,p,0).x)*way,0.,.6))
	var a=bite.call(plot.position,1.)
	var b=bite.call(Vector2(plot.end.x,plot.position.y),-1.)
	var c=bite.call(plot.end,1.)
	var d=bite.call(Vector2(plot.position.x,plot.end.y),-1.)
	return [[d,c],[a,d],[b,a],[c,b]]

# From the drawing to where it really is. Houses keep their distance to the middle of their
# street and stand square to it; large grounds are moved as a whole.
static func settle(town:Dictionary,out:Array):
	for o in out:
		var p:Vector2=o.p
		if o.has("hub"):
			var turned=(Plan.lean(town,o.hub,0).x+Plan.lean(town,o.hub,1).x)*.5
			var hub=Plan.bent(town,o.hub)
			o.p=hub+(p-o.hub).rotated(turned)
			if o.has("c"):o.c=hub+(o.c-o.hub).rotated(turned)
			if o.k=="sight":o.way+=turned
			else:o.skew=o.get("skew",0.)+turned
			continue
		if o.has("out") and o.out<34.:
			var axis=o.turn%2
			var face:Vector2=FACE[o.turn]
			var on=p+face*(o.d*.5+o.out)
			var t=Plan.lean(town,on,axis)
			o.p=Plan.bent(town,on)-face.rotated(t.x)*(o.d*.5+o.out)
			o.skew=o.get("skew",0.)+t.x
			if o.get("left",false) or o.get("right",false):o.w*=t.y
			continue
		var turned=(Plan.lean(town,p,0).x+Plan.lean(town,p,1).x)*.5
		o.p=Plan.bent(town,p)
		if o.has("way"):o.way+=turned
		o.skew=o.get("skew",0.)+turned

# Where bent streets push two rows together the later house was never built.
static func clear(out:Array):
	var made=[]
	for k in range(out.size()-1,-1,-1):if out[k].has("w"):made.push_front(k)
	var gone={}
	for i in made.size():
		var a=out[made[i]]
		if gone.has(made[i]):continue
		for j in range(i+1,made.size()):
			var b=out[made[j]]
			var far=(a.w+a.d+b.w+b.d)*.5
			if gone.has(made[j]) or absf(a.p.x-b.p.x)>far or absf(a.p.y-b.p.y)>far:continue
			if overlap(a.p,a.turn*PI*.5+a.get("skew",0.),Vector2(a.w,a.d),b.p,b.turn*PI*.5+b.get("skew",0.),Vector2(b.w,b.d))>1.2:gone[made[j]]=true
	var last=gone.keys()
	last.sort()
	for k in range(last.size()-1,-1,-1):out.remove_at(last[k])

# How deep one house reaches into another, along the directions of their walls.
static func overlap(p:Vector2,a:float,half:Vector2,q:Vector2,c:float,other:Vector2)->float:
	var ax=Vector2.from_angle(a)
	var cx=Vector2.from_angle(c)
	var ay=ax.orthogonal()
	var cy=cx.orthogonal()
	var least=INF
	for side in [ax,ay,cx,cy]:
		var room=(absf(ax.dot(side))*half.x+absf(ay.dot(side))*half.y+absf(cx.dot(side))*other.x+absf(cy.dot(side))*other.y)*.5
		least=minf(least,room-absf((q-p).dot(side)))
	return least

# What everybody needs, spread over the quarters: "" is a block like its neighbours.
static func special(town:Dictionary,q:Dictionary)->Array:
	var roll=func(k:int)->float:return Plan.h(town,q.x,q.y,k)
	var turn=int(roll.call(7)*4.)
	var out=[]
	match q.kind:
		"cbd":
			out=["tower","mall","","hotel","carpark","park","","tower" if Plan.metro(town) else "court",""]
			if turn==1:out=["tower","","court","hotel","","carpark","park","tower" if Plan.metro(town) else ""]
		"trade":out=["mall",["cinema","sports","cinema","market"][turn],"","bazaar","carpark","hotel","park"]
		"old":out=["bazaar","park","library","","museum","health","","market","police"]
		"core":out=[["theatre","court","museum","theatre"][turn],"park","police","health","post","carpark","school","fire"]
		"mid":out=["park",["school","hospital","school","market"][turn],["library","health","fire","police"][turn],["carpark","","parking",""][turn],["","university","","sports"][turn]]
		"outer":out=["park",["school","library","market","school"][turn]]
		"estate":out=["park",["school","market","school","health"][turn]]
		"villa":out=["park",["","sports","school",""][turn]]
		"works":out=["plant","stores",["","fire","",""][turn]]
		_:out=[["market","","school","park"][turn]]
	# The old caravanserai is still there in some cities, a grand hotel in most.
	if q.kind=="old" and Plan.h(town,0,0,25)<.55:out[3]="han"
	if q.x==0 and q.y==0:out=["square","townhall"]+out
	return out

# A front along one side of a plot. at: middle of the front line.
static func put(s:Dictionary,k:String,at:Vector2,turn:int,w:float,d:float,more:={})->Dictionary:
	var back=[s.plot.end.y-at.y,at.x-s.plot.position.x,at.y-s.plot.position.y,s.plot.end.x-at.x][turn]
	var o={"k":k,"p":at-FACE[turn]*d*.5,"turn":turn,"w":w,"d":d,"seed":s.rng.randi(),"rich":s.rich,"style":s.style,"avenue":s.avenue[turn],"out":s.m[[3,0,2,1][turn]]+back}
	o.merge(more)
	s.out.append(o)
	return o

static func side(plot:Rect2,turn:int)->Array:
	# [left end seen from the street, direction to the right, length]
	var a=plot.position
	var b=plot.end
	match turn:
		0:return [Vector2(a.x,b.y),Vector2(1,0),plot.size.x]
		1:return [Vector2(a.x,a.y),Vector2(0,1),plot.size.y]
		2:return [Vector2(b.x,a.y),Vector2(-1,0),plot.size.x]
	return [Vector2(b.x,b.y),Vector2(0,-1),plot.size.y]

# What the houses of a quarter look like, and how often (world/facade.gd).
const LOOKS:={
	"core":{"classic":3.,"bay":2.2,"plain":1.6,"brick":2.,"slab":1.4,"tiled":1.4,"bare":.35},
	"mid":{"plain":2.6,"slab":2.2,"panel":1.6,"brick":1.8,"bay":1.2,"tiled":1.6,"classic":.6,"bare":.5},
	"old":{"timber":3.,"stone":2.,"bay":1.6,"classic":.8,"plain":.8},
	"trade":{"glassy":2.6,"bands":2.,"brick":1.4,"classic":1.,"tiled":1.4},
	"outer":{"plain":2.4,"slab":1.6,"brick":1.4,"bay":.8,"panel":.8,"bare":.7},
	"estate":{"panel":3.,"slab":2.,"tiled":1.5,"brick":1.}}
static func look(s:Dictionary)->String:
	return Decay.Identity.weighted(LOOKS.get(s.kind,LOOKS.mid),s.rng.randf())

# Attached houses along one side, from inset to inset. Some plots are empty.
static func row(s:Dictionary,turn:int,inset:float,skip:float,low:int,high:int,shops:float,sizes:=[3,4,4,5,5,6],deep:=DEEP):
	var rng:RandomNumberGenerator=s.rng
	var e=side(s.plot,turn)
	var bite=s.sharp[turn]
	var length=e[2]-inset*2.-bite[0]-bite[1]
	var least=mini(3,sizes.min())
	var list=[]
	var t=0.
	while length-t>=BAY*least-.01:
		var most=floori((length-t+.01)/BAY)
		var n=mini(sizes[rng.randi_range(0,sizes.size()-1)],most)
		if most-n>0 and most-n<least:n=most if most<=6 else most-least
		list.append([t,n*BAY,rng.randf()>=skip])
		t+=n*BAY
	# What is left over opens a way into the courtyard, or is shared by both ends.
	var rest=length-t
	var from=rng.randi_range(0,list.size()) if rest>2.2 else -1
	for k in list.size():
		list[k][0]+=inset+bite[0]+(rest*.5 if from<0 else (rest if k>=from else 0.))
	var last=""
	for k in list.size():
		var o=list[k]
		var at:Vector2=e[0]+e[1]*(o[0]+o[1]*.5)
		if not o[2]:
			var d=6.5
			if o[1]>=12.:s.out.append({"k":"open","kind":(["park","garden","parking","playground"] if s.rich>.55 else ["parking","garages","ruin","ruin"])[rng.randi_range(0,3)],"p":at-FACE[turn]*d,"turn":turn,"seed":rng.randi(),"rich":s.rich})
			last=""
			continue
		var left=k>0 and list[k-1][2] and o[0]-list[k-1][0]-list[k-1][1]<.1
		var right=k<list.size()-1 and list[k+1][2] and list[k+1][0]-o[0]-o[1]<.1
		var busy=shops if not s.avenue[turn] else minf(1.,shops+.4)
		var tall=maxi(2,rng.randi_range(low,high))+(1 if s.avenue[turn] and rng.randf()<.5 else 0)
		# Never two of a kind side by side.
		var face=look(s)
		for again in 3:if face==last:face=look(s)
		last=face
		put(s,"flats",at,turn,o[1],deep,{"floors":tall,"shops":busy,"left":left,"right":right,"face":face})

# A block closed all round, with a courtyard inside; or open to one street, or with a wing
# across the middle of its court.
static func closed(s:Dictionary):
	var size:Vector2=s.plot.size
	var core=s.kind=="core"
	var long=0 if size.x>=size.y else 1
	var skip=.03 if core else .1
	var across=size.y if long==0 else size.x
	var form=s.rng.randf()
	if form<.16 and across>40.:
		# A horseshoe around a front garden.
		var open=long if s.rng.randf()<.5 else long+2
		row(s,(open+2)%4,0.,skip,4 if core else 3,6 if core else 5,.8 if core else .3)
		for turn in [1-long,3-long]:row(s,turn,DEEP+BAY,skip,3,5,.4)
		yard(s,DEEP)
		greenery(s,s.plot,5)
		return
	for turn in [long,long+2]:row(s,turn,0.,skip,4 if core else 3,6 if core else 5,.8 if core else .3)
	if across-DEEP*2.>BAY*5.:
		for turn in [1-long,3-long]:
			if s.rng.randf()<(.92 if core else .6):row(s,turn,DEEP+BAY,skip,3,5 if core else 4,.5 if core else .15)
	yard(s,DEEP)

# Lanes of the old town: narrow houses of two or three floors, wall to wall, little shops
# below, and hardly room for a yard behind.
static func lanes(s:Dictionary):
	var size:Vector2=s.plot.size
	var long=0 if size.x>=size.y else 1
	for turn in [long,long+2]:row(s,turn,0.,.07,2,3,.5,[2,3,3,3,4],9.75)
	var across=size.y if long==0 else size.x
	if across-19.5>BAY*3.:
		for turn in [1-long,3-long]:
			if s.rng.randf()<.8:row(s,turn,9.75+1.2,.1,1,3,.35,[2,3,3],9.)
	yard(s,10.5)

# Streets of shops: low fronts, a great deal of glass, storerooms and cars behind.
static func arcades(s:Dictionary):
	surface(s,s.plot.grow(-.4),"slab")
	var size:Vector2=s.plot.size
	var long=0 if size.x>=size.y else 1
	for turn in [long,long+2]:row(s,turn,0.,.04,2,4,1.,[4,5,5,6,7],13.)
	for turn in [1-long,3-long]:if s.rng.randf()<.75:row(s,turn,13.+BAY*1.5,.08,2,3,1.,[4,5,6],12.)
	lot_of_cars(s,s.plot.grow(-15.5),.8)

static func lot_of_cars(s:Dictionary,r:Rect2,share:float,under:=""):
	if minf(r.size.x,r.size.y)<9.:return
	if under!="":surface(s,r,under)
	var nx=maxi(1,floori(r.size.x/13.2))
	var nz=maxi(1,floori(r.size.y/13.2))
	for i in nx:
		for j in nz:
			if s.rng.randf()<share:s.out.append({"k":"open","kind":"parking","p":r.position+Vector2((i+.5)/nx*r.size.x,(j+.5)/nz*r.size.y),"turn":0 if r.size.x>=r.size.y else 1,"seed":s.rng.randi(),"rich":s.rich})

# Offices shoulder to shoulder or with paved gaps between them, of every height.
static func offices(s:Dictionary):
	var rng:RandomNumberGenerator=s.rng
	surface(s,s.plot.grow(-.4),"slab")
	var size:Vector2=s.plot.size
	var long=0 if size.x>=size.y else 1
	# Not all blocks look the same way, or some streets would run between blind walls only.
	if minf(size.x,size.y)>70. and s.n%2==1:long=1-long
	var across=size.y if long==0 else size.x
	for turn in ([long,long+2,1-long,3-long] if across>62. else [long,long+2]):
		var e=side(s.plot,turn)
		var bite=s.sharp[turn]
		# The short sides begin behind the houses of the long ones.
		var inset=20. if turn%2!=long else 0.
		var t=bite[0]+inset+rng.randf_range(0.,2.)
		while true:
			var w=BAY*rng.randi_range(5,8)
			if t+w>e[2]-bite[1]-inset:break
			var d=rng.randf_range(13.5,16.5)
			var set=(0. if rng.randf()<.6 else 3.5)
			var at=e[0]+e[1]*(t+w*.5)-FACE[turn]*set
			var roll=rng.randf()
			if roll<.74:put(s,"civic",at,turn,w,d,{"kind":"office","floors":(rng.randi_range(6,10) if s.metro else rng.randi_range(4,7)) if roll<.45 else rng.randi_range(3,5),"face":["glass","bands","grid","fins","glass","bands"][rng.randi_range(0,5)]})
			elif roll<.84:put(s,"civic",at,turn,minf(w,16.25),13.,{"kind":"bank"})
			elif roll<.92:put(s,"flats",at,turn,w,13.,{"floors":rng.randi_range(4,6),"shops":1.,"left":false,"right":false,"face":"classic"})
			else:pave(s,Rect2(at-(e[1]*w*.5).abs()-(FACE[turn]*7.).abs()-FACE[turn]*7.,(e[1]*w).abs()+(FACE[turn]*14.).abs()))
			t+=w+(rng.randf_range(3.4,5.6) if rng.randf()<.75 else 9.)
	if across>50.:lot_of_cars(s,s.plot.grow(-19.),.75)
	for k in 5:
		var turn=rng.randi_range(0,3)
		var e=side(s.plot,turn)
		s.out.append({"k":"pit","turn":0,"p":e[0]+e[1]*rng.randf_range(.1,.9)*e[2]+FACE[turn]*.6,"seed":rng.randi(),"h":rng.randf_range(5.,7.)})

static func surface(s:Dictionary,r:Rect2,kind:String):
	var n=Vector2((r.size/15.).ceil())
	for i in int(n.x):for j in int(n.y):
		s.out.append({"k":"paving","p":r.position+(Vector2(i,j)+Vector2(.5,.5))*r.size/n,"turn":0,"size":r.size/n+Vector2(.3,.3),"seed":0,"tar":kind})

# A piece of ground paved with trees in it.
static func pave(s:Dictionary,r:Rect2,trees:=.5):
	var nx=maxi(1,roundi(r.size.x/11.))
	var nz=maxi(1,roundi(r.size.y/11.))
	var cell=r.size/Vector2(nx,nz)
	for i in nx:
		for j in nz:
			var q=r.position+(Vector2(i,j)+Vector2(.5,.5))*cell
			s.out.append({"k":"paving","p":q,"turn":0,"size":cell,"seed":s.rng.randi()})
			if s.rng.randf()<trees:s.out.append({"k":"pit","p":q+Vector2(s.rng.randf_range(-2.,2.),s.rng.randf_range(-2.,2.)),"turn":0,"seed":s.rng.randi(),"h":s.rng.randf_range(5.,7.5)})
			elif s.rng.randf()<.5:s.out.append({"k":"seat","p":q,"turn":0,"way":s.rng.randi_range(0,3)*PI*.5,"seed":s.rng.randi(),"kind":["bed","lamp","bench","bed"][s.rng.randi_range(0,3)]})

# What fills the inside of a block.
static func yard(s:Dictionary,deep:float):
	var rng:RandomNumberGenerator=s.rng
	var r:Rect2=s.plot.grow(-deep-1.2)
	if minf(r.size.x,r.size.y)<9.:return
	var nx=maxi(1,floori(r.size.x/13.))
	var nz=maxi(1,floori(r.size.y/13.))
	# One idea for the whole court: a green one, one full of cars, or everybody for himself.
	var one=["garden","parking","","","park"][rng.randi_range(0,4)]
	for i in nx:
		for j in nz:
			if rng.randf()<.22:continue
			var at=r.position+Vector2((i+.5)/nx*r.size.x,(j+.5)/nz*r.size.y)
			var list=["park","garden","garden","playground","parking"] if s.rich>.5 else ["garages","parking","garden","garden","ruin"]
			s.out.append({"k":"open","kind":one if one!="" and rng.randf()<.75 else list[rng.randi_range(0,4)],"p":at,"turn":0 if r.size.x>=r.size.y else 1,"seed":rng.randi(),"rich":s.rich})

# Blocks of flats standing on their own, a strip of green around each.
static func apart(s:Dictionary):
	var rng:RandomNumberGenerator=s.rng
	var long=0 if s.plot.size.x>=s.plot.size.y else 1
	for turn in [long,long+2]:
		var e=side(s.plot,turn)
		var bite=s.sharp[turn]
		var t=rng.randf_range(0.,3.)+bite[0]
		while true:
			var w=BAY*rng.randi_range(4,5)
			if t+w>e[2]-bite[1]:break
			var at=e[0]+e[1]*(t+w*.5)-FACE[turn]*3.4
			if rng.randf()<.8:put(s,"flats",at,turn,w,12.,{"floors":rng.randi_range(2,4),"shops":.45 if s.avenue[turn] else .06,"left":false,"right":false,"face":look(s)})
			elif rng.randf()<.7:s.out.append({"k":"open","kind":["park","garden","ruin"][rng.randi_range(0,2)],"p":at-FACE[turn]*4.,"turn":turn,"seed":rng.randi(),"rich":s.rich})
			t+=w+rng.randf_range(4.8,7.5)
	yard(s,16.5)
	greenery(s,s.plot,5)

# Terraces: small houses wall to wall behind front gardens, all from one drawing.
static func terraces(s:Dictionary):
	var rng:RandomNumberGenerator=s.rng
	var long=0 if s.plot.size.x>=s.plot.size.y else 1
	var paint=rng.randi()
	for turn in [long,long+2]:
		var e=side(s.plot,turn)
		var t=rng.randf_range(1.,4.)
		while t+BAY*9.<e[2]:
			var n=rng.randi_range(3,mini(6,floori((e[2]-t)/(BAY*3.))))
			for k in n:
				put(s,"flats",e[0]+e[1]*(t+BAY*3.*(k+.5))-FACE[turn]*4.2,turn,BAY*3.,9.5,{"floors":2,"shops":0.,"left":k>0,"right":k<n-1,"face":"terrace","same":paint})
				if rng.randf()<.5:s.out.append({"k":"open","kind":"garden","p":e[0]+e[1]*(t+BAY*3.*(k+.5))-FACE[turn]*21.,"turn":turn+2&3,"seed":rng.randi(),"rich":s.rich})
			t+=BAY*3.*n+rng.randf_range(6.,11.)
	greenery(s,s.plot,7)

# Rows of high blocks on open ground.
static func slabs(s:Dictionary):
	var rng:RandomNumberGenerator=s.rng
	var turn=0 if s.plot.size.x>=s.plot.size.y else 1
	if minf(s.plot.size.x,s.plot.size.y)>70. and s.n%2==1:turn=1-turn
	var e=side(s.plot,turn)
	var depth=s.plot.size.y if turn==0 else s.plot.size.x
	var rows=maxi(1,floori((depth-14.)/31.)+1)
	var floors=rng.randi_range(5,8)
	var face=look(s)
	for r in rows:
		var back=2.+(depth-17.)*(float(r)/maxf(1.,rows-1.))
		var t=4.
		while t+19.5<e[2]:
			var at=e[0]+e[1]*(t+9.75)-FACE[turn]*back
			put(s,"flats",at,turn,19.5,13.,{"floors":floors-(rng.randi_range(0,2) if r%2==1 else 0),"shops":.7 if r==0 and s.avenue[turn] else 0.,"left":false,"right":false,"same":int(s.plot.position.x),"face":face})
			if r<rows-1 and rng.randf()<.75:
				s.out.append({"k":"open","kind":["parking","playground","park","parking"][rng.randi_range(0,3)],"p":at-FACE[turn]*22.,"turn":turn,"seed":rng.randi(),"rich":s.rich})
			t+=19.5+rng.randf_range(8.,11.)
	greenery(s,s.plot,12)

# Point blocks, eight floors and more, each alone in the green, set like the men on a board.
static func points(s:Dictionary):
	var rng:RandomNumberGenerator=s.rng
	var turn=0 if s.plot.size.x>=s.plot.size.y else 1
	var e=side(s.plot,turn)
	var depth=s.plot.size.y if turn==0 else s.plot.size.x
	var rows=maxi(1,floori((depth-6.)/34.))
	var cols=maxi(1,floori((e[2]-4.)/34.))
	var floors=rng.randi_range(7,10)
	var face=look(s)
	for r in rows:
		for c in cols:
			var at=e[0]+e[1]*((c+.5)/cols*e[2]+(6. if r%2==1 else -6.)*float(cols>1))-FACE[turn]*(4.+r*(depth-22.)/maxf(1.,rows-1.))
			put(s,"flats",at,turn,16.25,15.5,{"floors":floors-rng.randi_range(0,2),"shops":0.,"left":false,"right":false,"same":int(s.plot.position.x),"face":face})
			if rng.randf()<.7:s.out.append({"k":"open","kind":["parking","playground","park"][rng.randi_range(0,2)],"p":at-FACE[turn]*24.,"turn":turn,"seed":rng.randi(),"rich":s.rich})
	greenery(s,s.plot,16)

# An estate behind one gate: houses around a green with a round place in the middle.
static func ring_of_flats(s:Dictionary):
	var rng:RandomNumberGenerator=s.rng
	var floors=rng.randi_range(4,7)
	var face=look(s)
	for turn in 4:
		var e=side(s.plot,turn)
		var n=floori((e[2]-(26. if turn%2==1 else 0.))/27.)
		for k in n:
			var at=e[0]+e[1]*((k+.5)/n*(e[2]-(26. if turn%2==1 else 0.))+(13. if turn%2==1 else 0.))-FACE[turn]*3.
			put(s,"flats",at,turn,19.5 if turn%2==0 else 16.25,12.5,{"floors":floors,"shops":0.,"left":false,"right":false,"same":int(s.plot.position.x),"face":face})
	var r=s.plot.grow(-19.)
	if minf(r.size.x,r.size.y)>16.:park(s,r)

# Villas on their own ground: a drive, a pool gone green, hedges.
static func villas(s:Dictionary):
	var rng:RandomNumberGenerator=s.rng
	var long=0 if s.plot.size.x>=s.plot.size.y else 1
	# Where two bent streets come close there is room for one row only.
	var depth=(s.plot.size*s.squeeze)[1-long]
	for turn in ([long,long+2] if depth>37. else [long]):
		var e=side(s.plot,turn)
		var t=rng.randf_range(0.,4.)
		while t+17.<e[2]:
			var at=e[0]+e[1]*(t+8.5)-FACE[turn]*rng.randf_range(4.6,6.6)
			var flip=1. if rng.randf()<.5 else -1.
			put(s,"house",at,turn,rng.randf_range(10.2,12.),rng.randf_range(8.8,9.6),{"face":["modern","modern","villa","chalet"][rng.randi_range(0,3)],"floors":2})
			if rng.randf()<.62:s.out.append({"k":"gear","kind":"pool","p":at-FACE[turn]*14.8+e[1]*flip*1.5,"turn":turn,"seed":rng.randi()})
			else:s.out.append({"k":"open","kind":"garden","p":at-FACE[turn]*16.,"turn":turn+2&3,"seed":rng.randi(),"rich":s.rich})
			# A hedge to the street with a gap for the car, and one to the neighbour.
			for k in 7:if k!=(5 if flip>0. else 1):s.out.append({"k":"hedge","p":e[0]+e[1]*(t+1.6+k*2.3)-FACE[turn]*1.,"turn":turn,"seed":rng.randi()})
			for k in 5:s.out.append({"k":"hedge","p":e[0]+e[1]*(t+17.2)-FACE[turn]*(4.+k*2.6),"turn":(turn+1)%4,"seed":rng.randi()})
			t+=17.8+rng.randf_range(0.,3.)
	greenery(s,s.plot,9)

# Works, stores and workshops; what a factory needs stands beside it.
static func halls(s:Dictionary):
	var rng:RandomNumberGenerator=s.rng
	surface(s,s.plot.grow(-1.),"tar" if rng.randf()<.5 else "gravel")
	var long=0 if s.plot.size.x>=s.plot.size.y else 1
	for turn in [long,long+2]:
		var e=side(s.plot,turn)
		var bite=s.sharp[turn]
		var t=2.+bite[0]
		while true:
			var kind=["mill","depot","garage","mill","garage"][rng.randi_range(0,4)]
			var face={"mill":["saw","saw","sheds",""],"depot":["vault","docks","docks",""],"garage":["",""]}[kind]
			var w=BAY*(4. if kind=="garage" else rng.randi_range(6,9))
			var d=10. if kind=="garage" else rng.randf_range(14.,19.)
			if t+w>e[2]-1.-bite[1]:break
			var at=e[0]+e[1]*(t+w*.5)-FACE[turn]*(5. if kind!="garage" else 2.5)
			if rng.randf()<.88:put(s,"hall",at,turn,w,d,{"kind":kind,"face":face[rng.randi_range(0,face.size()-1)]})
			if rng.randf()<.5:s.out.append({"k":"truck","p":at-FACE[turn]*(d+5.),"turn":turn,"seed":rng.randi()})
			elif rng.randf()<.8:s.out.append({"k":"gear","kind":["boxes","silo","tank","boxes","stack"][rng.randi_range(0,4)],"p":at-FACE[turn]*(d+7.5),"turn":turn,"seed":rng.randi()})
			t+=w+rng.randf_range(5.,11.)

# Small houses with gardens; fewer the further out.
static func gardens(s:Dictionary,ring:float):
	var rng:RandomNumberGenerator=s.rng
	var long=0 if s.plot.size.x>=s.plot.size.y else 1
	for turn in [long,long+2]:
		var e=side(s.plot,turn)
		var t=rng.randf_range(0.,3.)
		while t+12.<e[2]:
			var at=e[0]+e[1]*(t+6.)-FACE[turn]*rng.randf_range(1.6,4.2)
			var far=((at.length()/Plan.RADIUS)-.72)/.28
			if rng.randf()<lerpf(.92,.42,clampf(far,0.,1.)):
				put(s,"house",at,turn,rng.randf_range(8.8,9.6),rng.randf_range(8.2,8.8),{"skew":rng.randf_range(-.09,.09)})
				if rng.randf()<.55:s.out.append({"k":"open","kind":"garden","p":at-FACE[turn]*15.5,"turn":turn+2&3,"seed":rng.randi(),"rich":s.rich})
			elif rng.randf()<.4:s.out.append({"k":"open","kind":["garden","ruin","ruin"][rng.randi_range(0,2)],"p":at-FACE[turn]*4.,"turn":turn,"seed":rng.randi(),"rich":s.rich})
			t+=12.+rng.randf_range(1.5,8.)
	greenery(s,s.plot,6)

static func greenery(s:Dictionary,r:Rect2,n:int):
	for k in n:s.out.append({"k":"tree","turn":0,"p":r.position+Vector2(s.rng.randf(),s.rng.randf())*r.size,"seed":s.rng.randi(),"h":s.rng.randf_range(4.5,8.5)})

# Front, depth, floors at least and at most.
const GREAT:={"school":[32.5,14.,2,4],"health":[26.,14.,2,2],"police":[19.5,13.,2,3],"fire":[22.75,13.,2,2],"townhall":[22.75,14.,3,3],"market":[22.75,15.,1,1],"library":[19.5,13.,2,2],"hotel":[22.75,14.,5,8],
	"tower":[22.75,19.5,9,14],"mall":[42.25,26.,3,3],"carpark":[32.5,17.,3,5],"court":[29.25,15.,3,4],"theatre":[26.,18.,2,2],"cinema":[22.75,18.,2,3],"hospital":[39.,15.,4,6],"university":[39.,15.,3,4],"post":[16.25,12.,2,3],"museum":[29.25,14.,2,2],"sports":[32.5,20.,2,2]}
# What the open ground around them is used for.
const AROUND:={"school":["playground","park","square"],"library":["square","park","park"],"market":["parking","parking","parking"],"townhall":["square","park","square"],"hotel":["parking","park","square"],"mall":["parking","parking","parking"],"carpark":["parking","parking","parking"],
	"theatre":["square","park","square"],"museum":["park","square","park"],"university":["park","square","park"],"sports":["parking","playground","park"],"court":["square","parking","square"]}

# Blocks that belong to everyone.
static func public(s:Dictionary,use:String):
	var rng:RandomNumberGenerator=s.rng
	var plot:Rect2=s.plot
	var long=0 if plot.size.x>=plot.size.y else 1
	# Toward an avenue if the block has one.
	var turn=long
	for t in 4:
		if s.avenue[t]:turn=t
	var e=side(plot,turn)
	if GREAT.has(use) and GREAT[use][0]>e[2]-6.:
		turn=long
		e=side(plot,turn)
	var at=e[0]+e[1]*e[2]*.5
	var back=plot.size.y if turn%2==0 else plot.size.x
	match use:
		"stadium","fair","zoo","otogar","han":
			var from=s.out.size()
			Sights.lay(s,use,plot,turn)
			for k in range(from,s.out.size()):
				s.out[k].hub=plot.get_center()
				s.out[k].erase("out")
		"bazaar":bazaar(s,turn)
		"plant":plant(s,turn)
		"stores":
			# Containers in rows, lorries that were never loaded.
			surface(s,plot.grow(-1.),"gravel")
			for i in floori(plot.size.x/15.):
				for j in floori(plot.size.y/13.):
					if rng.randf()<.2:continue
					var q=plot.position+Vector2((i+.5)/floorf(plot.size.x/15.)*plot.size.x,(j+.5)/floorf(plot.size.y/13.)*plot.size.y)
					if rng.randf()<.75:s.out.append({"k":"gear","kind":"boxes","p":q,"turn":0,"seed":rng.randi()})
					else:s.out.append({"k":"truck","p":q,"turn":rng.randi_range(0,1)*2,"seed":rng.randi()})
		"park":park(s,plot)
		"square":plaza(s,plot)
		_ when GREAT.has(use):
			var size=GREAT[use]
			var w=minf(size[0],floorf((e[2]-1.)/BAY)*BAY)
			var d=minf(size[1],back-2.)
			var deep=minf(10. if use in ["tower","mall","theatre"] else 8.,maxf(1.,back-d-16.))
			var floors=rng.randi_range(size[2],size[3])
			if use=="tower" and not s.metro:floors=rng.randi_range(8,10)
			put(s,"hall" if use=="market" else "civic",at-FACE[turn]*deep,turn,w,d,{"kind":use,"floors":floors,"face":{"tower":["glass","fins","grid","glass"],"hotel":["bands","slab","grid","fins"]}.get(use,["","","",""])[rng.randi_range(0,3)]})
			if use in ["tower","theatre","court"]:
				# A forecourt from kerb to steps.
				var a=at-(e[1]*minf(e[2]*.5,w*.5+9.)).abs()
				pave(s,Rect2(a-FACE[turn]*deep*.5-(FACE[turn]*(deep*.5-.3)).abs(),(e[1]*minf(e[2],w+18.)).abs()+(FACE[turn]*(deep-.6)).abs()),.35)
			# Open ground on both sides and behind: one use for each, not a patchwork.
			var list=AROUND.get(use,["parking","park","square"])
			var whole=list[0]=="parking" and list[2]=="parking"
			if whole:surface(s,plot.grow(-1.),"tar")
			var most=[list[rng.randi_range(0,2)],list[rng.randi_range(0,2)],list[rng.randi_range(0,2)]]
			for k in floori(e[2]/13.):
				for r in floori((back-1.)/13.):
					var q=e[0]+e[1]*13.*(k+.5+(e[2]/13.-floorf(e[2]/13.))*.5)-FACE[turn]*13.*(r+.5)
					var v=q-(at-FACE[turn]*(deep+d*.5))
					if absf(v.dot(e[1]))<w*.5+7. and absf(v.dot(FACE[turn]))<d*.5+7.:continue
					if r==0 and use in ["tower","theatre","court"] and absf(v.dot(e[1]))<w*.5+15.:continue
					var part=2 if v.dot(FACE[turn])<-d*.5-7. else (0 if v.dot(e[1])<0. else 1)
					if most[part]=="parking" and not whole:s.out.append({"k":"paving","p":q,"turn":turn,"size":Vector2(13.2,13.2),"seed":0,"tar":"tar"})
					# Paving all over, but not a fountain every thirteen metres.
					if most[part]=="square" and rng.randf()<.7:pave(s,Rect2(q-Vector2(6.6,6.6),Vector2(13.2,13.2)),.6)
					elif most[part]=="park" and rng.randf()<.7:greenery(s,Rect2(q-Vector2(6.,6.),Vector2(12.,12.)),rng.randi_range(1,3))
					elif rng.randf()<.8:s.out.append({"k":"open","kind":most[part] if most[part]=="parking" or rng.randf()<.9 else "park","p":q,"turn":turn,"seed":rng.randi(),"rich":s.rich})
			if use in ["police","fire","school","hospital"]:s.out.append({"k":"service","kind":{"police":"police","fire":"fire","school":"city","hospital":"ambulance"}[use],"p":at-FACE[turn]*(deep-4.2)+e[1]*(w*.5+3.),"turn":turn,"seed":rng.randi()})
			greenery(s,plot,4)
		_:
			var nx=maxi(1,floori(plot.size.x/13.5))
			var nz=maxi(1,floori(plot.size.y/13.5))
			for i in nx:
				for j in nz:
					var q=plot.position+Vector2((i+.5)/nx*plot.size.x,(j+.5)/nz*plot.size.y)
					s.out.append({"k":"open","kind":use,"p":q,"turn":turn,"seed":rng.randi(),"rich":s.rich})

# A market of two floors around a paved court, open to the street.
static func bazaar(s:Dictionary,turn:int):
	var was=s.kind
	s.kind="trade" if was=="trade" else "old"
	row(s,(turn+2)%4,0.,0.,2,2,1.,[3,4,4],10.)
	for t in [(turn+1)%4,(turn+3)%4]:row(s,t,10.+BAY,0.,1,2,1.,[3,3,4],9.)
	s.kind=was
	var r:Rect2=s.plot.grow(-11.5)
	if minf(r.size.x,r.size.y)<8.:return
	r=r.expand(r.get_center()+FACE[turn]*(absf(r.size.dot(FACE[turn]))*.5+9.))
	pave(s,r,.3)
	for k in int(r.get_area()/90.):s.out.append({"k":"gear","kind":"stall","p":r.position+Vector2(s.rng.randf_range(.12,.88),s.rng.randf_range(.12,.88))*r.size,"turn":s.rng.randi_range(0,3),"seed":s.rng.randi()})

# One large factory with everything that belongs to it.
static func plant(s:Dictionary,turn:int):
	var rng:RandomNumberGenerator=s.rng
	var e=side(s.plot,turn)
	var back=s.plot.size.y if turn%2==0 else s.plot.size.x
	surface(s,s.plot.grow(-1.),"tar")
	var w=minf(39.,floorf((e[2]-16.)/BAY)*BAY)
	var deep=minf(14.,back-24.)
	var at=e[0]+e[1]*(w*.5+3.+s.sharp[turn][0])
	put(s,"hall",at-FACE[turn]*deep,turn,w,minf(22.,back-deep-1.),{"kind":"mill","face":"saw"})
	put(s,"civic",e[0]+e[1]*(e[2]-9.),turn,13.,11.,{"kind":"office","floors":2,"face":"bands"})
	var x=w+11.
	var kinds=["silo","silo","stack","tank","tank","boxes"]
	for k in 6:
		var p=e[0]+e[1]*(x+(k%2)*13.)-FACE[turn]*(20.+floorf(k*.5)*14.)
		if s.plot.grow(-3.).has_point(p):s.out.append({"k":"gear","kind":kinds[k],"p":p,"turn":turn,"seed":rng.randi()})
	for k in 3:
		s.out.append({"k":"truck","p":e[0]+e[1]*(6.+k*13.)-FACE[turn]*7.,"turn":turn,"seed":rng.randi()})

# A path from a to b, benches along it, in lengths that follow the ground.
static func walk(s:Dictionary,a:Vector2,b:Vector2,wide:float,seats:bool):
	var rng:RandomNumberGenerator=s.rng
	var n=maxi(1,roundi(a.distance_to(b)/4.))
	var way=(b-a).angle()
	for k in n:
		var p=a.lerp(b,(k+.5)/n)
		s.out.append({"k":"walk","p":p,"turn":0,"way":way,"long":a.distance_to(b)/n,"wide":wide,"seed":rng.randi()})
		if seats and k%4==1 and rng.randf()<.8:
			var side=1. if rng.randf()<.5 else -1.
			s.out.append({"k":"seat","p":p+Vector2(0,side*(wide*.5+.5)).rotated(way),"turn":0,"way":way+(PI if side>0. else 0.),"seed":rng.randi(),"kind":"lamp" if k%8==5 else "bench"})

# One park for a whole block: ways that lead from its corners or its gates to the middle,
# lawns between them, trees in groups, a hedge along the pavement.
static func park(s:Dictionary,plot:Rect2):
	var rng:RandomNumberGenerator=s.rng
	var r=plot.grow(-1.5)
	var c=r.get_center()+Vector2(rng.randf_range(-.08,.08)*r.size.x,rng.randf_range(-.08,.08)*r.size.y)
	var round=minf(5.5,minf(r.size.x,r.size.y)*.2)
	var gates=[]
	var form=rng.randi_range(0,2)
	if form!=1:gates.append_array([Vector2(c.x,r.position.y),Vector2(r.end.x,c.y),Vector2(c.x,r.end.y),Vector2(r.position.x,c.y)])
	if form!=0:gates.append_array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)])
	if form==2:
		for k in 3:gates.remove_at(rng.randi_range(0,gates.size()-1))
	for g in gates:walk(s,g,c+(g-c).normalized()*round,2.6 if rng.randf()<.7 else 3.4,true)
	s.out.append({"k":"round","p":c,"turn":0,"wide":round,"seed":rng.randi(),"kind":["fountain","tree","monument"][rng.randi_range(0,2)]})
	if form==0 and minf(r.size.x,r.size.y)>38.:
		# A way around, half way out.
		var ring=[]
		for k in 12:ring.append(c+Vector2.from_angle(k*TAU/12.)*r.size*.32)
		for k in 12:walk(s,ring[k],ring[(k+1)%12],2.,k%3==0)
	var on_path=func(p:Vector2,room:float)->bool:
		return s.out.any(func(o):return o.k=="walk" and absf(o.p.x-p.x)<9. and absf(o.p.y-p.y)<9. and maxf(0.,absf((p-o.p).rotated(-o.way).x)-o.long*.5)<room and absf((p-o.p).rotated(-o.way).y)<o.wide*.5+room) or p.distance_to(c)<round+room
	# One playground, where it fits between the ways.
	for k in 40:
		var p=r.position+Vector2(rng.randf_range(.12,.88),rng.randf_range(.12,.88))*r.size
		if not r.grow(-6.).has_point(p) or on_path.call(p,5.2):continue
		s.out.append({"k":"open","kind":"playground","p":p,"turn":rng.randi_range(0,3),"seed":rng.randi(),"rich":s.rich})
		break
	var play=s.out.filter(func(o):return o.k=="open").map(func(o):return o.p)
	# A large park has its pond, green by now.
	if r.get_area()>2600. and rng.randf()<.7:
		for k in 40:
			var p=r.position+Vector2(rng.randf_range(.12,.88),rng.randf_range(.12,.88))*r.size
			if not r.grow(-8.).has_point(p) or on_path.call(p,7.4) or play.any(func(q):return q.distance_to(p)<14.):continue
			s.out.append({"k":"gear","kind":"pond","p":p,"turn":rng.randi_range(0,3),"seed":rng.randi()})
			for d in [Vector2.ZERO,Vector2(3.4,0),Vector2(-3.4,0),Vector2(0,3.4),Vector2(0,-3.4)]:play.append(p+d)
			break
	var clear=func(p:Vector2)->bool:return r.has_point(p) and not on_path.call(p,1.1) and play.all(func(q):return q.distance_to(p)>7.5)
	for k in maxi(4,int(r.get_area()/260.)):
		var at=r.position+Vector2(rng.randf(),rng.randf())*r.size
		for m in rng.randi_range(1,4):
			var p=at+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(2.,7.)
			if clear.call(p):s.out.append({"k":"tree","turn":0,"p":p,"seed":rng.randi(),"h":rng.randf_range(5.,10.)})
	for turn in 4:
		var e=side(r,turn)
		var t=1.2
		while t<e[2]-1.:
			var p=e[0]+e[1]*t
			if not on_path.call(p,1.3) and rng.randf()<.88:s.out.append({"k":"hedge","p":p,"turn":turn,"seed":rng.randi()})
			t+=2.2

# One square for a whole block, paved from edge to edge: the monument or the market in the
# middle, rows of trees in their pits and benches under them.
static func plaza(s:Dictionary,plot:Rect2):
	var rng:RandomNumberGenerator=s.rng
	var nx=maxi(1,roundi(plot.size.x/13.))
	var nz=maxi(1,roundi(plot.size.y/13.))
	var cell=plot.size/Vector2(nx,nz)
	var rows=rng.randf()<.5
	for i in nx:
		for j in nz:
			var q=plot.position+(Vector2(i,j)+Vector2(.5,.5))*cell
			var seed=rng.randi()
			s.out.append({"k":"paving","p":q,"turn":0,"size":cell,"seed":seed})
			if i==nx/2 and j==nz/2:
				s.out.append({"k":"open","kind":"main","p":q,"turn":0,"seed":seed,"rich":s.rich,"bare":true})
				continue
			var edge=(j==0 or j==nz-1) if rows else (i==0 or i==nx-1)
			if edge:
				for d in [-3.2,3.2]:
					var p=q+(Vector2(d,0) if rows else Vector2(0,d))
					s.out.append({"k":"pit","p":p,"turn":0,"seed":rng.randi(),"h":rng.randf_range(5.,7.5)})
				s.out.append({"k":"seat","p":q,"turn":0,"way":0. if rows else PI*.5,"seed":rng.randi(),"kind":"bench"})
			elif rng.randf()<.45:s.out.append({"k":"seat","p":q+Vector2(rng.randf_range(-3.,3.),rng.randf_range(-3.,3.)),"turn":0,"way":rng.randi_range(0,3)*PI*.5,"seed":rng.randi(),"kind":["bed","lamp","bench"][rng.randi_range(0,2)]})

# --- Streets ----------------------------------------------------------------------------

# A street for people on foot: paved from wall to wall, trees and lamps down the middle,
# kiosks, benches and what the last market left.
static func stroll(town:Dictionary,q:Dictionary,out:Array,rng:RandomNumberGenerator):
	var c=Plan.promenade(town,q)
	if c<0:return
	var y=q.rect.position.y+c*Plan.PITCH/q.nz
	var half=Plan.FRONT/(Plan.LANE if q.kind=="old" else 1.)
	var n=roundi(Plan.PITCH/6.5)
	for k in n:
		var on=Vector2(q.rect.position.x+(k+.5)*Plan.PITCH/n,y)
		if on.length()>Plan.RADIUS-20.:continue
		var at=Plan.beside(town,on,0,0.)
		out.append({"k":"paving","p":at[0],"turn":0,"skew":at[1],"size":Vector2(Plan.PITCH/n*at[2]+.15,half*2.-1.1),"seed":rng.randi(),"stroll":true})
		var side=1. if k%2==0 else -1.
		var spot=Plan.beside(town,on,0,side*(half-3.7))
		match k%6:
			0,3:out.append({"k":"pit","p":spot[0],"turn":0,"skew":at[1],"seed":rng.randi(),"h":rng.randf_range(4.5,6.5)})
			1:out.append({"k":"seat","p":spot[0],"turn":0,"way":at[1]+(PI if side>0. else 0.),"seed":rng.randi(),"kind":"bench"})
			2:out.append({"k":"seat","p":at[0],"turn":0,"way":at[1],"seed":rng.randi(),"kind":"lamp"})
			4:if rng.randf()<.7:out.append({"k":"gear","kind":["kiosk","stall","stall"][rng.randi_range(0,2)],"p":spot[0],"turn":0 if side>0. else 2,"skew":at[1],"seed":rng.randi()})
			5:if rng.randf()<.5:out.append({"k":"seat","p":at[0],"turn":0,"way":at[1],"seed":rng.randi(),"kind":"bed"})

# What stands on the two avenues along the top and the left of a quarter: the middle of the
# boulevard, roundabouts, footbridges, and cars left behind: people tried to get out here.
static func avenues(town:Dictionary,q:Dictionary,out:Array,rng:RandomNumberGenerator):
	var tram=Plan.tram(town)
	for axis in 2:
		var line=q.y if axis==0 else q.x
		var from:Vector2=q.rect.position
		var along=Vector2.RIGHT if axis==0 else Vector2.DOWN
		var middle=(from+along*Plan.PITCH*.5)[axis]
		var broad=Plan.wide_at(town,axis,line,middle)<Plan.WIDE
		var lay=func(t:float,off:float)->Array:return Plan.beside(town,from+along*t,axis,off)
		var way=0. if axis==0 else PI*.5
		if broad and tram:
			var n=56
			for k in n:
				var a=lay.call((k+.5)*6.5,0.)
				out.append({"k":"gear","kind":"rails","p":a[0],"turn":axis,"skew":a[1],"long":6.5*a[2]+.1,"wide":6.2,"seed":rng.randi(),"post":k%5==2,"grass":k>2 and k<n-3})
			# A stop in the middle, and one or two that never got there.
			for side in [-1.,1.]:
				for k in 3:
					var a=lay.call(Plan.PITCH*.5+(k-1)*6.,side*4.15)
					out.append({"k":"gear","kind":"stop","p":a[0],"turn":axis,"skew":a[1]+(PI if side<0. else 0.),"seed":rng.randi(),"roof":k==1})
			for k in rng.randi_range(1,2):
				var side=1. if k==0 else -1.
				var a=lay.call(rng.randf_range(30.,Plan.PITCH-30.),side*1.6)
				out.append({"k":"gear","kind":"tram","p":a[0],"turn":axis,"skew":a[1],"seed":rng.randi(),"long":13.,"wide":2.4})
		elif broad:
			var n=50
			for k in n:
				var t=17.+(k+.5)*(Plan.PITCH-34.)/n
				if absf(t-Plan.PITCH*.5)<6.:continue
				var a=lay.call(t,0.)
				out.append({"k":"gear","kind":"median","p":a[0],"turn":axis,"skew":a[1],"long":(Plan.PITCH-34.)/n*a[2]+.05,"wide":4.2,"seed":rng.randi(),"what":["tree","hedge","lamp","tree","hedge","bed"][k%6]})
		elif rng.randf()<.3:
			var a=lay.call(Plan.PITCH*(floorf(q[["nx","nz"][axis]]*.5)+.5)/q[["nx","nz"][axis]],0.)
			out.append({"k":"gear","kind":"overpass","p":a[0],"turn":axis,"skew":a[1],"seed":rng.randi()})
		var t=rng.randf_range(20.,40.)
		while t<Plan.PITCH-18.:
			var off=rng.randf_range(-5.4,5.4) if not broad else (rng.randf_range(5.6,7.6)*(1. if rng.randf()<.5 else -1.))
			var a=lay.call(t,off)
			out.append({"k":"wreck","p":a[0],"turn":0,"way":way+a[1]+(rng.randf_range(-.25,.25) if rng.randf()<.7 else rng.randf()*TAU)+(PI if rng.randf()<.5 else 0.),"seed":rng.randi()})
			t+=rng.randf_range(20.,64.)
	var r=Plan.island(town,q.x,q.y)
	if r>0.:
		var a=Plan.beside(town,q.rect.position,0,0.)
		out.append({"k":"gear","kind":"island","p":a[0],"turn":0,"skew":a[1],"wide":r,"seed":rng.randi(),"what":["fountain","tree","monument","bed"][rng.randi_range(0,3)] if r<6. else ["fountain","monument"][rng.randi_range(0,1)]})

# --- Building it ------------------------------------------------------------------------

# Everything of the city whose centre lies in this chunk. Footprints reach beyond it, so
# nothing grows through the floor of a house next door.
static func build(chunk,town:Dictionary):
	var middle=(chunk.origin+Vector2.ONE*32.-town.p).rotated(-town.angle)
	var drawn=Plan.plan(town,chunk.origin+Vector2.ONE*32.)
	var area=Rect2(chunk.origin,Vector2.ONE*chunk.SIZE)
	for x in range(floori((drawn.x-78.)/Plan.PITCH),floori((drawn.x+78.)/Plan.PITCH)+1):
		for y in range(floori((drawn.y-78.)/Plan.PITCH),floori((drawn.y+78.)/Plan.PITCH)+1):
			for o in pieces(town,x,y):
				if absf(o.p.x-middle.x)>78. or absf(o.p.y-middle.y)>78.:continue
				var p=town.p+o.p.rotated(town.angle)
				if not area.grow(25.).has_point(p):continue
				var yaw=town.angle+o.turn*PI*.5+o.get("skew",0.)
				if o.has("w") and stands(o,p,yaw):
					chunk.footprints.append([p,yaw,o.w*.5+.3,o.d*.5+.3])
					if area.has_point(p):house(chunk,town,o,p,yaw)
				elif area.has_point(p) and not o.has("w"):other(chunk,town,o,p,yaw)
				if o.k=="sight" and o.room!=Vector2.ZERO:chunk.footprints.append([p,yaw+o.way,o.room.x,o.room.y])

# Dry and level enough for its walls, and no road from outside runs through it.
static func stands(o:Dictionary,p:Vector2,yaw:float)->bool:
	var low=INF
	var high=-INF
	for x in [-1.,0.,1.]:
		for z in [-1.,1.]:
			var q=p+Vector2(x*o.w,z*o.d).rotated(yaw)*.5
			if L.dist(q)<5.:return false
			var road=L.road_at(q)
			if absf(road[0])<5.9:return false
			var h=L.y(q,road)
			low=minf(low,h)
			high=maxf(high,h)
	# A large one was dug into the slope; its foot shows on the low side.
	return high-low<(1.7 if o.w<21. else (2.4 if o.w<31. else 3.))

static func spec_of(o:Dictionary)->Dictionary:
	var rng=RandomNumberGenerator.new()
	rng.seed=o.seed
	match o.k:
		"flats":
			var s=Building.flats(rng,o.w,o.d,o.floors,o.shops,o.left,o.right)
			Facade.of_flats(s,o.get("face","plain"),rng)
			if o.has("same"):
				# One contractor, one paint for the whole estate.
				var paint=RandomNumberGenerator.new()
				paint.seed=o.same
				s.wall=Color(Building.RENDER[paint.randi_range(0,Building.RENDER.size()-1)])
				s.trim=s.wall.lerp(Color(Building.RENDER[paint.randi_range(0,Building.RENDER.size()-1)])*.8,.7)
				if o.face!="terrace":s.top="flat"
				else:s.roof=Color(Building.TILE[paint.randi_range(0,3)])
				s.rail=paint.randi_range(0,3)
			return s
		"house":
			var s=Building.house(rng,o.style,o.rich if not o.has("face") else 1.,o.w,o.d)
			if o.has("face"):Facade.of_house(s,o.face,rng)
			return s
		"hall":
			var s=Building.hall(rng,o.kind,o.w,o.d)
			Facade.of_hall(s,o.get("face",""),rng)
			return s
	var s=Building.civic(rng,o.kind,o.w,o.d)
	Facade.of_civic(s,o.get("face",""),o.get("floors",s.floors),rng)
	return s

static func house(chunk,town:Dictionary,o:Dictionary,p:Vector2,yaw:float):
	var spec=Building.raise(spec_of(o),p,yaw,chunk.near(p)[2])
	chunk.props.append(spec)
	Decay.verge(chunk.flat,p,yaw,spec.width,spec.depth,spec.batch.wear)
	kerb(chunk,town,o,spec,p,yaw)

# Cars and bins along the kerb in front.
static func kerb(chunk,town:Dictionary,o:Dictionary,spec:Dictionary,p:Vector2,yaw:float):
	var dir=Vector2.from_angle(yaw)
	var front=Vector2(-dir.y,dir.x)
	var q=p+front*o.d*.5
	# The centre line of the street in front.
	var road=L.road_at(q)
	var reach=absf(road[0])/road[6]
	if reach>20. or absf(dir.dot(Vector2(road[4],road[5])))<.99:return
	var rng=RandomNumberGenerator.new()
	rng.seed=o.seed^742301
	var b=chunk.shadow
	b.chill=spec.batch.chill
	var old=b.tag
	var lane=(3.55 if not o.avenue else 6.7)
	var at=q+front*(reach-lane)+dir*rng.randf_range(-.24,.24)*o.w
	if road[1]==L.PAVING and Street.clear_span(at,dir,4.,3.3) and Story.curb(chunk,town,spec,at,yaw,rng.randf()):
		b.tag=old
		return
	if rng.randf()<(.5 if road[1]==L.PAVING else .2) and Stoop.clear(spec.build,at,2.2,.9,.35) and Street.clear_span(at,dir,2.46,3.3 if road[1]==L.PAVING else 2.6):vehicle(chunk,town,rng,at,yaw,o.rich,spec.batch.wear)
	if road[1]==L.PAVING and rng.randf()<.3:
		var bin_at=q+front*1.15+dir*(o.w*.5-1.2)*(1. if rng.randf()<.5 else -1.)
		if not Stoop.clear(spec.build,bin_at,.94):bin_at=q*2.+front*2.3-bin_at
		if Stoop.clear(spec.build,bin_at,.94) and Street.clear_span(bin_at,dir,.94,5.2):
			b.tag=Vector2(5.,0.)
			var start=b.verts.size()
			Street.dumpster(b,rng)
			Street.place(chunk,bin_at,yaw,start,.37,.48,-1)
			chunk.places.append(["bin",bin_at,[Vector3(bin_at.x,bin_at.y,.7)]])
	b.tag=old

static func vehicle(chunk,town:Dictionary,rng:RandomNumberGenerator,at:Vector2,yaw:float,rich:float,wear:float):
	if Street.runner(chunk,at,yaw,.02):return
	var b=chunk.shadow
	var old=b.tag
	b.tag=Vector2(5.,wear)
	var start=b.verts.size()
	Street.vehicle(b,rng,false,rich)
	var fate=Identity.of(town).fate
	var state=rng.randf()
	if fate=="reclaimed" and state<.7:Street.ivy(b)
	elif fate in ["panic","flood","siege"] and state<.16:Street.overturn(b,start)
	elif state<.4 and Street.Era.whole<=0.:Street.flatten(b,start)
	b.tag.y=0.
	Street.place(chunk,at,yaw,start,1.39,.87,4,1.4)
	chunk.places.append(["car",at,Fleet.flank(at,yaw,Vector2(2.2,.9))])
	b.tag=old

static func other(chunk,town:Dictionary,o:Dictionary,p:Vector2,yaw:float):
	if L.dist(p)<6.:return
	var rng=RandomNumberGenerator.new()
	rng.seed=o.seed
	var chill=chunk.near(p)[2]
	chunk.shadow.chill=chill
	chunk.flat.chill=chill
	match o.k:
		"sight":Sights.build_piece(chunk,town,o,p)
		"gear":Gear.set_down(chunk,town,o,p,yaw)
		"tree":
			if absf(L.road_at(p)[0])<6.9 or covered(chunk,p,1.1):return
			chunk.rng.seed=o.seed
			chunk.grow(p,o.h,Flora.BROAD,chill)
			chunk.solids.append(Vector3(p.x,p.y,.25))
		"wreck":
			if Street.Era.whole>0.:return
			var road=L.road_at(p)
			if absf(road[0])>4.1 or chunk.on_forecourt(p):return
			vehicle(chunk,town,rng,p,o.way+town.angle,.5,Decay.condition_at(p))
		"truck":
			if covered(chunk,p,2.4) or absf(L.road_at(p)[0])<8.:return
			Fleet.park(chunk,p,yaw+(PI if rng.randf()<.5 else 0.),["truck","loader","tow","semi"][rng.randi_range(0,3)],Decay.condition_at(p))
		"service":
			if covered(chunk,p,1.6):return
			if o.kind=="ambulance":
				Gear.set_down(chunk,town,o,p,yaw+PI*.5)
				return
			Fleet.park(chunk,p,yaw+PI*.5,o.kind,Decay.condition_at(p)*.6)
		"walk","seat","round","hedge","pit","paving":piece(chunk,rng,town,o,p,yaw)
		"open":
			var h=L.y(p)
			for q in [Vector2(-5,0),Vector2(5,0),Vector2(0,-5),Vector2(0,5)]:
				var road=L.road_at(p+q)
				if absf(L.y(p+q,road)-h)>.8 or absf(road[0])<6.4 or L.dist(p+q)<4.:return
			if o.kind in ["main","square"] and not o.has("bare"):paving(chunk,p,yaw,o.seed)
			if o.kind=="main":Lots.main_square(chunk,rng,p,yaw,town,Decay.condition_at(p))
			elif o.kind=="square":Lots.square(chunk,rng,p,yaw,true,Decay.condition_at(p))
			else:Lots.build(chunk,rng,p,yaw,o.kind,Decay.condition_at(p),o.rich)
			chunk.footprints.append([p,yaw,5.4,5.4])

# What parks and squares are made of.
static func piece(chunk,rng:RandomNumberGenerator,town:Dictionary,o:Dictionary,p:Vector2,yaw:float):
	if absf(L.road_at(p)[0])<(6.6 if not o.has("stroll") else 7.9) or L.dist(p)<4.:return
	var wear=Decay.condition_at(p)
	var b=chunk.shadow
	var old=b.tag
	var from=b.verts.size()
	b.tag=Vector2(5.,.1)
	match o.k:
		"paving":
			if o.has("tar"):tar(chunk,p,yaw,o.size,o.tar)
			else:paving(chunk,p,yaw,o.seed,o.size)
		"walk":
			var f=chunk.flat
			var was=f.tag
			f.tag=Vector2(5.,.1)
			var way=town.angle+o.way
			var along=Vector2.from_angle(way)*(o.long*.5+.25)
			var across=Vector2.from_angle(way+PI*.5)*o.wide*.5
			var c=[p-along+across,p+along+across,p+along-across,p-along-across].map(func(q):return L.xyz(q)+Vector3.UP*.06)
			var tint=Color("a8987a")*(1.-.12*wear)
			var ys=c.map(func(q):return q.y)
			if ys.max()-ys.min()<.12 and absf(L.y(p)+.06-(ys[0]+ys[1]+ys[2]+ys[3])*.25)<.03:f.quad(c[0],c[1],c[2],c[3],tint)
			else:
				# On uneven ground it follows every dip.
				var row=[]
				for i in 7:
					row.append([1.,.33,-.33,-1.].map(func(z):return L.xyz(p+along*(i/3.-1.)+across*z)+Vector3.UP*.11))
				for i in 6:
					for j in 3:f.quad(row[i][j],row[i+1][j],row[i+1][j+1],row[i][j+1],tint)
			f.tag=was
		"round":
			var f=chunk.flat
			var was=f.tag
			f.tag=Vector2(5.,.1)
			var middle=L.xyz(p)+Vector3.UP*.09
			for k in 14:
				var u=L.xyz(p+Vector2.from_angle(-k*TAU/14.)*o.wide)+Vector3.UP*.08
				var v=L.xyz(p+Vector2.from_angle(-(k+1)*TAU/14.)*o.wide)+Vector3.UP*.08
				f.tri(middle,u,v,Color("b3a486")*(1.-.1*wear)) if f.has_method("tri") else f.quad(middle,u,v,middle,Color("b3a486")*(1.-.1*wear))
			f.tag=was
			if o.kind=="tree":
				chunk.rng.seed=o.seed
				chunk.grow(p,rng.randf_range(10.,13.),Flora.BROAD,chunk.near(p)[2])
				chunk.solids.append(Vector3(p.x,p.y,.5))
			else:
				Lots.piece(b,o.kind,rng,Color("b7ab93"),wear)
				b.place(from,Vector3.ZERO,Basis(Vector3.UP,-yaw),L.xyz(p))
				chunk.solids.append(Vector3(p.x,p.y,1.85 if o.kind=="fountain" else 1.3))
			for k in 4:
				var a=k*PI*.5+PI*.25
				bench_at(chunk,p+Vector2.from_angle(yaw+a)*(o.wide-.7),yaw+a+PI*.5)
		"seat":
			if o.kind=="bench":bench_at(chunk,p,town.angle+o.way)
			elif o.kind=="lamp":
				b.rod(Vector3.ZERO,Vector3(0,3.4,0),.06,Color("2f3436"),5)
				b.box(Vector3(0,3.5,0),Vector3(.34,.36,.34),Color("cfc9b4")*(1.-.4*wear))
				b.part(from,"frame",Vector3.ZERO,[[0.,0.,.2]],3.4)
				b.place(from,Vector3.ZERO,Basis(Vector3.UP,-yaw),L.xyz(p))
				chunk.take()
			else:
				b.box(Vector3(0,.28,0),Vector3(3.,.56,1.5),Color("a59a86"))
				b.tag.x=Flora.LAWN
				for k in 5:b.box(Vector3(-1.1+k*.55,.62+rng.randf()*.12,rng.randf_range(-.2,.2)),Vector3(.6,.4+.3*rng.randf(),.8),Color("5d7a3c")*rng.randf_range(.8,1.15))
				b.place(from,Vector3.ZERO,Basis(Vector3.UP,-town.angle-o.way),L.xyz(p))
				for x in [-1.,0.,1.]:
					var q=p+Vector2(x,0).rotated(town.angle+o.way)
					chunk.solids.append(Vector3(q.x,q.y,.75))
		"hedge":
			b.tag.x=Flora.LAWN
			var high=rng.randf_range(.75,1.)+wear*.5*rng.randf()
			b.box(Vector3(0,high*.5,0),Vector3(2.15,high,.75),Color("3f5f32")*rng.randf_range(.86,1.12))
			b.part(from,"hedge",Vector3.ZERO,[[-.6,0.,.45],[.6,0.,.45]],1.)
			b.place(from,Vector3.ZERO,Basis(Vector3.UP,-yaw),L.xyz(p))
			chunk.take()
		"pit":
			for s in 4:b.box(Basis(Vector3.UP,s*PI*.5)*Vector3(0,.1,.75),Vector3(1.6,.24,.14),Color("8f8674"),Basis(Vector3.UP,s*PI*.5))
			b.box(Vector3(0,.1,0),Vector3(1.4,.12,1.4),Color("5d4a35"))
			b.place(from,Vector3.ZERO,Basis(Vector3.UP,-yaw),L.xyz(p)+Vector3.UP*.06)
			chunk.rng.seed=o.seed
			chunk.grow(p,o.h,Flora.BROAD,chunk.near(p)[2])
			chunk.solids.append(Vector3(p.x,p.y,.28))
	b.tag=old

static func bench_at(chunk,p:Vector2,yaw:float):
	if absf(L.road_at(p)[0])<6.4:return
	var b=chunk.shadow
	var from=b.verts.size()
	Lots.bench(b,Vector3.ZERO)
	b.place(from,Vector3.ZERO,Basis(Vector3.UP,-yaw),L.xyz(p))
	chunk.take()

# Flagstones over one plot of a square, following the ground.
static func paving(chunk,p:Vector2,yaw:float,seed:int,size:=Vector2(13.6,13.6)):
	var b=chunk.flat
	var old=b.tag
	b.tag=Vector2(5.,.1)
	var n=Vector2i(maxi(2,roundi(size.x/1.94)),maxi(2,roundi(size.y/1.94)))
	var y=[]
	for j in n.y+1:
		for i in n.x+1:
			var q=p+((Vector2(i,j)/Vector2(n)-Vector2(.5,.5))*size).rotated(yaw)
			y.append(Vector3(q.x,drawn(chunk,q)+.1,q.y))
	lift(chunk,y,n,.05)
	for j in n.y:
		for i in n.x:
			var c=[Vector2i(i,j+1),Vector2i(i+1,j+1),Vector2i(i+1,j),Vector2i(i,j)].map(func(k):return y[k.y*(n.x+1)+k.x])
			# One colour for all slabs: two that are nearly alike fall on different entries of the palette.
			b.quad(c[0],c[1],c[2],c[3],Color("8d8371"))
			var middle=(c[0]+c[2])*.5
			for k in 4:c[k]=middle+(c[k]-middle)*.94+Vector3.UP*.025
			# Now and then one is broken out.
			if L.hash2(i*7+j,seed&1023,77)<.96:b.quad(c[0],c[1],c[2],c[3],Color("b9ac92"))
	b.tag=old

# The ground as it is drawn, two metres from vertex to vertex.
static func drawn(chunk,q:Vector2)->float:
	return chunk.floor_at(q).y if Rect2(chunk.origin,Vector2.ONE*64.).grow(1.9).has_point(q) else L.y(q)

# Raise a net of points where the ground would come through between them.
static func lift(chunk,y:Array,n:Vector2i,over:float):
	for j in n.y:
		for i in n.x:
			var at=[j*(n.x+1)+i,j*(n.x+1)+i+1,(j+1)*(n.x+1)+i,(j+1)*(n.x+1)+i+1]
			var short=0.
			for f in [Vector2(.5,.5),Vector2(.5,0.),Vector2(0.,.5),Vector2(.25,.25),Vector2(.75,.75),Vector2(.25,.75),Vector2(.75,.25)]:
				var c=y[at[0]].lerp(y[at[1]],f.x).lerp(y[at[2]].lerp(y[at[3]],f.x),f.y)
				short=maxf(short,drawn(chunk,Vector2(c.x,c.z))+over-c.y)
			if short>0.:for k in at:y[k].y+=short

# Asphalt or trodden gravel under a yard full of cars or stores.
static func tar(chunk,p:Vector2,yaw:float,size:Vector2,kind:String):
	var b=chunk.flat
	var old=b.tag
	b.tag=Vector2(5.,.1)
	var n=Vector2i((size/3.1).ceil())
	var y=[]
	for j in n.y+1:
		for i in n.x+1:
			var q=p+((Vector2(i,j)/Vector2(n)-Vector2(.5,.5))*size).rotated(yaw)
			y.append(Vector3(q.x,drawn(chunk,q)+.045,q.y))
	lift(chunk,y,n,.03)
	var base=Color({"tar":"55565a","slab":"a89c84"}.get(kind,"8d8371"))
	for j in n.y:
		for i in n.x:
			var k=j*(n.x+1)+i
			# Frost and roots opened it in places.
			var t=L.hash2(roundi(y[k].x),roundi(y[k].z),611)
			b.quad(y[k+n.x+1],y[k+n.x+2],y[k+1],y[k],base)
			if t<.89 or minf(i,j)<1 or i==n.x-1 or j==n.y-1:continue
			var mid=(y[k]+y[k+n.x+2])*.5
			var turn=t*157.
			# Bare earth with a ragged edge, and something growing in the larger ones.
			for ring in (2 if t>.95 else 1):
				var rim=PackedVector3Array()
				for m in 7:
					var v=Vector2.from_angle(turn-m*TAU/7.)*(.55+.75*L.hash2(roundi(y[k].x)+m*7,roundi(y[k].z)-m*3,613+ring))*(1.-.45*ring)
					v.x*=1.25
					var q=Vector2(mid.x,mid.z)+v
					rim.append(Vector3(q.x,maxf(drawn(chunk,q)+.065,mid.y+.03)+.018*ring,q.y))
				for m in 7:b.tri(rim[m],rim[(m+1)%7],Vector3(mid.x,mid.y+.03+.018*ring,mid.z),(Color("6b7a45") if ring==1 else Color("756a55")))
	b.tag=old

static func covered(chunk,p:Vector2,room:float)->bool:
	for f in chunk.footprints:
		var v=(p-f[0]).rotated(-f[1]).abs()
		if v.x<f[2]+room and v.y<f[3]+room:return true
	return false
