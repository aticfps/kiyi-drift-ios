extends Node3D
# Walking through houses. The building he stands at gets its floor plan as soon as he comes
# near: its doors open, its walls take the place of the discs cars run into, and once he is
# inside its roof and the storeys above come away. Everything here is in the building's own
# frame (world/plans.gd); to_own() and to_world() go between the two.
const L=preload("res://world/land.gd")
const Tales=preload("res://world/tales.gd")
const Tale=preload("res://life/tale.gd")
const Plans=preload("res://world/plans.gd")
const Rooms=preload("res://world/rooms.gd")
const Stoop=preload("res://world/stoop.gd")
const Loot=preload("res://life/loot.gd")
const Items=preload("res://life/items.gd")
const Salvage=preload("res://life/salvage.gd")
const NEAR:=4.5
const FAR:=7.
# How likely a front door is locked.
const SHUT:={"core":.3,"home":.45,"shop":.5,"market":.35,"public":.4,"side":.35}

var life
var game
# The structure (world/settlement.gd) at hand, null in the open, and what it was built from.
var item=null
var s={}
var ready_:=false
var inside:=false
var floor_:=0
# On the stairs between this floor and the next one up, -1 when not.
var flight:=-1
# How much of the stairs up from here is drawn.
var stairs_high:=4.
var climb:=0.
# floor -> {"plan","node","rects","discs"}
var storeys={}
# Storeys of a house he is about to be in that are being made already (life/depths.gd).
var ahead={}
var ways=[]
var pending={}
var mat=ShaderMaterial.new()
var skin:ShaderMaterial=null
# Height everything above is left out from, going down as he enters.
var cut:=1e6
# Building -> [doors that stand open, doors whose lock is gone], one bit each.
var doors={}
var height:=0.
# Blows a door has taken: [house, door] -> 0..1.
var knocks={}
var scan:=0.
# Ways in and out on the ground floor, doors first and then windows a man fits through:
# {"id","at","n": outwards,"w","h","y": sill,"window","in","out": where one stands before it}.
const WIN:=100
const BOARDS:=3
const BOARD_HITS:=45.
const GLASS_HITS:=14.
# Iron bars before a window, and what sheet on a door is worth.
const BAR_HITS:=420.
const PLATED:=3.2
var gaps=[]
# What was done to them: house -> {"at": [x, z, height, turn],"gaps": {id -> {"g","broken",
# "clear","open","free","boards","wear","hits","curtain"}}}.
var fits={}
var fittings=preload("res://life/fittings.gd").new()
var leaves=preload("res://life/leaves.gd").new()
# What he sees of it from inside.
# He has just gone out, and the rooms still show.
var leaving:=false
var sight=preload("res://life/sight.gd").new()

func setup(to):
	life=to
	game=life.game
	mat.shader=preload("res://world/rooms.gdshader")
	mat.set_shader_parameter("weathering",preload("res://art/grains.png"))
	mat.set_shader_parameter("recalls",1.)
	add_child(fittings)
	fittings.setup(self)
	add_child(leaves)
	leaves.setup(self)
	sight.setup(self)
	game.cutaway.memory=sight

func clear():
	drop()
	doors={}
	fits={}
	fittings.clear()
	sight.clear()

static func key_of(build:Dictionary)->Vector2i:
	return Vector2i(roundi(build.p.x*2.),roundi(build.p.y*2.))

func to_own(p:Vector2)->Vector2:
	return (p-s.p).rotated(-s.yaw)

func to_world(q:Vector2)->Vector2:
	return s.p+q.rotated(s.yaw)

# How far outside its walls a point is.
static func off(build:Dictionary,p:Vector2)->float:
	var q=((p-build.p).rotated(-build.yaw)).abs()-Vector2(build.w,build.d)*.5
	return maxf(q.x,q.y)

# --- Coming near, and going -------------------------------------------------------------

func nearest(p:Vector2,reach:float):
	var best=null
	for k in game.scene.chunks:
		if game.scene.distance_to(k,p)>24.:continue
		for it in game.scene.chunks[k].items:
			if it.get("build")==null or it.gone:continue
			var d=off(it.build,p)
			if d<reach:
				reach=d
				best=it
	return best

func look(p:Vector2):
	if item!=null and (item.gone or off(s,p)>FAR):drop()
	if inside:return
	var it=nearest(p,NEAR)
	if it==null or is_same(it,item):return
	if item!=null and off(it.build,p)>off(s,p)-.4:return
	take(it)

func take(it):
	var made=ahead if it.build.kind=="eden" else {}
	if not made.is_empty():ahead={}
	drop()
	item=it
	s=it.build
	ways=Plans.outs(s)
	life.lastday.renumber(s,key_of(s))
	pending=made
	want(0)

func drop():
	for f in pending:WorkerThreadPool.wait_for_task_completion(pending[f][0])
	pending.clear()
	leaves.clear()
	for f in ahead:WorkerThreadPool.wait_for_task_completion(ahead[f][0])
	ahead={}
	for f in storeys:storeys[f].node.queue_free()
	storeys.clear()
	if item!=null and not item.gone and skin!=null:item.node.material_override=item.paint if item.paint!=null else game.scene.settlement.intact
	skin=null
	item=null
	s={}
	ways=[]
	gaps=[]
	ready_=false
	inside=false
	leaving=false
	flight=-1
	floor_=0
	cut=1e6
	height=0.
	if game!=null and game.walker.room==self:game.walker.gathered_version=-2

