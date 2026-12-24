extends "res://world/relics.gd"
# The large places of a city that take a block of their own: the football ground, the fair,
# the zoo, the coach station, the old caravanserai. lay() lists their pieces in the city's
# frame, build() makes one of them; each chunk builds those whose middle it holds, so no
# chunk ever carries a whole stadium. Pieces of one place share the height of its middle.
const Building=preload("res://world/building.gd")
const CONCRETE_:=Color("a39d90")
const STEEL_:=Color("7d8486")
const PLANT:=Color("5d7a3c")
const LAWN_:=Color("5f7f3f")
const CLUBS:=[["b03a34","e7dfcd"],["2f5f94","e7dfcd"],["c9a13b","2b2f36"],["3d7a4c","e7dfcd"],["7a3550","c9a13b"]]
const BEASTS:=["ASLAN","FİL","ZÜRAFA","MAYMUN","AYI","ZEBRA","KURT","KARTAL","DEVE"]

# --- Where the pieces go ------------------------------------------------------------------

static func lay(s:Dictionary,use:String,plot:Rect2,turn:int):
	var g={"s":s,"c":plot.get_center(),"turn":turn,"rng":s.rng,"wide":(plot.size.x if turn%2==0 else plot.size.y)*.5,"deep":(plot.size.y if turn%2==0 else plot.size.x)*.5}
	var first=s.out.size()
	match use:
		"stadium":stadium(g)
		"fair":fair(g)
		"zoo":zoo(g)
		"otogar":coaches(g)
		"han":caravanserai(g)
	furnish_(g,use,first)

# One piece at (x, z) of the place, z towards its front. room: half its size, kept clear.
static func add(g:Dictionary,kind:String,x:float,z:float,way:=0.,room:=Vector2(1,1),more:={}):
	var o={"k":"sight","kind":kind,"p":g.c+Vector2(x,z).rotated(g.turn*PI*.5),"turn":g.turn,"way":way,"seed":g.rng.randi(),"c":g.c,"room":room}
	o.merge(more)
	g.s.out.append(o)

static func plant(g:Dictionary,x:float,z:float,h:float):
	g.s.out.append({"k":"tree","turn":0,"p":g.c+Vector2(x,z).rotated(g.turn*PI*.5),"seed":g.rng.randi(),"h":h})

static func house_(g:Dictionary,kind:String,x:float,z:float,w:float,d:float,turn:=0,use:="civic"):
	g.s.out.append({"k":use,"p":g.c+Vector2(x,z).rotated(g.turn*PI*.5),"turn":g.turn+turn&3,"w":w,"d":d,"seed":g.rng.randi(),"rich":g.s.rich,"style":g.s.style,"avenue":false,"kind":kind})

# What else belongs there: small houses to walk into and what stood about, wherever the large
# pieces leave room. It has dice of its own, so the rest of the city stays as it was.
const MORE:={
	"fair":[["hall","arcade",15.,11.,1],["hall","ghost",14.,10.,1],["hall","diner",12.,9.5,1],["hall","kiosk",4.8,4.2,2],["cups","",11.,11.,1],["boat_swing","",9.,5.,1],["caravan","",6.4,3.,3],["prizes","",2.2,1.6,6],["picnic","",2.6,2.4,8],["bin_","",.9,.9,8]],
	"zoo":[["hall","reptile",15.,11.,1],["hall","vet",11.,9.4,1],["hall","kiosk",4.8,4.2,1],["picnic","",2.6,2.4,5],["bin_","",.9,.9,5],["feed_cart","",2.6,1.8,2],["signpost","",1.2,1.2,3]],
	"stadium":[["hall","clubhouse",16.,11.,1],["hall","kiosk",4.8,4.2,3],["turnstiles","",7.,2.4,3],["caravan","",6.4,3.,2],["bin_","",.9,.9,6],["cases_","",2.4,1.6,4],["picnic","",2.6,2.4,3]],
	"otogar":[["hall","diner",12.,9.5,1],["hall","kiosk",4.8,4.2,2],["shelter_seats","",5.,2.2,3],["cases_","",2.4,1.6,6],["bin_","",.9,.9,4],["signpost","",1.2,1.2,1]],
	"han":[["stall_","",2.8,2.,3],["brazier","",1.2,1.2,2],["wheel_","",1.8,.8,1]]}
# Quarter turns after which a front looks towards the camera, at a place turned by this angle.
static func facing(angle:float)->int:return posmod(roundi(-angle/(PI*.5)),4)

static func furnish_(g:Dictionary,use:String,first:int):
	var rng=RandomNumberGenerator.new()
	rng.seed=hash(Vector2i((g.c*4.).round()))^L.SEED^6767
	var back=-g.turn*PI*.5
	# What stands there already, in the place's own frame: middle and half its size.
	var had=[]
	var most=Vector2(g.wide,g.deep)-Vector2(3.,3.)
	for k in range(first,g.s.out.size()):
		var o=g.s.out[k]
		var at:Vector2=(o.p-g.c).rotated(back)
		var half=Vector2(1.2,1.2)
		if o.has("w"):half=Vector2(o.w,o.d)*.5 if (o.turn-g.turn)%2==0 else Vector2(o.d,o.w)*.5
		elif o.has("room"):
			if o.room==Vector2.ZERO:
				if not o.kind in ["pitch","tarmac"]:continue
				half=Vector2(7.5,7.)
			else:
				var c=absf(cos(o.way))
				var s=absf(sin(o.way))
				half=Vector2(o.room.x*c+o.room.y*s,o.room.x*s+o.room.y*c)
		elif o.k=="open":half=Vector2(7.,7.)
		had.append(Rect2(at-half,half*2.))
	# The way in stays free.
	had.append(Rect2(-5.,g.deep-22.,10.,24.))
	if use=="han":
		most=Vector2(minf(19.,g.wide-1.5),minf(16.,g.deep-1.5))-Vector2(6.4,6.4)
		had.append(Rect2(-2.5,0.,5.,g.deep))
	for q in MORE[use]:
		for i in q[4]:
			for n in 50:
				# A front that nobody sees tells nothing: houses look to the camera.
				var turn=facing(g.s.get("angle",0.)+g.turn*PI*.5) if q[0]=="hall" else rng.randi_range(0,3)
				var half=Vector2(q[2],q[3])*.5
				if turn%2==1:half=Vector2(half.y,half.x)
				if most.x<half.x or most.y<half.y:break
				var at=Vector2(rng.randf_range(half.x-most.x,most.x-half.x),rng.randf_range(half.y-most.y,most.y-half.y))
				# Houses keep a path before the door.
				var r=Rect2(at-half,half*2.).grow(1.3 if q[0]!="hall" else 1.8)
				if q[0]=="hall":r=r.grow(.7)
				if had.any(func(o):return o.intersects(r)):continue
				had.append(Rect2(at-half,half*2.))
				var p=g.c+at.rotated(g.turn*PI*.5)
				if q[0]=="hall":g.s.out.append({"k":"hall","p":p,"turn":g.turn+turn&3,"w":q[2],"d":q[3],"seed":rng.randi(),"rich":g.s.rich,"style":g.s.style,"avenue":false,"kind":q[1]})
				else:g.s.out.append({"k":"sight","kind":q[0],"p":p,"turn":g.turn,"way":turn*PI*.5+rng.randf_range(-.12,.12),"seed":rng.randi(),"c":g.c,"room":Vector2(q[2],q[3])*.5})
				break

# Points around a rectangle with round corners: [point, way out], evenly spaced.
static func around_(half:Vector2,corner:float,n:int)->Array:
	var line=[]
	for q in 4:
		var m=Vector2(half.x-corner,half.y-corner)*[Vector2(1,1),Vector2(-1,1),Vector2(-1,-1),Vector2(1,-1)][q]
		for k in 9:line.append(m+Vector2.from_angle(q*PI*.5+k*PI/16.)*corner)
	line.append(line[0])
	var length=0.
	for k in line.size()-1:length+=line[k].distance_to(line[k+1])
	var out=[]
	var run=0.
	for k in line.size()-1:
		var d=line[k].distance_to(line[k+1])
		while out.size()<n and run+d>=(out.size()+.5)*length/n:
			var p=line[k].lerp(line[k+1],((out.size()+.5)*length/n-run)/d)
			out.append([p,(line[k+1]-line[k]).orthogonal().normalized(),length/n])
		run+=d
	return out

