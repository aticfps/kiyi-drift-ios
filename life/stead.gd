extends RefCounted
# The looks of what makes a farmstead a stronghold and a house a home: wire and sheet and
# concrete, gates, stakes and ditches, a guard hut, water, furniture, a stove, a wind wheel.
# life/builds.gd holds their numbers and rules. Points are as for its own pieces: walls from
# a along dir, all else around c with its back towards out.
const PINE:=Color("b98f5c")
const LOG:=Color("5a3d28")
const STEEL:=Color("6d767a")
const DARK:=Color("33383b")
const TIN:=Color("8e999c")
const RUST:=Color("8a5636")
const EARTH:=Color("6a4d33")
const STONE:=Color("85847c")
const CEMENT:=Color("9a9b96")
const SACK:=Color("a8946a")

static func way_of(dir:Vector3)->Basis:
	return Basis(dir,Vector3.UP,Vector3(-dir.z,0,dir.x))

# --- Edges ------------------------------------------------------------------------------

static func chainlink(b,dice,a:Vector3,dir:Vector3,n:int,low:float,worn:int):
	b.tag=Vector2(5.,.3)
	var side=Vector3(-dir.z,0,dir.x)
	for i in 3:
		var p=a+dir*i
		b.box(p+Vector3(0,low*.5+.03,0),Vector3(.22,.1-low,.22),CEMENT*.8)
		b.rod(p+Vector3(0,low,0),p+Vector3(0,2.02,0),.036,STEEL,6)
		if n>2:b.rod(p+Vector3(0,2.,0),p+side*.24+Vector3(0,2.26,0),.026,STEEL*.9,5)
	b.rod(a+Vector3(0,1.98,0),a+dir*2.+Vector3(0,1.98,0),.024,STEEL*1.08,5)
	if n<2:return
	b.rod(a+Vector3(0,.12,0),a+dir*2.+Vector3(0,.12,0),.018,STEEL*.9,4)
	# Wires both ways, a hand apart: closer ones would only shimmer at this distance.
	var high=1.86
	var step=.235
	for lean in [1.,-1.]:
		var x=-high+step*.5
		while x<2.:
			var from=maxf(0.,-x)
			var to=minf(high,2.-x)
			var gone=worn>0 and dice.randf()<.07*worn
			if to-from>.06 and not gone:
				var u=a+dir*((x+from) if lean>0. else 2.-(x+from))+Vector3(0,.12+from,0)
				var v=a+dir*((x+to) if lean>0. else 2.-(x+to))+Vector3(0,.12+to,0)
				var wide=Vector3(0,.012,0)
				var tone=TIN*(.92 if lean>0. else .78)
				b.quad(u-wide,v-wide,v+wide,u+wide,tone)
				b.quad(u+wide,v+wide,v-wide,u-wide,tone)
			x+=step
	if n<3:return
	for k in 3:
		var at=a+side*(.07+.08*k)+Vector3(0,2.09+.08*k,0)
		b.rod(at,at+dir*2.,.011,RUST*.9,3)
		for i in 7:
			var p=at+dir*(.15+i*.28)
			b.rod(p-Vector3(0,.045,0)+side*.03,p+Vector3(0,.045,0)-side*.03,.009,STEEL,3)

# Oluklu sac on a wooden frame, patched from several sheets.
static func sheet_wall(b,dice,a:Vector3,dir:Vector3,n:int,low:float,worn:int):
	var side=Vector3(-dir.z,0,dir.x)
	var way=way_of(dir)
	b.tag=Vector2(0.,.3)
	for i in 3:b.box(a+dir*(.05+i*.95)+Vector3(0,(low+2.14)*.5,0),Vector3(.1,2.14-low,.1),PINE*.55*dice.randf_range(.9,1.1),way)
	for h in [.35,1.15,1.95]:b.box(a+dir+Vector3(0,h,0)-side*.03,Vector3(2.,.09,.06),PINE*.6,way)
	b.tag=Vector2(5.,.25)
	for part in n-1:
		var from=.03+part*1.06
		var tones=[TIN,TIN*.88,Color("6f8a86"),Color("8d7a62")]
		var x=0.
		var tone=tones[dice.randi()%4]
		var k=0
		while x<1.99:
			if k%6==0:tone=tones[dice.randi()%4]*dice.randf_range(.9,1.05)
			var lift=(dice.randf_range(-.05,.05) if k%6==0 else 0.)
			b.box(a+dir*(x+.056)+side*(.075+.018*(k%2))+Vector3(0,from+.55+lift,0),Vector3(.112,1.12,.02),tone*(1.05 if k%2 else .8),way)
			x+=.111
			k+=1
		for i in 3+3*worn:
			# Rust runs down from the nails.
			var at=a+dir*dice.randf_range(.1,1.9)+side*.108
			var long=dice.randf_range(.1,.34)*(1.+.5*worn)
			b.box(at+Vector3(0,from+dice.randf_range(.5,1.05)-long*.5,0),Vector3(.05,long,.006),RUST*dice.randf_range(.8,1.1),way)
		for h in [.1,.98]:
			for i in 5:b.box(a+dir*(.12+i*.44)+side*.104+Vector3(0,from+h,0),Vector3(.03,.03,.014),DARK,way)
	if low<-.02:b.box(a+dir+Vector3(0,low*.5,0),Vector3(2.,-low,.16),STONE*.8,way)

