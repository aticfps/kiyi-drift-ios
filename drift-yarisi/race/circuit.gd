extends Node3D
# Pistin görünen yüzü: arazi, yol, duvarlar, ağaçlar, tribün. Biçim race/track.gd'den gelir;
# bitkiler world/flora.gd'nin, yapılar world/kit.gd'nin kalıplarıdır. Pistin kendi çevresini
# data.site'ın gösterdiği race/sites/ dosyası kurar.
const Track=preload("res://race/track.gd")
const Batch=preload("res://world/batch.gd")
const Flora=preload("res://world/flora.gd")
const L=preload("res://world/land.gd")
const Kit=preload("res://world/kit.gd")
const SITES:={"harbour":preload("res://race/sites/harbour.gd"),"mountain":preload("res://race/sites/mountain.gd"),"city":preload("res://race/sites/city.gd"),"arena":preload("res://race/sites/arena.gd"),"works":preload("res://race/sites/works.gd"),
	"airfield":preload("res://race/sites/airfield.gd"),"deck":preload("res://race/sites/deck.gd"),"desert":preload("res://race/sites/desert.gd"),"motorway":preload("res://race/sites/motorway.gd"),
	"camp":preload("res://race/sites/camp.gd"),"shore":preload("res://race/sites/shore.gd"),"shipyard":preload("res://race/sites/shipyard.gd"),"refinery":preload("res://race/sites/refinery.gd"),"resort":preload("res://race/sites/resort.gd"),"boneyard":preload("res://race/sites/boneyard.gd"),
	"oldtown":preload("res://race/sites/oldtown.gd"),"swamp":preload("res://race/sites/swamp.gd"),"fair":preload("res://race/sites/fair.gd"),"wharf":preload("res://race/sites/wharf.gd"),"dam":preload("res://race/sites/dam.gd"),"drivein":preload("res://race/sites/drivein.gd"),"island":preload("res://race/sites/island.gd"),"quarry":preload("res://race/sites/quarry.gd"),"ruins":preload("res://race/sites/ruins.gd"),"village":preload("res://race/sites/village.gd"),"cosmos":preload("res://race/sites/cosmos.gd"),"strait":preload("res://race/sites/strait.gd"),
	"temple":preload("res://race/sites/temple.gd"),"terraces":preload("res://race/sites/terraces.gd"),"rising":preload("res://race/sites/rising.gd"),"sawmill":preload("res://race/sites/sawmill.gd"),"stadium":preload("res://race/sites/stadium.gd"),"marina":preload("res://race/sites/marina.gd"),
	"railyard":preload("res://race/sites/railyard.gd"),"airbase":preload("res://race/sites/airbase.gd"),"meet":preload("res://race/sites/meet.gd"),"ghosttown":preload("res://race/sites/ghosttown.gd"),"polar":preload("res://race/sites/polar.gd"),"windfarm":preload("res://race/sites/windfarm.gd"),
	"castle":preload("res://race/sites/castle.gd"),"beach":preload("res://race/sites/beach.gd"),"neon":preload("res://race/sites/neon.gd"),"jungle":preload("res://race/sites/jungle.gd"),"autodrome":preload("res://race/sites/autodrome.gd"),"tallship":preload("res://race/sites/tallship.gd"),
	"steelworks":preload("res://race/sites/steelworks.gd"),"balloons":preload("res://race/sites/balloons.gd"),"charge":preload("res://race/sites/charge.gd"),"oasis":preload("res://race/sites/oasis.gd"),"icecity":preload("res://race/sites/icecity.gd"),"volcano":preload("res://race/sites/volcano.gd"),
	"alpine":preload("res://race/sites/alpine.gd"),"fjord":preload("res://race/sites/fjord.gd"),"lantern":preload("res://race/sites/lantern.gd"),"mushroom":preload("res://race/sites/mushroom.gd"),"toybox":preload("res://race/sites/toybox.gd"),"submarine":preload("res://race/sites/submarine.gd"),"carplant":preload("res://race/sites/carplant.gd"),"airship":preload("res://race/sites/airship.gd"),"liner":preload("res://race/sites/liner.gd"),"fossil":preload("res://race/sites/fossil.gd"),"yule":preload("res://race/sites/yule.gd"),"expressway":preload("res://race/sites/expressway.gd"),"observatory":preload("res://race/sites/observatory.gd"),"canals":preload("res://race/sites/canals.gd"),
	"crystal":preload("res://race/sites/crystal.gd"),"aquarium":preload("res://race/sites/aquarium.gd"),"brownstone":preload("res://race/sites/brownstone.gd"),"pumpkin":preload("res://race/sites/pumpkin.gd"),"monster":preload("res://race/sites/monster.gd"),"riverboat":preload("res://race/sites/riverboat.gd"),"candy":preload("res://race/sites/candy.gd"),
	"roadside":preload("res://race/sites/roadside.gd"),"hotspring":preload("res://race/sites/hotspring.gd"),"oilrig":preload("res://race/sites/oilrig.gd"),"tea":preload("res://race/sites/tea.gd"),"surftown":preload("res://race/sites/surftown.gd"),"treehouse":preload("res://race/sites/treehouse.gd"),"pinball":preload("res://race/sites/pinball.gd"),
	"monastery":preload("res://race/sites/monastery.gd"),"lighthouse":preload("res://race/sites/lighthouse.gd"),"monorail":preload("res://race/sites/monorail.gd"),"garden":preload("res://race/sites/garden.gd"),"skate":preload("res://race/sites/skate.gd"),"floating":preload("res://race/sites/floating.gd"),
	"clockwork":preload("res://race/sites/clockwork.gd"),"mars":preload("res://race/sites/mars.gd"),"games":preload("res://race/sites/games.gd"),"carnival":preload("res://race/sites/carnival.gd"),"studio":preload("res://race/sites/studio.gd"),"finale":preload("res://race/sites/finale.gd")}
const GRID:=3.
const MARGIN:=62.
const CELL:=48.
var track=Track.new()
var data:={}
var coast:=ShaderMaterial.new()
var road:=ShaderMaterial.new()
var objects:=ShaderMaterial.new()
var shade:=ShaderMaterial.new()
# Işık alan bütün malzemeler; game.gd günün rengini bunlara yollar.
var lit:=[]
# Yağmur ve kar alan zeminler (race/day.gd).
var wet:=[]
# Pist lambaları: [Vector3, Vector2, renk].
var posts:=[]
# Tribündekiler; zıplarlar.
var crowd:=[]
var waves:=[]
var rng:=RandomNumberGenerator.new()
var clock:=0.
var busy:=[]
var yard:=false
# Üstünde bir şey duran yerler.
var plots:=[]
# Sahne CELL metrelik parçalara bölünür: ekranda olmayan çizilmez.
var cells:={}
# Tüten bacalar, ızgaralar: [Vector3, güç]. Dönen kanatlar: [düğüm, hız].
var vents:=[]
var spinners:=[]

func build(of:Dictionary):
	data=of
	yard=of.get("yard",false)
	rng.seed=of.seed*77+5
	track.build(of)
	L.use(track)
	coast.shader=preload("res://world/coast.gdshader")
	road.shader=preload("res://world/road.gdshader")
	objects.shader=preload("res://world/objects.gdshader")
	shade.shader=preload("res://world/shade.gdshader")
	var grains=preload("res://art/grains.png")
	for m in [coast,road]:
		m.set_shader_parameter("grains",grains)
		m.set_shader_parameter("sands",of.get("sands",0.))
		m.set_shader_parameter("rocky",of.get("rocky",0.))
		m.set_shader_parameter("rust",of.get("rust",0.))
		m.set_shader_parameter("basalt",of.get("basalt",0.))
		m.set_shader_parameter("muddy",1. if of.has("lakes") and not of.get("lagoon",false) else 0.)
	road.set_shader_parameter("lot",float(of.get("lot",0)))
	road.set_shader_parameter("marks",float(of.get("marks",0)))
	road.set_shader_parameter("kind",float(of.kind))
	road.set_shader_parameter("total",track.length if not track.open_ else 88.*8000.)
	if track.open_:road.set_shader_parameter("goal",track.lap)
	road.set_shader_parameter("yard",1. if yard else 0.)
	lit=[coast,road,objects]
	wet=[coast,road]
	coast.set_shader_parameter("craggy",1. if data.has("ledge") and not data.has("sands") else 0.)
	terrain()
	strip()
	fence()
	boards()
	gantry(0.)
	if track.open_:
		gantry(track.lap)
		for at in [track.first+3.,track.last-3.]:barrier(at)
	if not track.bridges.is_empty():flyovers()
	stand()
	if of.has("site"):SITES[of.site].build(self)
	if of.has("trees"):woods()
	corners_full()
	flush()
	if of.sea>-9000.:boats()