static func stadium(g:Dictionary):
	var rng:RandomNumberGenerator=g.rng
	var club=rng.randi_range(0,CLUBS.size()-1)
	var ring=around_(Vector2(58.,41.),20.,30)
	for k in ring.size():
		var p:Vector2=ring[k][0]
		var out:Vector2=ring[k][1]
		# The four ways in, and one stretch that has come down.
		var gate=absf(p.x)<6. or absf(p.y)<5.
		var state="gate" if gate else ("fallen" if rng.randf()<.09 else "whole")
		add(g,"stand",p.x+out.x*6.,p.y+out.y*6.,out.angle()-PI*.5,Vector2(ring[k][2]*.5+.4,6.5),{"long":ring[k][2]+.35,"club":club,"state":state,"roof":p.y<-30. and not gate})
	for x in range(-3,4):
		for z in range(-2,3):add(g,"pitch",x*15.,z*14.,0.,Vector2.ZERO,{"at":Vector2(x*15.,z*14.)})
	for s in [-1.,1.]:add(g,"goal",s*52.,0.,0. if s>0. else PI)
	for x in [-1.,1.]:
		for z in [-1.,1.]:add(g,"floodlight",x*70.,z*54.,atan2(-z,-x),Vector2(1.6,1.6),{"down":rng.randf()<.25})
	add(g,"scores",-49.,0.,-PI*.5,Vector2.ZERO)
	# It ended as a camp for those who had nowhere to go.
	for k in 9:add(g,"tent",rng.randf_range(-40.,40.),rng.randf_range(-24.,24.),rng.randf()*TAU,Vector2(2.2,2.2))
	for k in 7:plant(g,rng.randf_range(-50.,50.),rng.randf_range(-32.,32.),rng.randf_range(2.5,5.5))
	for k in 6:add(g,"queue",-28.+k*11.,62.,PI*.5,Vector2(1.2,2.6))
	add(g,"arch",0.,68.,0.,Vector2(6.,1.),{"word":"STADYUM"})

static func fair(g:Dictionary):
	var rng:RandomNumberGenerator=g.rng
	add(g,"arch",0.,g.deep-4.,0.,Vector2(6.,1.),{"word":"LUNAPARK"})
	add(g,"wheel",-34.,-34.,.2,Vector2(9.,4.),{"stuck":rng.randf()*TAU})
	add(g,"carousel",30.,26.,rng.randf()*TAU,Vector2(8.5,8.5))
	add(g,"bumpers",32.,-16.,0.,Vector2(12.,9.))
	add(g,"swing",-32.,18.,.3,Vector2(7.,3.),{"lean":rng.randf_range(-.7,.7)})
	add(g,"tower",2.,-14.,0.,Vector2(3.4,3.4))
	# The big dipper runs round the back; part of it is on the ground.
	var ring=around_(Vector2(62.,22.),20.,34)
	var broken=rng.randi_range(4,28)
	for k in ring.size():
		var a=k*TAU/ring.size()
		var b=(k+1)*TAU/ring.size()
		var high=func(t:float)->float:return 5.+2.6*sin(t*3.+1.)+1.6*sin(t*2.)
		var out:Vector2=ring[k][1]
		add(g,"dipper",ring[k][0].x,ring[k][0].y-g.deep+27.,out.angle()+PI*.5,Vector2(1.,1.),{"long":ring[k][2]+.3,"h0":high.call(a),"h1":high.call(b),"down":absi(k-broken)<2,"cars":k==(broken+9)%34})
	for k in 7:
		add(g,"booth",-9. if k%2 else 9.,g.deep-16.-k*8.,PI*.5 if k%2 else -PI*.5,Vector2(2.4,2.),{"what":k})
	for k in 14:plant(g,rng.randf_range(-g.wide+4.,g.wide-4.),rng.randf_range(-20.,g.deep-4.),rng.randf_range(4.,8.))
	add(g,"rail",0.,0.,0.,Vector2.ZERO,{"half":Vector2(g.wide-1.5,g.deep-1.5)})

static func zoo(g:Dictionary):
	var rng:RandomNumberGenerator=g.rng
	add(g,"arch",0.,g.deep-4.,0.,Vector2(6.,1.),{"word":"HAYVANAT BAHÇESİ"})
	var names=BEASTS.duplicate()
	for k in range(names.size()-1,0,-1):
		var j=rng.randi_range(0,k)
		var t=names[k]
		names[k]=names[j]
		names[j]=t
	var n=0
	var nx=maxi(2,floori(g.wide*2./46.))
	var nz=maxi(2,floori((g.deep*2.-16.)/42.))
	for x in nx:
		for z in nz:
			var at=Vector2((x+.5-nx*.5)*(g.wide*2.-6.)/nx,-g.deep+3.+(z+.5)*(g.deep*2.-16.)/nz)
			var half=Vector2((g.wide*2.-6.)/nx*.5-4.,(g.deep*2.-16.)/nz*.5-4.)
			if n==nx/2:
				# The café in the middle of the far side.
				house_(g,"library",at.x,at.y,16.25,12.)
				n+=1
				continue
			var word=names[n%names.size()]
			add(g,"cage" if word in ["MAYMUN","KARTAL"] else "pen",at.x,at.y,0.,half,{"word":word,"half":half,"open":rng.randf()<.6})
			for k in 2:plant(g,at.x+rng.randf_range(-half.x,half.x)*.7,at.y+rng.randf_range(-half.y,half.y)*.7,rng.randf_range(4.,8.))
			n+=1
	add(g,"booth",-9.,g.deep-7.,0.,Vector2(2.4,2.),{"what":0})
	for k in 4:add(g,"map",rng.randf_range(-g.wide+9.,g.wide-9.),g.deep-10.,0.)

static func coaches(g:Dictionary):
	var rng:RandomNumberGenerator=g.rng
	# Hall, platforms and yard close to the street; the coaches out of use stand behind.
	var z:float=g.deep-40.
	house_(g,"otogar",0.,g.deep-20.,29.25,13.)
	for x in range(-4,5):
		for k in 4:add(g,"tarmac",x*14.,z-6.-k*14.,0.,Vector2.ZERO)
	for k in 9:
		var x=-36.+k*9.
		add(g,"bay",x,z+2.,0.,Vector2(4.5,1.),{"number":k+1})
		if rng.randf()<.62:add(g,"coach",x+rng.randf_range(-.3,.3),z-9.+rng.randf_range(-1.5,1.),PI*.5+rng.randf_range(-.06,.06),Vector2(6.,1.5),{"club":rng.randi_range(0,4)})
	for k in 8:
		if rng.randf()<.7:add(g,"coach",-49.+k*14.,z-40.+rng.randf_range(-3.,3.),PI*.5+rng.randf_range(-.35,.35),Vector2(6.,1.5),{"club":rng.randi_range(0,4)})
	add(g,"arch",minf(g.wide-9.,40.),g.deep-6.,0.,Vector2(6.,1.),{"word":"OTOGAR"})
	for k in 3:add(g,"queue",-30.+k*5.,g.deep-8.,0.,Vector2(1.4,.5))
	for x in [-34.,-21.,21.]:g.s.out.append({"k":"open","kind":"parking","p":g.c+Vector2(x,g.deep-17.).rotated(g.turn*PI*.5),"turn":g.turn,"seed":rng.randi(),"rich":g.s.rich})
	for k in 26:plant(g,rng.randf_range(-g.wide+4.,g.wide-4.),rng.randf_range(-g.deep+4.,z-52.),rng.randf_range(4.,8.))

# A han: four wings of arches around a court with a well, a gate to the street.
static func caravanserai(g:Dictionary):
	var half=Vector2(minf(19.,g.wide-1.5),minf(16.,g.deep-1.5))
	var broken=g.rng.randi_range(0,40)
	for turn in 4:
		var run=(half.x if turn%2==0 else half.y)*2.
		var off=half.y if turn%2==0 else half.x
		var n=roundi(run/4.)
		for k in n:
			var x=(k+.5)*run/n-run*.5
			var at=Vector2(x,off-2.6).rotated(turn*PI*.5)
			if turn%2==1 and absf(x)>half.y-5.2:continue
			add(g,"arcade",at.x,at.y,turn*PI*.5,Vector2(run/n*.5,2.8),{"long":run/n+.02,"gate":turn==0 and k==n/2,"low":absi((turn*10+k)-broken)<2})
	for x in range(-2,3):
		for z in range(-1,2):add(g,"court",x*half.x*.27,z*half.y*.42,0.,Vector2.ZERO,{"size":Vector2(half.x*.27,half.y*.42)})
	add(g,"well",0.,0.,0.,Vector2(1.6,1.6))
	plant(g,half.x*.42,-half.y*.2,9.)
	for k in 4:add(g,"jars",g.rng.randf_range(-half.x+7.,half.x-7.),g.rng.randf_range(-half.y+7.,half.y-7.),g.rng.randf()*TAU,Vector2(.9,.9))

# --- Building one piece -------------------------------------------------------------------