# Plan and mesh of a storey, made on a worker.
func want(f:int):
	if f<0 or f>=s.floors or storeys.has(f) or pending.has(f):return
	pending[f]=make(f)

# Numbers of the furniture on this floor that was taken apart.
func stripped(f:int)->Array:
	var b=key_of(s)
	var out=[]
	for k in life.searched:
		if k is Vector4i and k.x==b.x and k.y==b.y and k.z==f and life.searched[k].has("gone"):out.append(k.w)
	return out

# build: another house than the one at hand, of which nothing was changed.
func make(f:int,build:Dictionary=s)->Array:
	var box={}
	var away=stripped(f) if is_same(build,s) else []
	# Where he set up something of his own before a house was given more furniture, that is not there.
	var own=[]
	for k in life.builds.homes_of(build,f):own.append(life.builds.rect_of(life.builds.pieces[k]))
	return [WorkerThreadPool.add_task(func():
		var p=Plans.plan(build,f)
		# What was taken apart keeps its number and nothing else.
		for k in away:
			if k<p.things.size():p.things[k].gone=true
		for k in range(p.get("since",p.things.size()),p.things.size()):
			if own.any(func(r):return r.grow(.1).intersects(p.things[k].r)) and not p.things[k].k in Plans.SOFT:p.things[k].gone=true
		box.plan=p
		box.arrays=Rooms.build(build,p).arrays()
		# What stands on the other floors, for life/lastday.gd: names only.
		box.above={}
		if f==0 and Plans.Kin.of(build)!="":
			for i in range(1,build.floors):box.above[i]=Plans.plan(build,i).things.map(func(t):return t.k)
		,false,"rooms"),box]

func collect(f:int,now:=false):
	if not pending.has(f):return
	if not now and not WorkerThreadPool.is_task_completed(pending[f][0]):return
	WorkerThreadPool.wait_for_task_completion(pending[f][0])
	var box=pending[f][1]
	pending.erase(f)
	if storeys.has(f):storeys[f].node.queue_free()
	var node=MeshInstance3D.new()
	node.mesh=ArrayMesh.new()
	node.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,box.arrays)
	node.material_override=mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.transform=Transform3D(Basis(Vector3.UP,-s.yaw),Vector3(s.p.x,s.y,s.p.y))
	node.visible=false
	add_child(node)
	life.builds.fitted=[]
	storeys[f]={"plan":box.plan,"node":node,"rects":rects(box.plan),"discs":[],"walls":box.plan.walls.size(),"above":box.above}
	if f==0 and not ready_:
		ready_=true
		skin=(item.paint if item.paint!=null else game.scene.settlement.intact).duplicate()
		item.node.material_override=skin
		find_gaps()
		leaves.build()
		game.walker.gathered_version=-2

func storey(f:int)->Dictionary:
	if not storeys.has(f):
		want(f)
		collect(f,true)
	return storeys[f]

# What cannot be walked through, as rectangles.
func rects(p:Dictionary)->Array:
	var out=[]
	for w in p.walls:
		var half=(Plans.OUTER if w[5]<0 else Plans.INNER)*.5
		out.append(Rect2(minf(w[0],w[2])-(half if w[0]==w[2] else 0.),minf(w[1],w[3])-(half if w[1]==w[3] else 0.),absf(w[2]-w[0])+(half*2. if w[0]==w[2] else 0.),absf(w[3]-w[1])+(half*2. if w[1]==w[3] else 0.)))
	for t in p.things:
		if not t.k in Plans.SOFT and not t.has("gone"):out.append(t.r.grow(-.02))
	var f=Plans.flight(s)
	if not f.is_empty():
		# The rail, and the end that leads nowhere from here.
		var open=f.x+(Plans.FLIGHT if f.side<0. else 0.)
		out.append(Rect2(open-.05,f.b,.1,f.a-f.b))
		if p.f==0:out.append(Rect2(f.x,f.b-.05,Plans.FLIGHT,.1))
		if p.f==s.floors-1:out.append(Rect2(f.x,f.a-.05,Plans.FLIGHT,.1))
	return out

# Where no fog gets in: the storey he stands on, for world/fog.gdshader.
# Also the houses beside him whose upper part is taken away (world/cutaway.gd).
func closed_in()->Array:
	var out=[PackedVector4Array(),PackedVector3Array()]
	if inside:room_of(s,s.y+Plans.level(s,floor_),out)
	for v in game.cutaway.down.values():
		if out[0].size()>=4:break
		if v.it!=null:room_of(v.it.build,v.it.build.y,out)
	return out

func room_of(b:Dictionary,foot:float,out:Array):
	out[0].append(Vector4(b.p.x,b.p.y,b.w*.5,b.d*.5))
	out[1].append(Vector3(b.yaw,foot,foot+3.4))

# --- Doors ------------------------------------------------------------------------------

func bits()->Array:
	return doors.get(key_of(s),[0,0])

func is_open(k:int)->bool:
	return (int(bits()[0])>>k)&1==1

func is_locked(k:int)->bool:
	if (int(bits()[1])>>k)&1==1:return false
	var told=life.echo.locked(key_of(s),k) if k<WIN else null
	if told!=null:return told
	return Loot.dice(s.p,31+k).randf()<SHUT[ways[k].k]