static func surface(a:Array,mat:Material,flags:=0)->MeshInstance3D:
	var m=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},flags)
	var node=MeshInstance3D.new()
	node.mesh=m
	node.material_override=mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

func terrain():
	var from=track.box.position-Vector2(MARGIN,MARGIN)
	# Rıhtımın kenarı karelerin arasına düşer.
	var quay=yard and data.sea>-9000.
	if quay:from.y=data.sea-GRID*ceilf((data.sea-from.y)/GRID)
	if data.has("deck"):from=track.box.position-Vector2(data.deck,data.deck)
	var rest=data.get("deck",MARGIN)
	var nx=ceili((track.box.end.x+rest-from.x)/GRID)+1
	var ny=ceili((track.box.end.y+rest-from.y)/GRID)+1
	floor_=Rect2(from,Vector2(nx-1,ny-1)*GRID)
	var v=PackedVector3Array()
	var nor=PackedVector3Array()
	var col=PackedColorArray()
	var uv=PackedVector2Array()
	var uv2=PackedVector2Array()
	var extra=PackedFloat32Array()
	v.resize(nx*ny)
	nor.resize(nx*ny)
	col.resize(nx*ny)
	uv.resize(nx*ny)
	uv2.resize(nx*ny)
	extra.resize(nx*ny*4)
	var wall:float=data.wall
	for j in ny:
		for i in nx:
			var p=from+Vector2(i,j)*GRID
			var h=track.height(p)
			var k=j*nx+i
			var near=track.nearest(p)
			var off=99. if near<0 else p.distance_to(track.pts[near])
			# Yolun altında kalan yer biraz aşağıdadır.
			if near>=0:wall=track.walls[near]
			var low=.5*(1.-smoothstep(wall+.4,wall+2.8,off))
			# Köprünün başında dolgu döşemenin altında kalır.
			var up=track.overhead(p)
			if up>=0 and p.distance_to(track.pts[up])<track.walls[up]+1.:h=minf(h,track.tall[up]-.55)
			var shore=track.shore(p)
			var bank=track.bank(p)
			v[k]=Vector3(p.x,h-low-(1. if quay and shore<-.1 else 0.),p.y)
			nor[k]=Vector3(h-track.height(p+Vector2(.5,0.)),.5,h-track.height(p+Vector2(0.,.5))).normalized()
			var away=track.beyond(p) if data.has("swamp") or data.has("farm") else 0.
			col[k]=Color(wood(p,bank),data.get("swamp",0.)*maxf(smoothstep(2.6,7.,away),1.-smoothstep(4.,9.,shore)),data.get("farm",0.)*smoothstep(3.,8.,away),data.dry)
			uv[k]=Vector2(shore,99.)
			uv2[k]=Vector2(data.chill,0.)
			extra[k*4]=99.
			extra[k*4+3]=1. if bank>shore or bank<shore else 0.
	if not data.has("deck"):apron(nx,ny,v,quay)
	var land=PackedInt32Array()
	var sea=PackedInt32Array()
	for j in ny-1:
		var wet=quay and from.y+(j+.5)*GRID<data.sea
		for i in nx-1:
			var k=j*nx+i
			(sea if wet else land).append_array([k,k+1,k+nx,k+1,k+nx+1,k+nx])
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=v
	a[Mesh.ARRAY_NORMAL]=nor
	a[Mesh.ARRAY_COLOR]=col
	a[Mesh.ARRAY_TEX_UV]=uv
	a[Mesh.ARRAY_TEX_UV2]=uv2
	a[Mesh.ARRAY_CUSTOM0]=extra
	a[Mesh.ARRAY_INDEX]=sea if yard else land
	if quay or not yard:add_child(surface(a,coast,CUSTOM))
	if yard:
		# Beton saha: yol gölgelendiricisi, yolun dışı.
		uv.fill(Vector2(99.,300.))
		uv2.fill(Vector2(0.,data.chill))
		extra.fill(data.half)
		a[Mesh.ARRAY_CUSTOM0]=extra
		a[Mesh.ARRAY_INDEX]=land
		add_child(surface(a,road,CUSTOM))
# Takip kamerasında pistin çevresindeki kareler bitince ufka kadar süren yer: kenar noktaları dışarı
# taşınarak halka halka büyür. Klasik bakışta hiç görünmez, çizilmez de.
const RINGS:=[0.,14.,44.,110.,330.]
var beyond_:=[]
func apron(nx:int,ny:int,inner:PackedVector3Array,quay:bool):
	var ring=[]
	for i in nx-1:ring.append(i)
	for j in ny-1:ring.append(j*nx+nx-1)
	for i in nx-1:ring.append((ny-1)*nx+nx-1-i)
	for j in ny-1:ring.append((ny-1-j)*nx)
	var m=ring.size()
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	var v=PackedVector3Array()
	var nor=PackedVector3Array()
	var col=PackedColorArray()
	var uv=PackedVector2Array()
	var uv2=PackedVector2Array()
	var extra=PackedFloat32Array()
	var centre=floor_.get_center()
	for r in RINGS.size():
		var by=(floor_.size+Vector2.ONE*2.*RINGS[r])/floor_.size
		for k in ring:
			var q=Vector2(inner[k].x,inner[k].z)
			var p=centre+(q-centre)*by
			var shore=track.shore(p)
			var h=inner[k].y if r==0 else track.height(p)-(1. if quay and shore<-.1 else 0.)
			v.append(Vector3(p.x,h,p.y))
			nor.append(Vector3(h-track.height(p+Vector2(.5,0.)),.5,h-track.height(p+Vector2(0.,.5))).normalized() if r>0 else Vector3.UP)
			var bank=track.bank(p)
			col.append(Color(wood(p,bank),0.,0.,data.dry))
			uv.append(Vector2(shore,99.))
			uv2.append(Vector2(data.chill,0.))
			extra.append_array([99.,0.,0.,1. if bank!=shore else 0.])
	var tris=PackedInt32Array()
	for r in RINGS.size()-1:
		for i in m:
			var k=r*m+i
			var n=r*m+(i+1)%m
			tris.append_array([k,k+m,n,n,k+m,n+m])
	a[Mesh.ARRAY_VERTEX]=v
	a[Mesh.ARRAY_NORMAL]=nor
	a[Mesh.ARRAY_COLOR]=col
	a[Mesh.ARRAY_TEX_UV]=uv
	a[Mesh.ARRAY_TEX_UV2]=uv2
	a[Mesh.ARRAY_CUSTOM0]=extra
	a[Mesh.ARRAY_INDEX]=tris
	var node=surface(a,coast,CUSTOM)
	node.hide()
	add_child(node)
	beyond_.append(node)

# Yalnız takip kamerasında görünenler.
func wide(on:bool):
	for node in beyond_:node.visible=on
	if on:thin_out()
	else:sift(Vector2.INF)

# --- Uzaktaki ağaçlar -----------------------------------------------------------------------
# Takip kamerası yüzlerce metre ötedeki ağacı da görür. Bir parçanın bütün ağaçları uzaktan tek ağ
# olarak, yapraklarının sekizde biriyle çizilir; otlar ve çalılar hiç çizilmez. Klasik bakış o kadar
# uzağı görmediği için orada bir şey değişmez.
const THIN:=8
const FAR_TREES:=112.
const FAR_BUSH:=92.
# Parça: yakındaki, küçük ve uzaktaki düğümleri; state 0 hepsi, 1 otsuz, 2 uzak.
var groves:={}

# Bir ağacın seyreği: yapraktan her sekizincisi, büyütülmüş; gövdenin yalnız kalın parçaları.
static func sparse(mesh:ArrayMesh)->Array:
	var a=mesh.surface_get_arrays(0)
	var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var n:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
	var col:PackedColorArray=a[Mesh.ARRAY_COLOR]
	var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
	var uv2:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2]
	var out=[PackedVector3Array(),PackedVector3Array(),PackedColorArray(),PackedVector2Array(),PackedVector2Array()]
	if a[Mesh.ARRAY_INDEX]!=null:return out
	var woody=[]
	var leaves=0
	for t in v.size()/3:
		var i=t*3
		var leaf=uv[i].x==1. or uv[i].x==2. or uv[i].x==7.
		if not leaf:
			woody.append([(v[i+1]-v[i]).cross(v[i+2]-v[i]).length_squared(),i])
			continue
		leaves+=1
		if leaves%THIN!=0:continue
		var mid=(v[i]+v[i+1]+v[i+2])/3.
		for j in 3:
			out[0].append(mid+(v[i+j]-mid)*2.35)
			out[1].append(n[i+j])
			out[2].append(col[i+j])
			out[3].append(uv[i+j])
			out[4].append(Vector2(0.,uv2[i+j].y))
	woody.sort_custom(func(p,q):return p[0]>q[0])
	for w in woody.slice(0,maxi(24,woody.size()/THIN)):
		for j in 3:
			out[0].append(v[w[1]+j])
			out[1].append(n[w[1]+j])
			out[2].append(col[w[1]+j])
			out[3].append(uv[w[1]+j])
			out[4].append(Vector2(0.,uv2[w[1]+j].y))
	return out