static func build_piece(chunk,town:Dictionary,o:Dictionary,p:Vector2):
	var rng=RandomNumberGenerator.new()
	rng.seed=o.seed
	var base=L.y(town.p+o.c.rotated(town.angle))
	var here=L.y(p)
	# Beside a road from outside, or where the ground falls away, this piece is missing.
	if absf(L.road_at(p)[0])<6.4 or absf(here-base)>3.2:return
	var v=new(chunk,p,town.angle+o.turn*PI*.5+o.way,base if o.kind in ["stand","wheel"] else here)
	v.b.tag=Vector2(5.,.35+.4*Decay.condition_at(p))
	match o.kind:
		"stand":v.stand(o,rng)
		"pitch":v.pitch(o,rng)
		"goal":v.goal()
		"floodlight":v.floodlight(o)
		"scores":v.scores(rng)
		"arch":v.arch(o.word)
		"tent":v.refuge(rng)
		"queue":v.crush(rng)
		"wheel":v.wheel(o,rng)
		"carousel":v.carousel(rng)
		"bumpers":v.bumpers(rng)
		"swing":v.swing(o)
		"tower":v.drop_tower(rng)
		"dipper":v.dipper(o)
		"booth":v.booth(o.what,rng)
		"rail":v.fence_round(o.half,rng)
		"pen","cage":v.pen(o,rng)
		"map":v.map_board()
		"tarmac":v.tarmac(rng)
		"bay":v.bay(o.number,rng)
		"coach":v.long_coach(o,rng)
		"arcade":v.arcade(o,rng)
		"court":v.court(o.size,rng)
		"well":v.well()
		"jars":v.jars(rng)
		_:v.call(o.kind,rng)
	v.finish()
	var kind={"tent":"tent","booth":"booth","coach":"long_coach","caravan":"tent","cases_":"luggage","prizes":"booth","stall_":"han","arcade":"han" if rng.randf()<.3 and not o.get("gate",false) and not o.get("low",false) else ""}.get(o.kind,"")
	if kind!="":chunk.places.append([kind,p,flank(p,town.angle+o.turn*PI*.5+o.way,Vector2(maxf(o.room.x,1.2),maxf(o.room.y,1.2)) if kind!="han" else Vector2(1.8,1.8))])

# Ground in local coordinates, above the base of this piece.
func ground_at(x:float,z:float)->float:
	return L.y(p+Vector2(x,z).rotated(yaw))-base

# A flat patch that follows the ground.
func patch(x0:float,z0:float,x1:float,z1:float,col:Color,lift:=.05):
	var q=[Vector2(x0,z1),Vector2(x1,z1),Vector2(x1,z0),Vector2(x0,z0)].map(func(c):return Vector3(c.x,ground_at(c.x,c.y)+lift,c.y))
	b.quad(q[0],q[1],q[2],q[3],col)

func weed(x:float,y:float,z:float,rng:RandomNumberGenerator,size:=1.):
	box(x,y+.14*size,z,.34*size,.42*size,.34*size,PLANT*rng.randf_range(.75,1.12),Basis(Vector3.UP,rng.randf()*3.))

# --- What stood about -----------------------------------------------------------------

# Cups on a plate that used to turn.
func cups(rng:RandomNumberGenerator):
	b.rod(Vector3(0,-.3,0),Vector3(0,.34,0),5.3,Color("8a7f92"),16)
	b.rod(Vector3(0,.34,0),Vector3(0,.37,0),4.9,Color("b9a9a0"),16)
	b.rod(Vector3(0,.3,0),Vector3(0,2.6,0),.4,IVORY_,8,.22)
	b.rod(Vector3(0,2.6,0),Vector3(0,3.1,0),.62,Color("c98f2e"),8,.1)
	hit(0,0,.7,2.6)
	for k in 6:
		var a=Vector2.from_angle(k*TAU/6.+.2)*3.4
		var c=[Color("b8483c"),Color("3f79a0"),Color("d3a13e"),Color("4f8a5b")][k%4]
		var from=b.verts.size()
		b.rod(Vector3(0,.0,0),Vector3(0,.12,0),1.15,c*.7,10)
		b.rod(Vector3(0,.12,0),Vector3(0,.95,0),.72,c,10,1.05)
		b.rod(Vector3(0,.96,0),Vector3(0,.97,0),.9,INK*1.3,10)
		b.rod(Vector3(0,.5,0),Vector3(0,1.02,0),.07,STEEL_,6)
		b.rod(Vector3(0,1.02,0),Vector3(0,1.07,0),.3,IVORY_,8)
		box(1.12,.6,0,.3,.5,.12,c)
		# One has come off its plate.
		b.place(from,Vector3.ZERO,Basis(Vector3.UP,rng.randf()*TAU)*Basis(Vector3.RIGHT,.0 if rng.randf()<.85 else .5),Vector3(a.x,.37,a.y))
		hit(a.x,a.y,1.05,1.4)
	for x in [-2.6,2.6]:for z in [-2.6,2.6]:hit(x*.8,z*.8,.4,.6)

# The ship that swung over the heads, hanging where it stopped.
func boat_swing(rng:RandomNumberGenerator):
	for x in [-1.,1.]:for z in [-1.,1.]:
		b.rod(Vector3(x*3.4,0,z*1.9),Vector3(0,7.2,z*1.5),.14,Color("3f79a0"),6)
		hit(x*3.4,z*1.9,.3,5.)
	b.rod(Vector3(0,7.2,-1.7),Vector3(0,7.2,1.7),.16,STEEL_,7)
	var from=b.verts.size()
	for z in [-.9,.9]:for x in [-1.,1.]:b.rod(Vector3(0,0,z),Vector3(x*2.,-5.1,z*.8),.06,STEEL_,5)
	box(0,-5.7,0,5.2,.9,1.8,Color("7a4a2f"))
	for e in [-1.,1.]:
		box(e*3.1,-5.2,0,1.5,.9,1.5,Color("8a5636"),Basis(Vector3.BACK,e*.5))
		b.rod(Vector3(e*3.6,-4.9,0),Vector3(e*4.3,-3.7,0),.14,Color("d3a13e"),6,.05)
	for k in 6:box(-2.1+k*.84,-5.15,0,.16,.4,1.6,Color("b8483c"))
	b.place(from,Vector3.ZERO,Basis(Vector3.BACK,rng.randf_range(-.2,.2)),Vector3(0,7.2,0))
	for x in [-2.4,0.,2.4]:hit(x,0,1.,2.4)

# Where the people of the fair lived.
func caravan(rng:RandomNumberGenerator):
	var c=[Color("d9d5c6"),Color("9fb3b0"),Color("d0b98a")][rng.randi_range(0,2)]
	box(0,1.45,0,5.2,1.9,2.2,c)
	box(0,2.45,0,4.9,.16,2.,c*1.05)
	box(0,1.1,1.11,5.22,.24,.03,Color("b8483c"))
	box(-1.4,1.7,1.12,1.1,.7,.03,Color("3c4a50"))
	box(1.7,1.7,1.12,.8,.7,.03,Color("3c4a50"))
	box(.4,1.35,1.12,.72,1.6,.04,c*.72)
	box(.4,.35,1.45,.8,.14,.4,STEEL_)
	for z in [-1.,1.]:b.rod(Vector3(-.3,.36,z*.95-.1),Vector3(-.3,.36,z*.95+.1),.36,INK,9)
	b.rod(Vector3(2.6,.6,0),Vector3(3.7,.45,0),.06,STEEL_,5)
	b.rod(Vector3(3.6,0,0),Vector3(3.6,.5,0),.06,STEEL_,5)
	# An awning, a chair, washing never taken in.
	if rng.randf()<.7:
		box(-1.2,2.25,1.9,2.4,.05,1.6,Color("4f8a5b"),Basis(Vector3.RIGHT,.16))
		for x in [-2.3,-.1]:b.rod(Vector3(x,0,2.6),Vector3(x,2.1,2.6),.03,STEEL_,4)
		box(-1.6,.42,1.9,.5,.06,.5,Color("b8483c"))
		box(-1.6,.7,1.68,.5,.5,.05,Color("b8483c"))
	for x in [-1.9,0.,1.9]:hit(x,0,1.15,2.3)

func picnic(rng:RandomNumberGenerator):
	var from=b.verts.size()
	box(0,.74,0,1.9,.07,.8,WOOD)
	for z in [-.72,.72]:box(0,.44,z,1.9,.06,.3,WOOD*.92)
	for x in [-.7,.7]:for z in [-1.,1.]:b.rod(Vector3(x,.74,z*.2),Vector3(x,0,z*.7),.05,WOOD*.8,4)
	if rng.randf()<.6:
		b.rod(Vector3(.3,.78,.1),Vector3(.3,.9,.1),.05,Color("b8483c"),6)
		box(-.4,.79,-.1,.34,.03,.24,IVORY_)
	b.place(from,Vector3.ZERO,Basis(Vector3.RIGHT,0. if rng.randf()<.8 else 1.4),Vector3.ZERO)
	loose(from,"seat",0,0,[[-.6,0,.55],[.6,0,.55]],.9)

func bin_(rng:RandomNumberGenerator):
	var from=b.verts.size()
	b.rod(Vector3.ZERO,Vector3(0,.85,0),.26,Color("4f6a5c"),8,.3)
	for k in 4:box(rng.randf_range(-.14,.14),.88,rng.randf_range(-.14,.14),.18,.12,.16,[IVORY_,Color("b8483c"),Color("6f7f86")][k%3])
	loose(from,"post",0,0,[[0.,0.,.28]],.9)
	for k in 3:box(rng.randf_range(-.7,.7),.03,rng.randf_range(.3,.8),.2,.05,.16,[IVORY_,Color("d3a13e")][k%2],Basis(Vector3.UP,rng.randf()*3.))