static func concrete(b,dice,a:Vector3,dir:Vector3,n:int,low:float,worn:int):
	var side=Vector3(-dir.z,0,dir.x)
	var way=way_of(dir)
	b.tag=Vector2(5.,.25)
	var high=n*.6
	b.box(a+dir+Vector3(0,(low+.2)*.5,0),Vector3(2.02,.2-low,.42),CEMENT*.78,way)
	for i in n:
		var tone=CEMENT*dice.randf_range(.92,1.04)
		b.box(a+dir+Vector3(0,.3+i*.6,0),Vector3(2.,.585,.25),tone,way)
		# The joint of the boards it was poured between, and the holes of their ties.
		b.box(a+dir+Vector3(0,.6*(i+1)-.005,0),Vector3(2.,.03,.236),tone*.7,way)
		for x in [.5,1.5]:
			for s in [-1.,1.]:b.box(a+dir*x+side*.126*s+Vector3(0,.3+i*.6,0),Vector3(.045,.045,.008),tone*.55,way)
	for i in 3:
		var long=dice.randf_range(.25,.8)
		for s in [-1.,1.]:b.box(a+dir*dice.randf_range(.1,1.9)+side*.127*s+Vector3(0,high-long*.5,0),Vector3(.07,long,.004),CEMENT*.74,way)
	for i in worn*3:
		var p=a+dir*dice.randf_range(.15,1.85)+side*(.12 if i%2 else -.12)+Vector3(0,dice.randf_range(.3,high-.2),0)
		b.box(p,Vector3(dice.randf_range(.14,.3),dice.randf_range(.1,.25),.03),CEMENT*.55,way*Basis(Vector3.BACK,dice.randf()*3.))
		b.rod(p-dir*.12,p+dir*.12,.012,RUST,4)
	if n<4:
		for i in 7:b.rod(a+dir*(.14+i*.286)+Vector3(0,high-.1,0),a+dir*(.14+i*.286)+Vector3(0,high+.42,0),.014,RUST*1.1,4)
	else:b.box(a+dir+Vector3(0,high+.03,0),Vector3(2.02,.07,.32),CEMENT*1.06,way)

# One wing of a gate wide enough for a lorry. hinge: at which end it hangs, 0 or 1.
static func gate(b,dice,a:Vector3,dir:Vector3,n:int,low:float,open:float,hinge:int,worn:int,leaf=null):
	var side=Vector3(-dir.z,0,dir.x)
	var root=a+dir*2.*hinge
	var along=dir*(1. if hinge==0 else -1.)
	b.tag=Vector2(0.,.3)
	b.rod(root+Vector3(0,low-.3,0),root+Vector3(0,2.62,0),.15,LOG*1.05,8,.135)
	b.rod(root+Vector3(0,2.62,0),root+Vector3(0,2.7,0),.17,DARK,8)
	b.rod(root-along*.0+side*.95+Vector3(0,low,0),root+Vector3(0,1.7,0),.07,LOG*.9,6)
	if n<2:return
	var from=root+along*.2
	var way=along
	if leaf!=null:
		b=leaf
		from=Vector3.ZERO
		way=Vector3.RIGHT
	elif is_nan(open):return
	else:way=along.rotated(Vector3.UP,open*(1. if hinge==0 else -1.))
	var flat=Vector3(-way.z,0,way.x)
	var turn=Basis(way,Vector3.UP,flat)
	for x in [.06,1.72]:b.box(from+way*x+Vector3(0,1.16,0),Vector3(.12,1.96,.1),PINE*.6,turn)
	for h in [.26,1.16,2.06]:b.box(from+way*.89+Vector3(0,h,0),Vector3(1.78,.12,.08),PINE*.64,turn)
	for i in 8:
		if worn>1 and i%4==2:continue
		b.box(from+way*(.12+i*.222)+flat*.06+Vector3(0,1.16+dice.randf_range(-.03,.03),0),Vector3(.206,2.,.035),PINE*dice.randf_range(.66,.86),turn)
	if n<3:return
	b.tag=Vector2(5.,.3)
	# Sheet across the middle, iron straps, a slanting tie and a wheel under the free end.
	b.box(from+way*.89+flat*.09+Vector3(0,.72,0),Vector3(1.74,.8,.02),TIN*.72,turn)
	for i in 8:b.box(from+way*(.13+i*.216)+flat*.102+Vector3(0,.72,0),Vector3(.03,.8,.012),TIN*.55,turn)
	for h in [.4,1.9]:b.box(from+way*.3+flat*.105+Vector3(0,h,0),Vector3(.9,.09,.025),DARK,turn)
	b.rod(from+way*.1+flat*.12+Vector3(0,2.,0),from+way*1.68+flat*.12+Vector3(0,.4,0),.024,STEEL,5)
	b.rod(from+way*1.62-flat*.04+Vector3(0,.11,0),from+way*1.62+flat*.08+Vector3(0,.11,0),.12,DARK*.8,9)
	b.box(from+way*1.6+flat*.13+Vector3(0,1.2,0),Vector3(.2,.12,.05),STEEL,turn)