# Beaten in: it hangs open until it is mended.
func is_broken(k:int)->bool:
	var b=bits()
	return b.size()>2 and (int(b[2])>>k)&1==1

func break_door(k:int,broken:=true):
	set_door(k,broken)
	var b=doors[key_of(s)]
	if b.size()<3:b.append(0)
	b[2]=(int(b[2])|(1<<k)) if broken else (int(b[2])&~(1<<k))
	knocks.erase([key_of(s),k])

# A blow against a shut door, share of what it stands. True when it gives way.
func pound(k:int,share:float)->bool:
	var hits=share*95.
	var o=state(k)
	if k>=WIN and not o.get("broken",false) and not o.get("open",false):
		o=touch(k)
		o.hits=o.get("hits",0.)+hits
		if o.hits<GLASS_HITS:return false
		smash(k)
		if inside:life.say("Pencereyi kırdılar!",5.)
		return o.get("boards",0)==0
	if o.get("boards",0)>0:
		o.wear=o.get("wear",0.)+hits
		if o.wear>=BOARD_HITS:
			o.wear=0.
			o.boards-=1
			game.fx.play_sound("crush",.5,1.3)
			life.say("Bir tahta kırıldı, %d kaldı"%o.boards if o.boards>0 else "Son tahta da kırıldı!",4.)
			fittings.scan=0.
		return k>=WIN and o.boards==0 and not o.get("bars",false)
	if o.get("bars",false):
		o.bent=o.get("bent",0.)+hits
		if o.bent<BAR_HITS:return false
		o.erase("bars")
		o.bent=0.
		game.fx.play_sound("crush",.6,.8)
		life.say("Pencerenin parmaklığını söktüler!",5.)
		fittings.scan=0.
	if k>=WIN:return true
	leaves.shake(k,clampf(share*9.,.3,1.))
	var key=[key_of(s),k]
	knocks[key]=knocks.get(key,0.)+share/(PLATED if o.get("plate",false) else 1.)
	if knocks[key]<1.:return false
	break_door(k)
	leaves.fly(k)
	game.fx.play_sound("crush",.6,1.2)
	life.say("Kapı kırıldı!",5.)
	return true

func set_door(k:int,open:bool):
	var b=bits().duplicate()
	b[0]=(int(b[0])|(1<<k)) if open else (int(b[0])&~(1<<k))
	b[1]=int(b[1])|(1<<k)
	doors[key_of(s)]=b
	leaves.snap(k)

# The number of the way in within reach, -1 without one.
func door_at(p:Vector2,reach:=1.25)->int:
	if not ready_ or floor_!=0 or flight>=0:return -1
	var q=to_own(p)
	for k in ways.size():
		var d=Vector2(maxf(0.,absf(q.x-ways[k].x)-ways[k].w*.5),q.y-ways[k].z)
		if d.length()<reach:return k
	return -1

# --- Windows, boards and curtains -------------------------------------------------------

func find_gaps():
	gaps=[]
	for k in ways.size():gaps.append({"id":k,"at":Vector2(ways[k].x,ways[k].z),"n":Vector2.DOWN,"w":ways[k].w,"h":2.05,"y":0.,"window":false})
	var p=storeys[0].plan
	for k in p.panes.size():
		var q=p.panes[k]
		if q.w<.6 or q.h<.8 or q.y>1.3:continue
		var u=q.u if q.side in [0,3] else -q.u
		var g={"id":WIN+k,"at":[Vector2(u,s.d*.5),Vector2(s.w*.5,u),Vector2(u,-s.d*.5),Vector2(-s.w*.5,u)][q.side],"n":[Vector2(0,1),Vector2(1,0),Vector2(0,-1),Vector2(-1,0)][q.side],"w":q.w,"h":q.h,"y":q.y,"window":true}
		var spot=before(g)
		# Nobody gets past a wardrobe.
		if spot==Vector2.INF:continue
		g.in=spot
		g.out=g.at+g.n*.62
		gaps.append(g)

# Free ground just inside a window.
func before(g:Dictionary)->Vector2:
	for deep in [.6,.75,.9,1.05]:
		for side in [0.,.25,-.25]:
			if absf(side)>g.w*.5:continue
			var q=g.at-g.n*(Plans.OUTER+deep-.2)+g.n.orthogonal()*side
			if not storeys[0].rects.any(func(o):return o.grow(.33).has_point(q)):return q
	return Vector2.INF

func gap(id:int)->Dictionary:
	for g in gaps:
		if g.id==id:return g
	return {}

func frame()->Array:
	return [s.p.x,s.p.y,s.y,s.yaw]

static func shape(g:Dictionary)->Array:
	return [g.at.x,g.at.y,g.n.x,g.n.y,g.w,g.h,g.y,g.window]

func state(id:int)->Dictionary:
	return fits.get(key_of(s),{}).get("gaps",{}).get(id,{})

# The same, to be written to.
func touch(id:int)->Dictionary:
	var key=key_of(s)
	if not fits.has(key):fits[key]={"at":frame(),"gaps":{}}
	var all=fits[key].gaps
	if not all.has(id):
		all[id]={"g":shape(gap(id))}
		if id>=WIN:all[id].curtain=hung_first(id)
	fittings.scan=0.
	return all[id]

# Half the windows of homes still have their curtains, pulled aside.
func hung_first(id:int)->int:
	return 2 if s.use in ["flat","house","hut"] and Loot.dice(s.p,300+id).randf()<.55 else 0