# Won once, never collected.
func prizes(rng:RandomNumberGenerator):
	for x in [-1.,1.]:for z in [-.6,.6]:b.rod(Vector3(x,0,z),Vector3(x,2.2,z),.05,WOOD,4)
	box(0,2.25,0,2.3,.1,1.5,Color("b8483c"),Basis(Vector3.RIGHT,.08))
	box(0,.8,.5,2.1,.08,.4,WOOD)
	for j in 2:for k in 4:if rng.randf()<.65:
		var at=Vector3(-.75+k*.5,1.05+j*.6,-.5)
		var c=[Color("a87f4c"),Color("b98aa0"),Color("7f95a0"),Color("d9d5c6")][rng.randi_range(0,3)]
		b.box(at,Vector3(.24,.3,.2),c)
		b.box(at+Vector3(0,.24,.02),Vector3(.2,.18,.18),c*1.08)
		for x in [-.09,.09]:b.box(at+Vector3(x,.35,0),Vector3(.07,.08,.05),c*.9)
	hit(-.6,0,.6,2.2)
	hit(.6,0,.6,2.2)

func feed_cart(rng:RandomNumberGenerator):
	var from=b.verts.size()
	box(0,.72,0,1.9,.5,1.1,Color("5a7a4f"))
	box(0,.98,0,1.76,.04,.96,Color("b09a6a"))
	for x in [-.6,.6]:for z in [-.62,.62]:b.rod(Vector3(x,.28,z-.05),Vector3(x,.28,z+.05),.28,INK,8)
	b.rod(Vector3(.9,.6,0),Vector3(1.7,.9,0),.04,STEEL_,4)
	for k in 3:box(-.5+k*.45,1.1,rng.randf_range(-.2,.2),.4,.26,.5,Color("b09a6a")*rng.randf_range(.8,1.),Basis(Vector3.UP,rng.randf()))
	loose(from,"seat",0,0,[[-.5,0,.6],[.5,0,.6]],1.1)

func signpost(rng:RandomNumberGenerator):
	var from=b.verts.size()
	b.rod(Vector3.ZERO,Vector3(0,2.7,0),.07,WOOD,6)
	for k in 4:
		var turn=Basis(Vector3.UP,rng.randf_range(-.9,.9))
		b.box(Vector3(0,2.5-k*.34,0)+turn*Vector3(.42*(1. if k%2 else -1.),0,.05),Vector3(1.,.26,.05),[Color("5a7a4f"),Color("a9803a")][k%2],turn)
	loose(from,"post",0,0,[[0.,0.,.15]],2.6)

# Three gates that counted those who came in.
func turnstiles(rng:RandomNumberGenerator):
	for k in 4:
		var x=-2.7+k*1.8
		box(x,.55,0,.34,1.1,1.6,STEEL_)
		box(x,1.12,0,.4,.06,1.7,Color("2f5f94"))
		hit(x,-.4,.3,1.2)
		hit(x,.4,.3,1.2)
		if k<3:for a in 3:b.rod(Vector3(x+.2,.95,0),Vector3(x+.2,.95,0)+Vector3(.75,sin(a*TAU/3.+rng.randf())*.4,cos(a*TAU/3.)*.4),.028,STEEL_*1.2,4)
	for x in [-3.2,3.2]:b.rod(Vector3(x,0,0),Vector3(x,2.9,0),.07,STEEL_,5)
	box(0,2.9,0,6.8,.5,.16,Color("2f5f94"))
	Sign.text(b,0,2.9,.09,"GİRİŞ",.07,IVORY_)

func cases_(rng:RandomNumberGenerator):
	var from=b.verts.size()
	for k in 5:
		var q=Vector3(rng.randf_range(-.8,.8),0,rng.randf_range(-.5,.5))
		var s=Vector3(rng.randf_range(.5,.8),rng.randf_range(.3,.6),rng.randf_range(.24,.4))
		var c=[Color("6b4a34"),Color("35445a"),Color("7a3b34"),Color("4c5a48"),Color("8a6a3f")][k]
		var turn=Basis(Vector3.UP,rng.randf()*3.)
		b.box(q+Vector3(0,s.y*.5+.02,0),s,c,turn)
		b.box(q+Vector3(0,s.y+.05,0),Vector3(.2,.05,.05),INK,turn)
	# One burst open.
	box(.2,.05,.75,.7,.04,.5,Color("9fb3b0"),Basis(Vector3.UP,.4))
	box(-.3,.07,.8,.4,.05,.3,Color("b98aa0"),Basis(Vector3.UP,-.5))
	loose(from,"seat",0,0,[[-.5,0,.5],[.5,0,.5]],.8)

func shelter_seats(rng:RandomNumberGenerator):
	for x in [-2.2,0.,2.2]:
		b.rod(Vector3(x,0,-.8),Vector3(x,2.5,-.8),.06,STEEL_,5)
		hit(x,-.8,.25,2.5)
	box(0,2.55,0,5.,.1,2.1,Color("6f7a78"),Basis(Vector3.RIGHT,.08))
	for k in 6:if rng.randf()<.85:
		box(-2.+k*.8,.45,-.35,.6,.06,.5,Color("2f5f94"))
		box(-2.+k*.8,.75,-.6,.6,.5,.06,Color("2f5f94"),Basis(Vector3.RIGHT,-.12))
	box(0,.38,-.4,4.8,.06,.08,STEEL_)
	for x in 3:if rng.randf()<.6:box(-1.6+x*1.6,1.6,-.8,1.5,1.2,.03,Color("8fa7ab"))

# Under an awning in the court: cloth, copper, sacks of spice long blown away.
func stall_(rng:RandomNumberGenerator):
	for x in [-1.2,1.2]:for z in [-.8,.8]:b.rod(Vector3(x,0,z),Vector3(x,2. if z>0. else 2.4,z),.05,WOOD*.8,4)
	box(0,2.2,0,2.7,.05,1.9,Color("9a5a3f"),Basis(Vector3.RIGHT,.24))
	box(0,.6,-.1,2.3,.08,1.1,WOOD)
	for k in 5:
		var x=-.9+k*.45
		if rng.randf()<.5:b.rod(Vector3(x,.64,0),Vector3(x,.84,0),.14,Color("a5633f"),8,.17)
		else:box(x,.72,-.1,.34,.16,.5,[Color("7a3b34"),Color("35557a"),Color("8a6a3f")][k%3])
	for x in [-.7,.7]:hit(x,-.1,.62,1.)

func brazier(rng:RandomNumberGenerator):
	for k in 3:
		var a=Vector2.from_angle(k*TAU/3.)*.34
		b.rod(Vector3(a.x,0,a.y),Vector3(a.x*.6,.6,a.y*.6),.03,INK,4)
	b.rod(Vector3(0,.55,0),Vector3(0,.76,0),.26,INK*1.3,9,.42)
	b.rod(Vector3(0,.74,0),Vector3(0,.77,0),.36,Color("4a4038"),9)
	for k in 3:box(rng.randf_range(-.16,.16),.8,rng.randf_range(-.16,.16),.3,.06,.07,Color("3a2c22"),Basis(Vector3.UP,rng.randf()*3.))
	hit(0,0,.42,.9)

# A cartwheel against the wall of the well.
func wheel_(_rng:RandomNumberGenerator):
	var tilt=Basis(Vector3.RIGHT,-.24)
	for k in 12:
		var a=Vector2.from_angle(k*TAU/12.)*.8
		var c=Vector2.from_angle((k+1)*TAU/12.)*.8
		b.rod(tilt*Vector3(a.x,a.y,0)+Vector3(0,.82,0),tilt*Vector3(c.x,c.y,0)+Vector3(0,.82,0),.05,WOOD*.8,4)
		if k%2==0:b.rod(Vector3(0,.82,0),tilt*Vector3(a.x,a.y,0)+Vector3(0,.82,0),.035,WOOD,4)
	hit(0,0,.5,1.4)