# A light gate for a garden fence.
static func wicket(b,dice,a:Vector3,dir:Vector3,n:int,low:float,open:float,leaf=null):
	var stick=Color("6b4c33")
	for t in [0.,.42,1.58,2.]:b.rod(a+dir*t+Vector3(0,low-.2,0),a+dir*t+Vector3(0,1.2,0),.05 if t in [.42,1.58] else .042,stick*dice.randf_range(.85,1.1),5,.04)
	for h in [.4,.86]:
		b.rod(a+Vector3(0,h,0),a+dir*.44+Vector3(0,h,0),.03,stick*1.1,5)
		b.rod(a+dir*1.56+Vector3(0,h,0),a+dir*2.+Vector3(0,h,0),.03,stick*1.1,5)
	for t in [.14,.28,1.72,1.86]:b.rod(a+dir*t+Vector3(0,low,0),a+dir*t+Vector3(0,dice.randf_range(1.,1.15),0),.024,stick*1.15,4,.017)
	if n<2:return
	var hinge=a+dir*.47
	var way=dir
	if leaf!=null:
		b=leaf
		hinge=Vector3.ZERO
		way=Vector3.RIGHT
	elif is_nan(open):return
	else:way=dir.rotated(Vector3.UP,open)
	var turn=way_of(way)
	for h in [.3,.88]:b.box(hinge+way*.53+Vector3(0,h,0),Vector3(1.04,.08,.045),PINE*.72,turn)
	b.box(hinge+way*.53+Vector3(0,.59,0),Vector3(1.14,.07,.04),PINE*.66,turn*Basis(Vector3.BACK,.5))
	for i in 5:b.box(hinge+way*(.08+i*.225)+turn.z*.04+Vector3(0,.6,0),Vector3(.12,.96+.06*sin(i*1.6),.03),PINE*dice.randf_range(.75,.95),turn)
	for h in [.3,.88]:b.box(hinge+turn.z*.03+Vector3(0,h,0),Vector3(.12,.05,.05),DARK,turn)

# Sharpened stakes through a beam, both ways.
static func spikes(b,dice,a:Vector3,dir:Vector3,n:int,low:float,worn:int):
	var side=Vector3(-dir.z,0,dir.x)
	b.tag=Vector2(0.,.3)
	b.rod(a-dir*.05+Vector3(0,.5,0),a+dir*2.05+Vector3(0,.5,0),.1,LOG,7,.095)
	for i in 7:
		if worn>0 and i%(5-worn)==1:continue
		var s=1. if i%2 else -1.
		var p=a+dir*(.14+i*.287)
		var tone=PINE*dice.randf_range(.58,.78)
		b.rod(p-side*.52*s+Vector3(0,low-.05,0),p+side*.42*s+Vector3(0,.95,0),.05,tone,6,.045,false)
		b.rod(p+side*.42*s+Vector3(0,.95,0),p+side*.62*s+Vector3(0,1.16,0),.045,PINE*1.05,6,.006,false)
		if n<2:continue
		b.rod(p+dir*.12+side*.36*s+Vector3(0,low-.05,0),p+dir*.12-side*.34*s+Vector3(0,.78,0),.036,tone*.9,5,.005,false)
	if n>1:
		for i in 3:b.rod(a+dir*(.3+i*.7)+Vector3(0,.4,0),a+dir*(.38+i*.7)+Vector3(0,.61,0),.12,Color("cdb877")*.8,7)

static func sandbags(b,dice,a:Vector3,dir:Vector3,n:int,low:float,worn:int):
	var side=Vector3(-dir.z,0,dir.x)
	b.tag=Vector2(5.,.15)
	for r in range(-1 if low<-.15 else 0,n*2):
		var deep=2 if r<4 else 1
		for k in deep:
			for i in 5:
				var x=.2+i*.4+(.2 if posmod(r,2) else 0.)
				if x>2.02:x-=2.
				if worn>0 and r>2 and dice.randf()<.12*worn:continue
				var p=a+dir*x+side*((k-.5*(deep-1))*.27+dice.randf_range(-.015,.015))+Vector3(0,.09+r*.168,0)
				var turn=way_of(dir)*Basis(Vector3.UP,dice.randf_range(-.09,.09))*Basis(Vector3.BACK,dice.randf_range(-.04,.04))
				var tone=SACK*dice.randf_range(.82,1.08)
				b.box(p,Vector3(.31,.172,.24),tone,turn)
				for s in [-1.,1.]:b.box(p+turn.x*.175*s-Vector3(0,.012,0),Vector3(.07,.115,.2),tone*.9,turn)
				b.box(p+turn.x*.215,Vector3(.02,.05,.16),tone*.66,turn)

# What lay about: tyres, a car door, iron, crossed boards.
static func barricade(b,dice,a:Vector3,dir:Vector3,n:int,low:float,worn:int):
	var side=Vector3(-dir.z,0,dir.x)
	var way=way_of(dir)
	b.tag=Vector2(5.,.15)
	for q in [[.36,0.,0.],[1.04,.06,0.],[1.68,-.05,0.],[.7,.02,.24],[1.36,-.03,.24],[.4,.0,.24],[1.04,0.,.48]]:
		var p=a+dir*q[0]+side*q[1]+Vector3(0,low+.02+q[2],0)
		var tone=Color("2b2d2e")*dice.randf_range(.9,1.25)
		b.rod(p,p+Vector3(0,.22,0),.33,tone,11,.31)
		b.rod(p+Vector3(0,.221,0),p+Vector3(0,.226,0),.17,Color("121414"),9)
	if n<2:return
	b.box(a+dir*.55+side*.36+Vector3(0,.62,0),Vector3(.98,.72,.05),Color("5d7480"),way*Basis(Vector3.RIGHT,-.3)*Basis(Vector3.BACK,.12))
	b.box(a+dir*.55+side*.3+Vector3(0,1.02,0),Vector3(.7,.3,.04),DARK,way*Basis(Vector3.RIGHT,-.3)*Basis(Vector3.BACK,.12))
	b.box(a+dir*1.5+side*.34+Vector3(0,.6,0),Vector3(.86,.95,.035),RUST*.95,way*Basis(Vector3.RIGHT,-.32)*Basis(Vector3.BACK,-.2))
	for i in 3:b.rod(a+dir*(.3+i*.6)-side*.4+Vector3(0,low,0),a+dir*(.7+i*.5)+side*.16+Vector3(0,1.42,0),.03,STEEL*.85,5)
	if n<3:return
	b.tag=Vector2(0.,.3)
	for i in 5-worn:
		var h=.45+i*.2
		b.box(a+dir+side*(.43 if i%2 else -.36)+Vector3(0,h,0),Vector3(2.02,.17,.04),PINE*dice.randf_range(.65,.95),way*Basis(Vector3.BACK,[.16,-.2,.07,-.1,.22][i]))
	b.box(a+dir*1.02+side*.47+Vector3(0,.72,0),Vector3(.17,1.35,.04),PINE*.8,way*Basis(Vector3.BACK,.55))
	for x in [.2,1.8]:
		for h in [.5,.92]:b.box(a+dir*x+side*.462+Vector3(0,h,0),Vector3(.04,.04,.02),DARK,way)