# Uzak ağlar takip kamerası ilk açıldığında kurulur.
func thin_out():
	for c in groves:
		var g=groves[c]
		if g.thin.is_empty():continue
		var b=batch()
		for t in g.thin:
			for at in t[1]:b.press(t[0],at,at.basis.orthonormalized())
		g.thin=[]
		if b.verts.is_empty():continue
		g.far=b.put(self,objects,false)
		g.far.hide()

# eye: kameranın yeri; INF iken her şey klasik bakıştaki gibi durur.
func sift(eye:Vector2):
	for c in groves:
		var g=groves[c]
		var to=0
		if eye!=Vector2.INF:
			var far=(eye-(Vector2(c)+Vector2(.5,.5))*CELL).length()
			# Sınırda gidip gelmesin.
			to=2 if far>FAR_TREES-(6. if g.state==2 else 0.) else (1 if far>FAR_BUSH-(6. if g.state>0 else 0.) else 0)
		if to==g.state:continue
		if (to==0)!=(g.state==0):
			for node in g.small:node.visible=to==0
		if (to==2)!=(g.state==2):
			for node in g.near:node.visible=to<2 or g.far==null
			if g.far!=null:g.far.visible=to==2
		g.state=to

var floor_:=Rect2()
const CUSTOM:=Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT

# Orman tabanının payı.
func wood(p:Vector2,shore:float)->float:return clampf(data.forest+.35*sin(p.x*.05+1.)*sin(p.y*.043),0.,1.)*smoothstep(8.,30.,shore)

func strip():
	var w=13
	# Köprünün üstünde toprak yoktur: tahta ya da beton döşeme.
	var planks=.5 if data.get("flyover","")=="wood" else 1.
	# Parça parça: ekranda olmayan çizilmez.
	var part=48
	for start in range(0,track.n,part):
		var rows=mini(part,track.n-start)+1
		if track.open_:rows=mini(rows,track.n-start)
		if rows<2:continue
		var v=PackedVector3Array()
		var nor=PackedVector3Array()
		var uv=PackedVector2Array()
		var uv2=PackedVector2Array()
		var col=PackedColorArray()
		var broad=PackedFloat32Array()
		for r in rows:
			var k=(start+r)%track.n
			var at=track.pts[k]
			var out=Vector2(-track.dirs[k].y,track.dirs[k].x)
			var half=track.halves[k]
			var wall=track.walls[k]
			var up=track.hung(k,0)
			track.deck=up
			for o in [-wall-3.2,-wall-1.4,-wall,-half-.8,-half,-half*.5,0.,half*.5,half,half+.8,wall,wall+1.4,wall+3.2]:
				broad.append_array([half,0.,0.,0.])
				# Köprünün kıyısı yoktur.
				if up:o=clampf(o,-wall-.75,wall+.75)
				var p=at+out*o
				var h=track.height(p)
				var sunk=.1 if absf(o)>wall+3. and not up else 0.
				v.append(Vector3(p.x,h+.03-sunk,p.y))
				nor.append(Vector3(h-track.height(p+Vector2(.5,0.)),.5,h-track.height(p+Vector2(0.,.5))).normalized())
				uv.append(Vector2(o,track.first+(start+r)*track.step))
				uv2.append(Vector2(track.bend[k],data.chill))
				var shore=track.bank(p)
				col.append(Color(wood(p,shore),clampf(shore/40.,0.,1.),planks if up else 0.,data.dry))
		track.deck=false
		var index=PackedInt32Array()
		for r in rows-1:
			for i in w-1:
				var k=r*w+i
				index.append_array([k,k+w,k+1,k+1,k+w,k+w+1])
		var a=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=v
		a[Mesh.ARRAY_NORMAL]=nor
		a[Mesh.ARRAY_COLOR]=col
		a[Mesh.ARRAY_TEX_UV]=uv
		a[Mesh.ARRAY_TEX_UV2]=uv2
		a[Mesh.ARRAY_CUSTOM0]=broad
		a[Mesh.ARRAY_INDEX]=index
		add_child(surface(a,road,CUSTOM))

func batch()->Batch:
	var b=Batch.new()
	b.chill=data.chill
	b.tag=Vector2(5.,.1)
	return b

# Yolun kenarında bir yer: orta çizgiden o metre; ekseni yol boyunca.
func spot(along:float,o:float)->Transform3D:
	var p=track.place(along,o)
	var d=track.heading(along)
	track.deck=track.on_deck(along)
	var at_=L.xyz(p)
	track.deck=false
	return Transform3D(Basis(Vector3(d.x,0.,d.y),Vector3.UP,Vector3(-d.y,0.,d.x)),at_)

func fence():
	var every=data.get("post",2.4)
	var count=roundi(track.length/every)
	every=track.length/count
	var part=24
	for start in range(0,count,part):
		var b=batch()
		for i in range(start,mini(count,start+part)):
			var along=track.first+i*every
			for s in [-1.,1.]:
				var a=spot(along,s*(track.wall_at(along)+.28))
				var c=spot(along+every,s*(track.wall_at(along+every)+.28))
				# Virajın dışında lastik ya da saman balyası.
				var bend=track.bend_at(along+every*.5)
				var outer=bend*s<-.024
				rail(b,a.origin,c.origin,s,i,outer)
		b.put(self,objects)

func beam(b,a:Vector3,c:Vector3,low:float,high:float,thick:float,col:Color):
	var d=c-a
	var x=d.normalized()
	var z=x.cross(Vector3.UP).normalized()
	b.box((a+c)*.5+Vector3.UP*(low+high)*.5,Vector3(d.length()+.02,high-low,thick),col,Basis(x,z.cross(x),z))