# 0 no curtain, 1 drawn, 2 pulled aside.
func hung(id:int)->int:
	return state(id).get("curtain",hung_first(id))

func passable(id:int)->bool:
	if id<WIN:return is_open(id)
	var o=state(id)
	return o.get("boards",0)==0 and not o.get("bars",false) and (o.get("open",false) or o.get("broken",false))

# Nobody looks in or out here.
func covered(id:int)->bool:
	return not is_open(id) if id<WIN else hung(id)==1 or state(id).get("boards",0)>=2

# Whether light and sight go through any wall of the ground floor.
func shown()->float:
	if floor_>0:return .5
	return 1. if gaps.any(func(g):return not covered(g.id)) else .12

# Does the line from outside to inside pass a window or door nobody covered?
func peeped(from:Vector2,to:Vector2)->bool:
	var a=to_own(from)
	var c=to_own(to)
	for g in gaps:
		if covered(g.id) or g.window and life.low:continue
		var da=(a-g.at).dot(g.n)
		var dc=(c-g.at).dot(g.n)
		if da<=0. or dc>=0.:continue
		var at=a.lerp(c,da/(da-dc))
		if absf((at-g.at).dot(g.n.orthogonal()))>g.w*.5:continue
		var free=true
		var far=at.distance_to(c)
		var k=Plans.OUTER+.2
		while k<far-.3 and free:
			free=not hits_on(0,to_world(at.move_toward(c,k)),.02,true)
			k+=.3
		if free:return true
	return false

func is_locked_window(id:int)->bool:
	return not state(id).get("free",false) and Loot.dice(s.p,200+id).randf()<.5

func smash(id:int):
	var o=touch(id)
	o.broken=true
	o.hits=0.
	game.fx.play_sound("shards",.6,life.dice.randf_range(.9,1.1))

# The opening he stands at, on his side of the wall.
func gap_at(p:Vector2,windows:=true)->int:
	if not ready_ or floor_!=0 or flight>=0:return -1
	var q=to_own(p)
	var best=-1
	var least=.62
	for g in gaps:
		if g.window!=windows:continue
		var stand=(g.in if inside else g.out) if g.window else g.at+g.n*(-.6 if inside else .6)
		var side=clampf((q-stand).dot(g.n.orthogonal()),-g.w*.4,g.w*.4)
		var d=(stand+g.n.orthogonal()*side).distance_to(q)
		if d<least:
			least=d
			best=g.id
	return best

func can_board()->bool:
	return life.works.power("hammer")>0. and life.builds.stock("plank",life.here())>=1 and life.builds.stock("nail",life.here())>=2

func board_offers(id:int,out:Array):
	var o=state(id)
	var tapped=life.works.power("hammer")>0.
	if inside and tapped and o.get("boards",0)==0:
		if id>=WIN:
			if o.get("bars",false):out.append(life.offer("unbar","PARMAKLIĞI SÖK","Demir",id))
			elif life.builds.stock("scrap",life.here())>=4:out.append(life.offer("bars","PARMAKLIK","4 hurda demir",id))
		elif not o.get("plate",false) and not is_open(id) and life.builds.stock("tin",life.here())>=1 and life.builds.stock("nail",life.here())>=4:out.append(life.offer("plate","SAC KAPLA","Kapı üç kat dayanır",id))
	if inside and o.get("boards",0)<BOARDS and not is_open(id):
		if can_board():out.append(life.offer("nailup","TAHTA ÇAK","%d / %d"%[o.get("boards",0),BOARDS],id))
		elif life.works.power("hammer")>0. or life.has("plank"):out.append(life.offer("tell","TAHTA ÇAK","Malzeme eksik","Tahta çakmak için 1 tahta, 2 çivi ve çekiç gerek"))
	if o.get("boards",0)>0 and (inside or id>=WIN) and life.works.power("hammer")+life.works.power("axe")+(1. if life.has("crowbar") else 0.)>0.:out.append(life.offer("unboard","SÖK","%d tahta"%o.boards,id))

func window_offers(p:Vector2)->Array:
	var out=[]
	var id=gap_at(p)
	if id<0:return out
	var o=state(id)
	if o.get("boards",0)==0:
		if passable(id):
			out.append(life.offer("vault","ÇIK" if inside else "GİR","Pencere",id))
			if o.get("broken",false):
				if inside and life.builds.stock("glass",life.here())>=1:out.append(life.offer("glaze","CAM TAK","Yeni cam",id))
				if not o.get("clear",false):out.append(life.offer("shards","CAMI TEMİZLE","Kesmesin",id))
			else:out.append(life.offer("sash","KAPAT","Pencere",id))
		elif o.get("bars",false):
			if inside and o.get("broken",false) and life.builds.stock("glass",life.here())>=1:out.append(life.offer("glaze","CAM TAK","Yeni cam",id))
			elif not inside:out.append(life.offer("tell","PARMAKLI","Demir parmaklık","Pencerede demir parmaklık var, buradan girilmez"))
		elif inside or not is_locked_window(id):out.append(life.offer("sash","AÇ","Pencere",id))
		else:out.append(life.offer("smash","CAMI KIR","Kilitli, ses çıkarır",id))
	if inside:
		match hung(id):
			1:out.append(life.offer("drape","PERDEYİ AÇ","Pencere",id))
			2:out.push_front(life.offer("drape","PERDEYİ ÇEK","Işığın görünmesin",id))
			0:
				if life.has("cloth") or Items.count(life.bag,"rag")>=4:out.append(life.offer("curtain","PERDE AS","Kumaş" if life.has("cloth") else "4 bez",id))
	board_offers(id,out)
	return out

