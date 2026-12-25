extends RefCounted
# What he sees of a house from inside it. Walls end his view, doors and windows let it through;
# a room he has not looked into is dark, one he knows is dim, and nobody shows whom he does not
# see. world/sight.gdshaderinc draws it, sees() answers the same question for the living.
#
# Everything in the house's own frame (world/plans.gd). Once around him, for TURNS directions,
# stands one over the distance to the nearest wall; the rooms lie in a small picture.
const Plans=preload("res://world/plans.gd")
const Rooms=preload("res://world/rooms.gd")
const TURNS:=512
const CELL:=.125
# A look over this much of a room and he knows it.
const ENOUGH:=.55
const OPENING:=5.

var house
# Building -> floor -> rooms he knows, one bit each. Kept in the save.
var known={}
# How much of all this applies: 0 outdoors, 1 inside.
var power:=0.
var reach:=0.
var eye:=Vector2.INF
var walls=[]
# Doors and windows of the floor: [end, other end, how far open, how it is asked for].
var ways=[]
var round_:=PackedFloat32Array()
var of=null
# For each room how much of it he has seen, as it is and as it is shown, and points to look for.
var share:=PackedFloat32Array()
var shade:=PackedFloat32Array()
var spots=[]
var rects=[]
var frame_=[Vector2.ZERO,0.,Vector2.ONE]
var rim:=ImageTexture.new()
var map:=ImageTexture.new()
var drawn:Image
# Stretches of wall (world/rooms.gd): what each hides as far as it stands before it, whether it
# is down, and how high it is shown.
var rows={}
var behind=[]
var low=PackedByteArray()
var high:=PackedFloat32Array()
var highs:=ImageTexture.new()
var lean:=Vector2.ZERO
var turn:=0
# Those he sees on this floor.
var met=[]
var room:=-1
# As high as world/cutaway.gd leaves the walls of a house he stands behind.
const SAWN:=.335
var fed:=false
static var cosines:=PackedFloat32Array()
static var sines:=PackedFloat32Array()

func setup(to):
	house=to
	if cosines.is_empty():
		for i in TURNS:
			cosines.append(cos(i*TAU/TURNS))
			sines.append(sin(i*TAU/TURNS))
	round_.resize(TURNS)
	rim.set_image(Image.create(TURNS,1,false,Image.FORMAT_RH))
	highs.set_image(Image.create(256,1,false,Image.FORMAT_L8))
	map.set_image(Image.create(4,4,false,Image.FORMAT_L8))

func clear():
	known={}
	power=0.
	of=null

func bits(key,f:int)->int:
	return int(known.get(key,{}).get(f,0))