# --- Cells ------------------------------------------------------------------------------

# A trench. The land has no holes, so it is painted on the ground the way the fixed eye would
# see it: the far wall, the bottom, and nothing of the near wall. next: whether the cells
# at +x, -x, +z, -z are dug as well. at: height of the ground at a point.
static func ditch(b,dice,c:Vector3,n:int,next:Array,at:Callable):
	b.tag=Vector2(5.,.1)
	var x0=-1. if next[1] else -.82
	var x1=1. if next[0] else .82
	var z0=-1. if next[3] else -.82
	var z1=1. if next[2] else .82
	const N:=4
	var flat=func(u0:float,u1:float,v0:float,v1:float,lift:float,near:Color,far:Color):
		for i in N:
			var xs=[lerpf(u0,u1,i/float(N)),lerpf(u0,u1,(i+1)/float(N))]
			var p=[]
			for q in [Vector2(xs[0],v0),Vector2(xs[0],v1),Vector2(xs[1],v1),Vector2(xs[1],v0)]:p.append(c+Vector3(q.x,at.call(q)+lift,q.y))
			b.quad(p[0],p[1],p[2],p[3],far.lerp(near,.5)*(.96+.05*(i%2)))
	var wall=0. if next[3] else .74
	# Bottom first, a puddle in it, then the walls that show.
	flat.call(x0,x1,z0+wall*.98,z1,.035,Color("2b1f16"),Color("231912"))
	# Water stands in it and goes on into the next one.
	flat.call(x0+(0. if next[1] else .3),x1-(0. if next[0] else .35),z0+(wall+.2 if wall>0. else 0.),z1-(0. if next[2] else .22),.042,Color("35434a"),Color("2f3d43"))
	if not next[3]:
		for k in 4:
			var tone=EARTH.lerp(Color("3a291c"),k/3.)
			flat.call(x0,x1,z0+wall*k/4.,z0+wall*(k+1)/4.,.04,tone,tone)
		for i in 7:
			var q=Vector2(lerpf(x0,x1,(i+dice.randf())/7.),z0+wall*dice.randf_range(.15,.8))
			b.box(c+Vector3(q.x,at.call(q)+.05,q.y),Vector3(dice.randf_range(.05,.12),.02,dice.randf_range(.05,.1)),STONE*dice.randf_range(.55,.85),Basis(Vector3.UP,dice.randf()*3.))
	if not next[1]:flat.call(x0,x0+.17,z0+wall*.5,z1,.045,EARTH*.66,EARTH*.6)
	if not next[0]:flat.call(x1-.17,x1,z0+wall*.5,z1,.045,EARTH*.7,EARTH*.64)
	# The spoil lies along the rim.
	var bank=func(p:Vector2,q:Vector2):
		for i in 5:
			var m=p.lerp(q,(i+.5)/5.)+Vector2(dice.randf_range(-.03,.03),dice.randf_range(-.03,.03))
			b.box(c+Vector3(m.x,at.call(m)+.03,m.y),Vector3(.46,.2,.26) if absf(p.y-q.y)<.1 else Vector3(.26,.2,.46),EARTH*dice.randf_range(.92,1.14),Basis(Vector3(dice.randf_range(-.2,.2),1.,dice.randf_range(-.2,.2)).normalized(),dice.randf_range(-.2,.2)))
	if not next[0]:bank.call(Vector2(.94,-1.),Vector2(.94,1.))
	if not next[1]:bank.call(Vector2(-.94,-1.),Vector2(-.94,1.))
	if not next[2]:bank.call(Vector2(-1.,.96),Vector2(1.,.96))
	if not next[3]:bank.call(Vector2(-1.,-.94),Vector2(1.,-.94))
	if n<2:return
	b.tag=Vector2(0.,.3)
	for i in 9:
		var q=Vector2(lerpf(x0+.2,x1-.2,(i%3+.5)/3.)+dice.randf_range(-.1,.1),lerpf(z0+wall+.12,z1-.1,(i/3+.5)/3.))
		var p=c+Vector3(q.x,at.call(q)+.02,q.y)
		b.rod(p,p+Vector3(dice.randf_range(-.08,.08),.3,-.12),.034,PINE*dice.randf_range(.6,.8),5,.004,false)