func use_sash(id:int):
	var o=touch(id)
	o.open=not o.get("open",false)
	o.free=true
	game.fx.play_sound("wood",.12,1.5)
	life.sound(life.here(),7.)
	life.sense=0.

func use_curtain(id:int):
	var o=touch(id)
	o.curtain=2 if o.curtain==1 else 1
	game.fx.play_sound("rustle",.3,1.1)

func hang_curtain(id:int):
	if not Items.take(life.bag,"cloth") and not Items.take(life.bag,"rag",4):return
	touch(id).curtain=1
	life.say("Perde asıldı, içerisi görünmez")

func board(id:int):
	if not can_board() or state(id).get("boards",0)>=BOARDS:return
	life.builds.spend("plank",1,life.here())
	life.builds.spend("nail",2,life.here())
	var o=touch(id)
	o.boards=o.get("boards",0)+1
	life.hunt.dull(held_hammer(),2)
	game.fx.play_sound("wood",.6,1.25)
	life.sound(life.here(),32.)
	life.say("%d tahta çakıldı"%o.boards if o.boards<BOARDS else "Sağlamca kapandı")
	life.sense=0.

# Iron across a window: light comes in, nobody else does.
func bar(id:int):
	if life.builds.stock("scrap",life.here())<4:return
	life.builds.spend("scrap",4,life.here())
	var o=touch(id)
	o.bars=true
	o.bent=0.
	life.hunt.dull(held_hammer(),3)
	worked("Pencereye demir parmaklık takıldı",.7)

func unbar(id:int):
	touch(id).erase("bars")
	life.leave_or_gain(Items.make("scrap",3))
	worked("Parmaklık söküldü",.9)

# Sheet iron nailed over the door.
func plate(id:int):
	if life.builds.stock("tin",life.here())<1 or life.builds.stock("nail",life.here())<4:return
	life.builds.spend("tin",1,life.here())
	life.builds.spend("nail",4,life.here())
	touch(id).plate=true
	knocks.erase([key_of(s),id])
	life.hunt.dull(held_hammer(),3)
	worked("Kapı sacla kaplandı, üç kat uzun dayanır",.8)

# A new pane for a broken window.
func glaze(id:int):
	if life.builds.stock("glass",life.here())<1:return
	life.builds.spend("glass",1,life.here())
	var o=touch(id)
	o.broken=false
	o.glazed=true
	o.clear=false
	o.open=false
	o.free=true
	o.hits=0.
	worked("Yeni cam takıldı, rüzgâr girmez",1.6)

func worked(text:String,rate:float):
	game.fx.play_sound("knap" if rate>1. else "wood",.5,rate)
	life.sound(life.here(),30.)
	life.say(text,5.)
	life.sense=0.

func held_hammer()->String:
	for i in life.bag:
		if Items.DEF[i.id].get("tool","")=="hammer":return i.id
	return ""

func unboard(id:int):
	var o=touch(id)
	if o.get("boards",0)<1:return
	o.boards-=1
	o.wear=0.
	life.leave_or_gain(Items.make("plank"))
	life.leave_or_gain(Items.make("nail"))
	game.fx.play_sound("wood",.5,.8)
	life.sound(life.here(),24.)
	life.sense=0.

# --- Walls, floors and stairs -----------------------------------------------------------

# Under the ground nothing of the land is in the way.
func sealed()->bool:
	return ready_ and s.kind=="eden"

# Asked by drive/walker.gd for every step.
func hits(p:Vector2,r:float)->bool:
	if not ready_:return false
	var q=to_own(p)
	if floor_==0 and Stoop.hits(s,q,r):return true
	if absf(q.x)>s.w*.5+r or absf(q.y)>s.d*.5+r:return false
	for o in storeys[floor_].rects:
		var d=Vector2(maxf(maxf(o.position.x-q.x,q.x-o.end.x),0.),maxf(maxf(o.position.y-q.y,q.y-o.end.y),0.))
		if d.x*d.x+d.y*d.y<r*r:return true
	if floor_==0:
		for k in ways.size():
			if leaves.clear_of(k):continue
			var o=ways[k]
			var d=Vector2(maxf(absf(q.x-o.x)-o.w*.5,0.),maxf(absf(q.y-o.z+.1)-.12,0.))
			if d.x*d.x+d.y*d.y<r*r:return true
	return false

# The same for someone else, on any storey that is there. walls_only: what stops the eye.
func hits_on(f:int,p:Vector2,r:float,walls_only:=false)->bool:
	if not ready_:return false
	var q=to_own(p)
	if absf(q.x)>s.w*.5+r or absf(q.y)>s.d*.5+r or not storeys.has(f):return false
	var o=storeys[f].rects
	for i in (storeys[f].walls if walls_only else o.size()):
		var b=o[i]
		var x=maxf(maxf(b.position.x-q.x,q.x-b.end.x),0.)
		var y=maxf(maxf(b.position.y-q.y,q.y-b.end.y),0.)
		if x*x+y*y<r*r:return true
	if f!=0:return false
	for k in ways.size():
		if leaves.clear_of(k):continue
		var x=maxf(absf(q.x-ways[k].x)-ways[k].w*.5,0.)
		var y=maxf(absf(q.y-ways[k].z+.1)-.12,0.)
		if x*x+y*y<r*r:return true
	return false

