extends SceneTree
# Parça denetimi: her araba × her görünen parça. Havada duran, tekere giren, yere değen, gövdeye gömülen,
# ön camı kapatan ya da başka yüzeyle aynı düzlemde titreyen parça hatadır.
#   godot --headless --path . --script tests/parts.gd -- k/n [id ...]
const Kit=preload("res://cars/kit.gd")
const Smith=preload("res://cars/smith.gd")
const Batch=preload("res://world/batch.gd")
const Shop=preload("res://race/shop.gd")
const CELL:=.03
# Birlikte denenen tarifler: her seçenek en az birinde geçer.
const TRIES:=[
	{"arches":1,"split":1,"canard":1,"skirt":1,"wing":2,"hood":1,"diff":1,"hook":1,"roof":1,"exhaust":1,"cage":1,"livery":1,"inch":1,"width":1,"rim":1,"number":"7","text":"34 APX 27","plate":1},
	{"arches":2,"split":2,"canard":1,"skirt":2,"wing":3,"hood":2,"diff":1,"hook":1,"roof":2,"exhaust":2,"cage":2,"livery":2,"inch":2,"width":2,"rim":5,"number":"27","text":"NV 4471","plate":2},
	{"arches":3,"split":3,"canard":1,"skirt":2,"wing":4,"hood":3,"diff":1,"hook":1,"roof":3,"exhaust":3,"livery":3,"inch":3,"width":2,"rim":8,"number":"108","text":"AB12 CDE","plate":3},
	{"split":1,"skirt":1,"wing":5,"hood":4,"diff":1,"roof":4,"exhaust":4,"armour":1,"livery":4,"width":2,"rim":12,"number":"5","text":"300-12","plate":4},
	{"arches":2,"split":3,"wing":1,"hood":5,"diff":1,"armour":2,"exhaust":2,"livery":5,"rim":9,"text":"APEX 27","plate":5},
	{"arches":1,"split":2,"canard":1,"wing":3,"hood":1,"livery":6,"exhaust":3,"number":"44","plate":6}]
var bad:=0
var foe:=""
var seen:={}
func say(car:String,what:String,why:String):
	bad+=1
	var key=what+": "+why.get_slice(" ",0)
	if not seen.has(key):seen[key]=[]
	seen[key].append("%s (%s)"%[car,why])

func _init():
	var args=OS.get_cmdline_user_args()
	var part=args[0].split("/") if args.size()>0 else ["1","1"]
	var only=args.slice(1)
	var i=0
	var n=0
	for c in Shop.CARS:
		i+=1
		if not only.is_empty() and not c.id in only:continue
		if only.is_empty() and i%int(part[1])!=int(part[0])%int(part[1]):continue
		n+=1
		for t in TRIES.size():look(c.id,TRIES[t])
	for k in seen:print("  ✗ ",k,"  ",seen[k].size()," → ",", ".join(seen[k].slice(0,14)))
	print("PARÇA %s: %d araba × %d tarif, %d hata"%["/".join(part),n,TRIES.size(),bad])
	quit(1 if bad>0 else 0)

func tris(v:PackedVector3Array,from:int,to:int,step:float)->PackedVector3Array:
	var out=PackedVector3Array()
	for i in range(from,to,3):
		var a=v[i]
		var u=v[i+1]-a
		var w=v[i+2]-a
		var n=clampi(ceili(maxf(maxf(u.length(),w.length()),(u-w).length())/step),1,60)
		for j in n+1:for k in n+1-j:out.append(a+u*(float(j)/n)+w*(float(k)/n))
	return out
func cell(p:Vector3)->Vector3i:return Vector3i((p/CELL).floor())

