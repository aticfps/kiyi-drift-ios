extends RefCounted
# What stands on the blocks of a city (streets: world/cityplan.gd). In the middle houses
# share their side walls and close every block around a courtyard; further out they stand
# apart, and at the edge small houses keep their gardens. Every quarter has its park and
# some of its school, library, market and other public buildings.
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
	var uses=special(town,q,rng)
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
	var rich=.35+.5*Plan.h(town,x,y,6)
	for n in order.size():
		var r:Rect2=blocks[order[n]][0]
		var m=blocks[order[n]][1]
		var plot=Rect2(r.position+Vector2(m[0],m[2]),r.size-Vector2(m[0]+m[1],m[2]+m[3]))
		var s={"out":out,"rng":rng,"plot":plot,"avenue":[m[3]>Plan.FRONT+.1,m[0]>Plan.FRONT+.1,m[2]>Plan.FRONT+.1,m[1]>Plan.FRONT+.1],"kind":q.kind,"rich":clampf(rich+rng.randf_range(-.18,.18),0.,1.),"style":town.style}
		var use=uses[n] if n<uses.size() else ""
		if use!="":public(s,use)
		else:
			match q.kind:
				"core","mid":closed(s)
				"outer":apart(s)
				"estate":slabs(s)
				"works":halls(s)
				_:gardens(s,q.ring)
	wrecks(town,q,out,rng)
	return out

static func special(town:Dictionary,q:Dictionary,rng:RandomNumberGenerator)->Array:
	if q.kind=="core":
		# The old caravanserai is still there in some cities, a grand hotel in most.
		var more={Vector2i(-1,-1):["han"] if Plan.h(town,0,0,25)<.55 else [],Vector2i(0,0):["hotel"] if Plan.h(town,0,0,27)<.7 else []}.get(Vector2i(q.x,q.y),[])
		return {Vector2i(0,0):["square","townhall","library"],Vector2i(-1,0):["market","park","health"],Vector2i(0,-1):["police","market","park"],Vector2i(-1,-1):["school","park","fire"]}[Vector2i(q.x,q.y)]+more
	var turn=int(Plan.h(town,q.x,q.y,7)*4.)
	match q.kind:
		"mid":return ["park",["school","health","school","market"][turn],["library","health","fire","police"][turn],["parking","","parking",""][turn]]
		"outer":return ["park",["school","library","market","school"][turn]]
		"estate":return ["park",["school","market","school","health"][turn]]
		"works":return ["parking"]
	return [["market","","school","park"][turn]]

# A front along one side of a plot. at: middle of the front line.
static func put(s:Dictionary,k:String,at:Vector2,turn:int,w:float,d:float,more:={})->Dictionary:
	var o={"k":k,"p":at-FACE[turn]*d*.5,"turn":turn,"w":w,"d":d,"seed":s.rng.randi(),"rich":s.rich,"style":s.style,"avenue":s.avenue[turn]}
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

# Attached houses along one side, from inset to inset. Some plots are empty.
static func row(s:Dictionary,turn:int,inset:float,skip:float,low:int,high:int,shops:float):
	var rng:RandomNumberGenerator=s.rng
	var e=side(s.plot,turn)
	var length=e[2]-inset*2.
	var list=[]
	var t=0.
	while length-t>=BAY*3.-.01:
		var most=floori((length-t+.01)/BAY)
		var n=mini([3,4,4,5,5,6][rng.randi_range(0,5)],most)
		if most-n>0 and most-n<3:n=most if most<=6 else most-3
		list.append([t,n*BAY,rng.randf()>=skip])
		t+=n*BAY
	# What is left over opens a way into the courtyard, or is shared by both ends.
	var rest=length-t
	var from=rng.randi_range(0,list.size()) if rest>2.2 else -1
	for k in list.size():
		list[k][0]+=inset+(rest*.5 if from<0 else (rest if k>=from else 0.))
	for k in list.size():
		var o=list[k]
		var at:Vector2=e[0]+e[1]*(o[0]+o[1]*.5)
		if not o[2]:
			var d=6.5
			if o[1]>=12.:s.out.append({"k":"open","kind":(["park","garden","parking","playground"] if s.rich>.55 else ["parking","garages","ruin","ruin"])[rng.randi_range(0,3)],"p":at-FACE[turn]*d,"turn":turn,"seed":rng.randi(),"rich":s.rich})
			continue
		var left=k>0 and list[k-1][2] and o[0]-list[k-1][0]-list[k-1][1]<.1
		var right=k<list.size()-1 and list[k+1][2] and list[k+1][0]-o[0]-o[1]<.1
		var busy=shops if not s.avenue[turn] else minf(1.,shops+.4)
		var tall=rng.randi_range(low,high)+(1 if s.avenue[turn] and rng.randf()<.5 else 0)
		put(s,"flats",at,turn,o[1],DEEP,{"floors":tall,"shops":busy,"left":left,"right":right})

