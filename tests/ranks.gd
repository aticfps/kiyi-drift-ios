extends RefCounted
# Checks of what the roads between places are made of, run by tests/check.gd (PART=ranks):
# towns hang together on asphalt, one surface turns into the next little by little, the
# plan is the same from whichever side somebody comes, and what the device keeps of it is
# what it would find out itself.
const L=preload("res://world/land.gd")
const Ranks=preload("res://world/ranks.gd")
const Genesis=preload("res://world/genesis.gd")
const Ledger=preload("res://world/ledger.gd")
const Atlas=preload("res://drive/atlas.gd")
const R:=4
var t

func _init(to):
	t=to

func run(_tree:SceneTree):
	Genesis.use(777)
	network()
	soft()
	drawn()
	same()
	kept()
	Genesis.use(L.HOME)

func all()->Array:
	var out=[]
	for i in range(-R,R+1):
		for j in range(-R,R+1):out.append_array(L.trunks_of(i,j))
	return out

# --- The network --------------------------------------------------------------------------

func network():
	var edges=all()
	var share={}
	var km=0.
	var part={}
	var root=func(c):
		while part.get(c,c)!=c:c=part[c]
		return c
	for e in edges:
		var long=L.run_of(e).arcs[-1]
		share[e.rank]=share.get(e.rank,0.)+long
		km+=long
		if e.rank<Ranks.COUNTRY:continue
		var a=root.call(Vector2i(e.id.x,e.id.y))
		var b=root.call(Vector2i(e.id.x+(e.id.z&1),e.id.y+(e.id.z>>1)))
		if a!=b:part[a]=b
	t.test(share.size()==4 and share.values().all(func(s):return s>km*.04),"a country has main roads, village roads, gravel and tracks %s"%[share])
	var paved=(share.get(2,0.)+share.get(3,0.))/km
	t.test(paved>.25 and paved<.65,"asphalt leaves the towns, and does not take over: %.0f %%"%(paved*100.))
	var many={}
	var places=0
	for i in range(-R+1,R):
		for j in range(-R+1,R):
			var n=L.node(i,j)
			if n.is_empty() or n.size<2:continue
			places+=1
			var r=root.call(n.cell)
			many[r]=many.get(r,0)+1
	var alone=many.values().filter(func(k):return k==1).size()
	t.test(places>6 and alone<=places*.25,"most villages and towns reach another one on asphalt: %d of %d"%[places-alone,places])
	# Whatever was planned with asphalt is really there.
	var lost=[]
	var there={}
	for e in edges:there[e.id]=e.rank
	for i in range(-R+1,R):
		for j in range(-R+1,R):
			var way=Ranks.needs(Vector2i(i,j))
			for id in way:
				if way[id]>Ranks.GRAVEL and absi(id.x)<R and absi(id.y)<R and there.get(id,-1)<way[id]:lost.append(id)
	t.test(lost.is_empty(),"no asphalt was planned where no road can be laid %s"%[lost.slice(0,3)])
	t.test(edges.all(func(e):return e.kind==L.surface(e.rank)),"every road is made of what its rank asks for")
	# Nobody ends a main road at a crossing in the fields.
	var ends={}
	for e in edges:
		if e.rank<Ranks.MAIN:continue
		for c in [Vector2i(e.id.x,e.id.y),Vector2i(e.id.x+(e.id.z&1),e.id.y+(e.id.z>>1))]:ends[c]=ends.get(c,0)+1
	var stubs=ends.keys().filter(func(c):return ends[c]==1 and maxi(absi(c.x),absi(c.y))<R and L.node(c.x,c.y).size<3)
	t.test(ends.size()>2 and stubs.is_empty(),"a main road goes on until it is in a town %s"%[stubs])

# --- From one to the next -----------------------------------------------------------------

func soft():
	var worst=0.
	var at=null
	var grip=0.
	var where=null
	var changes=0
	var kinds={}
	for e in all():
		var run=L.run_of(e)
		var before=null
		var a=0.
		# Along the whole road and into the streets at both ends, in steps of two metres.
		for k in e.pts.size()-1:
			var d=e.pts[k].distance_to(e.pts[k+1])
			var s=0.
			while s<d:
				var hard=L.hardness(e,a+s,run.arcs[-1]).x
				if before!=null and absf(hard-before)>worst:
					worst=absf(hard-before)
					at=e.id
				if before!=null and hard!=before:changes+=1
				before=hard
				kinds[L.made_of(hard)]=true
				s+=2.
			a+=d
	t.test(changes>50 and worst<.2 and kinds.size()==3,"no surface ends with a cut: at most %.2f in two metres %s"%[worst,at])
	# What the tyres feel, where a road leaves a place: over the seam between two roads too.
	var seen=0
	for e in all():
		if seen>40:break
		for s in 2:
			var c=Vector2i(e.id.x+(e.id.z&1)*s,e.id.y+(e.id.z>>1)*s)
			if L.node(c.x,c.y).size in [0,4]:continue
			seen+=1
			var p:Vector2=e.pts[0 if s==0 else -1]
			var q:Vector2=e.pts[1 if s==0 else -2]
			var dir=p.direction_to(q)
			var last=null
			for k in range(-12,13):
				var x=p+dir*k
				var road=L.road_at(x)
				if absf(road[0])>2. or absf(Vector2(road[4],road[5]).dot(dir))<.97 or L.on_bridge(x):
					last=null
					continue
				if last!=null and absf(road[10]-last)>grip:
					grip=absf(road[10]-last)
					where=x
				last=road[10]
	t.test(seen>10 and grip<.35,"the streets of a place take up the road that comes in: %.2f a metre at %s"%[grip,where])
	# Half gravel, half earth: the weights share it.
	var fine=0
	var halves=0
	for e in all():
		if e.rank>1 or halves>60:continue
		for k in range(1,e.pts.size()-1,2):
			var road=L.road_at(e.pts[k])
			if road[7]!=0. or road[10]<=.1 or road[10]>=.9 or absf(road[0])>1.:continue
			halves+=1
			var w=L.ground_weights(e.pts[k],road)
			if absf(w[L.GRAVEL]-road[10])<.02 and absf(w[L.DIRT]-1.+road[10])<.02:fine+=1
	t.test(halves>0 and fine==halves,"where gravel runs out both grounds have their say: %d of %d"%[fine,halves])

