extends RefCounted
# City blocks for one chunk: apartment and office blocks, shops, parks, a plaza with a
# fountain and car parks, on the street grid of land.gd. Runs on the worker thread and
# only fills batches and solid lists. Each block is built by the chunk holding its
# centre, from a generator seeded by the block, so neighbouring chunks agree.
const L=preload("res://world/land.gd")
const Batch=preload("res://world/batch.gd")
const Flora=preload("res://world/flora.gd")
const Props=preload("res://world/props.gd")

const WALLS=["d9c9a9","cbb89c","e7ddcb","b9a68b","a9694f","8d9ba1","d3b58d","a09080","e1d3b1","c58a6a","9fa88f"]
const ROOF=5.
const WINDOW=6.
const STREET_CLEAR:=5.4

# Block (bx,by) spans [bx*BLOCK,(bx+1)*BLOCK] x [by*BLOCK,(by+1)*BLOCK] in the grid of
# a settlement with n blocks a side; it exists when all four streets around it do.
static func block_ok(bx:int,by:int,n:int)->bool:
	var b=L.BLOCK
	var v=maxf(absf(by*b),absf((by+1)*b))
	var u=maxf(absf(bx*b),absf((bx+1)*b))
	for k in [bx,bx+1]:
		if L.street_reach(k,n)<maxf(v,b):return false
	for k in [by,by+1]:
		if L.street_reach(k,n)<maxf(u,b):return false
	return true

# Every block of every city or town whose centre falls in the chunk.
static func fill(chunk):
	var seen={}
	var mid=chunk.origin+Vector2.ONE*chunk.SIZE*.5
	var c0=Vector2i(floori(mid.x/L.CELL),floori(mid.y/L.CELL))
	for dx in range(-1,2):
		for dy in range(-1,2):
			var c=L.node(c0.x+dx,c0.y+dy)
			if c.is_empty() or not c.has("blocks") or seen.has(c.cell) or c.p.distance_to(mid)>c.radius+chunk.SIZE:continue
			seen[c.cell]=true
			var n=c.blocks
			for bx in range(-n,n):
				for by in range(-n,n):
					var centre=L.from_city(c,Vector2(bx+.5,by+.5)*L.BLOCK)
					if not chunk.inside(centre) or not block_ok(bx,by,n):continue
					block(c,bx,by,chunk)

static func block(c:Dictionary,bx:int,by:int,chunk):
	var shadow:Batch=chunk.shadow
	var flat:Batch=chunk.flat
	var solids:Array=chunk.solids
	var rng=RandomNumberGenerator.new()
	rng.seed=hash(Vector4i(c.cell.x,c.cell.y,bx,by))
	var lo=Vector2(bx,by)*L.BLOCK+Vector2.ONE*STREET_CLEAR
	var size=L.BLOCK-STREET_CLEAR*2.
	var centre=Vector2(bx+.5,by+.5)*L.BLOCK
	var downtown=1.-clampf(centre.length()/(c.blocks*L.BLOCK),0.,1.)
	var chill=L.chill_at(L.from_city(c,centre),c.h,999.)
	shadow.chill=chill
	flat.chill=chill
	var city=c.size==4
	var roll=rng.randf()
	if bx==-1 and by==-1:
		plaza(c,lo,size,rng,shadow,flat,solids)
	elif city and roll<.12 and downtown<.8:
		park(c,lo,size,rng,shadow,flat,solids)
	elif not city or downtown<.3:
		# Neighbourhoods of detached houses with gardens, facing the streets on two sides.
		houses(c,lo,size,rng,chunk,chill)
	else:
		slab(c,lo,lo+Vector2.ONE*size,Color("9b968d"),flat,.05)
		var lot=size*.5
		for i in 2:
			for j in 2:
				var q0=lo+Vector2(i,j)*lot
				if rng.randf()<.1:
					parking(c,q0,lot,flat)
					continue
				var w=rng.randf_range(17.,lot-3.)
				var d=rng.randf_range(15.,lot-3.)
				# Push the building to the street corner of its lot.
				var at=q0+Vector2(lot,lot)*.5+Vector2((lot-w)*.5-1.2,(lot-d)*.5-1.2)*Vector2(1. if i==1 else -1.,1. if j==1 else -1.)
				var floors=3+int(rng.randf()*(1.+4.*downtown))
				var inward=Vector2(-1. if i==1 else 1.,-1. if j==1 else 1.)
				building(c,at,w,d,floors,rng,shadow,solids,inward.normalized())
				# Trees take back the courtyards.
				for k in rng.randi_range(0,2):
					var g=at+(Vector2(signf(inward.x)*(w*.5+rng.randf_range(2.,4.)),rng.randf_range(-.4,.4)*d) if rng.randf()<.5 else Vector2(rng.randf_range(-.4,.4)*w,signf(inward.y)*(d*.5+rng.randf_range(2.,4.))))
					if g.x<q0.x+1. or g.y<q0.y+1. or g.x>q0.x+lot-1. or g.y>q0.y+lot-1.:continue
					var gp=L.from_city(c,g)
					Flora.broadleaf(shadow,rng,gp,rng.randf_range(3.,6.))
					solids.append(Vector3(gp.x,gp.y,.23))
	shadow.chill=0.
	flat.chill=0.