var base_of:={}
func look(car:String,try:Dictionary):
	var want={}
	for slot in try:
		if try[slot] is String or Kit.allowed(car,slot,try[slot]):want[slot]=try[slot]
	var id=Kit.write(car,want)
	if Kit.read(id)!=want:say(car,"kod","çözülünce değişti %s"%id)
	var from=Kit.spec(car)
	var s=Kit.apply(from,Kit.read(id))
	var m=Shop.Makes.kind(id)
	var smith=Smith.new()
	var b
	var bare=s.duplicate()
	bare.parts=[]
	if base_of.get("id")==car and not Kit.BY_HAND.has(car):
		b=Batch.new()
		b.verts=base_of.b.verts.duplicate()
		b.normals=base_of.b.normals.duplicate()
		b.colors=base_of.b.colors.duplicate()
		b.uvs=base_of.b.uvs.duplicate()
		b.uv2s=base_of.b.uv2s.duplicate()
		smith.build(Batch.new(),bare)
		smith.b=b
	elif Kit.BY_HAND.has(car):
		var shop=load("res://drive/coupe.gd").new()
		b=Batch.new()
		match car:
			"pickup":shop.pickup(b,Kit.read(id))
			"van":shop.van(b,Kit.read(id))
			_:shop.coupe(b,Kit.read(id))
		shop.free()
		smith.add(b,bare,.5,.47)
	else:
		b=Batch.new()
		smith.build(b,bare)
	smith.s=s
	if base_of.get("id")!=car or Kit.BY_HAND.has(car):
		base_of={"id":car,"b":Batch.new(),"n":b.verts.size()}
		base_of.b.verts=b.verts.duplicate()
		base_of.b.normals=b.normals.duplicate()
		base_of.b.colors=b.colors.duplicate()
		base_of.b.uvs=b.uvs.duplicate()
		base_of.b.uv2s=b.uv2s.duplicate()
		base_of.hold={}
		for p in tris(b.verts,0,b.verts.size(),CELL*.9):base_of.hold[cell(p)]=true
		base_of.flat=slabs(b,0,b.verts.size())
	# Arabanın kendi parçaları gövdeden sayılır.
	var added=[]
	for p in s.parts:
		if p in from.parts:smith.fit(p)
		else:added.append(p)
	var hold=base_of.hold.duplicate()
	var flat=base_of.flat.duplicate(true)
	for p in tris(b.verts,base_of.n,b.verts.size(),CELL*.9):hold[cell(p)]=true
	slabs(b,base_of.n,b.verts.size(),flat)
	var hx=0.
	for p in b.verts:hx=maxf(hx,absf(p.x))
	var top=0.
	for q in s.cab.roof if s.has("cab") else []:top=maxf(top,q[1])
	var r=s.wheel.r
	var stance=m.get("stance",[m.track,m.track] if m.has("track") else [.84,.84])
	var least=Kit.lowest(m)*.02
	# Gövdenin tekerlek yuvası çizilirken kesilir (drive/car.gdshader); oradaki yüzey yok sayılır.
	var hole=load("res://drive/coupe.gd").inner(m)+.03
	var ring=0. if s.get("bare",false) else (m.r+.05 if m.has("r") else .5)
	var hub=m.r+.02 if m.has("r") else .47
	for p in added:
		var a=b.verts.size()
		smith.fit(p)
		var z=b.verts.size()
		var name_="%s%s"%[p[0],"-"+str(p[1]) if p.size()>1 and (p[1] is String and p[0]!="digits" or p[0] in ["shield","cage"]) else ""]
		if z==a:
			say(car,name_,"boş")
			continue
		var pts=tris(b.verts,a,z,.04)
		var low=9.
		var wide=0.
		var in_wheel=0
		var on_glass=0
		var inside=0
		for q in pts:
			if absf(q.x)>hole and q.y<m.get("brow",9.) and minf(Vector2(q.z+s.fore,q.y-hub).length(),Vector2(q.z-s.aft,q.y-hub).length())<ring:continue
			low=minf(low,q.y)
			wide=maxf(wide,absf(q.x))
			for k in 2:
				if absf(q.z-(-s.fore if k==0 else s.aft))>r+.1 or q.y>r*2.+.05:continue
				var at=Vector3(signf(q.x)*stance[k],r,-s.fore if k==0 else s.aft)
				for turn in ([-.5,0.,.5] if k==0 else [0.]):
					var d=(q-at).rotated(Vector3.UP,turn)
					if absf(d.x)<s.wheel.w[k]*.5-.012 and Vector2(d.y,d.z).length()<r-.012:in_wheel+=1
			if s.has("cab") and not p[0] in ["roofkit","cage","aero"] and absf(q.x)<s.cab.x*.8 and q.z>s.cab.cowl-.02 and q.z<s.cab.front+.1 and q.y>smith.deck(s.cab.cowl)+.2 and p[1]!="roof":on_glass+=1
			if q.y<smith.deck(q.z)-.006 and q.y>smith.sill(q.z)+.006 and q.z>smith.z0+.02 and q.z<smith.z1-.02 and absf(q.x)<smith.girth(q.z,q.y)-.006:inside+=1
		if low<.055+least and p[0]!="diffuser" or low<.03+least:say(car,name_,"yere %.3f"%(low-least))
		if in_wheel>0:say(car,name_,"tekere %d/%d"%[in_wheel,pts.size()])
		if on_glass>0:say(car,name_,"camda %d"%on_glass)
		if inside>pts.size()*.72 and not p[0] in ["splitter","diffuser","patch","hood"] and not Kit.BY_HAND.has(car):say(car,name_,"gömülü %%%d"%(100*inside/pts.size()))
		if wide>hx+.24:say(car,name_,"geniş %.2f"%(wide-hx))
		var air=floating(b.verts,a,z,hold)
		if air>0:say(car,name_,"havada %d parça"%air)
		var f=fight(b,a,z,flat)
		if f>(.0075 if p[0] in ["hook","shield","cage","skirt","blast","tag"] else (.01 if p[0]=="arches" else .012)):say(car,name_,"titrer %.4f m2 %s"%[f,foe])
		# Sonrakiler bunun da üstüne oturabilir.
		for q in pts:hold[cell(q)]=true
		slabs(b,a,z,flat)

