extends Node3D
# Pistin görünen yüzü: arazi, yol, duvarlar, ağaçlar, tribün, liman. Biçim race/track.gd'den
# gelir; bitkiler world/flora.gd'nin kalıplarıdır.
const Track=preload("res://race/track.gd")
const Batch=preload("res://world/batch.gd")
const Flora=preload("res://world/flora.gd")
const L=preload("res://world/land.gd")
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
# Pist lambaları: [Vector3, Vector2].
var posts:=[]
# Tribündekiler; zıplarlar.
var crowd:=[]
var waves:=[]
var rng:=RandomNumberGenerator.new()
var clock:=0.
var busy:=[]
var yard:=false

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
	for m in [coast,road]:m.set_shader_parameter("grains",grains)
	road.set_shader_parameter("half_",of.half)
	road.set_shader_parameter("wall",of.wall)
	road.set_shader_parameter("kind",float(of.kind))
	road.set_shader_parameter("total",track.length)
	road.set_shader_parameter("yard",1. if yard else 0.)
	lit=[coast,road,objects]
	terrain()
	strip()
	fence()
	boards()
	gantry(0.)
	stand()
	if yard:harbour()
	else:woods()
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
	if yard:from.y=data.sea-GRID*ceilf((data.sea-from.y)/GRID)
	var nx=ceili((track.box.end.x+MARGIN-from.x)/GRID)+1
	var ny=ceili((track.box.end.y+MARGIN-from.y)/GRID)+1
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
			var off=track.seek(p)[9]
			# Yolun altında kalan yer biraz aşağıdadır.
			var low=.5*(1.-smoothstep(wall+.4,wall+3.,off))
			var shore=track.shore(p) if data.sea>-9000. else 99.
			v[k]=Vector3(p.x,h-low-(1. if yard and shore<-.1 else 0.),p.y)
			nor[k]=Vector3(h-track.height(p+Vector2(.5,0.)),.5,h-track.height(p+Vector2(0.,.5))).normalized()
			col[k]=Color(wood(p,shore),0.,0.,data.dry)
			uv[k]=Vector2(shore,99.)
			uv2[k]=Vector2(data.chill,0.)
			extra[k*4]=99.
	var land=PackedInt32Array()
	var sea=PackedInt32Array()
	for j in ny-1:
		var wet=yard and from.y+(j+.5)*GRID<data.sea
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
	add_child(surface(a,coast,Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT))
	if yard:
		# Beton saha: yol gölgelendiricisi, yolun dışı.
		uv.fill(Vector2(99.,300.))
		uv2.fill(Vector2(0.,data.chill))
		a[Mesh.ARRAY_CUSTOM0]=null
		a[Mesh.ARRAY_INDEX]=land
		add_child(surface(a,road))

# Orman tabanının payı.
func wood(p:Vector2,shore:float)->float:return clampf(data.forest+.35*sin(p.x*.05+1.)*sin(p.y*.043),0.,1.)*smoothstep(8.,30.,shore)

func strip():
	var half:float=data.half
	var wall:float=data.wall
	var across=[-wall-3.2,-wall-1.4,-wall,-half-.8,-half,-half*.5,0.,half*.5,half,half+.8,wall,wall+1.4,wall+3.2]
	var w=across.size()
	# Parça parça: ekranda olmayan çizilmez.
	var part=48
	for start in range(0,track.n,part):
		var rows=mini(part,track.n-start)+1
		var v=PackedVector3Array()
		var nor=PackedVector3Array()
		var uv=PackedVector2Array()
		var uv2=PackedVector2Array()
		var col=PackedColorArray()
		for r in rows:
			var k=(start+r)%track.n
			var at=track.pts[k]
			var out=Vector2(-track.dirs[k].y,track.dirs[k].x)
			for o in across:
				var p=at+out*o
				var h=track.height(p)
				var sunk=.1 if absf(o)>wall+3. else 0.
				v.append(Vector3(p.x,h+.03-sunk,p.y))
				nor.append(Vector3(h-track.height(p+Vector2(.5,0.)),.5,h-track.height(p+Vector2(0.,.5))).normalized())
				uv.append(Vector2(o,(start+r)*track.step))
				uv2.append(Vector2(track.bend[k],data.chill))
				var shore=track.shore(p) if data.sea>-9000. else 99.
				col.append(Color(wood(p,shore),clampf(shore/40.,0.,1.),0.,data.dry))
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
		a[Mesh.ARRAY_INDEX]=index
		add_child(surface(a,road))