# Four plots along each of the two long sides; a house at the front of each, a fence
# round the plot and a tree in the back garden.
static func houses(c:Dictionary,lo:Vector2,size:float,rng:RandomNumberGenerator,chunk,chill:float):
	var plots=4
	var w=size/plots
	var deep=size*.5
	for side in 2:
		for k in plots:
			var q0=lo+Vector2(k*w,side*deep)
			var front=1. if side==0 else -1.
			var street_y=q0.y if side==0 else q0.y+deep
			if rng.randf()<.08:continue
			var at=Vector2(q0.x+w*.5+rng.randf_range(-1.,1.),street_y+front*rng.randf_range(5.,7.5))
			var p=L.from_city(c,at)
			# Props.house has its doors on local ±z: turn it to face the street.
			chunk.props.append(Props.house(rng,p,c.angle,chill,c.size>=3))
			fence(c,q0,Vector2(w,deep),chunk.flat)
			if rng.randf()<.75:
				var tq=L.from_city(c,Vector2(q0.x+w*.5+rng.randf_range(-3.,3.),street_y+front*rng.randf_range(16.,deep-4.)))
				if rng.randf()<.6:Flora.broadleaf(chunk.shadow,rng,tq,rng.randf_range(3.5,6.))
				else:Flora.pine(chunk.shadow,rng,tq,rng.randf_range(4.,7.))
				chunk.solids.append(Vector3(tq.x,tq.y,.23))

static func fence(c:Dictionary,q0:Vector2,s:Vector2,b:Batch):
	var col=Color("c8b89a")
	var pts=[q0+Vector2(.4,.4),q0+Vector2(s.x-.4,.4),q0+Vector2(s.x-.4,s.y-.4),q0+Vector2(.4,s.y-.4)]
	for k in 4:
		var a=world3(c,pts[k],.55)
		var e=world3(c,pts[(k+1)%4],.55)
		b.box((a+e)*.5,Vector3(a.distance_to(e),.08,.06),col,Basis(Vector3.UP,-(c.angle+(0. if k%2==0 else PI*.5))))

static func y(c)->float:
	return c.h

static func world3(c:Dictionary,q:Vector2,lift:float)->Vector3:
	var p=L.from_city(c,q)
	return Vector3(p.x,(c.h if c.size==4 else L.y(p))+lift,p.y)

static func slab(c:Dictionary,a:Vector2,b:Vector2,col:Color,batch:Batch,lift:float):
	batch.quad(world3(c,Vector2(a.x,a.y),lift),world3(c,Vector2(b.x,a.y),lift),world3(c,Vector2(b.x,b.y),lift),world3(c,Vector2(a.x,b.y),lift),col)