func stand(o:Dictionary,rng:RandomNumberGenerator):
	var w:float=o.long
	var club=[Color(CLUBS[o.club][0]),Color(CLUBS[o.club][1])]
	if o.state=="gate":
		# A way through under the upper rows, its shutter torn down.
		for s in [-1.,1.]:
			box(s*(w*.5-1.1),2.6,0,2.2,5.2,12.,CONCRETE_)
			for z in [-4.,0.,4.]:hit(s*(w*.5-1.1),z,2.1,6.)
		box(0,5.6,0,w,.9,12.,CONCRETE_*.95)
		box(0,6.6,-5.2,w,1.2,.24,club[0]*.8)
		return
	if o.state=="fallen":
		for k in 9:box(rng.randf_range(-w*.4,w*.4),rng.randf_range(.3,1.),rng.randf_range(-4.,4.),rng.randf_range(1.2,3.4),rng.randf_range(.4,1.2),rng.randf_range(1.,2.6),CONCRETE_*rng.randf_range(.75,1.),Basis(Vector3(rng.randf(),1.,rng.randf()).normalized(),rng.randf_range(-.6,.6)))
		for k in 6:b.rod(Vector3(rng.randf_range(-w*.4,w*.4),.8,rng.randf_range(-3.,3.)),Vector3(rng.randf_range(-w*.4,w*.4),2.2,rng.randf_range(-3.,3.)),.03,RUST_)
		for k in 5:weed(rng.randf_range(-w*.4,w*.4),.7,rng.randf_range(-3.5,3.5),rng,1.7)
		for x in [-3.,0.,3.]:
			for z in [-2.5,2.5]:hit(x,z,1.9,1.5)
		return
	# Local -Z looks at the pitch. Rows of seats, each higher than the one before.
	for r in 8:
		var y=1.1+r*.72
		var z=-5.6+r*1.35
		box(0,y*.5-1.,z,w,y+2.,1.36,CONCRETE_*(.9+.05*(r%2)))
		var x=-w*.5+.4
		while x<w*.5-.9:
			var n=rng.randf_range(1.2,3.6)
			n=minf(n,w*.5-.35-x)
			if rng.randf()<.82:
				box(x+n*.5,y+.2,z+.1,n,.07,.42,club[0 if r%4<3 else 1])
				box(x+n*.5,y+.42,z+.34,n,.42,.06,club[0 if r%4<3 else 1]*.88)
			x+=n+.12
	for k in 4:weed(rng.randf_range(-w*.45,w*.45),1.3+rng.randi_range(0,6)*.72,rng.randf_range(-5.,4.),rng,1.2)
	# The back wall with its pillars, and a parapet.
	box(0,3.4,5.7,w,8.8,.4,CONCRETE_*.92)
	for x in [-w*.5+.4,0.,w*.5-.4]:box(x,3.4,6.05,.5,9.,.5,CONCRETE_*1.06)
	box(0,7.2,5.93,w,.9,.1,club[0])
	if o.roof:
		for x in [-w*.5+.4,w*.5-.4]:
			b.rod(Vector3(x,7.6,5.5),Vector3(x,11.,4.8),.16,STEEL_)
			b.rod(Vector3(x,11.,4.8),Vector3(x,10.4,-4.),.12,STEEL_)
		for k in 5:if rng.randf()<.8:box(0,10.95-k*.12,3.9-k*1.8,w,.08,1.76,Color("8d9492")*rng.randf_range(.85,1.05))
	var many=ceili(w/3.6)
	for i in many:
		for z in [-4.6,-1.2,2.2,5.]:hit(-w*.5+(i+.5)*w/many,z,1.9,8.)

const RUST_:=Color("7d4527")

func pitch(o:Dictionary,rng:RandomNumberGenerator):
	# Lines on the grass, as far as they can still be made out.
	var at:Vector2=o.at
	var r=Rect2(at-Vector2(7.5,7.),Vector2(15.,14.))
	var white=Color("cfd0c0")
	var line=func(a:Vector2,c:Vector2):
		var n=ceili(a.distance_to(c)/2.5)
		for k in n:
			var u=a.lerp(c,(k+.5)/n)
			if not r.has_point(u) or rng.randf()<.2:continue
			var h=(c-a).normalized()*1.12
			var e=h.abs()+Vector2(.07,.07)
			patch(u.x-at.x-e.x,u.y-at.y-e.y,u.x-at.x+e.x,u.y-at.y+e.y,white)
	for s in [-1.,1.]:
		line.call(Vector2(-52,s*33.8),Vector2(52,s*33.8))
		line.call(Vector2(s*52.,-34),Vector2(s*52.,34))
		line.call(Vector2(s*35.5,-20),Vector2(s*35.5,20))
		for z in [-20.,20.]:line.call(Vector2(s*52.,z),Vector2(s*35.5,z))
	line.call(Vector2(0,-34),Vector2(0,34))
	for k in 24:
		var a=Vector2.from_angle(k*TAU/24.)*9.15
		if r.has_point(a) and rng.randf()<.8:patch(a.x-at.x-.5,a.y-at.y-.1,a.x-at.x+.5,a.y-at.y+.1,white)
	for k in 7:weed(rng.randf_range(-7.,7.),ground_at(0,0),rng.randf_range(-7.,7.),rng,rng.randf_range(1.,2.))

func goal():
	var from=b.verts.size()
	for z in [-3.66,3.66]:
		b.rod(Vector3(0,0,z),Vector3(0,2.44,z),.07,IVORY_,6)
		b.rod(Vector3(0,2.44,z),Vector3(1.8,0,z),.04,STEEL_,5)
	b.rod(Vector3(0,2.44,-3.66),Vector3(0,2.44,3.66),.07,IVORY_,6)
	# What is left of the net.
	for k in 6:b.rod(Vector3(0,2.4,-3.+k*1.1),Vector3(1.7,.1,-3.+k*1.1),.012,IVORY_*.8,3)
	loose(from,"post",0,0,[[0.,-3.66,.15],[0.,3.66,.15]],2.4)

const IVORY_:=Color("d9d5c6")

func floodlight(o:Dictionary):
	if o.down:
		# Snapped a man's height above the ground.
		b.rod(Vector3.ZERO,Vector3(0,1.7,0),.42,STEEL_,8)
		b.rod(Vector3(1.,.5,0),Vector3(17.,.7,2.),.36,STEEL_*.9,8,.2)
		box(18.4,.8,2.2,2.6,.8,4.2,INK*1.4)
		for k in 7:hit(2.+k*2.6,.3+k*.26,.6,1.)
		hit(18.4,2.2,1.9,1.4)
	else:
		b.rod(Vector3.ZERO,Vector3(0,21.,0),.42,STEEL_,8,.2)
		for k in 9:box(.5,2.+k*2.1,0,.5,.05,.4,STEEL_*.8)
		box(.3,22.,0,.4,3.2,5.,INK*1.3)
		for y in 3:
			for z in 4:box(.53,21.+y,-1.8+z*1.2,.05,.62,.8,Color("c9cbb8") if (y*4+z)%5 else INK)
	hit(0,0,.6,20.)

func scores(rng:RandomNumberGenerator):
	for x in [-3.6,3.6]:b.rod(Vector3(x,0,0),Vector3(x,5.4,0),.14,STEEL_)
	box(0,5.4,0,9.,3.2,.4,INK*1.2)
	Sign.text(b,0,6.2,.23,"EV        KONUK",.11,IVORY_)
	Sign.text(b,-2.2,4.9,.23,str(rng.randi_range(0,4)),.3,Color("e0a13c"))
	Sign.text(b,2.2,4.9,.23,str(rng.randi_range(0,3)),.3,Color("e0a13c"))
	hit(-3.6,0,.3,5.)
	hit(3.6,0,.3,5.)

# The gate of a place: two pillars and its name across them.
func arch(word:String):
	var scale=minf(.2,9.4/(word.length()*4+2))
	for s in [-1.,1.]:
		box(s*5.6,2.6,0,1.1,5.2,1.1,CONCRETE_*1.04)
		box(s*5.6,5.35,0,1.4,.3,1.4,CONCRETE_*.9)
		hit(s*5.6,0,.8,5.)
	box(0,5.,0,10.4,1.5,.3,Color("7a3a2c"))
	Sign.text(b,0,5.,.18,word,scale,IVORY_)
	# One leaf of the gate still hangs, the other lies in the way.
	for k in 7:box(-4.7+k*.42,1.1,.4+k*.3,.06,2.1,.06,INK)
	box(-3.4,2.1,1.3,2.9,.07,.07,INK,Basis(Vector3.UP,-.62))
	for k in 6:box(2.6+k*.4,.1,-1.6,.06,.06,2.1,RUST_)
	for k in 5:box(-5.6+k*.28,3.+k*.45,.6,.4,.7,.12,PLANT*(.8+.06*k))

func refuge(rng:RandomNumberGenerator):
	var canvas=[Color("b9b7a4"),Color("6f7d5c"),Color("c4c0ae"),Color("5f7f94")][rng.randi_range(0,3)]
	var fallen=rng.randf()<.35
	var h=.7 if fallen else 1.9
	for s in [-1.,1.]:
		b.quad(Vector3(-2.,.03,s*1.7),Vector3(2.,.03,s*1.7),Vector3(2.,h,0),Vector3(-2.,h,0),canvas*(1. if s>0. else .8))
	b.quad(Vector3(-1.95,.03,-1.6),Vector3(-1.95,.03,1.6),Vector3(-1.95,h,0),Vector3(-1.95,h,0),INK)
	for k in 3:box(rng.randf_range(2.4,3.4),.16,rng.randf_range(-1.6,1.6),.6,.32,.4,[WOOD,Color("6f7f8a"),Color("8b5a44")][k],Basis(Vector3.UP,rng.randf()*3.))
	hit(-1.,0,1.3,1.6)
	hit(1.,0,1.3,1.6)