# Bitişik üçgen öbeklerinden gövdeye ya da tutunmuş bir öbeğe değmeyenlerin sayısı.
func floating(v:PackedVector3Array,a:int,z:int,hold:Dictionary)->int:
	var at={}
	var up=[]
	var root_=func(i):
		while up[i]!=i:i=up[i]
		return i
	for i in range(a,z,3):
		var mine=-1
		for k in 3:
			var key=Vector3i((v[i+k]*300.).round())
			if at.has(key):
				var o=root_.call(at[key])
				if mine<0:mine=o
				elif o!=mine:up[o]=mine
		if mine<0:
			mine=up.size()
			up.append(mine)
		for k in 3:at[Vector3i((v[i+k]*300.).round())]=mine
	var groups={}
	for i in range(a,z,3):
		var g=root_.call(at[Vector3i((v[i]*300.).round())])
		if not groups.has(g):groups[g]=PackedVector3Array()
		groups[g].append_array(tris(v,i,i+3,CELL))
	var left=groups.keys()
	var own={}
	var moved=true
	while moved and not left.is_empty():
		moved=false
		for g in left.duplicate():
			for p in groups[g]:
				var c=cell(p)
				var hit=false
				for x in [-1,0,1]:
					for y in [-1,0,1]:
						for w in [-1,0,1]:
							var o=c+Vector3i(x,y,w)
							if hold.has(o) or own.has(o):
								hit=true
								break
						if hit:break
					if hit:break
				if hit:
					for q in groups[g]:own[cell(q)]=true
					left.erase(g)
					moved=true
					break
	# Bir iki santimlik kırıntı sayılmaz.
	return left.filter(func(g):return groups[g].size()>12).size()

# Aynı düzlemde üst üste gelen farklı renkli yüzeyler.
func slabs(b,a:int,z:int,into:={})->Dictionary:
	for i in range(a,z,3):
		for p in tris(b.verts,i,i+3,CELL):
			var c=cell(p)
			if not into.has(c):into[c]={}
			into[c][i]=true
	return into
func fight(b,a:int,z:int,flat:Dictionary)->float:
	var sum=0.
	for i in range(a,z,3):
		var p=(b.verts[i]+b.verts[i+1]+b.verts[i+2])/3.
		var n:Vector3=b.normals[i]
		for t in flat.get(cell(p),{}):
			if b.colors[t].is_equal_approx(b.colors[i]) or b.normals[t].dot(n)<.985:continue
			if absf((b.verts[t]-p).dot(n))>.0005:continue
			var u=b.verts[t]
			var hit=Geometry3D.get_triangle_barycentric_coords(p,u,b.verts[t+1],b.verts[t+2])
			if hit.x>=0. and hit.y>=0. and hit.z>=0.:
				foe="%s %s (%.2f %.2f %.3f)"%[b.colors[t].to_html(false),b.colors[i].to_html(false),p.x,p.y,p.z]
				sum+=(b.verts[i+1]-b.verts[i]).cross(b.verts[i+2]-b.verts[i]).length()*.5
				break
	return sum