static func ring(c:Dictionary,at:Vector2,half:Vector2,solids:Array,r:=1.5):
	# Circles just inside each wall, close enough that the car cannot slip between.
	for side in 4:
		var axis=side%2
		var sgn=1. if side<2 else -1.
		var length=half[1-axis]*2.
		var count=maxi(2,ceili(length/2.4))
		for k in count+1:
			var t=-half[1-axis]+length*k/count
			var q=at
			q[axis]+=sgn*(half[axis]-r)
			q[1-axis]+=t
			var p=L.from_city(c,q)
			solids.append(Vector3(p.x,p.y,r))

static func building(c:Dictionary,at:Vector2,w:float,d:float,floors:int,rng:RandomNumberGenerator,b:Batch,solids:Array,inward:=Vector2.ZERO):
	var from=b.verts.size()
	var storey=3.1
	var wall=Color(WALLS[rng.randi_range(0,WALLS.size()-1)])*rng.randf_range(.92,1.05)
	var glass=Color("2b3a44")
	var frame=wall.lightened(.25)
	var shop=floors>=3 and rng.randf()<.7
	# The world has fallen: some blocks lost their upper floors, some are only a shell.
	var state=rng.randf()
	var ruin=2 if state<.3 else (1 if state<.8 else 0)
	var standing=floors
	if ruin==2:standing=rng.randi_range(1,2)
	elif ruin==1:standing=maxi(2,floors-rng.randi_range(1,3))
	var height=standing*storey+(.6 if ruin==0 else 0.)
	# A ruined block has also lost one end: past split the walls stop low floors high.
	var split=w*.5
	var low=standing
	if ruin>0:
		split=w*rng.randf_range(-.1,.3)*(1. if ruin==1 else -1.)
		low=maxi(0,standing-rng.randi_range(1,3))
	b.tag=Vector2(ROOF,rng.randf())
	b.box(Vector3((split-w*.5)*.5,height*.5,0),Vector3(split+w*.5,height,d),wall)
	if split<w*.5:
		var lh=maxf(low*storey,.8)
		b.box(Vector3((split+w*.5)*.5,lh*.5,0),Vector3(w*.5-split,lh,d),wall*.95)
		# Floor slabs sticking out of the break, and the heap they made below.
		for f in range(low,standing):
			b.box(Vector3(split+rng.randf_range(.3,1.6),(f+1)*storey-.15,rng.randf_range(-.2,.2)*d),Vector3(rng.randf_range(1.,3.),.3,d*rng.randf_range(.4,.9)),Color("9a958c"),Basis(Vector3.FORWARD,rng.randf_range(-.35,.1)))
		for k in rng.randi_range(4,7):
			var size=Vector3(rng.randf_range(2.,5.),rng.randf_range(.6,2.),rng.randf_range(2.,5.))
			b.box(Vector3(rng.randf_range(split,w*.5),lh+size.y*.3,rng.randf_range(-.4,.4)*d),size,Color("8d877d")*rng.randf_range(.8,1.1),Basis(Vector3(rng.randf_range(-1,1),2.,rng.randf_range(-1,1)).normalized(),rng.randf_range(0.,TAU)))
	if ruin==0:
		b.box(Vector3(0,height+.15,0),Vector3(w+.5,.3,d+.5),frame)
		for s in [-1,1]:
			b.box(Vector3(0,height+.6,s*(d*.5-.1)),Vector3(w,.6,.2),wall*.9)
			b.box(Vector3(s*(w*.5-.1),height+.6,0),Vector3(.2,.6,d),wall*.9)
		# Roof clutter: a stair house, tanks and units.
		b.box(Vector3(rng.randf_range(-w,w)*.25,height+1.3,rng.randf_range(-d,d)*.25),Vector3(3.2,2.6,3.6),wall*.85)
		for k in rng.randi_range(1,3):
			b.box(Vector3(rng.randf_range(-w,w)*.35,height+.55,rng.randf_range(-d,d)*.35),Vector3(1.4,1.,1.1),Color("8a8f93"))
	else:
		# Jagged stumps of the fallen floors along the walls, a few bare columns.
		var lost=maxf(2.5,(floors-standing)*storey*.7)
		for k in rng.randi_range(5,9):
			var side=rng.randi_range(0,3)
			var along=rng.randf_range(-.5,.5)
			var piece=rng.randf_range(1.5,6.)
			var tall=rng.randf_range(.6,lost)
			var q=Vector3(lerpf(-w*.5+1.,split-1.,along+.5),0,(d*.5-.2)*(1 if side==0 else -1)) if side<2 else Vector3(split-.2 if side==2 else -w*.5+.2,0,along*d)
			var size=Vector3(piece,tall,.4) if side<2 else Vector3(.4,tall,piece)
			b.box(q+Vector3.UP*(height+tall*.5),size,wall*rng.randf_range(.8,.95))
		for k in rng.randi_range(0,3):
			var tall=rng.randf_range(1.,lost+2.)
			b.box(Vector3(rng.randf_range(-w*.5+1.,split-1.),height+tall*.5,rng.randf_range(-.4,.4)*d),Vector3(.5,tall,.5),wall*.85)
		# Broken slabs and debris lying on what is left.
		for k in rng.randi_range(3,7):
			var size=Vector3(rng.randf_range(1.,4.),rng.randf_range(.3,1.2),rng.randf_range(1.,3.5))
			b.box(Vector3(rng.randf_range(-w*.5+1.,split-1.),height+size.y*.4,rng.randf_range(-.4,.4)*d),size,Color("8d877d")*rng.randf_range(.8,1.1),Basis(Vector3(rng.randf_range(-1,1),1.,rng.randf_range(-1,1)).normalized(),rng.randf_range(0.,TAU)))
	# Rubble spilled at the foot of the walls, most of it on the courtyard side.
	b.tag=Vector2.ZERO
	for k in 3+ruin*6:
		var out=inward if rng.randf()<.7 and inward!=Vector2.ZERO else Vector2.from_angle(rng.randf_range(0.,TAU))
		var reach=rng.randf_range(.3,1.+ruin*1.4)
		var q=Vector2(signf(out.x)*(w*.5+reach),rng.randf_range(-.45,.45)*d) if rng.randf()<.5 else Vector2(rng.randf_range(-.45,.45)*w,signf(out.y)*(d*.5+reach))
		var size=Vector3(rng.randf_range(.4,1.6),rng.randf_range(.2,.7),rng.randf_range(.4,1.4))
		b.box(Vector3(q.x,size.y*.35,q.y),size,Color("8a847a")*rng.randf_range(.75,1.1),Basis(Vector3.UP,rng.randf_range(0.,TAU)))
	b.tag=Vector2(ROOF,rng.randf())
	floors=standing
	if shop:
		b.box(Vector3(0,1.75,0),Vector3(w+.3,3.5,d+.3),Color(["3e4a52","6b3b33","2f4a3a","4b4038"][rng.randi_range(0,3)]))
		b.box(Vector3(0,3.6,0),Vector3(w+.9,.25,d+.9),frame)
	# Windows on every face, all dark; some panes broken.
	for face in 4:
		var axis=face%2
		var sgn=1. if face<2 else -1.
		var span=w if axis==1 else d
		var depth=(d if axis==1 else w)*.5+.07
		var count=maxi(1,int((span-2.)/3.3))
		for f in floors:
			if f==0 and shop:
				b.tag=Vector2(WINDOW,rng.randf())
				window(b,axis,sgn,depth+.2,0.,1.6,span-2.,2.2,glass.lightened(.15))
				continue
			for k in count:
				var t=(k-(count-1)*.5)*(span-2.)/count
				if f>=low and ((axis==1 and t>split-1.) or (axis==0 and sgn>0.)):continue
				b.tag=Vector2(WINDOW,rng.randf())
				window(b,axis,sgn,depth,t,f*storey+1.7,1.3,1.6,glass)
		if not shop:
			b.tag=Vector2.ZERO
			window(b,axis,sgn,depth+.01,0.,1.2,1.5,2.4,Color("4a3a30"))
	b.tag=Vector2.ZERO
	b.place(from,Vector3.ZERO,Basis(Vector3.UP,-c.angle),world3(c,at,0.))
	ring(c,at,Vector2(w,d)*.5,solids)

