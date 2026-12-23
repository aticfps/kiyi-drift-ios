extends RefCounted
# PART=homes: what stands in the rooms, how each house ended, the small houses of the large places.
const L=preload("res://world/land.gd")
const Building=preload("res://world/building.gd")
const Plans=preload("res://world/plans.gd")
const Rooms=preload("res://world/rooms.gd")
const Decor=preload("res://world/decor.gd")
const Tales=preload("res://world/tales.gd")
const Sights=preload("res://world/sights.gd")
const Outpost=preload("res://world/outpost.gd")
const Landmark=preload("res://world/landmark.gd")
const Batch=preload("res://world/batch.gd")
const Loot=preload("res://life/loot.gd")
const Salvage=preload("res://life/salvage.gd")
const Items=preload("res://life/items.gd")
const Story=preload("res://life/story.gd")
var t
var g
var s
var u

func _init(to):t=to

func dice(k:int)->RandomNumberGenerator:
	var r=RandomNumberGenerator.new()
	r.seed=k
	return r

func run(tree:SceneTree):
	known()
	full()
	tales()
	small()
	grounds()
	drawn()
	g=load("res://coast.tscn").instantiate()
	tree.root.add_child(g)
	await tree.process_frame
	g.set_physics_process(false)
	s=g.life
	s.file=""
	g.on_action("life")
	visit(tree)
	g.queue_free()
	await tree.process_frame

# Every name in every list means something everywhere it is used.
func known():
	var bad=[]
	var b=Batch.new()
	for name in Plans.SIZE:
		var from=b.verts.size()
		Rooms.thing(b,name,dice(3))
		if b.verts.size()==from:bad.append("empty "+name)
		var size:Vector3=Plans.SIZE[name]
		for k in range(from,b.verts.size()):
			var v=b.verts[k]
			# Nothing reaches far beyond the floor it is given: it would stand in a wall.
			if absf(v.x)>size.x*.5+.42 or absf(v.z)>size.y*.5+.62 or v.y>size.z+1.15 or v.y<-.06 or not v.is_finite():
				bad.append("%s reaches %s of %s"%[name,v.snapped(Vector3.ONE*.01),size])
				break
	for table in [Plans.KEEP,Plans.MIDDLE]:for r in table:for n in table[r]:if not Plans.SIZE.has(n):bad.append(n)
	for r in Plans.EXTRA:for n in Plans.EXTRA[r][1]:if not Plans.SIZE.has(n):bad.append(n)
	for tale in Tales.SIGNS:for r in Tales.SIGNS[tale]:for n in Tales.SIGNS[tale][r]:if not Plans.SIZE.has(n):bad.append(n)
	for kind in Plans.PUBLIC:for row in Plans.PUBLIC[kind]:for r in row:if not Plans.KEEP.has(r):bad.append("room "+r)
	for kind in Plans.ASIDE:for r in Plans.ASIDE[kind]:if not Plans.KEEP.has(r):bad.append("room "+r)
	for k in Loot.BOX:
		if not Plans.SIZE.has(k):bad.append("box "+k)
		for id in Loot.BOX[k][4]:if not Items.DEF.has(id):bad.append(id)
	for k in Loot.PLACE:for id in Loot.PLACE[k][5]:if not Items.DEF.has(id):bad.append(id)
	for k in Salvage.WHAT:for q in Salvage.WHAT[k][2]:if not Items.DEF.has(q[0]):bad.append(q[0])
	t.test(bad.is_empty() and Plans.SIZE.size()>120,"%d kinds of furniture, each drawn within its floor: %s"%[Plans.SIZE.size(),str(bad.slice(0,6))])
	var n=0
	var plain=[]
	for list in [Decor.TOPS,Decor.HUNG]:
		for k in list:
			for what in list[k]:
				var from=b.verts.size()
				if list==Decor.TOPS:Decor.bit(b,what,Vector3.ZERO,dice(5))
				else:Decor.hang(b,what,Vector3.ZERO,Vector3.BACK,dice(5))
				n+=1
				if b.verts.size()==from:plain.append(what)
	t.test(plain.is_empty() and n>150,"everything on tables and walls is drawn: %s"%[plain])