static func hut(b,dice,c:Vector3,out:Vector3,n:int,worn:int):
	var side=out.cross(Vector3.UP)
	var way=Basis(side,Vector3.UP,out)
	const R:=.86
	b.tag=Vector2(0.,.3)
	b.box(c+Vector3(0,.05,0),Vector3(1.86,.12,1.86),PINE*.5,way)
	for x in [-1.,1.]:
		for z in [-1.,1.]:b.box(c+side*R*x+out*R*z+Vector3(0,1.12,0),Vector3(.12,2.2,.12),LOG*1.15,way)
	for h in [.95,2.18]:
		for z in [-1.,1.]:
			if z<0. and h<1.:continue
			b.box(c+out*R*z+Vector3(0,h,0),Vector3(1.76,.09,.1),PINE*.55,way)
			b.box(c+side*R*z+Vector3(0,h,0),Vector3(.1,.09,1.76),PINE*.55,way)
	if n<2:return
	# Boards up to the sill all round but the doorway, then beside and above the look-outs.
	var face=func(m:Vector3,run:Vector3,from:float,to:float,skip:Array):
		var turn=Basis(run,Vector3.UP,run.cross(Vector3.UP))
		var rows=roundi((to-from)/.19)
		for i in rows:
			var h=from+.095+i*.19
			var gaps=skip.filter(func(q):return h>q[2] and h<q[3])
			var at=-.92
			for q in gaps+[[.92,2.,0.,9.]]:
				if q[0]-at>.04:b.box(c+m+run*(at+q[0])*.5+Vector3(0,h,0),Vector3(q[0]-at,.18,.04),PINE*dice.randf_range(.7,.96)*(1.-.08*worn),turn)
				at=q[1]
	var top=.95 if n<3 else 2.2
	face.call(out*(R+.07),side,.1,top,[[-.55,.55,1.05,1.7]])
	face.call(side*(R+.07),out,.1,top,[[-.45,.45,1.05,1.7]])
	face.call(-side*(R+.07),out,.1,top,[[-.45,.45,1.05,1.7]])
	face.call(-out*(R+.07),side,.1,top,[[-.42,.42,0.,1.98]])
	if n<4:return
	b.tag=Vector2(5.,.3)
	# A sheet roof that falls to the back, a lantern, a shelf under the window.
	var tilt=way*Basis(Vector3.RIGHT,-.14)
	for i in 10:b.box(c+side*(-1.1+.22*(i+.5))+Vector3(0,2.42+.016*(i%2),0),Vector3(.222,.03,2.36),TIN*([.78,1.][i%2])*(1. if i%4 else .8),tilt)
	b.box(c+out*(R+.16)+Vector3(0,.98,0),Vector3(1.2,.05,.2),PINE*.9,way)
	b.box(c+out*(R+.2)+side*.7+Vector3(0,1.98,0),Vector3(.12,.17,.12),Color("e8c46a"),way)
	b.box(c+out*(R+.2)+side*.7+Vector3(0,2.09,0),Vector3(.16,.05,.16),DARK,way)
	b.box(c-side*.5+out*(R+.12)+Vector3(0,.55,0),Vector3(.5,.32,.02),Color("a33a2c"),way)
	b.box(c-side*.5+out*(R+.132)+Vector3(0,.55,0),Vector3(.36,.06,.01),Color("e6ded0"),way)

static func well(b,dice,c:Vector3,out:Vector3,n:int,q:Dictionary):
	var side=out.cross(Vector3.UP)
	b.tag=Vector2(5.,.2)
	if n<2:
		for i in 12:
			var a=i*TAU/12.
			b.box(c+Vector3(cos(a)*.86,.06,sin(a)*.86),Vector3(.5,.26,.34),EARTH*dice.randf_range(.9,1.15),Basis(Vector3.UP,-a+PI*.5+dice.randf_range(-.2,.2)))
		b.rod(c,c+Vector3(0,.05,0),.68,Color("1c1510"),14)
		return
	var rows=4
	for r in rows:
		for i in 11:
			var a=(i+.5*(r%2))*TAU/11.
			b.box(c+Vector3(cos(a)*.6,.1+r*.19,sin(a)*.6),Vector3(.33,.19,.22),STONE*dice.randf_range(.78,1.12),Basis(Vector3.UP,-a+PI*.5))
	b.rod(c+Vector3(0,.3,0),c+Vector3(0,.5,0),.5,Color("10181b"),14)
	b.rod(c+Vector3(0,.5,0),c+Vector3(0,.505,0),.42,Color("2c4650"),14)
	for i in 14:
		var a=i*TAU/14.
		b.box(c+Vector3(cos(a)*.6,.8,sin(a)*.6),Vector3(.3,.07,.3),STONE*dice.randf_range(1.,1.2),Basis(Vector3.UP,-a+PI*.5))
	if n<3:return
	b.tag=Vector2(0.,.3)
	for s in [-1.,1.]:b.rod(c+side*.72*s+Vector3(0,-.1,0),c+side*.72*s+Vector3(0,1.95,0),.06,LOG*1.1,6)
	b.rod(c-side*.82+Vector3(0,1.42,0),c+side*.86+Vector3(0,1.42,0),.075,LOG*1.3,8)
	b.rod(c-side*.22+Vector3(0,1.42,0),c+side*.24+Vector3(0,1.42,0),.105,Color("cdb877"),9)
	b.rod(c+side*.86+Vector3(0,1.42,0),c+side*.9+Vector3(0,1.16,0),.025,DARK,5)
	b.rod(c+side*.88+Vector3(0,1.17,0),c+side*1.06+Vector3(0,1.17,0),.028,PINE,5)
	b.rod(c+Vector3(0,1.4,0),c+Vector3(0,1.08,0),.013,Color("cdb877"),4)
	b.rod(c+Vector3(0,.86,0),c+Vector3(0,1.08,0),.1,PINE*.72,8,.12)
	b.rod(c+Vector3(0,1.075,0),c+Vector3(0,1.082,0),.1,Color("3e6470"),8)
	var way=Basis(side,Vector3.UP,out)
	for s in [-1.,1.]:
		for i in 7:b.box(c+side*(-.87+i*.29)+out*.3*s+Vector3(0,2.02,0),Vector3(.28,.035,.78),PINE*dice.randf_range(.6,.82),way*Basis(Vector3.RIGHT,.62*s))
	b.box(c+Vector3(0,2.23,0),Vector3(2.1,.06,.09),LOG,way)