# Barriers that once kept people in line.
func crush(rng:RandomNumberGenerator):
	var from=b.verts.size()
	var lean=rng.randf_range(-.12,.12) if rng.randf()<.7 else 1.4
	for y in [.15,1.05]:box(0,y,0,2.4,.06,.06,STEEL_)
	for k in 9:box(-1.2+k*.3,.6,0,.035,.9,.035,STEEL_)
	b.place(from,Vector3.ZERO,Basis(Vector3.RIGHT,lean),Vector3(0,.04,0))
	loose(from,"railing",0,0,[[-.7,0.,.3],[.7,0.,.3]],1.1)

func wheel(o:Dictionary,rng:RandomNumberGenerator):
	var hub=13.6
	var r=12.
	var paint=[Color("b8483c"),Color("3f79a0"),Color("d3a13e"),Color("4f8a5b"),Color("d8d2c0")]
	for s in [-1.,1.]:
		for x in [-5.6,5.6]:b.rod(Vector3(x,0,s*2.6),Vector3(0,hub,s*1.2),.22,IVORY_*.9,7)
		box(0,.4,s*2.6,13.,.8,1.,CONCRETE_)
		for x in [-5.6,0.,5.6]:hit(x,s*2.6,.9,3.)
	b.rod(Vector3(0,hub,-1.5),Vector3(0,hub,1.5),.5,RUST_,10)
	var n=18
	for k in n:
		var a=o.stuck+k*TAU/n
		var c=o.stuck+(k+1)*TAU/n
		var u=Vector3(cos(a),sin(a),0)
		var v=Vector3(cos(c),sin(c),0)
		for s in [-.8,.8]:
			b.rod(Vector3(0,hub,s)+u*r,Vector3(0,hub,s)+v*r,.08,STEEL_,4)
			b.rod(Vector3(0,hub,s),Vector3(0,hub,s)+u*r,.05,STEEL_,4)
		var seat=Vector3(0,hub,0)+u*r
		# A few cabins have dropped off and lie below.
		if rng.randf()<.14:
			box(rng.randf_range(-8.,8.),.5,rng.randf_range(-5.,-3.6),1.5,1.1,1.3,paint[k%5]*.8,Basis(Vector3(1,.4,.3).normalized(),rng.randf()*2.))
			continue
		b.rod(seat+Vector3(0,0,-.8),seat+Vector3(0,0,.8),.05,INK,4)
		b.box(seat+Vector3(0,-1.5,0),Vector3(1.5,.8,1.3),paint[k%5])
		b.box(seat+Vector3(0,-.4,0),Vector3(1.7,.12,1.5),paint[k%5]*.75)
		for x in [-.7,.7]:b.box(seat+Vector3(x,-.85,0),Vector3(.05,.8,1.2),INK)
	for k in 9:box(rng.randf_range(-5.,5.)*.9,1.2+rng.randf()*4.,(2.4)*(1. if k%2 else -1.),.5,rng.randf_range(.8,2.),.3,PLANT*rng.randf_range(.7,1.1))

func carousel(rng:RandomNumberGenerator):
	b.rod(Vector3(0,0,0),Vector3(0,.45,0),6.6,WOOD*.9,18)
	b.rod(Vector3(0,.4,0),Vector3(0,4.6,0),1.1,Color("c9a65a"),10)
	b.rod(Vector3(0,4.1,0),Vector3(0,4.5,0),6.9,Color("b8483c"),18)
	b.rod(Vector3(0,4.5,0),Vector3(0,6.6,0),6.7,Color("d8d2c0"),18,.3)
	for k in 12:
		var a=Vector3(cos(k*TAU/12.),0,sin(k*TAU/12.))*(5. if k%2 else 3.4)
		b.rod(a+Vector3(0,.4,0),a+Vector3(0,4.2,0),.05,Color("c9a65a"),5)
		if rng.randf()<.2:continue
		var turn=Basis(Vector3.UP,-k*TAU/12.-PI*.5)
		var coat=[Color("e0dccd"),Color("6d5140"),Color("35302c"),Color("b09a78")][rng.randi_range(0,3)]
		var y=1.2+rng.randf()*.5
		b.box(a+Vector3(0,y,0),Vector3(1.1,.45,.36),coat,turn)
		b.box(a+turn*Vector3(.6,.45,0)+Vector3(0,y,0),Vector3(.3,.7,.24),coat,turn*Basis(Vector3.BACK,-.4))
		b.box(a+turn*Vector3(.8,.72,0)+Vector3(0,y,0),Vector3(.48,.22,.2),coat,turn)
		for x in [-.4,.4]:b.box(a+turn*Vector3(x,-.45,0)+Vector3(0,y,0),Vector3(.12,.55,.3),coat*.9,turn)
		b.box(a+Vector3(0,y+.26,0),Vector3(.4,.1,.4),Color("b8483c"),turn)
	for k in 8:hit(cos(k*TAU/8.)*4.6,sin(k*TAU/8.)*4.6,1.9,4.)
	hit(0,0,2.8,4.)

func bumpers(rng:RandomNumberGenerator):
	box(0,.18,0,22.,.36,16.,INK*1.3)
	for x in [-11.,0.,11.]:
		for z in [-8.,8.]:
			box(x,2.,z,.26,4.,.26,Color("d3a13e"))
			hit(x,z,.3,4.)
	for x in 6:
		for z in 4:if rng.randf()<.86:box(-9.2+x*3.7,4.1,-6.+z*4.,3.66,.14,3.96,Color("4f7f94")*rng.randf_range(.85,1.05))
	for s in [-1.,1.]:box(0,4.3,s*8.1,22.4,.8,.12,Color("b8483c"))
	Sign.text(b,0,4.3,8.18,"ÇARPIŞAN ARABALAR",.1,IVORY_)
	for k in 9:
		var x=rng.randf_range(-9.,9.)
		var z=rng.randf_range(-6.,6.)
		var turn=Basis(Vector3.UP,rng.randf()*TAU)
		var c=[Color("b8483c"),Color("3f79a0"),Color("d3a13e"),Color("4f8a5b")][k%4]
		box(x,.55,z,1.7,.3,1.1,INK,turn)
		box(x,.8,z,1.45,.4,.95,c,turn)
		b.box(Vector3(x,1.05,z)+turn*Vector3(-.4,0,0),Vector3(.2,.5,.8),INK*1.5,turn)
		b.rod(Vector3(x,.9,z)+turn*Vector3(-.7,0,0),Vector3(x,3.9,z)+turn*Vector3(-.9,0,0),.025,STEEL_,4)
		hit(x,z,.8,1.2)

func swing(o:Dictionary):
	for s in [-1.,1.]:
		for x in [-3.6,3.6]:b.rod(Vector3(x,0,s*2.2),Vector3(0,8.6,s*1.9),.18,Color("3f79a0"),6)
		hit(-3.6,s*2.2,.4,3.)
		hit(3.6,s*2.2,.4,3.)
	b.rod(Vector3(0,8.6,-2.2),Vector3(0,8.6,2.2),.2,STEEL_,7)
	var from=b.verts.size()
	for s in [-1.4,1.4]:
		b.rod(Vector3(0,0,s),Vector3(-3.,-6.4,s),.07,STEEL_,4)
		b.rod(Vector3(0,0,s),Vector3(3.,-6.4,s),.07,STEEL_,4)
	box(0,-6.9,0,7.6,.8,2.4,WOOD)
	for e in [-1.,1.]:box(e*4.3,-6.4,0,1.8,.7,2.,WOOD*.85,Basis(Vector3.BACK,e*.5))
	for k in 6:box(-2.9+k*1.15,-6.3,0,.12,.6,2.1,Color("b8483c"))
	b.place(from,Vector3.ZERO,Basis(Vector3.BACK,o.lean),Vector3(0,8.6,0))
	for k in 3:hit((k-1)*2.6+sin(o.lean)*6.8,0,1.5,3.)

func drop_tower(rng:RandomNumberGenerator):
	box(0,.5,0,5.,1.,5.,CONCRETE_)
	for x in [-.7,.7]:
		for z in [-.7,.7]:b.rod(Vector3(x,1.,z),Vector3(x,17.,z),.1,IVORY_,5)
	for k in 11:
		box(0,1.6+k*1.45,-.7,1.5,.08,.08,STEEL_)
		box(0,1.6+k*1.45,.7,1.5,.08,.08,STEEL_)
		box(.7,1.6+k*1.45,0,.08,.08,1.5,STEEL_,Basis(Vector3.RIGHT,.5))
	var y=rng.randf_range(2.,12.)
	for turn in 4:box(sin(turn*PI*.5)*1.5,y,cos(turn*PI*.5)*1.5,2.2 if turn%2==0 else 1.,.9,1. if turn%2==0 else 2.2,Color("b8483c"))
	box(0,17.4,0,2.2,.8,2.2,Color("d3a13e"))
	for x in [-1.5,1.5]:
		for z in [-1.5,1.5]:hit(x,z,1.4,8.)