# A block closed all round, with a courtyard inside.
static func closed(s:Dictionary):
	var size:Vector2=s.plot.size
	var core=s.kind=="core"
	var long=0 if size.x>=size.y else 1
	var skip=.03 if core else .12
	for turn in [long,long+2]:row(s,turn,0.,skip,4 if core else 3,6 if core else 5,.8 if core else .3)
	var across=size.y if long==0 else size.x
	if across-DEEP*2.>BAY*5.:
		for turn in [1-long,3-long]:
			if s.rng.randf()<(.92 if core else .6):row(s,turn,DEEP+BAY,skip,3,5 if core else 4,.5 if core else .15)
	yard(s,DEEP)

# What fills the inside of a block.
static func yard(s:Dictionary,deep:float):
	var rng:RandomNumberGenerator=s.rng
	var r:Rect2=s.plot.grow(-deep-1.2)
	if minf(r.size.x,r.size.y)<9.:return
	var nx=maxi(1,floori(r.size.x/13.))
	var nz=maxi(1,floori(r.size.y/13.))
	for i in nx:
		for j in nz:
			if rng.randf()<.22:continue
			var at=r.position+Vector2((i+.5)/nx*r.size.x,(j+.5)/nz*r.size.y)
			var list=["park","garden","garden","playground","parking"] if s.rich>.5 else ["garages","parking","garden","garden","ruin"]
			s.out.append({"k":"open","kind":list[rng.randi_range(0,4)],"p":at,"turn":0 if r.size.x>=r.size.y else 1,"seed":rng.randi(),"rich":s.rich})

# Blocks of flats standing on their own, a strip of green around each.
static func apart(s:Dictionary):
	var rng:RandomNumberGenerator=s.rng
	var long=0 if s.plot.size.x>=s.plot.size.y else 1
	for turn in [long,long+2]:
		var e=side(s.plot,turn)
		var t=rng.randf_range(0.,3.)
		while true:
			var w=BAY*rng.randi_range(4,5)
			if t+w>e[2]:break
			var at=e[0]+e[1]*(t+w*.5)-FACE[turn]*3.4
			if rng.randf()<.8:put(s,"flats",at,turn,w,12.,{"floors":rng.randi_range(2,4),"shops":.45 if s.avenue[turn] else .06,"left":false,"right":false})
			elif rng.randf()<.7:s.out.append({"k":"open","kind":["park","garden","ruin"][rng.randi_range(0,2)],"p":at-FACE[turn]*4.,"turn":turn,"seed":rng.randi(),"rich":s.rich})
			t+=w+rng.randf_range(4.8,7.5)
	yard(s,16.5)
	greenery(s,s.plot,5)

# Rows of high blocks on open ground.
static func slabs(s:Dictionary):
	var rng:RandomNumberGenerator=s.rng
	var turn=0 if s.plot.size.x>=s.plot.size.y else 1
	var e=side(s.plot,turn)
	var depth=s.plot.size.y if turn==0 else s.plot.size.x
	var rows=maxi(1,floori((depth-14.)/31.)+1)
	var floors=rng.randi_range(5,7)
	for r in rows:
		var back=2.+(depth-17.)*(float(r)/maxf(1.,rows-1.))
		var t=4.
		while t+19.5<e[2]:
			var at=e[0]+e[1]*(t+9.75)-FACE[turn]*back
			put(s,"flats",at,turn,19.5,13.,{"floors":floors,"shops":.7 if r==0 and s.avenue[turn] else 0.,"left":false,"right":false,"same":int(s.plot.position.x)})
			if r<rows-1 and rng.randf()<.75:
				s.out.append({"k":"open","kind":["parking","playground","park","parking"][rng.randi_range(0,3)],"p":at-FACE[turn]*22.,"turn":turn,"seed":rng.randi(),"rich":s.rich})
			t+=19.5+rng.randf_range(8.,11.)
	greenery(s,s.plot,12)