func batch()->Batch:
	var b=Batch.new()
	b.chill=data.chill
	b.tag=Vector2(5.,.1)
	return b

# Yolun kenarında bir yer: orta çizgiden o metre; ekseni yol boyunca.
func spot(along:float,o:float)->Transform3D:
	var p=track.place(along,o)
	var d=track.heading(along)
	return Transform3D(Basis(Vector3(d.x,0.,d.y),Vector3.UP,Vector3(-d.y,0.,d.x)),L.xyz(p))

func fence():
	var every=2.4 if data.id!="holloway" else 3.
	var count=roundi(track.length/every)
	every=track.length/count
	var part=24
	for start in range(0,count,part):
		var b=batch()
		for i in range(start,mini(count,start+part)):
			var along=i*every
			for s in [-1.,1.]:
				var a=spot(along,s*(data.wall+.28))
				var c=spot(along+every,s*(data.wall+.28))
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
	match data.id:
		"ashford":
			b.box(a+Vector3.UP*.4,Vector3(.14,.86,.14),Color("8b8f94"))
			beam(b,a,c,.36,.52,.07,Color("b9bec3"))
			beam(b,a,c,.58,.74,.07,Color("b9bec3"))
			beam(b,a,c,.52,.58,.04,Color("8b9096"))
			if outer:tyres(b,a,c,s,red if i%2==0 else white)
		"holloway":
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
		"blackmoor":
			var col=(red if i%2==0 else white) if outer else Color("9a9a96")
			beam(b,a,c,0.,.3,.6,Color("8b8b88"))
			beam(b,a.lerp(c,.02),c.lerp(a,.02),.3,.86,.3,col)
		"ravenhill":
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

# Keskin virajların dışında oklu levhalar.
func boards():
	var b=batch()
	var next=-99.
	var step=7.
	var along=0.
	while along<track.length:
		var bend=track.bend_at(along)
		if absf(bend)>.036 and along-next>step:
			next=along
			var s=-signf(bend)
			var t=spot(along,s*(data.wall+1.5))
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
	var w:float=data.wall+.9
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
	var side=1. if track.place(4.,5.).y<track.place(4.,-5.).y else -1.
	var coats=[Color("d9483b"),Color("f0b63e"),Color("3f7fb0"),Color("e9e4d8"),Color("4f8a58"),Color("7a4f8c"),Color("2f3844"),Color("e07f3a"),Color("7fc0c4")]
	var skins=[Color("e3b48f"),Color("c98f68"),Color("8c5a3c"),Color("f0c9a6")]
	for k in 3:crowd.append([])
	var people=[]
	for k in 3:people.append(batch())
	for m in people:m.tag=Vector2.ZERO
	for block in 2:
		var at=-15.+block*26.
		var t=spot(at,side*(data.wall+2.6))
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
					var who=people[rng.randi()%3]
					var tall=rng.randf_range(.88,1.06)
					var coat=coats[rng.randi()%coats.size()]
					who.box(foot+Vector3(0.,.38*tall,0.),Vector3(.3,.76*tall,.24),Color("39404c") if rng.randf()<.6 else Color("6b5a48"),frame)
					who.box(foot+Vector3(0.,1.04*tall,0.),Vector3(.44,.6*tall,.28),coat,frame)
					who.box(foot+Vector3(0.,1.5*tall,0.),Vector3(.24,.27,.24),skins[rng.randi()%4],frame)
					who.box(foot+Vector3(0.,1.66*tall,0.),Vector3(.26,.1,.26),Color("3a2a20") if rng.randf()<.7 else coats[rng.randi()%coats.size()],frame)
					if rng.randf()<.3:
						for s in [-1.,1.]:who.box(foot+frame*Vector3(s*.27,1.5*tall,0.),Vector3(.11,.62,.12),coat*.93,frame)
				x+=rng.randf_range(.62,.86)
		b.box(base+frame*Vector3(0.,2.1,7.1),Vector3(wide,4.2,.2),Color("4a525b"),frame)
		b.put(self,objects)
		# Bayraklar.
		for i in 4:
			var foot=base+frame*Vector3(-wide*.5+wide*i/3.,0.,7.5)
			flag(foot,5.8,[Color("d9483b"),Color("ffb33f"),Color("3f9b8f"),Color("e9e4d8")][i])
		for i in 6:busy.append([Vector2(base.x,base.z)+Vector2(out.x,out.z)*4.+Vector2(frame.x.x,frame.x.z)*(-10.+4.*i),6.])
	crowd.clear()
	for m in people:crowd.append(m.put(self,objects))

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
	return true