func dipper(o:Dictionary):
	var w:float=o.long
	var h0:float=o.h0
	var h1:float=o.h1
	if o.down:
		# Fallen timber and bent rails.
		for k in 5:b.rod(Vector3(-w*.4+k,.2,-1.+k*.3),Vector3(w*.3-k*.5,.5+k*.2,1.4-k*.4),.12,WOOD*.7,5)
		for z in [-.5,.5]:b.rod(Vector3(-w*.5,.3,z),Vector3(w*.5,1.1,z*2.),.06,Color("b8483c"),5)
		hit(0,0,1.7,1.)
		return
	for z in [-.55,.55]:Roads_.beam(b,Vector3(-w*.5,h0,z),Vector3(w*.5,h1,z),.07,.16,Color("b8483c"))
	for k in 4:
		var t=(k+.5)/4.
		box((t-.5)*w,lerpf(h0,h1,t)-.12,0,.16,.1,1.5,STEEL_)
	for z in [-1.,1.]:
		var foot=ground_at(0,z*1.6)
		b.rod(Vector3(0,foot,z*1.6),Vector3(0,(h0+h1)*.5-.15,z*.7),.1,IVORY_*.9,5)
		b.rod(Vector3(-w*.4,foot,z*1.6),Vector3(w*.4,(h0+h1)*.5-1.2,z*.9),.05,IVORY_*.8,4)
		hit(0,z*1.6,.3,2.4)
	if o.cars:
		var slope=Basis(Vector3.BACK,atan2(h1-h0,w))
		for k in 2:b.box(Vector3((k-.5)*2.6,(h0+h1)*.5+.55+(h1-h0)*(k-.5)*2.6/w,0),Vector3(2.2,.9,1.3),Color("3f79a0") if k else Color("d3a13e"),slope)

const Roads_=preload("res://world/roads.gd")

func booth(what:int,rng:RandomNumberGenerator):
	var word=["GİŞE","PAMUK ŞEKER","ATIŞ","MISIR","DONDURMA","HALKA","LİMONATA","ÇEKİRDEK"][what%8]
	var c=[Color("b8483c"),Color("3f79a0"),Color("d3a13e"),Color("4f8a5b")][what%4]
	box(0,.55,1.2,4.,1.1,.16,c)
	box(0,1.15,1.1,4.1,.1,.7,WOOD)
	box(0,1.3,-1.4,4.,2.6,.14,IVORY_*.9)
	for x in [-1.95,1.95]:box(x,1.3,0,.12,2.6,2.8,IVORY_*.85)
	if rng.randf()<.8:
		for k in 8:box(-1.84+k*.525,2.7,.15,.525,.08,3.5,c if k%2 else IVORY_,Basis(Vector3.RIGHT,.12))
	Sign.panel(b,0,2.35,1.86,minf(4.,(word.length()*4+3)*.075),.55,c*.7)
	Sign.text(b,0,2.35,1.88,word,.075,IVORY_)
	for x in [-1.2,0.,1.2]:hit(x,0,1.3,2.6)

# A fence round the whole place, with gaps; this one follows the ground by itself.
func fence_round(half:Vector2,rng:RandomNumberGenerator):
	for turn in 4:
		var run=half.x if turn%2==0 else half.y
		var off=half.y if turn%2==0 else half.x
		var n=int(run*2./4.)
		for k in n:
			var x=-run+(k+.5)*run*2./n
			if turn==0 and absf(x)<8. or rng.randf()<.16:continue
			var at=Vector2(x,off).rotated(turn*PI*.5)
			if not chunk.inside(p+at.rotated(yaw)):continue
			bars(at,turn*PI*.5,run*2./n,1.9,rng)

# One panel of iron bars.
func bars(at:Vector2,way:float,w:float,h:float,rng:RandomNumberGenerator,gap:=.45,col:=Color("3c4a44")):
	var from=b.verts.size()
	var y=ground_at(at.x,at.y)
	for t in [.25,h-.15]:box(0,t,0,w,.06,.06,col)
	var n=int(w/gap)
	for k in n:box(-w*.5+(k+.5)*w/n,h*.5,0,.04,h,.04,col)
	box(-w*.5,h*.53,0,.12,h*1.08,.12,col)
	b.place(from,Vector3.ZERO,Basis(Vector3.UP,-way)*Basis(Vector3.RIGHT,rng.randf_range(-.05,.05) if rng.randf()<.85 else .5),Vector3(at.x,y,at.y))
	var d=Vector2.from_angle(way)*w*.25
	loose(from,"railing",at.x,at.y,[[at.x-d.x,at.y-d.y,w*.2],[at.x+d.x,at.y+d.y,w*.2]],h)

func pen(o:Dictionary,rng:RandomNumberGenerator):
	var half:Vector2=o.half
	var caged=o.kind=="cage"
	var word:String=o.word
	var high=3.4 if caged else 2.1
	# The front looks to the visitors; there the bars are low and a ditch keeps the animals back.
	for turn in 4:
		var run=half.x if turn%2==0 else half.y
		var off=half.y if turn%2==0 else half.x
		var n=int(run*2./3.6)
		for k in n:
			if o.open and turn==0 and k==n/2:continue
			if rng.randf()<.05:continue
			bars(Vector2(-run+(k+.5)*run*2./n,off).rotated(turn*PI*.5),turn*PI*.5,run*2./n,high,rng,.32 if caged else .5)
	if caged and rng.randf()<.8:
		for k in 5:b.rod(Vector3(-half.x+k*half.x*.5,ground_at(-half.x+k*half.x*.5,half.y)+high,half.y),Vector3(-half.x+k*half.x*.5,ground_at(-half.x+k*half.x*.5,-half.y)+high,-half.y),.05,Color("3c4a44"),4)
	# A pool gone green, rocks, and a shelter at the back.
	var px=rng.randf_range(-.4,.4)*half.x
	for k in 10:
		var a=Vector2.from_angle(k*TAU/10.)*Vector2(4.4,3.)
		var c=Vector2.from_angle((k+1)*TAU/10.)*Vector2(4.4,3.)
		var y=ground_at(px,2.)+.07
		b.tri(Vector3(px,y,2.),Vector3(px+c.x,y,2.+c.y),Vector3(px+a.x,y,2.+a.y),Color("4c6a55"))
		box(px+a.x,y+.05,2.+a.y,1.3,.3,.7,CONCRETE_*rng.randf_range(.8,1.),Basis(Vector3.UP,-k*TAU/10.+PI*.5))
	for k in 6:
		var x=rng.randf_range(-.7,.7)*half.x
		var z=rng.randf_range(-.8,-.2)*half.y
		var r=rng.randf_range(.7,1.9)
		box(x,ground_at(x,z)+r*.4,z,r*1.6,r,r*1.3,Color("8a8478")*rng.randf_range(.8,1.05),Basis(Vector3(.2,1,.1).normalized(),rng.randf()*3.))
		hit(x,z,r*.75,r)
	var y0=ground_at(0,-half.y+2.6)
	box(0,y0+1.4,-half.y+1.4,6.,2.8,.24,CONCRETE_)
	for x in [-3.,3.]:box(x,y0+1.4,-half.y+2.8,.24,2.8,3.,CONCRETE_*.95)
	box(0,y0+2.9,-half.y+2.8,6.6,.2,3.4,Color("6f7a78"))
	for x in [-3.,-1.5,0.,1.5,3.]:hit(x,-half.y+1.4,.8,2.8)
	for x in [-3.,3.]:hit(x,-half.y+3.2,.7,2.8)
	if caged:
		b.rod(Vector3(half.x*.4,0,0),Vector3(half.x*.5,3.,-1.),.16,WOOD*.6,6,.08)
		b.rod(Vector3(half.x*.45,1.8,-.5),Vector3(half.x*.1,2.9,.8),.09,WOOD*.6,5,.05)
	# Bones tell how it ended for some of them.
	if rng.randf()<.6:
		for k in 7:box(-half.x*.4+k*.24,ground_at(-half.x*.4,3.)+.12,4.5,.05,.05,.8-absf(k-3)*.12,Color("d8d2bd"),Basis(Vector3.UP,.3))
		box(-half.x*.4-.5,ground_at(-half.x*.4,3.)+.16,4.4,.46,.26,.3,Color("d8d2bd"))
	var y=ground_at(-half.x+2.6,half.y+.9)
	var from=b.verts.size()
	for x in [-.9,.9]:box(-half.x+2.6+x,y+.7,half.y+.9,.08,1.4,.08,WOOD*.7)
	Sign.panel(b,-half.x+2.6,y+1.3,half.y+.96,2.2,.7,Color("3f5a3a"))
	Sign.text(b,-half.x+2.6,y+1.3,half.y+.98,word,.075,IVORY_)
	loose(from,"post",-half.x+2.6,half.y+.9,[[-half.x+1.7,half.y+.9,.15],[-half.x+3.5,half.y+.9,.15]],1.5)

func map_board():
	var from=b.verts.size()
	for x in [-1.,1.]:box(x,1.,0,.1,2.,.1,WOOD*.7)
	box(0,1.6,0,2.4,1.4,.08,Color("4f6b45"))
	for k in 7:box(-.9+(k%4)*.6,1.25+(k/4)*.6,.06,.4,.3,.02,[Color("c9b98a"),Color("6f94a0"),Color("b5794f")][k%3])
	loose(from,"post",0,0,[[-1.,0.,.15],[1.,0.,.15]],1.9)