func rail(b,a:Vector3,c:Vector3,s:float,i:int,outer:bool):
	var red=Color("c23a2c")
	var white=Color("e8e4da")
	match data.rail:
		"steel":
			b.box(a+Vector3.UP*.4,Vector3(.14,.86,.14),Color("8b8f94"))
			beam(b,a,c,.36,.52,.07,Color("b9bec3"))
			beam(b,a,c,.58,.74,.07,Color("b9bec3"))
			beam(b,a,c,.52,.58,.04,Color("8b9096"))
			if outer:tyres(b,a,c,s,red if i%2==0 else white)
		"wood":
			b.rod(a,a+Vector3.UP*.95,.1,Color("6a4d33"),6)
			beam(b,a,c,.38,.52,.11,Color("8a6846"))
			beam(b,a,c,.7,.84,.11,Color("94714d"))
			if outer:
				for k in 2:
					var p=a.lerp(c,.25+.5*k)
					var x=(c-a).normalized()
					var z=x.cross(Vector3.UP).normalized()
					b.box(p-z*s*-.05+Vector3.UP*.3,Vector3(1.36,.62,.66),Color("c9a350")*rng.randf_range(.9,1.06),Basis(x,Vector3.UP,z))
					if (i+k)%2==0:b.box(p+x*.7+Vector3.UP*.86,Vector3(1.3,.52,.62),Color("d2ae5c")*rng.randf_range(.9,1.06),Basis(x,Vector3.UP,z))
		"block":
			var col=(red if i%2==0 else white) if outer else Color("9a9a96")
			beam(b,a,c,0.,.3,.6,Color("8b8b88"))
			beam(b,a.lerp(c,.02),c.lerp(a,.02),.3,.86,.3,col)
		"stone":
			# Alçak taş duvar; virajın dışında üstünde çelik bant.
			var x=(c-a).normalized()
			var z=x.cross(Vector3.UP).normalized()
			var t=Basis(x,z.cross(x),z)
			for k in 3:
				var p=a.lerp(c,(k+.5)/3.)
				b.box(p+Vector3.UP*.3,Vector3(a.distance_to(c)/3.-.04,.62+.08*((i+k)%2),.5),Color("8d8a83")*rng.randf_range(.84,1.1),t)
			beam(b,a,c,.62,.74,.58,Color("a8a49a"))
			if outer:
				b.box(a-z*s*.32+Vector3.UP*.55,Vector3(.1,1.1,.1),Color("8b8f94"))
				beam(b,a-z*s*.4,c-z*s*.4,.5,.82,.06,red if i%2==0 else white)
		"mesh":
			# Şehir bariyeri: beton ve üstünde tel örgü.
			beam(b,a,c,0.,.28,.62,Color("a3a29d"))
			beam(b,a.lerp(c,.015),c.lerp(a,.015),.28,.86,.3,(red if i%2==0 else white) if outer else Color("c2c0b8"))
			b.box(a+Vector3.UP*1.5,Vector3(.07,1.4,.07),Color("6b737b"))
			for h in [1.2,1.62,2.12]:beam(b,a,c,h,h+.035,.03,Color("7c858d"))
		"armco":
			b.box(a+Vector3.UP*.45,Vector3(.12,.95,.16),Color("7f868c"))
			for h in [.42,.68]:beam(b,a,c,h,h+.2,.08,Color("c3c8cc"))
			beam(b,a,c,.62,.68,.04,Color("7f868c"))
			if outer and i%2==0:b.box(a+Vector3.UP*1.02,Vector3(.1,.26,.2),Color("ffb33f"))
		"tyres":
			# Üst üste boyalı lastikler.
			var x=(c-a).normalized()
			var z=x.cross(Vector3.UP).normalized()
			var col=[Color("1f7f86"),white][int(i/4.)%2] if not outer else [red,white][i%2]
			for k in 3:
				var p=a.lerp(c,(k+.5)/3.)
				b.rod(p,p+Vector3.UP*.84,.4,Color("28272b") if k==1 else col*.9,7)
				b.rod(p+Vector3.UP*.8,p+Vector3.UP*.85,.2,Color("1b1a1d"),6)
				b.rod(p+Vector3.UP*(.28 if not outer else .02),p+Vector3.UP*.56,.415,col,7,-1.,false)
		"water":
			# Su dolu plastik bloklar.
			var x=(c-a).normalized()
			var z=x.cross(Vector3.UP).normalized()
			var col=(Color("d9542f") if i%2==0 else white) if outer or i%6==0 else Color("d5d2c8")
			b.box((a+c)*.5+Vector3.UP*.3,Vector3(a.distance_to(c)-.12,.6,.56),col,Basis(x,Vector3.UP,z))
			b.box((a+c)*.5+Vector3.UP*.68,Vector3(a.distance_to(c)-.5,.2,.3),col*.93,Basis(x,Vector3.UP,z))
			if i%6==0:Kit.glow(b,a+Vector3.UP*.92,Vector3(.2,.24,.2),Color("ffb13b") if outer else Color("4fa3ff"),Basis.IDENTITY,.8)
		"merlon":
			# Kale bedeni: taş duvar, üstünde dişler.
			var x=(c-a).normalized()
			var z=x.cross(Vector3.UP).normalized()
			var t=Basis(x,z.cross(x),z)
			var run=a.distance_to(c)
			for k in 2:b.box(a.lerp(c,.25+.5*k)+Vector3.UP*.34,Vector3(run*.5-.04,.68,.62),Color("8f8b84")*rng.randf_range(.86,1.08),t)
			for k in 2:b.box(a.lerp(c,.25+.5*k)+Vector3.UP*.86,Vector3(run*.26,.4,.6),(Color("a5392e") if k==0 else Color("e0d9c8")) if outer else Color("a19c93")*rng.randf_range(.92,1.06),t)
		"chain":
			# Eski rıhtım: bordür taşı, dökme demir babalar, aralarında zincir.
			beam(b,a,c,0.,.34,.7,Color("8d867c")*rng.randf_range(.92,1.05))
			var col=(red if i%2==0 else white) if outer else Color("2f3238")
			b.rod(a+Vector3.UP*.3,a+Vector3.UP*.95,.2,col,8,.15)
			b.rod(a+Vector3.UP*.95,a+Vector3.UP*1.12,.24,col,8,.1)
			var last=a+Vector3.UP*.88
			for k in 4:
				var u=(k+1)/4.
				var p=a.lerp(c,u)+Vector3.UP*(.88-.9*u*(1.-u))
				b.rod(last,p,.05,Color("4a4d54"),4,-1.,false)
				last=p
			if outer:
				var x=(c-a).normalized()
				var z=x.cross(Vector3.UP).normalized()
				b.rod((a+c)*.5+z*s*.75,(a+c)*.5+z*s*.75+Vector3.UP*.9,.38,Color("8a6846")*rng.randf_range(.86,1.08),8)
		"ice":
			# Buz tuğlaları; içinden ışır, renk aralıklarla döner.
			var x=(c-a).normalized()
			var z=x.cross(Vector3.UP).normalized()
			var t=Basis(x,z.cross(x),z)
			var run=a.distance_to(c)
			var tone=[Color("68c4ff"),Color("9fe0ff"),Color("50b0f4"),Color("c59bff")][int(i/3.)%4]
			for k in 2:Kit.glow(b,a.lerp(c,.25+.5*k)+Vector3.UP*.36,Vector3(run*.5-.05,.7,.5),(tone if not outer else (Color("ff6f8f") if (i+k)%2==0 else Color("d9f2ff")))*rng.randf_range(.9,1.06),t,.55)
			b.box((a+c)*.5+Vector3.UP*.76,Vector3(run,.12,.6),Color("eef6fb"),t)
			if i%4==0:Kit.glow(b,a+Vector3.UP*1.02,Vector3(.3,.44,.3),Color("ffd68a"),t,.9)
		"neon":
			# Koyu bariyerde iki ışıklı şerit.
			var one=[Color("ff3f9b"),Color("3fd6e8"),Color("b26bff")][int(i/8.)%3]
			beam(b,a,c,0.,.8,.36,Color("23262e"))
			beam(b,a,c,.8,.9,.46,Color("363b46"))
			var x=(c-a).normalized()
			var z=x.cross(Vector3.UP).normalized()
			var t=Basis(x,z.cross(x),z)
			var run=a.distance_to(c)+.02
			Kit.glow(b,(a+c)*.5+Vector3.UP*.95,Vector3(run,.09,.16),one if not outer or i%2==0 else Color("ffd23f"),t,.9)
			for e in [-1.,1.]:Kit.glow(b,(a+c)*.5+Vector3.UP*.4+z*e*.2,Vector3(run,.12,.05),(Color("ff4a3a") if i%2==0 else white) if outer else one,t,.9)
		"parapet":
			beam(b,a,c,0.,1.05,.34,Color("b6b2ab") if not outer else (Color("e0a92e") if i%2==0 else Color("26272b")))
			beam(b,a,c,1.05,1.15,.46,Color("8f8c87"))
			if i%5==0:Kit.glow(b,a+Vector3.UP*1.22,Vector3(.5,.09,.2),Color("c46bff") if int(i/5.)%2==0 else Color("3fd6e8"),Basis.IDENTITY,.6)
		"rope":
			# Kuma gömülü lastikler; virajın dışında tahta kazıklar ve halat.
			var x=(c-a).normalized()
			var z=x.cross(Vector3.UP).normalized()
			for k in 2:
				var p=a.lerp(c,(k+.5)/2.)
				b.rod(p-z*.16+Vector3.UP*.08,p+z*.16+Vector3.UP*.08,.52,Color("2d2a2b") if (i+k)%4!=0 else white,8)
			if outer:
				b.rod(a+z*s*.5,a+z*s*.5+Vector3.UP*1.5,.1,Color("7d5b3f"),5)
				for h in [.8,1.3]:b.rod(a+z*s*.5+Vector3.UP*h,c+z*s*.5+Vector3.UP*h,.035,Color("c7a878"),4)
				if i%2==0:b.box(a+z*s*.5+Vector3.UP*1.62,Vector3(.16,.3,.16),red)
		"slats":
			b.box(a+Vector3.UP*.62,Vector3(.12,1.24,.12),Color("6b5140"))
			beam(b,a,c,.34,.52,.07,Color("98713f"))
			beam(b,a,c,.72,.9,.07,Color("a67c47"))
			b.box(a+Vector3.UP*1.36,Vector3(.13,.26,.13),Color("d0402c"))
			if outer:
				var x=(c-a).normalized()
				var z=x.cross(Vector3.UP).normalized()
				b.box((a+c)*.5+Vector3.UP*.7+z*.05,Vector3(a.distance_to(c),.44,.05),red if i%2==0 else white,Basis(x,Vector3.UP,z))

func tyres(b,a:Vector3,c:Vector3,s:float,col:Color):
	var x=(c-a).normalized()
	var z=x.cross(Vector3.UP).normalized()*signf(s)
	for k in 3:
		var p=a.lerp(c,(k+.5)/3.)+z*.42
		b.rod(p,p+Vector3.UP*.78,.37,Color("2c2a2e"),7)
		b.rod(p+Vector3.UP*.5,p+Vector3.UP*.72,.385,col,7,-1.,false)