static func halls(s:Dictionary):
	var rng:RandomNumberGenerator=s.rng
	var long=0 if s.plot.size.x>=s.plot.size.y else 1
	for turn in [long,long+2]:
		var e=side(s.plot,turn)
		var t=2.
		while true:
			var kind=["mill","depot","garage","mill","garage"][rng.randi_range(0,4)]
			var w=BAY*(4. if kind=="garage" else rng.randi_range(6,8))
			var d=10. if kind=="garage" else rng.randf_range(14.,17.)
			if t+w>e[2]-1.:break
			var at=e[0]+e[1]*(t+w*.5)-FACE[turn]*(5. if kind!="garage" else 2.5)
			if rng.randf()<.86:put(s,"hall",at,turn,w,d,{"kind":kind})
			if rng.randf()<.5:s.out.append({"k":"truck","p":at-FACE[turn]*(d+5.),"turn":turn,"seed":rng.randi()})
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
	var at=e[0]+e[1]*e[2]*.5
	var back=plot.size.y if turn%2==0 else plot.size.x
	match use:
		"stadium","fair","zoo","otogar","han":Sights.lay(s,use,plot,turn)
		"school","health","police","fire","townhall","market","library","hotel":
			var size={"school":[32.5,14.],"health":[26.,14.],"police":[19.5,13.],"fire":[22.75,13.],"townhall":[22.75,14.],"market":[22.75,15.],"library":[19.5,13.],"hotel":[22.75,14.]}[use]
			var w=minf(size[0],floorf((e[2]-1.)/BAY)*BAY)
			var deep=minf(8.,maxf(1.,back-size[1]-16.))
			put(s,"hall" if use=="market" else "civic",at-FACE[turn]*deep,turn,w,size[1],{"kind":use})
			# Open ground on both sides and behind.
			for k in floori(e[2]/13.):
				for r in floori((back-1.)/13.):
					var q=e[0]+e[1]*13.*(k+.5+(e[2]/13.-floorf(e[2]/13.))*.5)-FACE[turn]*13.*(r+.5)
					var v=q-(at-FACE[turn]*(deep+size[1]*.5))
					if absf(v.dot(e[1]))<w*.5+7. and absf(v.dot(FACE[turn]))<size[1]*.5+7.:continue
					var list={"school":["playground","park","square"],"library":["square","park","park"],"market":["parking","parking","parking"],"townhall":["square","park","square"],"hotel":["parking","park","square"]}.get(use,["parking","park","square"])
					if rng.randf()<.8:s.out.append({"k":"open","kind":list[rng.randi_range(0,2)],"p":q,"turn":turn,"seed":rng.randi(),"rich":s.rich})
			if use in ["police","fire","school"]:s.out.append({"k":"service","kind":{"police":"police","fire":"fire","school":"city"}[use],"p":at-FACE[turn]*(deep-4.2)+e[1]*(w*.5+3.),"turn":turn,"seed":rng.randi()})
			greenery(s,plot,4)
		"park":park(s,plot)
		"square":plaza(s,plot)
		_:
			var nx=maxi(1,floori(plot.size.x/13.5))
			var nz=maxi(1,floori(plot.size.y/13.5))
			for i in nx:
				for j in nz:
					var q=plot.position+Vector2((i+.5)/nx*plot.size.x,(j+.5)/nz*plot.size.y)
					s.out.append({"k":"open","kind":use,"p":q,"turn":turn,"seed":rng.randi(),"rich":s.rich})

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

# Cars left standing on the avenues: people tried to get out along them.
static func wrecks(town:Dictionary,q:Dictionary,out:Array,rng:RandomNumberGenerator):
	for axis in 2:
		var t=rng.randf_range(16.,40.)
		while t<Plan.PITCH-16.:
			var at=Vector2(q.rect.position.x+rng.randf_range(-5.4,5.4),q.rect.position.y+t)
			var way=PI*.5
			if axis==1:
				at=Vector2(q.rect.position.x+t,q.rect.position.y+rng.randf_range(-5.4,5.4))
				way=0.
			out.append({"k":"wreck","p":at,"turn":0,"way":way+(rng.randf_range(-.25,.25) if rng.randf()<.7 else rng.randf()*TAU)+(PI if rng.randf()<.5 else 0.),"seed":rng.randi()})
			t+=rng.randf_range(20.,64.)

# --- Building it ------------------------------------------------------------------------

# Everything of the city whose centre lies in this chunk. Footprints reach beyond it, so
# nothing grows through the floor of a house next door.
static func build(chunk,town:Dictionary):
	var middle=(chunk.origin+Vector2.ONE*32.-town.p).rotated(-town.angle)
	var area=Rect2(chunk.origin,Vector2.ONE*chunk.SIZE)
	for x in range(floori((middle.x-60.)/Plan.PITCH),floori((middle.x+60.)/Plan.PITCH)+1):
		for y in range(floori((middle.y-60.)/Plan.PITCH),floori((middle.y+60.)/Plan.PITCH)+1):
			for o in pieces(town,x,y):
				if absf(o.p.x-middle.x)>66. or absf(o.p.y-middle.y)>66.:continue
				var p=town.p+o.p.rotated(town.angle)
				if not area.grow(20.).has_point(p):continue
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
			if absf(road[0])<6.6:return false
			var h=L.y(q,road)
			low=minf(low,h)
			high=maxf(high,h)
	return high-low<1.7