# A floor he comes to: its walls, with the openings taken out of them.
func enter():
	var s=house.s
	var p=house.storeys[house.floor_].plan
	of=[house.key_of(s),house.floor_]
	frame_=[s.p,s.yaw,Vector2(s.w,s.d)*.5]
	eye=Vector2.INF
	reach=1.4
	ways=[]
	var holes=[]
	for k in p.panes.size():
		var q=p.panes[k]
		# Those under the ceiling only let light in.
		if q.k!="balcony" and (q.y>1.5 or q.y+q.h<1.4):continue
		var u=q.u if q.side in [0,3] else -q.u
		var along=q.side%2==0
		var line=[s.d*.5,s.w*.5,-s.d*.5,-s.w*.5][q.side]
		line-=signf(line)*Plans.OUTER*.5
		var a=Vector2(u-q.w*.5,line) if along else Vector2(line,u-q.w*.5)
		var b=Vector2(u+q.w*.5,line) if along else Vector2(line,u+q.w*.5)
		holes.append([a,b])
		ways.append([a,b,1.,house.WIN+k if house.floor_==0 else -1])
	if house.floor_==0:
		for k in house.ways.size():
			var o=house.ways[k]
			var line=s.d*.5-Plans.OUTER*.5
			ways.append([Vector2(o.x-o.w*.5,line),Vector2(o.x+o.w*.5,line),1.,k])
	for o in ways:o[2]=1. if through(o[3]) else 0.
	walls=[]
	for w in p.walls:
		var a=Vector2(w[0],w[1])
		var b=Vector2(w[2],w[3])
		var i=0 if absf(b.x-a.x)>absf(b.y-a.y) else 1
		var from=minf(a[i],b[i])
		var to=maxf(a[i],b[i])
		var cuts=[]
		for h in holes:
			if w[5]<0 and absf(h[0][1-i]-h[1][1-i])<.01 and absf(h[0][1-i]-a[1-i])<.05 and h[1][i]>from and h[0][i]<to:cuts.append(Vector2(h[0][i],h[1][i]))
		cuts.sort_custom(func(x,y):return x.x<y.x)
		cuts.append(Vector2(to,to))
		for c in cuts:
			if c.x-from>.02:
				var m=a
				var n=a
				# They meet at the corners.
				m[i]=from-.03
				n[i]=c.x+.03
				walls.append([m,n])
			from=maxf(from,c.y)
	# Rooms, and points over each to tell how much of it he has seen.
	var had=bits(of[0],of[1])
	rects=p.rooms.map(func(r):return r.r)
	share.resize(rects.size())
	shade.resize(rects.size())
	spots=[]
	for k in rects.size():
		var r:Rect2=rects[k]
		share[k]=1. if (had>>k)&1==1 else 0.
		shade[k]=share[k]
		var nx=clampi(roundi(r.size.x/.9),2,6)
		var ny=clampi(roundi(r.size.y/.9),2,6)
		var list=[]
		for x in nx:for y in ny:list.append(r.position+r.size*Vector2((x+.5)/nx,(y+.5)/ny))
		spots.append([list,PackedByteArray()])
		spots[k][1].resize(list.size())
	drawn=Image.create(maxi(4,ceili(s.w/CELL)),maxi(4,ceili(s.d/CELL)),false,Image.FORMAT_L8)
	for k in rects.size():if shade[k]>0.:fill(drawn,rects[k],1.,frame_[2])
	map.set_image(drawn)
	room=-1
	hide_behind(p)

# What each stretch hides from the camera.
func hide_behind(p:Dictionary):
	rows=Rooms.stretches(p)
	var c=house.game.camera.basis.z
	lean=Vector2(c.x,c.z)/c.y
	var way=-lean.rotated(-frame_[1])
	behind=[]
	for k in mini(rows.size(),255):behind.append([])
	for w in p.walls:
		var a=Vector2(w[0],w[1])
		var b=Vector2(w[2],w[3])
		var n=maxi(1,ceili(a.distance_to(b)/.7))
		for i in n:
			for h in [.35,.9,1.5,2.2]:
				var q=a.lerp(b,(i+.5)/n)+way*h
				if rects.any(func(r):return r.has_point(q)):behind[rows[Rooms.stretch(w)]].append(q)
	low.resize(behind.size())
	low.fill(2)
	high.resize(256)
	high.fill(SAWN)
	high[255]=1.

# Whether stretch k stands before the room he is in, or before somebody he sees.
func hides(k:int)->bool:
	var n=0
	for q in behind[k]:
		if q.distance_squared_to(eye)<1.1:return true
		if room>=0 and rects[room].has_point(q):n+=1
		# Nor does a wall stand between the camera and somebody he sees.
		for b in met:if q.distance_squared_to(b)<.36:return true
	# All others stand to the ceiling, so the house keeps its shape.
	return n>1

func lift(dt:float):
	# The room he is in; on a threshold it is still the last one.
	if room<0 or room>=rects.size() or not rects[room].grow(.25).has_point(eye):
		room=-1
		for k in rects.size():if rects[k].has_point(eye):room=k
	var c=house.game.camera.basis.z
	if lean.distance_squared_to(Vector2(c.x,c.z)/c.y)>.01:
		hide_behind(house.storeys[house.floor_].plan)
	if turn%5==0 or low.has(2):
		met=[]
		for z in house.life.undead.list:
			if z.floor==house.floor_ and z.home==of[0]:
				var q=(z.p-frame_[0]).rotated(-frame_[1])
				if open_to(q):met.append(q)
	var changed=false
	for k in low.size():
		# A few in each picture; all of them when he has just come.
		if low[k]==2 or (k+turn)%5==0:
			var was=low[k]
			low[k]=1 if hides(k) else 0
			if was==2:
				changed=true
		if high[k]!=1.-low[k]:
			high[k]=move_toward(high[k],1.-low[k],dt*4.)
			changed=true
	turn+=1
	if changed:raise_walls()