# Ucu açık yolun iki ucu: yolu boydan boya kesen boyalı bloklar.
func barrier(at:float):
	var b=batch()
	var t=spot(at,0.)
	var w=track.wall_at(at)
	var n=int(w*2./1.9)
	for i in n:
		var z=-w+(i+.5)*w*2./n
		for k in 2:b.box(t.origin+t.basis*Vector3(0.,.45+.62*k,z+.2*(k%2)),Vector3(.9-.2*k,.66,w*2./n-.1),Color("c23a2c") if (i+k)%2==0 else Color("e8e4da"),t.basis)
	b.put(self,objects)

# Üstten geçen yolun altı: döşeme, kirişler, ayaklar, uçlarda duvar. "flyover": concrete beton,
# steel çelik kafes, wood kütük, stone taş kemer.
func flyovers():
	for one in track.bridges:
		var b=batch()
		var style=data.flyover
		var col={"concrete":Color("a9a59c"),"steel":Color("8d3f35"),"wood":Color("7d5b3f"),"stone":Color("8d8a83")}[style]
		var from:float=track.first+one[0]*track.step
		var to:float=track.first+one[1]*track.step
		var n=ceili((to-from)/3.)
		for i in n:
			if i%16==15:
				b.put(self,objects)
				b=batch()
			var a=from+(to-from)*i/n
			var c=from+(to-from)*(i+1)/n
			var u=spot(a,0.)
			var v=spot(c,0.)
			var w=track.wall_at(a)+.8
			var thick={"concrete":1.1,"steel":.5,"wood":.55,"stone":1.5}[style]
			slab(b,a,c,w,thick,col*.86)
			for s in [-1.,1.]:
				var p=u.origin+u.basis.z*s*w
				var q=v.origin+v.basis.z*s*w
				if style=="steel":
					# Kafes kiriş yolun altında kalır, sürücünün önünü kesmez.
					beam(b,p,q,-.3,.3,.34,col)
					beam(b,p,q,-1.7,-1.45,.3,col)
					b.rod(p+Vector3.UP*(-.3 if i%2==0 else -1.6),q+Vector3.UP*(-1.6 if i%2==0 else -.3),.12,col*.9,5,-1.,false)
				elif style=="wood":
					for h in [-.3,-.85]:b.rod(p+Vector3.UP*h,q+Vector3.UP*h,.3,col*rng.randf_range(.88,1.06),7)
				elif style=="stone":beam(b,p,q,-1.7,.34,.5,col*rng.randf_range(.9,1.06))
				else:
					beam(b,p,q,-1.25,.32,.4,Color("c4c0b6"))
					if i%2==0:b.box((p+q)*.5+Vector3.UP*-.45,Vector3(.5,.24,.46),Color("d9a32e"),u.basis)
		# Ayaklar: alttaki yola basmaz.
		var under=one[2]
		var gap=5.5 if style!="wood" else 4.
		if one.size()>3:gap=one[3]
		if gap<=0.:gap=1e9
		for side in [-1,1]:
			var m=(from+to)*.5+side*(2. if under>=0 else minf(gap*.5,50.))
			var last=-99. if gap<1e8 else m
			while m>from+track.HEEL and m<to-track.HEEL:
				var p=track.place(m,0.)
				var w=track.wall_at(m)
				var clear=1e9
				for z in [-1.,-.5,0.,.5,1.]:
					var q=track.place(m,z*(w-.6))
					if under<0:continue
					for j in range(under-30,under+31):clear=minf(clear,q.distance_to(track.pts[track.after(j,0)])-track.walls[track.after(j,0)])
				if clear>1.3 and absf(m-last)>gap:
					if style=="stone" and under<0 and last>-90.:arch(b,m,last,w,col)
					last=m
					pier(b,m,w,style,col)
				m+=side
		# Uç duvarları dolguyu tutar.
		for at_ in [from+track.HEEL-.6,to-track.HEEL+.6]:
			var t=spot(at_,0.)
			var w=track.wall_at(at_)+1.6
			var low=minf(L.y(track.place(at_,w)),L.y(track.place(at_,-w)))
			var way=1. if at_<(from+to)*.5 else -1.
			low=minf(low,L.y(track.place(at_+way*6.,0.)))-1.
			var tall=t.origin.y-1.2-low
			b.box(Vector3(t.origin.x,low+tall*.5,t.origin.z),Vector3(1.2,tall,w*2.),col*.9,t.basis)
			for s in [-1.,1.]:
				# Yan kanatlar.
				var o=t.origin+t.basis.z*s*w-t.basis.x*way*4.6
				b.box(Vector3(o.x,low+tall*.5-.3,o.z),Vector3(10.4,tall,.8),col*.96,t.basis)
			busy.append([Vector2(t.origin.x,t.origin.z),w+1.])
		b.put(self,objects)

# Taş köprünün iki ayağı arasında yuvarlak kemer.
func arch(b,m:float,to:float,w:float,col:Color):
	var from=minf(m,to)
	var run=absf(to-m)-1.8
	var had=[]
	for i in 9:
		var x=-1.+i*.25
		var t=spot(from+.9+run*(x*.5+.5),0.)
		var low=t.origin-Vector3.UP*(1.6+run*.5*(1.-sqrt(maxf(0.,1.-x*x))))
		var top=t.origin-Vector3.UP*1.5
		var row=[]
		for s in [-1.,1.]:row.append_array([low+t.basis.z*s*(w+.25),top+t.basis.z*s*(w+.25)])
		if i>0:
			for s in 2:b.quad(had[s*2],row[s*2],row[s*2+1],had[s*2+1],col*(1. if i%2==0 else .94))
			b.quad(had[0],had[2],row[2],row[0],col*.7)
		had=row

# Döşeme: yatık virajda yolla birlikte yatar.
func slab(b,a:float,c:float,w:float,thick:float,col:Color):
	var q=[spot(a,-w).origin,spot(a,w).origin,spot(c,w).origin,spot(c,-w).origin]
	var up=q.map(func(p):return p-Vector3.UP*.1)
	var low=q.map(func(p):return p-Vector3.UP*(thick+.1))
	b.quad(up[0],up[1],up[2],up[3],col)
	b.quad(low[3],low[2],low[1],low[0],col*.8)
	b.quad(up[3],low[3],low[0],up[0],col)
	b.quad(up[1],low[1],low[2],up[2],col)

func pier(b,m:float,w:float,style:String,col:Color):
	var t=spot(m,0.)
	var foot=[]
	var legs={"concrete":[-.55,.55],"steel":[-.8,.8],"wood":[-.9,-.3,.3,.9],"stone":[0.]}[style]
	for z in legs:
		var p=track.place(m,z*w)
		# Yatık köprüde alçak yandaki ayak döşemeyi delmesin.
		var top=Vector3(p.x,minf(t.origin.y,spot(m,z*w).origin.y)-1.,p.y)
		var low=L.xyz(p,-.4)
		foot.append([low,top])
		if style=="concrete":b.rod(low,top,.85,col,10,.75)
		elif style=="steel":Kit.lattice(b,low,top,1.1,col)
		elif style=="wood":b.rod(low+t.basis.z*z*.7,top,.26,col*rng.randf_range(.88,1.06),7)
		else:b.box((low+top)*.5,Vector3(1.8,top.y-low.y,w*2.+.6),col,t.basis)
	if style!="stone":
		b.box(t.origin-Vector3.UP*1.45,Vector3(1.5 if style=="concrete" else .5,.7,w*2.),col*.94,t.basis)
		if style=="wood":
			# Kıyıda ayak kısadır; çapraz kiriş döşemenin altında kalır.
			for f in foot:f[0].y=minf(f[0].y,f[1].y-1.2)
			b.rod(foot[0][0]+Vector3.UP*.8,foot[3][1]-Vector3.UP*.3,.14,col*.9,5)
			b.rod(foot[3][0]+Vector3.UP*.8,foot[0][1]-Vector3.UP*.3,.14,col*.9,5)

# Keskin virajların dışında oklu levhalar.
func boards():
	var b=batch()
	var next=-99.
	var step=7.
	var along=track.first
	while along<track.last:
		var bend=track.bend_at(along)
		if absf(bend)>.036 and along-next>step and not track.on_deck(along):
			next=along
			var s=-signf(bend)
			var t=spot(along,s*(track.wall_at(along)+1.5))
			var from=b.verts.size()
			var c=Color("20242b")
			for side in [-.6,.6]:b.box(Vector3(side,.5,0.),Vector3(.09,1.,.09),Color("7d8288"))
			b.box(Vector3(0.,1.35,0.),Vector3(1.7,.95,.08),c)
			# Ok yolun gittiği yöne bakar; yüzü yola dönüktür.
			var gold=Color("ffb33f")
			for face in [-1.,1.]:
				for h in [-1.,1.]:
					for q in 2:
						var x=-.45+q*.62
						var z=face*.05
						var tip=Vector3(x+.3,1.35,z)
						var tail=Vector3(x-.08,1.35+h*.36,z)
						var w=Vector3(.26,0.,0.)
						b.quad(tip-w,tip,tail,tail-w,gold)
			b.place(from,Vector3.ZERO,t.basis,t.origin)
		along+=1.
	b.put(self,objects)