# Kameraya yakın yandaki yüksek şeyler yolu kapatır: ne kadar uzakta durmalı.
func clear_of(p:Vector2,tall:float)->bool:
	var k=track.nearest(p)
	if k<0:return true
	var q=track.pts[k]
	var away=p.distance_to(q)
	if away<data.wall+1.9:return false
	for d in 4:
		# Görüntüde yukarı doğru örttüğü yerde yol var mı?
		var back=p-Vector2(0.,tall*.72*(d+1)*.25)
		if track.seek(back)[9]<data.half+.4:return false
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

func plant(kinds:Array):
	# kinds: [ağ, [Transform3D...], gölge düşürür mü]
	for k in kinds:
		var cells={}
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
			node.material_override=objects
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(node)
			if k[2]:
				var dim=MultiMeshInstance3D.new()
				dim.multimesh=m
				dim.material_override=shade
				dim.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
				add_child(dim)

func woods():
	var trees={
		"ashford":[[Flora.PINE,Flora.STONE_PINE],[Flora.BROAD,Flora.OLIVE],[Flora.PINE,Flora.CYPRESS],[Flora.BROAD,Flora.USUAL]],
		"holloway":[[Flora.BROAD,Flora.BEECH],[Flora.BROAD,Flora.OAK],[Flora.BROAD,Flora.BIRCH],[Flora.BROAD,Flora.MAPLE],[Flora.PINE,Flora.USUAL]],
		"ravenhill":[[Flora.PINE,Flora.FIR],[Flora.PINE,Flora.USUAL],[Flora.PINE,Flora.FIR],[Flora.BROAD,Flora.BIRCH],[Flora.DEAD,Flora.USUAL]]}[data.id]
	var bushes={"ashford":[Flora.MAQUIS,Flora.ROSEBAY,Flora.BROOM],"holloway":[Flora.HAZEL,Flora.BRAMBLE,Flora.HAZEL],"ravenhill":[Flora.LOW_JUNIPER,Flora.HEATHER,Flora.LOW_JUNIPER]}[data.id]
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
	for look in 3:kinds.append([mesh_of(func(b,d):Flora.bunch(b,d,Flora.TUFT if data.id!="holloway" or look==0 else Flora.FERN,data.dry),look+90),[],false])
	var stones=kinds.size()
	for look in 3:kinds.append([mesh_of(func(b,d):Flora.rock(b,d,Vector3.ZERO,1.,.7,[0,1,2][look%3]),look+40),[],true])
	var gap=5.4
	var area=track.box.grow(46.)
	var y=area.position.y
	while y<area.end.y:
		var x=area.position.x
		while x<area.end.x:
			var p=Vector2(x,y)+Vector2(rng.randf(),rng.randf())*gap*.86
			x+=gap
			if track.nearest(p)<0 and rng.randf()>.55:continue
			var shore=track.shore(p) if data.sea>-9000. else 99.
			if shore<7.:continue
			var lush=clampf(data.forest+.45*sin(p.x*.06)*sin(p.y*.071+1.),.02,1.)
			var roll=rng.randf()
			var turn=Basis(Vector3.UP,rng.randf()*TAU)
			if roll<lush*.86 and shore>16.:
				var tall=rng.randf_range(5.2,8.6)
				if not clear_of(p,tall) or not empty(p,1.5):continue
				var k=tall/Flora.GROWN
				kinds[rng.randi()%shrubs][1].append(Transform3D(turn*Basis.from_scale(Vector3(k,k,k)),L.xyz(p)))
			elif roll<.55+.3*lush:
				var tall=rng.randf_range(.8,1.5)
				if not clear_of(p,tall) or not empty(p,.6):continue
				if roll>.8 or shore<14.:kinds[stones+rng.randi()%3][1].append(Transform3D(turn*Basis.from_scale(Vector3.ONE*rng.randf_range(.4,1.1)),L.xyz(p,-.12)))
				else:kinds[shrubs+rng.randi()%(tufts-shrubs)][1].append(Transform3D(turn*Basis.from_scale(Vector3.ONE*tall),L.xyz(p,-.1)))
		y+=gap
	# Otlar bariyerin dibinde ve pistin kıyısında sıklaşır.
	if data.snow<20.:
		var along=0.
		while along<track.length:
			for s in [-1.,1.]:
				for k in 3:
					var o=data.wall+(.5+rng.randf()*rng.randf()*7. if k>0 else -.1-rng.randf()*rng.randf()*1.6)
					var p=track.place(along+rng.randf()*1.5,s*o)
					if track.shore(p)<9. or track.seek(p)[9]<data.wall-1.8 or not empty(p,-1.):continue
					kinds[tufts+rng.randi()%3][1].append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU)*Basis.from_scale(Vector3.ONE*rng.randf_range(.5,.95)),L.xyz(p)))
			along+=1.5
	plant(kinds)