func made()->Array:
	var out=[]
	for k in 2:
		for kind in Plans.PUBLIC:
			if Building.CIVIC.has(kind):out.append(Building.civic(dice(k*7+out.size()),kind,22.+k*4.,14.))
		for kind in ["mill","depot","garage","barn","market"]:out.append(Building.hall(dice(k+out.size()),kind,17.,12.5))
		for kind in Building.SHOWN:out.append(Building.hall(dice(k+out.size()),kind,13. if kind!="kiosk" else 4.8,10. if kind!="kiosk" else 4.2))
		for style in Building.STYLE:out.append(Building.house(dice(k+out.size()),style,.9,10.5,9.))
		for i in 3:out.append(Building.flats(dice(k*5+i),16.25,11.5,4,.6,false,false))
	return out

func full():
	var clash=[]
	var outside=[]
	var bare=[]
	var kinds={}
	var most=0
	var longest=0
	for b in made():
		for f in mini(b.floors,2):
			var from=Time.get_ticks_usec()
			var p=Plans.plan(b,f)
			longest=maxi(longest,Time.get_ticks_usec()-from)
			most=maxi(most,p.things.size())
			var held={}
			for i in p.things.size():
				var a=p.things[i]
				kinds[a.k]=true
				held[a.room]=held.get(a.room,0)+1
				if not p.rooms[a.room].r.grow(.03).encloses(a.r):outside.append("%s in %s"%[a.k,p.rooms[a.room].k])
				if a.k in Plans.SOFT:continue
				for j in i:
					var c=p.things[j]
					if not c.k in Plans.SOFT and a.r.grow(-.02).intersects(c.r.grow(-.02)):clash.append([a.k,c.k,b.kind])
			for k in p.rooms.size():
				var r=p.rooms[k]
				if r.r.get_area()>12. and r.r.size[r.r.size.min_axis_index()]>2.6 and not r.k in ["hall","entry","core","park","cell"] and not b.kind in Plans.BURIED and held.get(k,0)<2:bare.append("%s in %s"%[r.k,b.kind])
	t.test(clash.is_empty() and outside.is_empty(),"no piece stands in another or in a wall: %s %s"%[clash.slice(0,3),outside.slice(0,3)])
	t.test(bare.size()<=3,"no large room is empty: %s"%[bare.slice(0,12)])
	t.test(kinds.size()>100 and most<150,"%d kinds of furniture stand somewhere, at most %d on a floor"%[kinds.size(),most])
	t.test(longest<120000,"a floor is planned in %.1f ms at worst, beside the game"%[longest/1000.])
	# The same house is the same house.
	var b=made()[5]
	t.test(str(Plans.plan(b,0).things)==str(Plans.plan(b,0).things),"a house looks the same each time")