const TANK:=400.
static func tank(b,dice,c:Vector3,out:Vector3,n:int,q:Dictionary):
	var side=out.cross(Vector3.UP)
	b.tag=Vector2(0.,.3)
	for x in [-.58,.58]:
		for z in [-.58,.58]:b.rod(c+side*x+out*z+Vector3(0,-.2,0),c+side*x+out*z+Vector3(0,.72,0),.09,LOG*dice.randf_range(.95,1.15),6)
	for z in [-.58,.58]:b.rod(c-side*.6+out*z+Vector3(0,.15,0),c+side*.6+out*z+Vector3(0,.6,0),.04,LOG*1.2,5)
	var way=Basis(side,Vector3.UP,out)
	for i in 7:b.box(c+out*(-.72+i*.24)+Vector3(0,.76,0),Vector3(1.62,.07,.22),PINE*dice.randf_range(.6,.8),way)
	if n<2:return
	b.tag=Vector2(5.,.3)
	var body=Color("5f7f86")
	b.rod(c+Vector3(0,.8,0),c+Vector3(0,2.04,0),.68,body,16)
	for h in [.86,1.22,1.6,1.98]:b.rod(c+Vector3(0,h,0),c+Vector3(0,h+.05,0),.705,body*.78,16)
	# Open above under a funnel of sheet that leads the rain in.
	b.rod(c+Vector3(0,2.04,0),c+Vector3(0,2.24,0),.5,TIN*.9,14,.86,false)
	b.rod(c+Vector3(0,2.05,0),c+Vector3(0,2.055,0),.5,Color("1b2a2f"),12)
	var full=clampf(q.get("water",0.)/TANK,0.,1.)
	if full>.02:b.rod(c+Vector3(0,2.056,0),c+Vector3(0,2.06,0),.44*sqrt(full),Color("4f8296"),12)
	# The gauge and the tap in front.
	b.box(c-out*.7-side*.25+Vector3(0,1.42,0),Vector3(.09,1.02,.05),DARK,way)
	if full>.02:b.box(c-out*.73-side*.25+Vector3(0,.94+.48*full,0),Vector3(.05,.96*full,.03),Color("6fc3dc"),way)
	b.rod(c-out*.66+side*.12+Vector3(0,.94,0),c-out*.86+side*.12+Vector3(0,.94,0),.032,Color("b08a3a"),6)
	b.rod(c-out*.85+side*.12+Vector3(0,.95,0),c-out*.85+side*.12+Vector3(0,.84,0),.028,Color("b08a3a"),6)

static func shelf(b,dice,c:Vector3,out:Vector3,n:int,q:Dictionary):
	var side=out.cross(Vector3.UP)
	var way=Basis(side,Vector3.UP,out)
	b.tag=Vector2(0.,.3)
	for x in [-.74,.74]:
		for z in [-.17,.17]:b.box(c+side*x+out*z+Vector3(0,.92,0),Vector3(.06,1.84,.06),PINE*.62,way)
	var rows=[.12,.66,1.2,1.78]
	for h in (rows if n>1 else rows.slice(0,2)):b.box(c+Vector3(0,h,0),Vector3(1.56,.045,.42),PINE*dice.randf_range(.78,.95),way)
	if n<2:return
	b.box(c+out*.19+Vector3(0,.95,0),Vector3(1.6,.05,.025),PINE*.6,way*Basis(Vector3.BACK,.82))
	b.tag=Vector2(5.,.2)
	# As full as it is: jars, tins, boxes and sacks.
	var kept=q.get("store",[])
	var many=mini(15,2+kept.size()*2) if not kept.is_empty() else 0
	for i in many:
		var row=i%3
		var x=-.6+.3*(i/3)+dice.randf_range(-.04,.04)
		var p=c+side*x+Vector3(0,rows[row]+.022,0)
		match dice.randi()%4:
			0:b.rod(p,p+Vector3(0,.2,0),.07,[Color("8a3b2b"),Color("b98a3a"),Color("6f7f4d")][dice.randi()%3],8)
			1:b.rod(p,p+Vector3(0,.13,0),.06,TIN*1.05,8)
			2:b.box(p+Vector3(0,.12,0),Vector3(.24,.24,.26),Color("a98554")*dice.randf_range(.85,1.1),way*Basis(Vector3.UP,dice.randf_range(-.15,.15)))
			3:b.box(p+Vector3(0,.09,0),Vector3(.22,.18,.28),SACK*dice.randf_range(.8,1.05),way*Basis(Vector3.UP,dice.randf_range(-.3,.3)))

static func table(b,dice,c:Vector3,out:Vector3,n:int):
	var side=out.cross(Vector3.UP)
	var way=Basis(side,Vector3.UP,out)
	b.tag=Vector2(0.,.3)
	for x in [-.52,.52]:
		for z in [-.27,.27]:b.box(c+side*x+out*z+Vector3(0,.36,0),Vector3(.07,.72,.07),PINE*.62,way)
	for z in [-.27,.27]:b.box(c+out*z+Vector3(0,.66,0),Vector3(1.04,.08,.04),PINE*.66,way)
	for i in 5:b.box(c+out*(-.3+.15*i)+Vector3(0,.74,0),Vector3(1.3,.04,.146),PINE*dice.randf_range(.8,1.02),way)
	if n<2:return
	for s in [-1.,1.]:
		var p=c+side*s*.34-out*.62 if s<0. else c+side*.3-out*.66
		b.rod(p+Vector3(0,.42,0),p+Vector3(0,.47,0),.17,PINE*.85,9)
		for k in 3:
			var a=k*TAU/3.+s
			b.rod(p+Vector3(cos(a)*.16,0,sin(a)*.16),p+Vector3(cos(a)*.09,.43,sin(a)*.09),.024,PINE*.6,5)
	b.tag=Vector2(5.,.2)
	b.rod(c-side*.3-out*.1+Vector3(0,.76,0),c-side*.3-out*.1+Vector3(0,.82,0),.07,Color("9c6b4a"),9,.11)
	b.rod(c+side*.28-out*.12+Vector3(0,.76,0),c+side*.28-out*.12+Vector3(0,.82,0),.07,Color("9c6b4a"),9,.11)
	b.rod(c+side*.02+out*.12+Vector3(0,.76,0),c+side*.02+out*.12+Vector3(0,.98,0),.045,Color("5f7f5a"),7,.02)
	b.rod(c+side*.42+out*.16+Vector3(0,.76,0),c+side*.42+out*.16+Vector3(0,.87,0),.03,Color("e6dcc0"),6)
	b.box(c-side*.02+out*.02+Vector3(0,.762,0),Vector3(.34,.006,.5),Color("8a4f45"),way)

