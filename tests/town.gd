extends RefCounted
# Checks of the city and of the rooms inside its buildings. Run by tests/check.gd.
const L=preload("res://world/land.gd")
const City=preload("res://world/city.gd")
const Cityplan=preload("res://world/cityplan.gd")
const Building=preload("res://world/building.gd")
const Plans=preload("res://world/plans.gd")
const Indoors=preload("res://life/indoors.gd")
const Loot=preload("res://life/loot.gd")
const Walker=preload("res://drive/walker.gd")
# Size of a person, and of the grid the rooms are searched on.
const BODY:=.3
const GRID:=.15
var t

func _init(to):
	t=to

func run():
	rooms()
	cut()
	city()

func dice(n:int)->RandomNumberGenerator:
	var r=RandomNumberGenerator.new()
	r.seed=n
	return r

func blocked(rects:Array,q:Vector2)->bool:
	for o in rects:
		var d=Vector2(maxf(maxf(o.position.x-q.x,q.x-o.end.x),0.),maxf(maxf(o.position.y-q.y,q.y-o.end.y),0.))
		if d.length_squared()<BODY*BODY:return true
	return false

# Where one can walk on a storey, coming in by the doors or up the stairs.
func reached(house,s:Dictionary,f:int,plan:Dictionary)->Dictionary:
	var rects=house.rects(plan)
	var stairs=Plans.flight(s)
	var open=[]
	if f==0:
		for o in Plans.outs(s):open.append(Vector2i(roundi(o.x/GRID),roundi((o.z-.45)/GRID)))
	else:open.append(Vector2i(roundi((stairs.x+Plans.FLIGHT*.5)/GRID),roundi((stairs.b-.45)/GRID)))
	var seen={}
	for q in open:seen[q]=true
	while not open.is_empty():
		var c=open.pop_back()
		for d in [Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN]:
			var q=c+d
			var w=Vector2(q)*GRID
			if seen.has(q) or absf(w.x)>s.w*.5 or absf(w.y)>s.d*.5 or blocked(rects,w):continue
			seen[q]=true
			open.append(q)
	return seen

func rooms():
	var house=Indoors.new()
	var made=[]
	for k in 2:
		for w in [[9.75,11.5,4],[13.,11.5,5],[16.25,11.5,4],[19.5,13.,5],[11.4,10.4,3]]:made.append(Building.flats(dice(k),w[0],w[1],w[2],.6,k==0,k==1))
		for style in ["coast","plain","timber","highland"]:made.append(Building.house(dice(k+7),style,.3+k*.4,8.6+k*.6,8.2+k*.3))
		for use in ["school","health","police","fire","townhall","library"]:
			made.append(Building.civic(dice(k),use,22.75,14.))
			made.append(Building.civic(dice(k),use,13.,11.))
		for use in [["market",22.75,15.],["market",13.,10.8],["garage",11.2,9.4],["mill",22.75,15.],["depot",19.5,14.],["barn",9.,7.6]]:made.append(Building.hall(dice(k),use[0],use[1],use[2]))
	var count=0
	var lost=[]
	var boxes=0
	var far=0
	var beds=0
	for s in made:
		for f in mini(s.floors,2):
			house.s=s
			var plan=Plans.plan(s,f)
			var seen=reached(house,s,f,plan)
			for r in plan.rooms:
				count+=1
				var middle:Rect2=r.r.grow(-.35)
				if not seen.keys().any(func(q):return middle.has_point(Vector2(q)*GRID)):lost.append("%s %s %d"%[s.kind,r.k,f])
			for thing in plan.things:
				if Loot.BEDS.has(thing.k):beds+=1
				if not Loot.BOX.has(thing.k):continue
				boxes+=1
				if not seen.keys().any(func(q):var w=Vector2(q)*GRID;return w.clamp(thing.r.position,thing.r.end).distance_to(w)<.62):far+=1
	house.free()
	print("Buildings ",made.size(),", rooms ",count," shut off ",lost,", cupboards ",boxes," out of reach ",far,", beds ",beds)
	t.test(lost.is_empty() and count>250,"every room of every kind of building can be walked into")
	t.test(far<=boxes*.03 and boxes>800,"cupboards and shelves can be stood in front of")