# Başlangıç çizgisinin üstündeki kemer.
func gantry(along:float):
	var b=batch()
	var t=spot(along,0.)
	var w:float=track.wall_at(along)+.9
	var steel=Color("39424c")
	for s in [-1.,1.]:
		b.box(Vector3(0.,2.6,s*w),Vector3(.5,5.2,.5),steel)
		b.box(Vector3(0.,.25,s*w),Vector3(1.2,.5,1.2),Color("7b7b78"))
	b.box(Vector3(0.,5.1,0.),Vector3(.7,.9,w*2.),steel)
	# Damalı bant, iki yüzde.
	var n=26
	for i in n:
		for j in 2:
			var col=Color("efece2") if (i+j)%2==0 else Color("17181b")
			var z=lerpf(-w,w,(i+.5)/n)
			for x in [-.37,.37]:b.box(Vector3(x,4.88+.44*j,z),Vector3(.04,.44,w*2./n),col)
			b.box(Vector3(-.18+.36*j,5.57,z),Vector3(.36,.04,w*2./n),col)
	b.place(0,Vector3.ZERO,t.basis,t.origin)
	# Dibindeki noktanın üstünde dursun: ağaçlar uzak dursun.
	busy.append([track.place(along,w),4.])
	busy.append([track.place(along,-w),4.])
	b.put(self,objects)

# Seyirciler ve tribün başlangıç düzlüğünün kuzeyinde, yüzleri yola ve kameraya dönük.
func stand():
	# Ucu açık yolda bitişin yanında.
	var home:float=track.lap if track.open_ else 0.
	var side=1. if track.place(home+4.,5.).y<track.place(home+4.,-5.).y else -1.
	for k in 3:
		people.append(batch())
		people[k].tag=Vector2.ZERO
	for block in int(data.get("stand",2)):
		var at=home-15.+block*26.
		var t=spot(at,side*(track.wall_at(at)+2.6))
		# Yol boyunca x, dışarı z.
		var out=t.basis.z*side
		var base=t.origin
		var frame=Basis(t.basis.x,Vector3.UP,out)
		var b=batch()
		var wide=21.
		for r in 5:
			var h=.55+.62*r
			b.box(base+frame*Vector3(0.,h*.5,1.+r*1.15),Vector3(wide,h,1.15),Color("8d8f90") if r%2==0 else Color("7f8283"),frame)
			b.box(base+frame*Vector3(0.,h+.05,1.2+r*1.15),Vector3(wide,.1,.5),Color("3f7fb0") if block==0 else Color("c8553c"),frame)
			var x=-wide*.5+.6
			while x<wide*.5-.4:
				if rng.randf()<.78:
					var foot=base+frame*Vector3(x+rng.randf_range(-.1,.1),h,.95+r*1.15)
					person(foot,frame)
				x+=rng.randf_range(.62,.86)
		b.box(base+frame*Vector3(0.,2.1,7.1),Vector3(wide,4.2,.2),Color("4a525b"),frame)
		b.put(self,objects)
		# Bayraklar.
		for i in 4:
			var foot=base+frame*Vector3(-wide*.5+wide*i/3.,0.,7.5)
			flag(foot,5.8,[Color("d9483b"),Color("ffb33f"),Color("3f9b8f"),Color("e9e4d8")][i])
		for i in 6:busy.append([Vector2(base.x,base.z)+Vector2(out.x,out.z)*4.+Vector2(frame.x.x,frame.x.z)*(-10.+4.*i),6.])

const COATS:=[Color("d9483b"),Color("f0b63e"),Color("3f7fb0"),Color("e9e4d8"),Color("4f8a58"),Color("7a4f8c"),Color("2f3844"),Color("e07f3a"),Color("7fc0c4")]
const SKINS:=[Color("e3b48f"),Color("c98f68"),Color("8c5a3c"),Color("f0c9a6")]
var people:=[]
func person(foot:Vector3,frame:Basis):
	var who=people[rng.randi()%3]
	var tall=rng.randf_range(.88,1.06)
	var coat=COATS[rng.randi()%COATS.size()]
	who.box(foot+Vector3(0.,.38*tall,0.),Vector3(.3,.76*tall,.24),Color("39404c") if rng.randf()<.6 else Color("6b5a48"),frame)
	who.box(foot+Vector3(0.,1.04*tall,0.),Vector3(.44,.6*tall,.28),coat,frame)
	who.box(foot+Vector3(0.,1.5*tall,0.),Vector3(.24,.27,.24),SKINS[rng.randi()%4],frame)
	who.box(foot+Vector3(0.,1.66*tall,0.),Vector3(.26,.1,.26),Color("3a2a20") if rng.randf()<.7 else COATS[rng.randi()%COATS.size()],frame)
	if rng.randf()<.3:
		for s in [-1.,1.]:who.box(foot+frame*Vector3(s*.27,1.5*tall,0.),Vector3(.11,.62,.12),coat*.93,frame)

# Keskin virajların dışında, bariyerin arkasında ayakta duranlar.
func corners_full():
	var left=int(data.get("fans",0))
	var along=30.
	while along<track.last-20. and left>0:
		var bend=track.bend_at(along)
		if absf(bend)>.03 and not track.on_deck(along,10.):
			var s=-signf(bend)
			for i in 16:
				var at=along+(i-8)*.72
				var t=spot(at,s*(track.wall_at(at)+rng.randf_range(1.5,3.2)))
				var p=Vector2(t.origin.x,t.origin.z)
				if rng.randf()<.8 and empty(p,.2) and track.beyond(p)>1.:person(t.origin,Basis(t.basis.x,Vector3.UP,t.basis.z*s))
			left-=1
			along+=maxf(40.,track.length/(int(data.fans)+1.))
		along+=2.

# --- Yer bulma ----------------------------------------------------------------------------
# p'nin içinde bulunduğu parça.
func at(p:Vector2)->Batch:
	var c=Vector2i(floori(p.x/CELL),floori(p.y/CELL))
	if not cells.has(c):cells[c]=batch()
	return cells[c]

func flush():
	for c in cells:
		if not cells[c].verts.is_empty():cells[c].put(self,objects)
	cells.clear()
	if people.is_empty():return
	crowd=people.map(func(m):return m.put(self,objects))
	people=[]

# Dikdörtgen yolun margin metre dışında ve boş mu?
func room(q:Rect2,margin:float)->bool:
	if track.beyond(q.get_center())<margin or track.beyond(q.position)<margin or track.beyond(q.end)<margin:return false
	for o in plots:
		if o.intersects(q):return false
	if not empty_round(q):return false
	var n=maxi(1,ceili(q.size.x/3.))
	var m=maxi(1,ceili(q.size.y/3.))
	for j in m+1:
		for i in n+1:
			if j>0 and j<m and i>0 and i<n:continue
			if track.beyond(q.position+q.size*Vector2(i/float(n),j/float(m)))<margin:return false
	return true

func empty_round(q:Rect2)->bool:
	for o in busy:
		var d=(o[0]-q.get_center()).abs()-q.size*.5
		if Vector2(maxf(d.x,0.),maxf(d.y,0.)).length_squared()<o[1]*o[1] and maxf(d.x,d.y)<o[1]:return false
	return true

# Aynı şeyden biri daha yakındaysa olmaz: benzerleri piste dağılır.
var placed:={}
func apart(what:String,p:Vector2,far:float)->bool:
	for o in placed.get(what,[]):
		if o.distance_to(p)<far:return false
	if not placed.has(what):placed[what]=[]
	placed[what].append(p)
	return true

# Pist boyu count parçaya bölünür, her parçaya bir tane düşer: az sayıdaki büyük şeyler baştan sona yayılır.
func share(what:String,p:Vector2,count:int,far:float)->bool:
	var k=track.nearest(p)
	if k<0:return false
	var band=what+str(int(k*count/float(track.n)))
	if shared.has(band) or not apart(what,p,far):return false
	shared[band]=true
	return true
var shared:={}

# Düz bir döşemenin yüksekliği: altındaki yerin en yükseği.
func pad(q:Rect2)->Vector3:
	var y=-1e9
	for i in 5:
		for j in 5:y=maxf(y,L.y(q.position+q.size*Vector2(i,j)*.25))
	return Vector3(q.get_center().x,y,q.get_center().y)

func take(q:Rect2):plots.append(q)