static func cot(b,dice,c:Vector3,out:Vector3,n:int):
	var along=Vector3(-out.z,0,out.x)
	var way=Basis(along,Vector3.UP,along.cross(Vector3.UP))
	b.tag=Vector2(0.,.3)
	for x in [-.95,.95]:
		var high=.86 if x>0. else .52
		for z in [-.42,.42]:b.box(c+along*x+out*z+Vector3(0,high*.5,0),Vector3(.07,high,.07),PINE*.6,way)
		for h in ([.5,.72] if x>0. else [.44]):b.box(c+along*x+Vector3(0,h,0),Vector3(.04,.13,.84),PINE*.78,way)
	for z in [-.42,.42]:b.box(c+out*z+Vector3(0,.28,0),Vector3(1.9,.1,.05),PINE*.66,way)
	for i in 7:b.box(c+along*(-.78+i*.26)+Vector3(0,.32,0),Vector3(.12,.03,.82),PINE*.85,way)
	if n<2:return
	b.tag=Vector2(5.,.1)
	b.box(c+Vector3(0,.4,0),Vector3(1.84,.15,.8),Color("cfc6b0"),way)
	b.box(c-along*.24+Vector3(0,.485,0),Vector3(1.34,.05,.86),Color("7c4a3e"),way)
	for k in 3:b.box(c-along*(-.2+.42*k)+Vector3(0,.512,0),Vector3(.07,.006,.862),Color("c9a35a"),way)
	b.box(c+along*.36+Vector3(0,.505,0),Vector3(.18,.03,.86),Color("d9d0bc"),way)
	b.box(c+along*.68+Vector3(0,.53,0),Vector3(.36,.12,.56),Color("e2dccb"),way*Basis(Vector3.UP,.05))

# A sheet iron stove with its pipe. Its fire is one of life/fires.gd.
static func stove(b,dice,c:Vector3,out:Vector3,n:int):
	var side=out.cross(Vector3.UP)
	var way=Basis(side,Vector3.UP,out)
	b.tag=Vector2(5.,.3)
	b.box(c+Vector3(0,.02,0),Vector3(.86,.04,.8),STONE*.8,way)
	for x in [-.21,.21]:
		for z in [-.17,.17]:b.box(c+side*x+out*z+Vector3(0,.12,0),Vector3(.05,.2,.05),DARK,way)
	b.box(c+Vector3(0,.48,0),Vector3(.54,.54,.46),Color("40464a"),way)
	b.box(c+Vector3(0,.77,0),Vector3(.62,.05,.54),Color("565e62"),way)
	b.box(c-out*.24+Vector3(0,.52,0),Vector3(.34,.28,.03),Color("2b2f32"),way)
	for i in 3:b.box(c-out*.258+Vector3(0,.45+i*.07,0),Vector3(.24,.03,.01),Color("120d0a"),way)
	b.box(c-out*.25+Vector3(0,.29,0),Vector3(.4,.08,.03),Color("353b3e"),way)
	b.rod(c-out*.28+side*.12+Vector3(0,.52,0),c-out*.28+side*.12+Vector3(0,.6,0),.014,TIN,4)
	if n<2:return
	b.rod(c+out*.1+Vector3(0,.78,0),c+out*.1+Vector3(0,1.9,0),.07,Color("4a5154"),8)
	for h in [1.1,1.5]:b.rod(c+out*.1+Vector3(0,h,0),c+out*.1+Vector3(0,h+.04,0),.08,DARK,8)
	b.rod(c+out*.1+Vector3(0,1.88,0),c+out*.42+Vector3(0,2.05,0),.07,Color("4a5154"),8)
	b.rod(c-side*.12-out*.05+Vector3(0,.8,0),c-side*.12-out*.05+Vector3(0,.95,0),.11,Color("6a7174"),9,.13)
	b.rod(c-side*.12-out*.05+Vector3(0,.95,0),c-side*.12-out*.05+Vector3(0,.965,0),.135,Color("7d8588"),9)
	b.tag=Vector2(0.,.3)
	for i in 5:b.rod(c+side*(.42+.02*(i%2))-out*.2+Vector3(0,.09+.1*(i/2)+.02*(i%2),0)+side*.1*(i%2),c+side*(.42+.02*(i%2))+out*.2+Vector3(0,.09+.1*(i/2)+.02*(i%2),0)+side*.1*(i%2),.05,LOG*dice.randf_range(1.,1.35),6)