# A building comes down only when it stands between him and the camera.
func cut():
	var Cutaway=load("res://world/cutaway.gd")
	var s=Building.flats(dice(3),13.,11.5,4,.6,false,false)
	s.p=Vector2(100,50)
	s.y=2.
	var wrong=[]
	for turn in 8:
		s.yaw=turn*TAU/8.
		for look in [Vector2(-.55,-44.),Vector2(0.,-53.)]:
			var toward=Basis.from_euler(Vector3(deg_to_rad(look.y),look.x,0.)).z
			var flat=Vector2(toward.x,toward.z).normalized()
			var side=flat.orthogonal()
			for k in [[flat*12.,false],[-flat*9.5,true],[-flat*30.,false],[side*14.,false],[-side*14.,false],[Vector2.ZERO,false]]:
				var q=s.p+k[0]
				if Cutaway.hides(s,Vector3(q.x,3.,q.y),toward)!=k[1]:wrong.append([turn,look,k])
	t.test(wrong.is_empty(),"a wall he stands before is left alone, one that hides him gives way %s"%str(wrong.slice(0,2)))
	# What only the roof hides counts too. A pitched one is flatter than the look down on it:
	# its eaves decide. The head of the stairs on a flat one stands out.
	var roofs=[]
	for top in ["flat","hip","gable"]:
		s.yaw=0.
		s.top=top
		s.hut=Rect2(-1.6,-s.d*.5+.75,3.2,4.5)
		if top!="flat":s.erase("hut")
		var toward=Basis.from_euler(Vector3(deg_to_rad(-44.),0.,0.)).z
		var free=0
		while Cutaway.hides(s,Vector3(s.p.x,3.,s.p.y-s.d*.5-.5-free*.25),toward):free+=1
		var beside=0
		while Cutaway.hides(s,Vector3(s.p.x+5.2,3.,s.p.y-s.d*.5-.5-beside*.25),toward):beside+=1
		roofs.append([free*.25,beside*.25])
	t.test(roofs[0][0]>roofs[0][1]+.4 and absf(roofs[1][0]-roofs[0][1])<.8 and absf(roofs[2][0]-roofs[0][1])<.8,"roofs and stair heads count when they hide him %s"%str(roofs))
	s.top="flat"
	s.erase("hut")
	# Down in a moment and up again once he is clear.
	var c=Cutaway.new()
	var toward=Basis.from_euler(Vector3(deg_to_rad(-44.),-.55,0.)).z
	var root=Node3D.new()
	var it={"build":s,"gone":false}
	var scene={"chunks":{0:{"items":[it]}},"settlement":{"root":root}}
	var stage=Stage.new()
	stage.chunks=scene.chunks
	stage.settlement=scene.settlement
	var behind=s.p-Vector2(toward.x,toward.z).normalized()*9.5
	for k in 40:
		c.tick(.05,stage,[Vector3(behind.x,3.,behind.y)],[],toward)
		OS.delay_msec(4)
	var low=c.down.has(s.p) and c.down[s.p].cut<s.y+1.2 and c.down[s.p].fill==0. and c.lit().size()==1
	for k in 60:c.tick(.05,stage,[Vector3(200,3,200)],[],toward)
	t.test(low and c.down.is_empty(),"it sinks to a low wall with its rooms in view and rises again")
	# Unloaded while it is down: forgotten, not looked for in vain.
	c.tick(.25,stage,[Vector3(behind.x,3.,behind.y)],[],toward)
	var held=c.down.size()==1
	it.gone=true
	c.feed([])
	c.tick(.05,stage,[Vector3(behind.x,3.,behind.y)],[],toward)
	t.test(held and c.down.is_empty(),"one that is unloaded meanwhile is let go")
	c.clear()
	root.free()

class Stage:
	var chunks
	var settlement
	func distance_to(_k,_p)->float:return 0.

func city():
	var town=L.city_of(0,0)
	var again=[]
	var minutes=2.*Cityplan.RADIUS/Walker.WALK/60.
	print(town.name," at ",town.p.round(),": straight across at a walk ",snappedf(minutes,.1)," min")
	t.test(town.size==4 and minutes>=15.,"a city takes a quarter of an hour to walk through")
	# Every street but the odd one along a shore has a building one can enter.
	var doors={}
	var kinds={}
	for x in range(-3,3):
		for y in range(-3,3):
			var q=Cityplan.quarter(town,x,y)
			if q.is_empty():continue
			kinds[q.kind]=true
			for o in City.pieces(town,x,y):
				if not o.k in ["flats","house","hall","civic"]:continue
				var front:Vector2=o.p+City.FACE[o.turn]*o.d*.5
				if not City.stands(o,town.p+o.p.rotated(town.angle),town.angle+o.turn*PI*.5):continue
				var key=Vector2i((front/40.).floor())
				if not doors.has(key):doors[key]=[]
				doors[key].append(front)
	var streets=0
	var empty=0
	for i in range(-1,2):
		for j in range(-1,2):
			for e in L.edges_of(town.cell.x+i,town.cell.y+j):
				if e.id.z<10 or L.node(town.cell.x+i,town.cell.y+j).get("size",0)!=4:continue
				streets+=1
				var found=false
				for k in e.pts.size()-1:
					var a=(e.pts[k]-town.p).rotated(-town.angle)
					var b=(e.pts[k+1]-town.p).rotated(-town.angle)
					for m in range(0,int(a.distance_to(b)),12):
						var at=a.move_toward(b,m)
						var key=Vector2i((at/40.).floor())
						for dx in [-1,0,1]:
							for dy in [-1,0,1]:
								if doors.get(key+Vector2i(dx,dy),[]).any(func(d):return d.distance_to(at)<24.):found=true
						if found:break
					if found:break
				if not found:empty+=1
	var total=0
	for k in doors:total+=doors[k].size()
	print("Streets ",streets," without a door ",empty,", buildings ",total,", quarters ",kinds.keys())
	t.test(streets>100 and empty<=streets*.03 and total>2000,"every street has buildings that can be entered")
	t.test(kinds.size()==6,"centre, outer blocks, estates, works and the edge")
	var p=town.p+Vector2(120,90).rotated(town.angle)
	for k in 2:
		var c=preload("res://world/chunk.gd").new()
		var data=c.build(Vector2i((p/64.).floor()))
		again.append(var_to_str([data.solids,data.props.map(func(s):return [s.p,s.get("plan",""),s.batch.verts.size()])]))
	t.test(again[0]==again[1],"a block of the city is the same on every visit")