# --- Liman ---------------------------------------------------------------------------------
func container(b,p:Vector3,turn:Basis,col:Color):
	b.box(p+Vector3.UP*1.3,Vector3(6.06,2.55,2.42),col,turn)
	# Oluklu sac: ince dik şeritler.
	for i in 9:
		for s in [-1.,1.]:b.box(p+turn*Vector3(-2.7+i*.675,1.3,s*1.23),Vector3(.3,2.2,.05),col*.84,turn)
	for i in 7:b.box(p+turn*Vector3(-2.6+i*.866,2.59,0.),Vector3(.32,.04,2.2),col*.9,turn)
	for s in [-1.,1.]:b.box(p+turn*Vector3(3.05,1.3,s*.55),Vector3(.05,2.3,.9),col*1.1,turn)

func harbour():
	var paints=[Color("b8412f"),Color("2f6a8f"),Color("d08a2c"),Color("3f7f5f"),Color("8d8f92"),Color("6f3f6a"),Color("c9c4b4"),Color("294f78")]
	var cells={}
	var area=track.box.grow(44.)
	var y=area.position.y
	while y<area.end.y:
		var x=area.position.x
		while x<area.end.x:
			var p=Vector2(x,y)
			x+=7.
			if track.shore(p)<12.:continue
			# Aralarında yürünecek yollar kalır.
			var lane=int(floorf(x/7.))%5==0 or sin(p.x*.05+2.)*sin(p.y*.061)>.42
			if lane or rng.randf()<.16:continue
			var high=1+int(rng.randf()<.62)+int(rng.randf()<.3)
			var fits=0
			for h in range(high,0,-1):
				var good=empty(p,3.5)
				for c in [Vector2(-3.,-1.3),Vector2(3.,-1.3),Vector2(-3.,1.3),Vector2(3.,1.3)]:good=good and clear_of(p+c,h*2.6+.4) and track.seek(p+c)[9]>data.wall+1.6
				if good:
					fits=h
					break
			if fits==0:continue
			var cell=Vector2i(floori(p.x/CELL),floori(p.y/CELL))
			if not cells.has(cell):cells[cell]=batch()
			for h in fits:
				var b=cells[cell]
				var from=b.tag
				b.tag=Vector2(5.,rng.randf_range(.3,.75))
				var turn=Basis(Vector3.UP,rng.randf_range(-.03,.03)+(PI if rng.randf()<.5 else 0.))
				container(b,Vector3(p.x+rng.randf_range(-.15,.15),h*2.62,p.y),turn,paints[rng.randi()%paints.size()])
				b.tag=from
		y+=3.1
	for c in cells:cells[c].put(self,objects)
	# Lambalar yolun iki yanında sırayla.
	var b=batch()
	var count=roundi(track.length/25.)
	for i in count:
		var along=(i+.5)*track.length/count
		var s=1. if i%2==0 else -1.
		var t=spot(along,s*(data.wall+1.1))
		if not empty(Vector2(t.origin.x,t.origin.z),-3.):continue
		var arm=-t.basis.z*s
		b.rod(t.origin,t.origin+Vector3.UP*6.2,.1,Color("4b5259"),6,.07)
		b.rod(t.origin+Vector3.UP*6.1,t.origin+Vector3.UP*6.5+arm*2.3,.06,Color("4b5259"),5)
		b.box(t.origin+Vector3.UP*6.46+arm*2.5,Vector3(.5,.12,.5),Color("e8c98a"))
		var lamp=t.origin+Vector3.UP*5.9+arm*2.6
		posts.append([lamp,Vector2(lamp.x,lamp.z)])
	# Rıhtım: kenar taşı, babalar, vinçler.
	var from_x=track.box.position.x-40.
	var to_x=track.box.end.x+40.
	var x=from_x
	while x<to_x:
		b.box(Vector3(x,-.3,data.sea-.1),Vector3(5.96,.9,.9),Color("a5a39b"))
		if int(x/6.)%2==0:
			b.rod(Vector3(x,.1,data.sea+1.1),Vector3(x,.62,data.sea+1.1),.22,Color("2b2d31"),8,.3)
		x+=6.
	b.put(self,objects)
	for k in 3:crane(Vector3(lerpf(-84.,84.,k*.5),0.,data.sea+2.6))

func crane(at:Vector3):
	var b=batch()
	var col=Color("d9772b")
	for s in [-1.,1.]:
		for z in [-3.,3.]:
			b.box(at+Vector3(s*4.,5.,z),Vector3(.6,10.,.6),col)
			b.box(at+Vector3(s*4.,.4,z),Vector3(1.4,.8,.9),Color("33373c"))
		b.box(at+Vector3(s*4.,6.,0.),Vector3(.45,.45,6.4),col)
		b.box(at+Vector3(s*4.,10.1,-4.),Vector3(.6,.7,19.),col*.96)
	for z in [-12.,-3.,3.,5.]:b.box(at+Vector3(0.,10.1,z),Vector3(8.4,.5,.5),col*.9)
	b.box(at+Vector3(0.,11.2,3.4),Vector3(5.,2.,3.),Color("e4e0d4"))
	b.box(at+Vector3(1.,9.,-7.),Vector3(1.8,1.6,1.8),Color("4a525b"))
	b.put(self,objects)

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
	for w in waves:
		w[0].rotation.z=.05*sin(clock*1.1+w[1])
		w[0].position.y=(-1. if yard else 0.)+.07*sin(clock*1.4+w[1]*2.)