# Solids of the world that these walls replace.
func replaces(disc)->bool:
	return life.depths.below or ready_ and is_same(game.scene.settlement.entries.get(disc),item)

# After each step: which floor, and how high.
func step(dt:float,p:Vector2):
	scan-=dt
	if scan<=0.:
		scan=.2
		look(p)
	if life.on_bunk:return
	if item==null:
		# In water he stands lower; life sets that.
		height=game.scene.raised(p,game.walker.feet)
		if life.wet_to<=0.:game.walker.lift=height
		return
	for f in pending.keys():collect(f)
	if not ready_:return
	leaves.tick(dt)
	life.builds.fit_in()
	var q=to_own(p)
	var was=inside
	inside=absf(q.x)<s.w*.5-.12 and absf(q.y)<s.d*.5-.12
	if inside:walk_stairs(q)
	elif flight>=0 or floor_>0:
		flight=-1
		floor_=0
	if inside and not was:
		game.fx.play_sound("wood",.06,1.6)
		want(1)
		remark()
	var goal=s.y+feet()-L.y(p) if inside else game.scene.raised(p,game.walker.feet)
	# The doorstep is short, stairs are followed as they are.
	height=goal if flight>=0 or life.depths.below or absf(goal-height)<.02 or absf(goal-height)>.8 else move_toward(height,goal,dt*(1.6+game.walker.going*.8))
	game.walker.lift=height

# What the first look round tells: once for each house, and not where people live or he does.
var told={}
func remark():
	var key=key_of(s)
	if told.has(key) or s.has("lived"):return
	told[key]=true
	for k in life.searched:if k is Vector4i and k.x==key.x and k.y==key.y:return
	life.say(Tales.line(s),4.)

func feet()->float:
	return Plans.level(s,floor_) if flight<0 else lerpf(Plans.level(s,flight),Plans.level(s,flight+1),climb)

func walk_stairs(q:Vector2):
	var f=Plans.flight(s)
	if f.is_empty():return
	var on=q.x>f.x and q.x<f.x+Plans.FLIGHT and q.y<f.a and q.y>f.b
	if not on:
		if flight>=0:
			set_floor(flight if q.y>=(f.a+f.b)*.5 else flight+1)
			flight=-1
		return
	var t=clampf((f.a-q.y)/(f.a-f.b),0.,1.)
	if flight<0:
		flight=floor_ if t<.5 else floor_-1
		if flight<0 or flight>=s.floors-1:
			flight=-1
			return
		want(flight+1)
		want(flight)
	climb=t
	var near=flight+(1 if t>.55 else 0)
	if near!=floor_:set_floor(near)

func set_floor(f:int):
	if f==floor_:return
	storey(f)
	floor_=f
	want(f+1)
	want(f-1)

# Put him where a saved game left him. The chunks around are already there.
func resume(p:Vector2,f:int):
	var it=nearest(p,.5)
	if it==null:return
	take(it)
	collect(0,true)
	if f>=s.floors:f=0
	set_floor(f)
	inside=true
	height=s.y+feet()-L.y(p)
	game.walker.lift=height

# --- What is here -----------------------------------------------------------------------

func things()->Array:
	return storeys[floor_].plan.things if ready_ and storeys.has(floor_) else []

# The piece of furniture he stands at, which passes test. -1 without one.
func thing_at(p:Vector2,test:Callable,reach:=.72)->int:
	var q=to_own(p)
	var aim=game.walker.hero.aim.rotated(-s.yaw)
	var best=-1
	var list=things()
	for k in list.size():
		if list[k].has("gone") or not test.call(list[k]):continue
		var r:Rect2=list[k].r
		var near=q.clamp(r.position,r.end)
		var d=near.distance_to(q)
		if d>reach:continue
		# What he looks at comes first.
		d-=.3*aim.dot(q.direction_to(r.get_center()))
		if d<reach-.0 and (best<0 or d<reach):
			reach=d
			best=k
	return best

func box_key(k:int)->Vector4i:
	var b=key_of(s)
	return Vector4i(b.x,b.y,floor_,k)

func room_kind(k:int)->String:
	return storeys[floor_].plan.rooms[things()[k].room].k