func tales():
	var count={}
	var by={}
	for k in 600:
		var b={"seed":k*977+13,"kind":"house","fate":""}
		count[Tales.of(b)]=count.get(Tales.of(b),0)+1
		for fate in Tales.FATES:
			b.fate=fate
			if Tales.of(b)==Tales.FATES[fate]:by[fate]=by.get(fate,0)+1
	t.test(count.size()==6 and count.values().min()>20,"six endings, all of them happen: %s"%[count])
	t.test(by.values().min()>270 and by.values().max()<560,"most houses end as their town did, never all: %s"%[by])
	t.test(Tales.of({"seed":5,"kind":"house","fate":"panic","lived":true})=="left" and Tales.of({"seed":5,"kind":"vault","fate":"panic"})=="left","where people live nothing of it is seen")
	for k in Tales.WORDS:if not Tales.LETTERS.has(k) or Tales.LETTERS[k].any(func(i):return i<0 or i>=Story.LETTERS.size()):t.test(false,"letters of "+k)
	# What each ending leaves in the rooms.
	var traces={}
	for k in 160:
		var b=Building.house(dice(k*3+1),"plain",.9,10.5,9.)
		var tale=Tales.of(b)
		for thing in Plans.plan(b,0).things:
			if thing.k in ["barrier","sleepbag","covered","campstove","heap","candles","jugs","cans"]:
				var e=traces.get_or_add(tale,{})
				e[thing.k]=e.get(thing.k,0)+1
	t.test(traces.get("stood",{}).has("barrier") and traces.get("sick",{}).has("covered") and traces.get("camp",{}).has("campstove") and traces.get("looted",{}).has("heap"),"the rooms show it: %s"%[traces])
	t.test(not traces.get("left",{}).has("covered") and not traces.get("left",{}).has("barrier"),"and only it")
	# Emptied houses are emptier, and some hold a word.
	var gone=0
	var words=0
	var all=0
	for k in 300:
		var b={"seed":k*431+7,"kind":"house","fate":"siege"}
		for i in 12:
			all+=1
			if Tales.bare(b,0,i):gone+=1
			var word=Tales.letter_in(b,0,i,"night")
			if word>=0:
				words+=1
				if not word in Tales.LETTERS[Tales.of(b)]:t.test(false,"a letter of another ending")
	t.test(gone>all*.01 and gone<all*.2 and words>all*.04 and words<all*.1,"%d of %d emptied, %d with a letter"%[gone,all,words])

func small():
	var bad=[]
	for kind in Building.SHOWN:
		var b=Building.hall(dice(9),kind,13. if kind!="kiosk" else 4.8,10. if kind!="kiosk" else 4.2)
		var ways=Plans.outs(b)
		if ways.size()!=1 or ways[0].k!="show" or not Loot.PLACE.has(kind) or not Plans.KEEP.has(kind) or b.label=="":bad.append(kind)
		var p=Plans.plan(b,0)
		if not p.doors.any(func(d):return d.out==0) or p.things.size()<4:bad.append(kind+" inside")
		var raised=Building.raise(b,Vector2(40,-30),0.,0.)
		if raised.batch.verts.size()<300:bad.append(kind+" outside")
	t.test(bad.is_empty() and Building.SHOWN.size()==7,"seven small houses with a door, a name and a use: %s"%[bad])

# The large places, over many plots: everything finds room and nothing stands in another.
func grounds():
	var missing=[]
	var clash=[]
	for use in Sights.MORE:
		var got={}
		var n=8
		for k in n:
			var half={"stadium":Vector2(82.,82.),"fair":Vector2(78.,78.),"zoo":Vector2(78.,78.),"otogar":Vector2(70.,78.),"han":Vector2(20.,20.)}[use]
			var q={"rng":dice(k*31+7),"out":[],"rich":.5,"style":"coast","angle":k*.7}
			Sights.lay(q,use,Rect2(Vector2(100.+k*37.,50.)-half,half*2.),k%4)
			var fresh=[]
			for o in q.out:
				var name=o.get("kind",o.k)
				got[name]=got.get(name,0)+1
				if o.k=="hall" or Sights.MORE[use].any(func(m):return m[0]==name):fresh.append(o)
			for i in fresh.size():
				for j in i:
					var a=fresh[i]
					var c=fresh[j]
					var size=func(o)->float:return minf(o.w,o.d)*.5 if o.has("w") else minf(o.room.x,o.room.y)
					if a.p.distance_to(c.p)<size.call(a)+size.call(c):clash.append([use,a.kind,c.kind])
		for m in Sights.MORE[use]:
			var name=m[1] if m[0]=="hall" else m[0]
			if got.get(name,0)<n*m[4]*.6:missing.append([use,name,got.get(name,0)])
	t.test(missing.is_empty() and clash.is_empty(),"fair, zoo, stadium, coach station and han hold all of it: %s %s"%[missing,clash.slice(0,3)])
	var rows={}
	for x in range(-2,3):
		for y in range(-2,3):
			for q in Landmark.of_city(Vector2i(x,y)):
				if not Outpost.MORE_.has(q.kind) or rows.get(q.kind,0)>1:continue
				rows[q.kind]=rows.get(q.kind,0)+1
				var pieces=Outpost.pieces(q)
				var houses=pieces.filter(func(o):return o.has("build"))
				for a in houses:
					for o in pieces:
						if is_same(a,o) or not o.has("at") or o.kind in ["tarmac2","stripe","digits","mesh","kerb","notice"]:continue
						var d=(o.at-a.at).rotated(-a.way)
						if absf(d.x)<a.w*.5-.2 and absf(d.y)<a.d*.5-.2:clash.append([q.kind,a.build,o.kind])
	t.test(clash.is_empty() and rows.size()>=2,"nor at airports, harbours and camps %s: %s"%[rows,clash.slice(0,4)])