static func flood(b,c:Vector3,out:Vector3,n:int,on:bool):
	var side=out.cross(Vector3.UP)
	var way=Basis(side,Vector3.UP,out)
	b.tag=Vector2(0.,.3)
	b.rod(c+Vector3(0,-.4,0),c+Vector3(0,3.7,0),.1,LOG*1.05,7,.085)
	for s in [-1.,1.]:b.rod(c+side*.55*s+Vector3(0,-.05,0),c+Vector3(0,1.,0),.045,LOG*.95,5)
	if n<2:return
	b.tag=Vector2(5.,.3)
	b.box(c+Vector3(0,3.55,0),Vector3(1.1,.08,.08),STEEL*.8,way)
	for s in [-1.,1.]:
		var turn=way*Basis(Vector3.UP,.22*s)*Basis(Vector3.RIGHT,.55)
		var p=c+side*.4*s+out*.14+Vector3(0,3.5,0)
		b.box(p,Vector3(.42,.32,.16),DARK,turn)
		b.box(p+turn*Vector3(0,0,.085),Vector3(.36,.26,.012),Color("fff2c4") if on else Color("aeb8b4"),turn)
	b.rod(c+out*.1+Vector3(0,3.4,0),c+out*.11+Vector3(0,.3,0),.018,Color("1c1f21"),4)
	b.box(c+out*.13+Vector3(0,1.3,0),Vector3(.2,.28,.1),Color("7d8588"),way)

const HUB:=5.3
static func turbine(b,c:Vector3,out:Vector3,n:int):
	b.tag=Vector2(0.,.3)
	b.box(c+Vector3(0,.04,0),Vector3(.6,.2,.6),CEMENT*.85)
	b.rod(c+Vector3(0,-.3,0),c+Vector3(0,HUB-.1,0),.11,LOG*1.05,8,.075)
	b.tag=Vector2(5.,.3)
	for i in 3:
		var a=i*TAU/3.+.5
		var foot=c+Vector3(cos(a)*.86,.05,sin(a)*.86)
		b.rod(foot,c+Vector3(0,3.7,0),.013,STEEL*.9,3)
		b.box(foot,Vector3(.09,.16,.09),DARK)
	if n<2:return
	for i in 11:b.box(c+out*.1+Vector3(0,.5+i*.4,0),Vector3(.3,.03,.03),STEEL*.8,Basis(out.cross(Vector3.UP),Vector3.UP,out))
	b.box(c+Vector3(0,1.1,0)-out*.13,Vector3(.26,.34,.14),Color("7d8588"),Basis(out.cross(Vector3.UP),Vector3.UP,out))

# The head of a wind wheel, turned into the wind, and its blades: they are nodes of their own
# (life/power.gd), looking along +x.
static func nacelle(b):
	b.tag=Vector2(5.,.3)
	b.rod(Vector3(-.3,0,0),Vector3(.36,0,0),.13,Color("5d7480"),9,.11)
	b.rod(Vector3(-.3,0,0),Vector3(-1.05,.05,0),.03,STEEL,5)
	b.box(Vector3(-1.12,.1,0),Vector3(.44,.42,.02),Color("a33a2c"))
	b.rod(Vector3(0,-.25,0),Vector3(0,0,0),.05,STEEL,6)

static func wheel(b,c:Vector3):
	var from=b.verts.size()
	blades(b)
	b.place(from,Vector3.ZERO,Basis(),Vector3(.42,0,0))
	nacelle(b)
	b.place(from,Vector3.ZERO,Basis(Vector3.UP,-.9),c+Vector3(0,HUB,0))

static func blades(b):
	b.tag=Vector2(5.,.3)
	b.rod(Vector3(-.05,0,0),Vector3(.1,0,0),.1,DARK,9,.03)
	for i in 3:
		var turn=Basis(Vector3.RIGHT,i*TAU/3.)
		b.box(turn*Vector3(0,.56,0),Vector3(.03,.98,.15),Color("cfd4d2"),turn*Basis(Vector3.UP,.42))
		b.box(turn*Vector3(0,.98,0),Vector3(.032,.14,.152),Color("a33a2c"),turn*Basis(Vector3.UP,.42))

# --- Underfoot --------------------------------------------------------------------------

static func deck(b,dice,c:Vector3,out:Vector3,at:Callable,worn:int):
	b.tag=Vector2(0.,.3)
	var run=Vector2(out.x,out.z)
	var over=run.orthogonal()
	for i in 9:
		if worn>1 and i%5==2:continue
		var m=over*(-.889+i*.222)
		var ends=[m-run*.995,m+run*.995]
		var tone=PINE*dice.randf_range(.66,.9)
		var p=[]
		for q in [ends[0]-over*.104,ends[1]-over*.104,ends[1]+over*.104,ends[0]+over*.104]:p.append(c+Vector3(q.x,at.call(q)+.075,q.y))
		if (p[1]-p[0]).cross(p[2]-p[0]).y>0.:b.quad(p[0],p[1],p[2],p[3],tone)
		else:b.quad(p[3],p[2],p[1],p[0],tone)
		for t in [-.9,0.,.9]:
			var q=m+run*t
			b.box(c+Vector3(q.x,at.call(q)+.078,q.y),Vector3(.03,.012,.03),DARK)
	b.tag=Vector2(5.,.1)

static func paving(b,dice,c:Vector3,at:Callable):
	b.tag=Vector2(5.,.2)
	for i in 5:
		for k in 5:
			var q=Vector2(-.8+i*.4+(.1 if k%2 else -.1),-.8+k*.4)+Vector2(dice.randf_range(-.02,.02),dice.randf_range(-.02,.02))
			q.x=clampf(q.x,-.82,.82)
			b.box(c+Vector3(q.x,at.call(q)+.005,q.y),Vector3(dice.randf_range(.33,.38),.12,dice.randf_range(.33,.37)),STONE*dice.randf_range(.82,1.16),Basis(Vector3(dice.randf_range(-.03,.03),1,dice.randf_range(-.03,.03)).normalized(),dice.randf_range(-.07,.07)))