func offers(p:Vector2)->Array:
	var out=[]
	if not ready_:return out
	if inside:
		life.lastday.offers(out)
		var k=thing_at(p,func(t):return Loot.BOX.has(t.k))
		if k>=0:
			var t=things()[k]
			var state=life.searched.get(box_key(k))
			if state==null:out.append(life.offer("rummage","ARA",Loot.BOX[t.k][0],k))
			elif not state.things.is_empty():out.append(life.offer("look","BAK",Loot.BOX[t.k][0],state.things))
		var b=thing_at(p,func(t):return Loot.BEDS.has(t.k))
		if b>=0:
			if life.body.tired>.3:out.append(life.offer("couch","UYU",Loot.BEDS[things()[b].k][0],b))
			else:out.append(life.offer("rest","DİNLEN",Loot.BEDS[things()[b].k][0]))
		# An old iron stove burns as well as one of his own.
		var g=thing_at(p,func(t):return t.k=="woodstove")
		if g>=0:
			var fire=burning(g)
			if fire>=0:out=life.fire_offers(fire)+out
			elif life.has_spark() and life.kindling()!="" and Items.count(life.bag,"stick")>=3:out.push_front(life.offer("fire","ATEŞ YAK","Soba"))
		var r=thing_at(p,func(t):return t.k=="radio")
		if r>=0 and not life.arrival.running():out.append(life.offer("tune","RADYO",Tale.say("dial.set"),{"kind":"set","key":box_key(r),"p":to_world(things()[r].r.get_center())}))
		# Emptied, it is still good for boards and nails.
		var w=thing_at(p,func(t):return Salvage.WHAT.has(t.k))
		if w>=0 and Salvage.held(life)!="":
			var state=life.searched.get(box_key(w))
			if (not Loot.BOX.has(things()[w].k) or state!=null and state.things.is_empty()) and gap_at(p)<0:out.append(life.offer("unmake","PARÇALA",Salvage.WHAT[things()[w].k][0],w))
	var d=door_at(p)
	out.append_array(window_offers(p))
	if d>=0 and state(d).get("boards",0)>0:
		if inside:board_offers(d,out)
		else:out.append(life.offer("tell","KAPALI","Tahta çakılı","Kapı içeriden tahtayla kapatılmış. Pencereyi dene"))
	elif d>=0:
		if is_broken(d):
			if Items.count(life.bag,"stick")>=4 and life.has("cord"):out.append(life.offer("fix","ONAR","Kırık kapı",d))
			else:out.append(life.offer("tell","ONAR","4 dal, 1 ip gerek","Kırık kapıyı onarmak için 4 dal ve 1 ip gerek"))
		elif is_open(d):out.append(life.offer("door","KAPAT","Kapı",d))
		elif is_locked(d) and not inside:out.append(life.offer("break","ZORLA","Kapı kilitli",d))
		else:out.push_front(life.offer("door","AÇ","Kapı",d))
		if inside and not is_broken(d):board_offers(d,out)
	return out

# What a fire needs to know that burns in the iron stove k (life/fires.gd).
func grate(k:int)->Dictionary:
	var t=things()[k]
	var out=[Vector2.DOWN,Vector2.RIGHT,Vector2.UP,Vector2.LEFT][t.t].rotated(s.yaw)
	return {"stove":box_key(k),"y":s.y+Plans.level(s,floor_),"mouth":to_world(t.r.get_center())+out*.27,"room":key_of(s),"size":s.w*s.d*s.floors,"roof":1.,"calm":1.}

# The number of the fire in stove k, -1 for none.
func burning(k:int)->int:
	var key=box_key(k)
	for i in life.fires.list.size():
		var f=life.fires.list[i]
		if f.get("stove") is Vector4i and f.stove==key:return i
	return -1

# The stove of the house he stands at, as life/builds.gd describes a hearth; {} without one.
func hearth_near(p:Vector2)->Dictionary:
	if not inside:return {}
	var k=thing_at(p,func(t):return t.k=="woodstove")
	return {} if k<0 else {"kind":"grate","at":box_key(k),"pos":to_world(things()[k].r.get_center()).snappedf(.01),"grate":grate(k)}

func use_door(k:int):
	var open=not is_open(k)
	if open and not inside and life.havens.bolted(life.here()):
		life.say("Kapı içeriden sürgülü: ev halkı içeride")
		life.grip.rattle(leaves.all[k])
		leaves.shake(k)
		game.fx.play_sound("knap",.35,.8)
		return
	if not open and hits_leaf(k):
		life.say("Kapının önünden çekil")
		return
	if not open and held_open(k):
		life.say("Kapı kapanmıyor, arada biri var")
		game.fx.play_sound("knap",.4,.7)
		return
	var b=bits().duplicate()
	b[0]=(int(b[0])|(1<<k)) if open else (int(b[0])&~(1<<k))
	b[1]=int(b[1])|(1<<k)
	doors[key_of(s)]=b
	var how=life.grip.begin(leaves.all[k],open)
	leaves.work(k,how[1],how[2],how[0])
	life.sense=0.

func hits_leaf(k:int)->bool:
	var q=to_own(game.walker.hero.p)
	return absf(q.x-ways[k].x)<ways[k].w*.5+.3 and absf(q.y-ways[k].z+.1)<.48

# Somebody else stands or lies right in it: no leaf goes through a body.
func held_open(k:int)->bool:
	for q in life.undead.list+life.folk.list:
		if q.get("floor",-1)>0:continue
		var at=to_own(q.p)
		if absf(at.x-ways[k].x)<ways[k].w*.5+.05 and absf(at.y-ways[k].z)<.3:return true
	return false

# Search one piece of furniture.
func rummage(k:int):
	var t=things()[k]
	var here=[] if Tales.bare(s,floor_,k) else Loot.box(t.k,room_kind(k),s.kind,to_world(t.p),floor_,life.time)
	var word=Tales.letter_in(s,floor_,k,t.k)
	if word>=0:here.append(Loot.Story.letter(word))
	var paper=life.papers.at([s.kind,room_kind(k),t.k],s.p,key_of(s),s.has("lived"))
	if not paper.is_empty():here.append(paper)
	var found=life.echo.in_box(key_of(s),life.person.portion(here,to_world(t.p),floor_))
	life.searched[box_key(k)]={"things":found,"day":snappedf(life.time,.01)}
	life.havens.took(to_world(t.p),found)
	return found