func drawn():
	var most=0
	var wild=0
	for b in made():
		var mesh=Rooms.build(b,Plans.plan(b,0))
		most=maxi(most,mesh.verts.size())
		for v in mesh.verts:if not v.is_finite() or absf(v.x)>b.w*.5+1. or absf(v.z)>b.d*.5+1.:wild+=1
	t.test(wild==0 and most<110000,"no storey has more than %d corners, none lies outside"%most)

# Walking into one, searching it, reading what was left, taking a new piece apart.
func visit(tree:SceneTree):
	load("res://life/undead.gd").share=0.
	var town=L.node(8,-8)
	g.aim=L.xyz(town.p)
	g.scene.update(town.p,150.)
	g.scene.finish()
	var house=s.house
	var fates={}
	var item=null
	for k in g.scene.chunks:
		for q in g.scene.chunks[k].items:
			if q.get("build")==null:continue
			fates[q.build.get("fate","?")]=true
			if item==null and q.build.use=="house":item=q
	t.test(item!=null and fates.size()>=1 and not fates.has("?"),"every house knows how its town ended: %s"%[fates.keys()])
	if item==null:return
	house.take(item)
	house.collect(0,true)
	s.notes.clear()
	house.inside=true
	house.remark()
	var said=s.notes.map(func(n):return n[0])
	t.test(said.any(func(w):return w in Tales.WORDS[Tales.of(house.s)]),"the first look round tells how it ended: %s"%[said])
	s.notes.clear()
	house.remark()
	t.test(s.notes.is_empty(),"and only the first")
	var was=house.s
	house.s=was.duplicate()
	house.s.lived=true
	house.told.clear()
	house.remark()
	t.test(s.notes.is_empty(),"nothing is said in a house people live in")
	house.s=was
	# A house where a letter lies: searched, it is in his hands and can be read.
	var things=house.things()
	var at=-1
	for k in things.size():if Loot.BOX.has(things[k].k) and not Tales.bare(was,0,k):at=k
	var found=house.rummage(at)
	t.test(at>=0 and found is Array and s.searched.has(house.box_key(at)),"what stands there can be searched")
	for k in range(8,Story.LETTERS.size()):
		var l=Story.letter(k)
		if l.name=="" or Story.LETTERS[k][1].length()<60 or Story.LETTERS[k][1].length()>330:t.test(false,"letter %d"%k)
	s.story.read_letter(Story.letter(12))
	t.test(12 in s.story.state.letters,"a letter of those who held out is read")
	# Taking a piece apart leaves the others with their numbers.
	s.bag.append(Items.make("hammer"))
	var target=-1
	for k in things.size():if Salvage.WHAT.has(things[k].k) and k!=at:target=k
	var names=things.map(func(q):return q.k)
	house.unmake(target)
	t.test(house.things()[target].has("gone") and house.things().map(func(q):return q.k)==names,"a piece taken apart leaves the rest as they were")