static func spec_of(o:Dictionary)->Dictionary:
	var rng=RandomNumberGenerator.new()
	rng.seed=o.seed
	match o.k:
		"flats":
			var s=Building.flats(rng,o.w,o.d,o.floors,o.shops,o.left,o.right)
			if o.has("same"):
				# One contractor, one paint for the whole estate.
				var paint=RandomNumberGenerator.new()
				paint.seed=o.same
				s.wall=Color(Building.RENDER[paint.randi_range(0,Building.RENDER.size()-1)])
				s.trim=s.wall.lerp(Color(Building.RENDER[paint.randi_range(0,Building.RENDER.size()-1)])*.8,.7)
				s.top="flat"
				s.rail=paint.randi_range(0,3)
			return s
		"house":return Building.house(rng,o.style,o.rich,o.w,o.d)
		"hall":return Building.hall(rng,o.kind,o.w,o.d)
	return Building.civic(rng,o.kind,o.w,o.d)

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
	elif state<.4:Street.flatten(b,start)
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
		"tree":
			if absf(L.road_at(p)[0])<6.9 or covered(chunk,p,1.1):return
			chunk.rng.seed=o.seed
			chunk.grow(p,o.h,Flora.BROAD,chill)
			chunk.solids.append(Vector3(p.x,p.y,.25))
		"wreck":
			var road=L.road_at(p)
			if absf(road[0])>3.9 or chunk.on_forecourt(p):return
			vehicle(chunk,town,rng,p,o.way+town.angle,.5,Decay.condition_at(p))
		"truck":
			if covered(chunk,p,2.4) or absf(L.road_at(p)[0])<8.:return
			Fleet.park(chunk,p,yaw+(PI if rng.randf()<.5 else 0.),["truck","loader","tow","semi"][rng.randi_range(0,3)],Decay.condition_at(p))
		"service":
			if covered(chunk,p,1.6):return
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
	if absf(L.road_at(p)[0])<6.6 or L.dist(p)<4.:return
	var wear=Decay.condition_at(p)
	var b=chunk.shadow
	var old=b.tag
	var from=b.verts.size()
	b.tag=Vector2(5.,.1)
	match o.k:
		"paving":
			paving(chunk,p,yaw,o.seed,o.size)
		"walk":
			var f=chunk.flat
			var was=f.tag
			f.tag=Vector2(5.,.1)
			var way=town.angle+o.way
			var along=Vector2.from_angle(way)*(o.long*.5+.25)
			var across=Vector2.from_angle(way+PI*.5)*o.wide*.5
			var c=[p-along+across,p+along+across,p+along-across,p-along-across].map(func(q):return L.xyz(q)+Vector3.UP*.06)
			f.quad(c[0],c[1],c[2],c[3],Color("a8987a")*(1.-.12*wear))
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
	var n=7
	var y=PackedFloat32Array()
	for j in n+1:
		for i in n+1:y.append(L.y(p+((Vector2(i,j)/n-Vector2(.5,.5))*size).rotated(yaw))+.1)
	for j in n:
		for i in n:
			var c=[Vector2i(i,j+1),Vector2i(i+1,j+1),Vector2i(i+1,j),Vector2i(i,j)].map(func(k):
				var q=p+((Vector2(k)/n-Vector2(.5,.5))*size).rotated(yaw)
				return Vector3(q.x,y[k.y*(n+1)+k.x],q.y))
			# One colour for all slabs: two that are nearly alike fall on different entries of the palette.
			b.quad(c[0],c[1],c[2],c[3],Color("8d8371"))
			var middle=(c[0]+c[2])*.5
			for k in 4:c[k]=middle+(c[k]-middle)*.94+Vector3.UP*.025
			# Now and then one is broken out.
			if L.hash2(i*7+j,seed&1023,77)<.96:b.quad(c[0],c[1],c[2],c[3],Color("b9ac92"))
	b.tag=old

static func covered(chunk,p:Vector2,room:float)->bool:
	for f in chunk.footprints:
		var v=(p-f[0]).rotated(-f[1]).abs()
		if v.x<f[2]+room and v.y<f[3]+room:return true
	return false