# Burada duran bir şey en çok ne kadar yüksek olabilir ki arkasındaki yolu örtmesin.
func headroom(q:Rect2,most:=30.)->float:
	var best=most
	var ground=L.y(q.get_center())
	var n=maxi(1,ceili(q.size.x/3.))
	for i in n+1:
		var p=q.position+Vector2(q.size.x*i/n,0.)
		var d=0.
		while d<best*.754:
			d+=1.5
			var up=p-Vector2(0.,d)
			var k=track.nearest(up)
			if k>=0 and up.distance_to(track.pts[k])<track.walls[k]+.3:
				best=minf(best,maxf(0.,d/.754+L.y(up)-ground))
				break
		for b in track.bridges:
			var middle:Vector2=track.pts[track.after(int((b[0]+b[1])*.5),0)]
			if b.size()<4 and (p.y<middle.y-44. or absf(p.x-middle.x)>48. or p.y>middle.y+74.):continue
			for i_ in range(b[0],b[1]+1,2):
				var o:Vector2=track.pts[track.after(i_,0)]-p
				if absf(o.x)<track.walls[track.after(i_,0)]+.5 and o.y<0.:best=minf(best,maxf(0.,(-o.y-track.walls[track.after(i_,0)])/.754+track.tall[track.after(i_,0)]-ground))
	return best

# Bütün çevreyi gezer; sizes büyükten küçüğe: [en, boy]. make(dikdörtgen, izinli yükseklik).
# make yerleştirmezse false, artık hiç yerleştirmeyecekse null döndürür.
# high: false ise yükseklik sorulmaz (alçak şeyler, daha hızlı).
# near: ortası duvardan en çok bu kadar uzakta, yani yarışırken görünen yerde.
func pack(sizes:Array,margin:float,lane:float,chance:float,make:Callable,near:=99.,high:=true):
	var area=track.box.grow(48.)
	var step=3.
	var y=area.position.y
	while y<area.end.y:
		var x=area.position.x
		while x<area.end.x:
			var on=step
			for s in sizes:
				var q=Rect2(Vector2(x,y),Vector2(s[0],s[1]))
				if q.end.x>area.end.x+4. or near<99. and track.beyond(q.get_center())>near or rng.randf()>chance or not room(q.grow(lane*.5),margin):continue
				var made=make.call(q,headroom(q) if high else 0.)
				# Hepsi kondu: gerisine bakılmaz.
				if made==null:return
				if made!=false:
					take(q.grow(lane*.5))
					on=s[0]+lane
				break
			x+=on
		y+=step

# Büyük şeyleri tura eşit yayar: n tane, her biri yolun hemen kıyısında. make(yer, en çok yükseklik,
# sıra) koyduysa true, olmuyorsa false döner. Önce yolun kuzeyi denenir: oradakinin yüzü görünür.
func beside(size:Array,n:int,off:float,make:Callable,phase:=.5,tries:=17):
	var gap=track.length/n
	var put=0
	for k in n:
		var done=false
		for t in tries:
			var m=(k+phase+(t+1)/2*(1. if t%2==0 else -1.)*.96/tries)*gap
			m=track.first+(clampf(m,0.,track.length) if track.open_ else fposmod(m,track.length))
			var d=track.heading(m)
			var out=Vector2(-d.y,d.x)
			if out.y>0.:out=-out
			for s in [1.,-1.]:
				var o=out*s
				var half=Vector2(size[0],size[1])*.5
				var side=1. if o.dot(Vector2(-d.y,d.x))>0. else -1.
				var p=track.place(m,side*(track.wall_at(m)+off+absf(o.x)*half.x+absf(o.y)*half.y))
				var q=Rect2(p-half,half*2.)
				if not room(q,off-.4) or not make.call(q,headroom(q),put):continue
				take(q.grow(1.))
				put+=1
				done=true
				break
			if done:break

# Yolun iki yanında aralıklarla: make(yer, dışa doğru yön, sıra).
func along_road(every:float,off:float,make:Callable,both:=false):
	var count=roundi(track.length/every)
	for i in count:
		for s in [-1.,1.]:
			if not both and (s>0.)!=(i%2==0):continue
			var m=track.first+(i+.5)*track.length/count
			if track.on_deck(m,2.):continue
			var t=spot(m,s*(track.wall_at(m)+off))
			var p=Vector2(t.origin.x,t.origin.z)
			if track.beyond(p)<off-.7:continue
			make.call(t.origin,t.basis.z*s,i)

func light(at_:Vector3,col:=Color(0,0,0,0)):
	posts.append([at_,Vector2(at_.x,at_.z)] if col.a==0. else [at_,Vector2(at_.x,at_.z),Vector3(col.r,col.g,col.b)])

func lamps(every:float,off:=1.1,tall:=6.4,col:=Color(0,0,0,0)):
	along_road(every,off,func(p,out,_i):
		var q=Vector2(p.x,p.z)
		if not empty(q,-3.):return
		# Dolgunun dibindeki direk yolun üstünden ölçülür.
		light(Kit.lamp(at(q),p,-out,tall+maxf(0.,L.y(q-Vector2(out.x,out.z)*(off+1.))-p.y)),col)
		busy.append([q,.6]))

# Yolun kuzeyinde, yüzü yola ve kameraya dönük reklam levhaları.
func sponsors(every:float,tall:=1.25,lit:=false,off:=1.2,lift:=0.):
	var last=[-99.]
	along_road(3.,off,func(p,out,i):
		if out.z>-.55 or i*3.-last[0]<every or absf(track.bend_at(i*3.))>.03:return
		var q=Vector2(p.x,p.z)
		var maker=Kit.MAKERS[rng.randi()%Kit.MAKERS.size()]
		var wide=Kit.width(maker[0],tall*.56)+tall
		if not empty(q,wide*.42):return
		last[0]=i*3.
		Kit.board(at(q),p,maker,tall,Basis(Vector3.UP.cross(-out),Vector3.UP,-out),lift,.4,lit)
		busy.append([q,wide*.5]),true)

func flag(foot:Vector3,tall:float,col:Color):
	var b=batch()
	b.rod(foot,foot+Vector3.UP*tall,.05,Color("c9ccce"),5)
	# Yapraklar gibi sallanır.
	b.tag=Vector2.ZERO
	for i in 4:
		var x=i*.42
		b.quad(foot+Vector3(x,tall-.1-.02*i,.06*i),foot+Vector3(x+.42,tall-.12-.02*i,.06*(i+1)),foot+Vector3(x+.42,tall-1.+.06*i,.06*(i+1)),foot+Vector3(x,tall-1.02+.04*i,.06*i),col*(1.-.09*(i%2)))
	b.put(self,objects)

func empty(p:Vector2,r:float)->bool:
	for o in busy:
		if p.distance_squared_to(o[0])<(o[1]+r)*(o[1]+r):return false
	for q in plots:
		if q.grow(minf(r,1.5)).has_point(p):return false
	return true

# Kameraya yakın yandaki yüksek şeyler yolu kapatır: ne kadar uzakta durmalı.
func clear_of(p:Vector2,tall:float)->bool:
	var k=track.nearest(p)
	if k<0 and not data.has("spans"):return true
	if k>=0 and p.distance_to(track.pts[k])<track.walls[k]+1.9:return false
	var ground=L.y(p)
	if track.overhead(p)>=0 or track.beyond(p)<1.9:return false
	for d in 6:
		# Görüntüde yukarı doğru örttüğü yerde yol var mı? Tacın eni ve yokuş da sayılır:
		# hiçbir şey arabanın çevresinde açılmaz.
		var up=tall*(d+1)/6.
		var back=p-Vector2(0.,up*.754)
		var high=track.overhead(p-Vector2(0.,maxf(0.,up-6.)*.754))
		if high>=0:return false
		var j=track.nearest(back)
		if j<0:continue
		back.y-=(ground-L.y(track.pts[j]))*.754
		j=track.nearest(back)
		if j>=0 and back.distance_to(track.pts[j])<track.halves[j]+.2+(tall*.26 if up>1.6 else 0.):return false
	return true

# --- Bitkiler -----------------------------------------------------------------------------
# Kalıplar ağ olur, her karede bir MultiMesh basılır.
func mesh_of(make:Callable,seed_:int)->ArrayMesh:
	var b=Batch.new()
	b.chill=-1.
	var dice=RandomNumberGenerator.new()
	dice.seed=seed_
	make.call(b,dice)
	return b.mesh()