func drawn():
	var found=null
	for e in all():
		if e.rank==Ranks.MAIN and e.pts.size()>30:
			var p:Vector2=e.pts[15]
			if not L.on_bridge(p) and L.ways().near(Rect2(p,Vector2.ZERO).grow(60.)).is_empty():
				found=p
				break
	if found==null:
		t.test(false,"there is a main road to draw")
		return
	var sheet=Atlas.sheet_of(found)
	var img=Atlas.draw(sheet)
	var q=(found-Vector2(sheet)*Atlas.SHEET)*.5
	t.test(img.get_pixelv(Vector2i(q)).is_equal_approx(img.get_pixelv(Vector2i(q))) and near(img.get_pixelv(Vector2i(q)),Atlas.WAY[3]),"the map shows it as a paved road")
	var road=L.road_at(found)
	t.test(road.size()==13 and road[10]==3. and road[11]==0. and road[12]>=0. and road[12]<=1.,"and out there it has no pavement")

func near(a:Color,b:Color)->bool:
	return absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b)<.03

# --- The same for everybody ---------------------------------------------------------------

func ranks(order:Array)->Dictionary:
	var out={}
	for m in order:
		for k in range(1,4):out[Vector3i(m.x,m.y,k)]=Ranks.of(Vector3i(m.x,m.y,k))
	return out

func same():
	var cells=[]
	for i in range(-2,2):
		for j in range(-2,2):cells.append(Vector2i(i,j))
	L.forget()
	var one=ranks(cells)
	L.forget()
	# Somebody comes from far away in the east.
	Ranks.of(Vector3i(8,1,1))
	Ranks.of(Vector3i(-7,-5,2))
	cells.reverse()
	var two=ranks(cells)
	t.test(one.size()==48 and one.keys().all(func(id):return one[id]==two[id]),"the roads are the same from whichever side he comes")
	# On another thread, as the scout does it.
	L.forget()
	var box={}
	WorkerThreadPool.wait_for_task_completion(WorkerThreadPool.add_task(func():box.out=ranks(cells)))
	t.test(box.out==two,"and whoever asks")

func kept():
	var was=[Ledger.on,Ledger.dir]
	Ledger.on=true
	Ledger.dir="user://roads_test"
	if DirAccess.dir_exists_absolute(Ledger.dir):
		for f in DirAccess.get_files_at(Ledger.dir):DirAccess.remove_absolute(Ledger.dir+"/"+f)
	L.forget()
	t.test(not Ledger.recall(),"nothing is known of a new world")
	var t0=Time.get_ticks_usec()
	var edges=all()
	var slow=Time.get_ticks_usec()-t0
	t.test(Ledger.keep() and not Ledger.keep(),"what was found is written, and only once")
	L.forget()
	t0=Time.get_ticks_usec()
	var had=Ledger.recall()
	var again=all()
	var fast=Time.get_ticks_usec()-t0
	t.test(had and hash(again)==hash(edges),"read again it is the same country")
	t.test(fast*3<slow,"in a fraction of the time: %d ms instead of %d"%[fast/1000,slow/1000])
	# A file of other scripts, a broken one, one of another world.
	var path=Ledger.path_of(L.SEED)
	Ledger.maker+=1
	L.forget()
	t.test(not Ledger.recall() and L.straights.is_empty(),"what another version found out is not believed")
	Ledger.maker-=1
	DirAccess.copy_absolute(path,Ledger.path_of(778))
	Genesis.use(778)
	t.test(not Ledger.recall() and L.straights.is_empty(),"nor what belongs to another world")
	Genesis.use(777)
	var f=FileAccess.open(path,FileAccess.READ_WRITE)
	f.store_buffer(PackedByteArray([1,2,3,4,5,6,7,8,9]))
	f.close()
	t.test(not Ledger.recall() and L.straights.is_empty(),"nor a broken file")
	for k in 6:DirAccess.copy_absolute(path,Ledger.path_of(9000+k))
	Ledger.thin()
	t.test(DirAccess.get_files_at(Ledger.dir).size()==Ledger.MOST,"only a few worlds are kept")
	for q in DirAccess.get_files_at(Ledger.dir):DirAccess.remove_absolute(Ledger.dir+"/"+q)
	DirAccess.remove_absolute(Ledger.dir)
	Ledger.on=was[0]
	Ledger.dir=was[1]
	Ledger.written=0