func tarmac(rng:RandomNumberGenerator):
	for i in 4:
		for j in 4:patch(-7.+i*3.5,-7.+j*3.5,-3.5+i*3.5,-3.5+j*3.5,Color("605f60"),.06)
	for k in 5:
		var x=rng.randf_range(-6.,5.)
		var z=rng.randf_range(-6.,5.)
		patch(x,z,x+rng.randf_range(.6,2.),z+rng.randf_range(.3,1.4),Color("4b4a4b"),.075)
	for k in 5:
		var x=rng.randf_range(-6.5,6.5)
		var z=rng.randf_range(-6.5,6.5)
		weed(x,ground_at(x,z),z,rng,rng.randf_range(.8,1.5))

func bay(number:int,rng:RandomNumberGenerator):
	box(-4.5,2.1,-1.,.24,4.2,.24,Color("d3a13e"))
	hit(-4.5,-1.,.28,4.)
	box(0,ground_at(0,1.)+.1,1.6,9.,.3,3.,CONCRETE_)
	if rng.randf()<.88:box(0,4.3,-1.2,9.,.18,7.,Color("7f8a8c")*rng.randf_range(.88,1.04))
	else:box(.6,1.6,-1.,8.,.16,5.6,Color("7f8a8c")*.9,Basis(Vector3.RIGHT,.5))
	box(0,4.05,2.2,1.5,1.1,.12,Color("2f4a6b"))
	Sign.text(b,0,4.05,2.28,str(number),.16,IVORY_)
	if rng.randf()<.55:
		var from=b.verts.size()
		box(1.5,ground_at(1.5,2.)+.65,2.2,2.2,.1,.5,WOOD)
		box(1.5,ground_at(1.5,2.)+.45,2.2,1.8,.4,.1,INK)
		loose(from,"seat",1.5,2.2,[[1.,2.2,.4],[2.,2.2,.4]],1.)
	for k in 2:if rng.randf()<.6:bag_(rng.randf_range(-3.,3.),rng.randf_range(.8,2.6),rng)

func bag_(x:float,z:float,rng:RandomNumberGenerator):
	var from=b.verts.size()
	var y=ground_at(x,z)+.25
	var c=[Color("5a4a7a"),Color("8b3f3a"),Color("3f5f7a"),Color("4a4a42")][rng.randi_range(0,3)]
	box(x,y+.25,z,.7,.5,.34,c,Basis(Vector3.UP,rng.randf()*3.))
	loose(from,"bag",x,z,[[x,z,.32]],.5)

# A coach between cities.
func long_coach(o:Dictionary,rng:RandomNumberGenerator):
	var c=Color(CLUBS[o.club][0]).lerp(RUST_,.2)
	var pale=Color("d9d5c6")*rng.randf_range(.85,1.)
	var low=0. if rng.randf()<.5 else -.14
	box(0,.62+low,0,11.6,.5,2.4,INK)
	box(0,1.4+low,0,11.7,1.2,2.46,pale)
	box(0,1.15+low,0,11.74,.4,2.5,c)
	box(0,2.35+low,0,11.6,.9,2.4,GLASS_)
	box(0,2.95+low,0,11.7,.4,2.46,pale)
	box(-1.,3.2+low,0,3.,.2,1.6,pale*.85)
	for k in 7:
		for s in [-1.,1.]:box(-5.+k*1.55,2.35+low,s*1.215,.12,.9,.03,pale)
	for s in [-1.,1.]:
		for x in [-3.6,3.9]:
			b.rod(Vector3(x,.5+low*.6,s*1.02),Vector3(x,.5+low*.6,s*1.26),.5,INK,10)
			b.rod(Vector3(x,.5+low*.6,s*1.26),Vector3(x,.5+low*.6,s*1.28),.26,STEEL_,8)
	# The door at the front, open or not.
	box(4.9,1.5+low,1.245,.9,2.1,.03,INK if rng.randf()<.6 else c*.8)
	box(5.87,2.2+low,0,.04,1.2,2.2,GLASS_)
	for s in [-.85,.85]:box(5.88,1.05+low,s,.04,.24,.4,IVORY_)
	Sign.text(b,-1.5,1.5+low,1.27,["UNITED","NORTH STAR","UNION","ROVERS","HARBOR"][o.club],.1,c*.7)
	for k in 5:box(rng.randf_range(-5.,5.),3.1+low,rng.randf_range(-.8,.8),rng.randf_range(.4,1.3),.1,.5,PLANT*rng.randf_range(.75,1.1))
	for k in 7:hit(-4.8+k*1.6,0,1.25,3.)

const GLASS_:=Color("385563")

func arcade(o:Dictionary,rng:RandomNumberGenerator):
	var w:float=o.long
	var stone=Color("a8997c")*rng.randf_range(.93,1.05)
	if o.low:
		# This bay has fallen in.
		for k in 10:box(rng.randf_range(-w*.4,w*.4),rng.randf_range(.2,.7),rng.randf_range(-2.,2.),rng.randf_range(.5,1.2),rng.randf_range(.3,.8),rng.randf_range(.4,1.),stone*rng.randf_range(.8,1.05),Basis(Vector3(.3,1,.2).normalized(),rng.randf()*3.))
		box(0,.9,2.4,w,1.8,.7,stone)
		for x in [-1.,1.]:
			hit(x,2.2,1.,1.8)
			hit(x,0,1.,.9)
		weed(0,.5,0,rng,2.)
		return
	if o.gate:
		for s in [-1.,1.]:
			box(s*(w*.5-.4),2.9,.3,.8,5.8,5.8,stone)
			for z in [-2.,0.,2.]:hit(s*(w*.5-.4),z,.65,5.)
		box(0,5.1,.3,w,1.6,5.8,stone*1.02)
		box(0,4.3,3.24,w-1.,.3,.1,stone*.8)
		Sign.text(b,0,5.2,3.24,"OLD INN",.09,Color("5a4632"))
		return
	# Outer wall with a slit of a window, cells behind an arch to the court.
	box(0,2.3,2.4,w,4.6,.7,stone)
	box(0,3.2,2.77,.5,.9,.04,INK)
	box(0,4.7,0,w,.3,5.4,stone*.92)
	box(0,5.05,2.5,w,.5,.4,stone*1.03)
	box(0,2.3,.4,w,4.6,.3,stone*.94)
	box(rng.randf_range(-.4,.4),1.,.23,1.,2.,.04,INK if rng.randf()<.5 else WOOD*.7)
	for s in [-1.,1.]:box(s*w*.5,1.7,-2.4,.6,3.4,.6,stone*1.05)
	# The arch itself, in five stones.
	for k in 7:
		var a=PI*(k+.5)/7.
		box(cos(a)*(w*.5-.35),2.9+sin(a)*1.25,-2.4,.62,.5,.6,stone*(1.06 if k%2 else .98),Basis(Vector3.BACK,a+PI*.5))
	box(0,4.42,-2.4,w,.4,.6,stone)
	for x in [-w*.35,0.,w*.35]:
		hit(x,2.2,.85,4.6)
		hit(x,.6,.75,4.6)
	hit(-w*.5,-2.4,.42,4.)
	if rng.randf()<.5:box(rng.randf_range(-1.,1.),3.4,2.86,rng.randf_range(.6,1.4),rng.randf_range(1.,2.6),.14,PLANT*rng.randf_range(.7,1.05))

func court(size:Vector2,rng:RandomNumberGenerator):
	var nx=3
	for i in nx:
		for j in nx:
			if rng.randf()<.12:continue
			var a=Vector2(i,j)/nx*size-size*.5
			patch(a.x+.05,a.y+.05,a.x+size.x/nx-.05,a.y+size.y/nx-.05,Color("a39678")*rng.randf_range(.9,1.05),.06)
	weed(rng.randf_range(-1.5,1.5),ground_at(0,0),rng.randf_range(-1.5,1.5),rng,1.2)

func well():
	b.rod(Vector3(0,0,0),Vector3(0,.9,0),1.1,Color("9c8f74"),10)
	b.rod(Vector3(0,.85,0),Vector3(0,.93,0),.8,INK,10)
	for x in [-1.1,1.1]:box(x,1.3,0,.16,2.6,.16,WOOD*.7)
	b.rod(Vector3(-1.2,2.2,0),Vector3(1.2,2.2,0),.1,WOOD*.6,6)
	for s in [-1.,1.]:box(0,2.75,s*.55,2.9,.08,1.3,WOOD*.6,Basis(Vector3.RIGHT,s*.5))
	hit(0,0,1.2,1.2)

func jars(rng:RandomNumberGenerator):
	var from=b.verts.size()
	for k in 3:
		var c=Vector3(k*.6-.6,0,rng.randf_range(-.4,.4))
		b.rod(c,c+Vector3(0,.5,0),.18,Color("a5643f"),8,.28)
		b.rod(c+Vector3(0,.5,0),c+Vector3(0,.8,0),.28,Color("a5643f"),8,.12)
	loose(from,"bag",0,0,[[0.,0.,.7]],.8)