# A flat panel on one face: axis 1 faces along city y (sgn side), axis 0 along x.
static func window(b:Batch,axis:int,sgn:float,depth:float,t:float,mid:float,width:float,tall:float,col:Color):
	var lo=mid-tall*.5
	var hi=mid+tall*.5
	var a:Vector3
	var e:Vector3
	if axis==1:
		a=Vector3(t-width*.5,0,sgn*depth)
		e=Vector3(t+width*.5,0,sgn*depth)
	else:
		a=Vector3(sgn*depth,0,t+width*.5)
		e=Vector3(sgn*depth,0,t-width*.5)
	if sgn<0.:
		var swap=a
		a=e
		e=swap
	b.quad(a+Vector3.UP*lo,e+Vector3.UP*lo,e+Vector3.UP*hi,a+Vector3.UP*hi,col)

static func park(c:Dictionary,lo:Vector2,size:float,rng:RandomNumberGenerator,shadow:Batch,flat:Batch,solids:Array):
	var mid=lo+Vector2.ONE*size*.5
	slab(c,mid-Vector2(size*.5,1.6),mid+Vector2(size*.5,1.6),Color("b9ab92"),flat,.04)
	slab(c,mid-Vector2(1.6,size*.5),mid+Vector2(1.6,size*.5),Color("b9ab92"),flat,.04)
	for i in 6:
		for j in 6:
			var q=lo+Vector2(i+.5,j+.5)*size/6.+Vector2(rng.randf_range(-2.,2.),rng.randf_range(-2.,2.))
			if absf(q.x-mid.x)<4. or absf(q.y-mid.y)<4. or rng.randf()<.35:continue
			var p=L.from_city(c,q)
			if rng.randf()<.6:Flora.broadleaf(shadow,rng,p,rng.randf_range(4.,7.))
			else:Flora.pine(shadow,rng,p,rng.randf_range(5.,8.))
			solids.append(Vector3(p.x,p.y,.23))