# Tek tek yeri belli ağaçlar (kaldırım, park).
var grove:=[]
func grow(sorts:Array,low:float,high:float):
	var kinds=[]
	for i in sorts.size():
		for look in 2:kinds.append([mesh_of(func(b,d):Flora.shape(b,d,Flora.GROWN,sorts[i][0],sorts[i][1]),i*31+look+data.seed),[],true])
	for p in grove:
		var k=rng.randf_range(low,high)/Flora.GROWN
		kinds[rng.randi()%kinds.size()][1].append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU)*Basis.from_scale(Vector3(k,k,k)),L.xyz(p)))
	grove=[]
	plant(kinds)

# Deneme için: görüntüsüz çalışırken MultiMesh yerlerini geri vermez.
static var remember:=false
func plant(kinds:Array):
	# kinds: [ağ, [Transform3D...], gölge düşürür mü]
	for k in kinds:
		var cells={}
		var box:AABB=k[0].get_aabb() if not k[1].is_empty() else AABB()
		var lean=[]
		for t in k[1]:
			var c=Vector2i(floori(t.origin.x/CELL),floori(t.origin.z/CELL))
			if not cells.has(c):cells[c]=[]
			cells[c].append(t)
		for c in cells:
			var m=MultiMesh.new()
			m.transform_format=MultiMesh.TRANSFORM_3D
			m.use_colors=true
			m.use_custom_data=true
			m.mesh=k[0]
			m.instance_count=cells[c].size()
			for i in cells[c].size():
				m.set_instance_transform(i,cells[c][i])
				m.set_instance_color(i,Color.WHITE)
				m.set_instance_custom_data(i,Color(data.chill,0.,0.,0.))
			var node=MultiMeshInstance3D.new()
			node.multimesh=m
			if remember:node.set_meta("at",cells[c])
			node.material_override=objects
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(node)
			if not groves.has(c):groves[c]={"near":[],"small":[],"far":null,"state":0,"thin":[]}
			var g=groves[c]
			if box.size.y*cells[c][0].basis.y.length()<2.4:g.small.append(node)
			else:
				g.near.append(node)
				if lean.is_empty():lean=sparse(k[0])
				g.thin.append([lean,cells[c]])
			if k[2]:
				var dim=MultiMeshInstance3D.new()
				dim.multimesh=m
				dim.material_override=shade
				dim.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
				add_child(dim)

func woods():
	var trees=data.trees
	var bushes=data.bushes
	var kinds=[]
	for i in trees.size():
		for look in 3:
			var t=trees[i]
			kinds.append([mesh_of(func(b,d):Flora.shape(b,d,Flora.GROWN,t[0],t[1]),i*31+look+data.seed),[],true])
	var shrubs=kinds.size()
	for i in bushes.size():
		for look in 2:
			var sort=bushes[i]
			kinds.append([mesh_of(func(b,d):Flora.thicket(b,d,sort),i*17+look),[],true])
	var tufts=kinds.size()
	for look in 3:kinds.append([mesh_of(func(b,d):Flora.bunch(b,d,Flora.TUFT if not data.get("ferns",false) or look==0 else Flora.FERN,data.dry),look+90),[],false])
	var stones=kinds.size()
	for look in 3:kinds.append([mesh_of(func(b,d):Flora.rock(b,d,Vector3.ZERO,1.,.7,[0,1,2][look%3]),look+40),[],true])
	var gap=5.4
	var area=track.box.grow(46.)
	var size:Array=data.get("tall",[5.2,8.6])
	var y=area.position.y
	while y<area.end.y:
		var x=area.position.x
		while x<area.end.x:
			var p=Vector2(x,y)+Vector2(rng.randf(),rng.randf())*gap*.86
			x+=gap
			if track.nearest(p)<0 and rng.randf()>.55:continue
			var shore=track.bank(p)
			if shore<7.:continue
			var lush=clampf(data.forest+.45*sin(p.x*.06)*sin(p.y*.071+1.),.02,1.)
			var roll=rng.randf()
			var turn=Basis(Vector3.UP,rng.randf()*TAU)
			if roll<lush*.86 and shore>16. and shrubs>0:
				var tall=rng.randf_range(size[0],size[1])
				if not clear_of(p,tall) or not empty(p,1.5) or track.beyond(p)<tall*data.get("crown",0.):continue
				var k=tall/Flora.GROWN
				kinds[rng.randi()%shrubs][1].append(Transform3D(turn*Basis.from_scale(Vector3(k,k,k)),L.xyz(p)))
			elif roll<data.get("scrub",.55)+.3*lush:
				var tall=rng.randf_range(.8,1.5)
				if not clear_of(p,tall) or not empty(p,.6):continue
				if roll>.8 or shore<14. or tufts==shrubs:kinds[stones+rng.randi()%3][1].append(Transform3D(turn*Basis.from_scale(Vector3.ONE*rng.randf_range(.4,1.1)),L.xyz(p,-.12)))
				else:kinds[shrubs+rng.randi()%(tufts-shrubs)][1].append(Transform3D(turn*Basis.from_scale(Vector3.ONE*tall),L.xyz(p,-.1)))
		y+=gap
	# Otlar bariyerin dibinde ve pistin kıyısında sıklaşır.
	if data.snow<20. and not data.get("barren",false):
		var along=track.first
		while along<track.last:
			if track.on_deck(along,3.):
				along+=1.5
				continue
			for s in [-1.,1.]:
				for k in 3:
					var o=track.wall_at(along)+(.5+rng.randf()*rng.randf()*7. if k>0 else -.1-rng.randf()*rng.randf()*1.6)
					var p=track.place(along+rng.randf()*1.5,s*o)
					if track.bank(p)<9. or track.beyond(p)<-1.8 or not empty(p,-1.):continue
					kinds[tufts+rng.randi()%3][1].append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU)*Basis.from_scale(Vector3.ONE*rng.randf_range(.5,.95)),L.xyz(p)))
			along+=1.5
	plant(kinds)

# --- Deniz ---------------------------------------------------------------------------------
func boats():
	for i in 5:
		var x=lerpf(track.box.position.x,track.box.end.x,(i+.5)/5.)+rng.randf_range(-9.,9.)
		var z=data.sea-rng.randf_range(13.,24.) if not yard else data.sea-5.-rng.randf_range(0.,5.)
		var node=Node3D.new()
		node.position=Vector3(x,-1. if yard else 0.,z)
		node.rotation.y=rng.randf_range(-.6,.6)+(PI*.5 if not yard else 0.)
		add_child(node)
		var b=batch()
		var hull=[Color("e9e4d8"),Color("2f5a78"),Color("b8412f"),Color("e9e4d8"),Color("3f7f6f")][i]
		var rings=[[-2.6,.9],[-1.,1.15],[1.,1.1],[2.4,.6],[3.3,.05]]
		for k in rings.size()-1:
			var a=rings[k]
			var c=rings[k+1]
			for s in [-1.,1.]:
				b.quad(Vector3(a[0],.75,s*a[1]),Vector3(c[0],.85,s*c[1]),Vector3(c[0],-.2,s*c[1]*.6),Vector3(a[0],-.2,s*a[1]*.6),hull if s<0. else hull*.94)
			b.quad(Vector3(a[0],.7,-a[1]),Vector3(c[0],.8,-c[1]),Vector3(c[0],.8,c[1]),Vector3(a[0],.7,a[1]),Color("b98d5c"))
		b.quad(Vector3(-2.6,.75,-.9),Vector3(-2.6,.75,.9),Vector3(-2.6,-.2,.5),Vector3(-2.6,-.2,-.5),hull*.9)
		if i%2==0:
			b.rod(Vector3(.4,.7,0.),Vector3(.4,6.4,0.),.06,Color("d8d3c6"),5)
			b.tri(Vector3(.3,6.2,0.),Vector3(.3,1.3,0.),Vector3(-2.5,1.3,.35),Color("f3efe4"))
			b.tri(Vector3(.5,5.6,0.),Vector3(3.1,1.,.1),Vector3(.5,1.2,.1),Color("e8dfca"))
		else:
			b.box(Vector3(-.5,1.4,0.),Vector3(1.9,1.3,1.3),Color("f0ece0"))
			b.box(Vector3(-.5,1.55,0.),Vector3(1.94,.45,1.34),Color("2c3640"))
			b.box(Vector3(-.5,2.1,0.),Vector3(2.1,.12,1.5),hull)
		b.put(node,objects)
		waves.append([node,rng.randf()*TAU])

func _process(dt):
	clock+=dt
	for i in crowd.size():crowd[i].position.y=maxf(0.,sin(clock*(5.6+i*.7)+i*2.1))*.13
	for s in spinners:s[0].rotate_object_local(Vector3.BACK,s[1]*dt)
	for w in waves:
		w[0].rotation.z=(w[2] if w.size()>2 else .05)*sin(clock*1.1+w[1])
		w[0].position.y=(w[3] if w.size()>3 else (-1. if yard else 0.))+.07*sin(clock*1.4+w[1]*2.)