# He is out: the walls come to the height they are seen at from there.
func close(dt:float):
	for k in low.size():high[k]=move_toward(high[k],SAWN,dt*4.)
	raise_walls()

func raise_walls():
	var out=PackedByteArray()
	for v in high:out.append(roundi(smoothstep(0.,1.,v)*255.))
	highs.update(Image.create_from_data(256,1,false,Image.FORMAT_L8,out))

# For what hangs on the walls (life/fittings.gd): the stretch of each opening.
func rows_of(list:Array)->Array:
	var p=house.storeys[0].plan
	var all=Rooms.stretches(p)
	return list.map(func(o):
		var g=o[0]
		var side=0 if g[3]>.5 else (2 if g[3]<-.5 else (1 if g[2]>.5 else 3))
		var at=Vector2(g[0],g[1])-Vector2(g[2],g[3])*.6
		for k in p.rooms.size():
			if p.rooms[k].r.has_point(at):return all.get(Vector3i(k,-1,side),255)
		return 255)

# Can he look through this opening?
func through(id:int)->bool:
	if id<0:return true
	if id>=house.WIN and house.gap(id).is_empty():return true
	return not house.covered(id)

func look(at:Vector2):
	eye=at
	round_.fill(0.)
	for w in walls:edge(w[0],w[1])
	for o in ways:
		if o[2]>=1.:continue
		# It opens from the middle.
		var m=(o[0]+o[1])*.5
		edge(o[0],o[0].lerp(m,1.-o[2]))
		edge(o[1].lerp(m,1.-o[2]),o[1])
	var im=Image.create_from_data(TURNS,1,false,Image.FORMAT_RF,round_.to_byte_array())
	im.convert(Image.FORMAT_RH)
	rim.update(im)

func edge(a:Vector2,b:Vector2):
	a-=eye
	b-=eye
	var c=a.cross(b)
	if absf(c)<.0005:return
	var kx=(b.y-a.y)/c
	var ky=(a.x-b.x)/c
	if c<0.:
		var t=a
		a=b
		b=t
	var from=a.angle()*TURNS/TAU
	var to=b.angle()*TURNS/TAU
	if to<from:to+=TURNS
	for i in range(ceili(from),floori(to)+1):
		var j=i&(TURNS-1)
		var v=cosines[j]*kx+sines[j]*ky
		if v>round_[j]:round_[j]=v

# The same reckoning as in the shader, for one point in the house's frame.
func open_to(q:Vector2)->bool:
	var d=q-eye
	var far=d.length()
	if far<.5:return true
	var t=fposmod(d.angle()*TURNS/TAU,TURNS)
	var i=int(t)
	return far*lerpf(round_[i&(TURNS-1)],round_[(i+1)&(TURNS-1)],t-i)<1.+.06/far

# Whether he sees somebody who stands at p. Outdoors that is up to the camera.
func sees(p:Vector2)->bool:
	if power<.5 or eye==Vector2.INF:return true
	var q=(p-frame_[0]).rotated(-frame_[1])
	var side=(q-eye).normalized().orthogonal()*.24
	return open_to(q) or open_to(q+side) or open_to(q-side)