static func plaza(c:Dictionary,lo:Vector2,size:float,rng:RandomNumberGenerator,shadow:Batch,flat:Batch,solids:Array):
	slab(c,lo,lo+Vector2.ONE*size,Color("c4b59b"),flat,.05)
	var mid=lo+Vector2.ONE*size*.5
	for k in 8:
		var a=k*TAU/8.
		slab(c,mid+Vector2.from_angle(a)*11.-Vector2.ONE*.8,mid+Vector2.from_angle(a)*11.+Vector2.ONE*.8,Color("8f8577"),flat,.06)
	var at=world3(c,mid,0.)
	shadow.tag=Vector2(ROOF,.5)
	shadow.rod(at,at+Vector3.UP*.7,4.2,Color("9d958a"),16)
	shadow.tag=Vector2.ZERO
	shadow.rod(at+Vector3.UP*.71,at+Vector3.UP*.72,3.8,Color("4f86a3"),16)
	shadow.rod(at,at+Vector3.UP*2.4,.6,Color("a59c90"),8)
	shadow.rod(at+Vector3.UP*2.4,at+Vector3.UP*2.6,1.3,Color("a59c90"),10)
	var p=L.from_city(c,mid)
	solids.append(Vector3(p.x,p.y,4.3))
	for k in 4:
		var q=L.from_city(c,mid+Vector2.from_angle(k*TAU/4.+.4)*19.)
		Flora.broadleaf(shadow,rng,q,rng.randf_range(4.5,6.))
		solids.append(Vector3(q.x,q.y,.23))

static func parking(c:Dictionary,q0:Vector2,lot:float,flat:Batch):
	slab(c,q0+Vector2.ONE*.8,q0+Vector2.ONE*(lot-.8),Color("6d6a66"),flat,.07)
	for k in 7:
		var x=q0.x+3.+k*(lot-6.)/6.
		slab(c,Vector2(x-.07,q0.y+2.),Vector2(x+.07,q0.y+7.),Color("e6e2d6"),flat,.08)
		slab(c,Vector2(x-.07,q0.y+lot-7.),Vector2(x+.07,q0.y+lot-2.),Color("e6e2d6"),flat,.08)