# Breaks up a piece of furniture; the room is drawn anew without it.
func unmake(k:int):
	# A room still being drawn does not know of this piece yet.
	collect(floor_,true)
	var t=things()[k]
	if t.has("gone"):return
	var key=box_key(k)
	life.searched[key]={"things":[],"day":snappedf(life.time,.01),"gone":true}
	life.lastday.told_of=Vector2i(1<<30,0)
	if t.k=="woodstove" and burning(k)>=0:life.fires.remove(life.fires.list[burning(k)])
	t.gone=true
	var got=Salvage.yield_of(t.k,life.skills.share("craft"),life.dice)
	for i in got:life.leave_or_gain(i)
	life.say(", ".join(got.map(func(i):return Items.label(i).to_lower())),6.)
	var tool=Salvage.held(life)
	if Items.DEF[tool].get("tool","")!="":life.hunt.dull(tool,3)
	game.fx.play_sound("crush",.4,1.3)
	life.sound(life.here(),24.)
	storeys[floor_].rects=rects(storeys[floor_].plan)
	storeys[floor_].discs=[]
	game.walker.gathered_version=-2
	pending[floor_]=make(floor_)
	life.sense=0.

# Where to lie on a bed: [point, height above the floor, direction of the head].
func lying(k:int)->Array:
	var t=things()[k]
	var head=[Vector2(0,-1),Vector2(-1,0),Vector2(0,1),Vector2(1,0)][t.t]
	if t.k=="sofa":head=head.orthogonal()
	return [to_world(t.p+head*(.1 if t.k!="sofa" else 0.)),Loot.BEDS[t.k][1],head.rotated(s.yaw)]

# Is any way in standing open where he is.
func drafty()->bool:
	return inside and floor_==0 and (int(bits()[0])!=0 or gaps.any(func(g):return g.window and passable(g.id) and hung(g.id)!=1))

# --- For the lamps ----------------------------------------------------------------------

# Walls as discs, once per floor.
func discs()->Array:
	if not ready_ or not inside:return []
	var o=storeys[floor_]
	if o.discs.is_empty():
		for w in o.plan.walls:
			var a=Vector2(w[0],w[1])
			var c=Vector2(w[2],w[3])
			var n=maxi(1,ceili(a.distance_to(c)/.34))
			for k in n:
				var q=to_world(a.lerp(c,(k+.5)/n))
				o.discs.append(Vector3(q.x,q.y,.19))
		for t in o.plan.things:
			if Plans.SIZE[t.k].z<1.5 or t.has("gone"):continue
			var q=to_world(t.p)
			o.discs.append(Vector3(q.x,q.y,minf(t.r.size.x,t.r.size.y)*.5))
	return o.discs

# --- Drawing ----------------------------------------------------------------------------

func draw(dt:float):
	fittings.draw(dt)
	var at=game.walker.hero.body.get_global_transform_interpolated().origin
	# Set down somewhere else, the picture of him is still on its way: it must not look into rooms.
	var stood:Vector2=game.walker.hero.p
	sight.tick(dt,Vector2(at.x,at.z) if stood.distance_to(Vector2(at.x,at.z))<1.5 else stood)
	# Going out he sees the rooms until the walls have closed over them, or until those that are
	# drawn for a house before him (world/cutaway.gd) take their place.
	var before_=game.cutaway.down.get(s.p) if not s.is_empty() else null
	if inside:leaving=true
	elif leaving:leaving=ready_ and floor_==0 and (cut<s.y+3. if before_==null else before_.node==null)
	for f in storeys:storeys[f].node.visible=(inside or leaving or f==0 and leaves.any()) and f==floor_
	leaves.draw(fittings.stub)
	if skin==null:return
	var level=s.y+Plans.level(s,floor_)
	if inside:
		var top=s.y+Plans.level(s,s.floors)+maxf(4.,s.get("rise",0.)+1.)
		if cut>top:
			cut=top
			# It was sawn off already: on from there.
			if before_!=null:cut=minf(cut,before_.cut)
			elif game.cutaway.handed.x==s.p.x and game.cutaway.handed.y==s.p.y:cut=minf(cut,game.cutaway.handed.z)
		cut=maxf(level+.03,cut-dt*maxf(9.,(cut-level)*7.)) if cut>level else level+.03
	else:cut=1e6 if cut>s.y+Plans.level(s,s.floors)+maxf(4.,s.get("rise",0.)+1.) else cut+dt*26.
	skin.set_shader_parameter("cut",cut)
	mat.set_shader_parameter("ground",level)
	mat.set_shader_parameter("ceiling",3.3 if flight<0 else 4.)
	mat.set_shader_parameter("head",Rooms.head(s,floor_))
	clear_stairs(dt)

# Behind the stairs that lead up, and on those that lead down under them, he would be out of sight.
func clear_stairs(dt:float):
	var f=Plans.flight(s)
	var q=to_own(game.walker.hero.p)
	var away=inside and not f.is_empty() and (flight>=0 and flight==floor_-1 or flight<0 and q.y<f.b+.05 and absf(q.x-Plans.core(s))<Plans.CORE*.5)
	stairs_high=move_toward(stairs_high,0. if away else 4.,dt*12.)
	mat.set_shader_parameter("flight_high",stairs_high)
	if not f.is_empty():mat.set_shader_parameter("flight",Vector4(f.x,f.b,f.x+Plans.FLIGHT,f.a))

func lit()->Array:
	return ([mat] if skin==null else [mat,skin])+fittings.lit()+[leaves.mat]