func tick(dt:float,at:Vector2):
	var on=house.inside and house.storeys.has(house.floor_)
	power=move_toward(power,1. if on else 0.,dt*(3.5 if on else 5.))
	if not on:
		if power<=0.:of=null
		elif of!=null:close(dt)
		return
	if of==null or of[1]!=house.floor_ or of[0]!=house.key_of(house.s):enter()
	reach=minf(99.,reach+dt*(6.+reach*5.))
	var moved=false
	for o in ways:
		var goal=1. if through(o[3]) else 0.
		if o[2]!=goal:
			o[2]=move_toward(o[2],goal,dt*OPENING)
			moved=true
	at=(at-frame_[0]).rotated(-frame_[1])
	# Less than a dot of the picture makes no difference.
	if moved or eye.distance_squared_to(at)>.0009:
		look(at)
		for k in spots.size():
			if share[k]>=1.:continue
			var n=0
			for i in spots[k][0].size():
				if spots[k][1][i]==0 and open_to(spots[k][0][i]):spots[k][1][i]=1
				n+=spots[k][1][i]
			share[k]=float(n)/spots[k][1].size()
			if share[k]>=ENOUGH:
				share[k]=1.
				if not known.has(of[0]):known[of[0]]={}
				known[of[0]][of[1]]=bits(of[0],of[1])|(1<<k)
	lift(dt)
	var turned=false
	for k in shade.size():
		var goal=1. if share[k]>=1. else 0.
		if shade[k]==goal:continue
		shade[k]=move_toward(shade[k],goal,dt*2.5)
		fill(drawn,rects[k],shade[k],frame_[2])
		turned=true
	if turned:map.update(drawn)

# The same for a house he is not in, over its sawn walls (world/cutaway.gd).
func recollect(m:ShaderMaterial,s:Dictionary,p:Dictionary):
	m.set_meta("recalls",true)
	m.set_shader_parameter("recalls",1.)
	m.set_shader_parameter("sight",Vector4(0.,0.,0.,s.yaw))
	m.set_shader_parameter("sight_house",Vector4(s.p.x,s.p.y,s.w*.5,s.d*.5))
	m.set_shader_parameter("sight_rooms",recall(s,p))

static func fill(im:Image,r:Rect2,v:float,half:Vector2):
	var to=Vector2(im.get_size())/(half*2.)
	var a=((r.position+half-Vector2.ONE*.02)*to).round()
	var b=((r.end+half+Vector2.ONE*.02)*to).round()
	# Out to the outer face of the house.
	if r.position.x<-half.x+.3:a.x=0.
	if r.position.y<-half.y+.3:a.y=0.
	if r.end.x>half.x-.3:b.x=im.get_width()
	if r.end.y>half.y-.3:b.y=im.get_height()
	im.fill_rect(Rect2i(a,b-a),Color(v,v,v))

# The rooms of a house seen from outside over its sawn walls: only those he knows.
func recall(s:Dictionary,p:Dictionary)->ImageTexture:
	var im=Image.create(maxi(4,ceili(s.w/CELL)),maxi(4,ceili(s.d/CELL)),false,Image.FORMAT_L8)
	var had=bits(house.key_of(s),p.f)
	for k in p.rooms.size():
		if (had>>k)&1==1:fill(im,p.rooms[k].r,1.,Vector2(s.w,s.d)*.5)
	return ImageTexture.create_from_image(im)

func feed(game,list:Array):
	if power<=0. and not fed:return
	fed=power>0.
	var h=frame_[0]
	var e=h+eye.rotated(frame_[1]) if eye!=Vector2.INF else h
	var values={&"sight":Vector4(e.x,e.y,smoothstep(0.,1.,power) if eye!=Vector2.INF else 0.,frame_[1]),
		&"sight_house":Vector4(h.x,h.y,frame_[2].x,frame_[2].y),&"sight_reach":reach,&"sight_walls":rim,&"sight_rooms":map,&"sight_high":highs,
		&"floor_box":Vector4(h.x,h.y,frame_[2].x,frame_[2].y),&"floor_at":Vector2(house.s.y+Plans.level(house.s,house.floor_)-.05 if house.inside and house.floor_>0 else -1e5,frame_[1])}
	for m in list:
		if m.get_meta("recalls",false):continue
		for k in values:game.tell(m,k,values[k])
		if m.next_pass!=null:for k in values:game.tell(m.next_pass,k,values[k])
