extends RefCounted
const L=preload("res://world/land.gd")
const Batch=preload("res://world/batch.gd")
var rng=RandomNumberGenerator.new()
var obstacles:Array[Vector3]=[]
var bins={}
var mat=ShaderMaterial.new()

func rr(a:float,b:float)->float:
	return rng.randf_range(a,b)

func ground(root:Node3D):
	var coast=ShaderMaterial.new()
	coast.shader=preload("res://world/coast.gdshader")
	coast.set_shader_parameter("grains",preload("res://art/grains.png"))
	for tx in range(-5,5):
		for tz in range(-2,4):
			var size=48
			var n=60 if tz>=-1 else 12
			var vertices=PackedVector3Array()
			var normals=PackedVector3Array()
			var uv=PackedVector2Array()
			var idx=PackedInt32Array()
			for j in n+1:
				for i in n+1:
					var p=Vector2(tx*size+float(i)*size/n,tz*size+float(j)*size/n)
					var slope=L.slope(p)
					vertices.append(L.xyz(p))
					normals.append(Vector3(-slope.x,1,-slope.y).normalized())
					uv.append(Vector2(L.dist(p),0))
					if j<n and i<n:
						var k=j*(n+1)+i
						idx.append_array(PackedInt32Array([k,k+1,k+n+1,k+1,k+n+2,k+n+1]))
			var a=[]
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX]=vertices
			a[Mesh.ARRAY_NORMAL]=normals
			a[Mesh.ARRAY_TEX_UV]=uv
			a[Mesh.ARRAY_INDEX]=idx
			var mesh=ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
			var node=MeshInstance3D.new()
			node.mesh=mesh
			node.material_override=coast
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(node)

func batch(p:Vector2):
	var key=(p/25.0).floor()
	if not bins.has(key): bins[key]=Batch.new()
	return bins[key]

func solid(p:Vector2,r:float):
	obstacles.append(Vector3(p.x,p.y,r))

func boulder(p:Vector2,r:float):
	var b=batch(p)
	var base=L.xyz(p,-.26*r)
	var top=base+Vector3(rr(-.25,.25),rr(.76,1.58),rr(-.23,.23))*r
	var c=Color("bb8d69")*rr(.78,1.13)
	var rings=[]
	var n=rng.randi_range(5,8)
	for j in 3:
		var layer=[]
		for i in n:
			var a=i*TAU/n+rr(-.19,.19)
			var radius=rr(.79,1.13)*r*[1.,.91,.63][j]
			var v=base.lerp(top,[0.,.73,1.][j])+Vector3(cos(a)*radius,rr(-.09,.09)*r,sin(a)*radius)
			layer.append(v)
		rings.append(layer)
	for i in n:
		var q=(i+1)%n
		for j in 2:
			b.quad(rings[j][i],rings[j+1][i],rings[j+1][q],rings[j][q],c*rr(.9,1.08))
		b.tri(rings[2][q],rings[2][i],top+Vector3.UP*.06*r,c)
	if r>.56:solid(p,r*.90)

func tuft(p:Vector2,s:float):
	var b=batch(p)
	var a=L.xyz(p,-.055)
	var h=rr(.57,1.1)*s
	var rich=rr(.69,1.1)
	for i in 13:
		var ang=rr(0,TAU)
		var v=Vector3(cos(ang),0,sin(ang))
		var start=a+v*rr(.01,.19)*s
		var k=rr(.21,.91)
		var tip=start+(v*k*.66+Vector3.UP*(1.18-k*.65)+Vector3(.18,0,0))*h
		var side=v.cross(Vector3.UP)*rr(.023,.077)*s
		var mid=start.lerp(tip,.6)+Vector3.UP*.13*s
		var c=Color("c79b59").lerp(Color("ffe19e"),rr(0,1))*rich
		b.quad(start-side,start+side,mid+side*.52,mid-side*.52,c*.79)
		b.tri(mid-side*.52,mid+side*.52,tip,c)
		if i%4==0:b.rod(tip,tip+Vector3(.075,.17,0)*s,.032*s,c,3,.008,false)

func fence(a:Vector2,d:Vector2,count:int):
	var b=batch(a)
	var last=L.xyz(a)
	for i in count+1:
		var p=a+d*i
		var v=L.xyz(p)
		b.rod(v-Vector3.UP*.2,v+Vector3(rr(-.12,.12),1.45,rr(-.1,.1)),.085,Color("765136"),6)
		for h in [.44,.78,1.13]:
			if i>0:b.rod(last+Vector3.UP*h,v+Vector3.UP*h,.021,Color("664e41"),3,-1,false)
		last=v
		solid(p,.17)

func outpost():
	var p=Vector2(-11,64)
	var v=L.xyz(p,.12)
	var b=batch(p)
	var wood=Color("926041")
	var metal=Color("5c4436")
	for x in [-1,1]:
		for z in [-1,1]:
			b.box(v+Vector3(2.45*x,1.3,1.85*z),Vector3(.23,5,.23),wood)
	b.box(v+Vector3.UP*1.45,Vector3(5.8,.28,4.6),wood)
	b.box(v+Vector3.UP*2.73,Vector3(4.92,2.53,3.72),Color("553826"))
	for i in 23:
		var x=i*.22-2.42
		for z in [-1,1]:
			var cut=(i>4 and i<10) or (i>12 and i<19)
			b.box(v+Vector3(x,2.25,z*1.9),Vector3(.207,1.37,.11),wood*rr(.83,1.32))
			b.box(v+Vector3(x,3.88 if cut else 3.48,z*1.9),Vector3(.207,.23 if cut else 1.11,.11),wood*rr(.85,1.3))
	for signx in [-1,1]:
		for j in 17:
			b.box(v+Vector3(2.5*signx,2.73,j*.22-1.76),Vector3(.12,2.61,.206),wood*rr(.8,1.36))
		for j in 20:
			b.box(v+Vector3(j*.313-2.97,4.42,signx*1.22),Vector3(.309,.15,2.68),Color("d8b18a")*rr(.84,1.14),Basis(Vector3.RIGHT,.29*signx))
	for i in 9:b.box(v+Vector3(3.6,1.5-.18*i,1.89-.37*i),Vector3(1.28,.19,.41),wood)
	for x in range(-2,3):
		for z in [-1,1]:solid(p+Vector2(x,z),1.)
	fence(Vector2(-7,68),Vector2(-2.25,0),7)
	fence(Vector2(6,79),Vector2(2.4,.67),7)
	fence(Vector2(-21,53),Vector2(2.5,.55),5)
	var prev=Vector3.ZERO
	for i in range(-10,11):
		var pt=Vector2(18*i,46+i*2.7)
		var at=L.xyz(pt)
		var m=batch(pt)
		m.rod(at-Vector3.UP*.4,at+Vector3.UP*6.2,.145,wood,8,.105)
		m.box(at+Vector3.UP*5.85,Vector3(.13,.16,2.9),metal)
		for offset in [-1.2,0.,1.2]:
			var a=at+Vector3(0,6.03,offset)
			m.box(a,Vector3(.14,.29,.14),Color("382e29"))
			if i>-10:
				var start=prev+Vector3(0,6.03,offset)
				var last=start
				for j in range(1,9):
					var q=start.lerp(a,j/8.)-Vector3.UP*(.83*sin(j*PI/8))
					m.rod(last,q,.023,Color("392e26"),3,-1,false)
					last=q
		prev=at
		solid(pt,.18)
	var base=L.xyz(Vector2(-4.4,78))
	for i in [-1,1]:
		var o=base+Vector3(i*6,0,i*1.82)
		for x in [-.26,.26]:
			mast(b,o+Vector3(x,0,0),o+Vector3(x,5.5,0))
		for j in 10:mast(b,o+Vector3(-.26,.55*j,0),o+Vector3(.26,.55*j+.55,0))
		solid(Vector2(o.x,o.z),.38)
	var a=base+Vector3(-6,5,-1.82)
	var dir=Vector3(12,0,3.64)
	for j in [0,.59]:mast(b,a+Vector3.UP*j,a+dir+Vector3.UP*j)
	for j in 22:
		mast(b,a+dir*j/22.+Vector3.UP*(j%2)*.59,a+dir*(j+1)/22.+Vector3.UP*((j+1)%2)*.59)
	for j in 7:
		var at=L.xyz(Vector2(9+j*.7,65+sin(j)),.145)
		for k in (j%3)+1:
			b.rod(at,at+Vector3.UP*.25,.44,Color("38312c"),12)
			at.y+=.255
			b.rod(at,at+Vector3.UP*.012,.23,Color("151311"),12)
		solid(Vector2(at.x,at.z),.4)

func mast(b,a:Vector3,d:Vector3):
	b.rod(a,d,.055,Color("583a29"),5,-1,false)

func build(root:Node3D):
	rng.seed=806
	mat.shader=preload("res://world/objects.gdshader")
	ground(root)
	outpost()
	for i in 152:
		var p=Vector2(rr(-199,199),rr(24,127))
		if L.dist(p)<17 or abs(p.x+.31*(p.y-64))<8 or abs(p.y-70-.28*p.x)<6 or (abs(p.x)<19 and p.y<75):continue
		boulder(p,rr(.59,2.9))
		for j in 5:boulder(p+Vector2.from_angle(rr(0,TAU))*rr(2.2,4),rr(.08,.46))
	for i in 94:
		var x=rr(-195,195)
		var z=rr(3.3,13.) if i<37 else rr(19,101)
		for j in rng.randi_range(9,30):
			var u=x+rr(-6,6)
			var p=Vector2(u,L.shore(u)+z+rr(-1.05,1.05))
			if abs(p.x+.31*(p.y-64))>5 or p.y<41:tuft(p,rr(.52,1.25))
	for i in 430:
		var p=Vector2(rr(-199,199),rr(32,116))
		if abs(p.x+.31*(p.y-64))>5.4:tuft(p,rr(.42,.91))
	for pt in [Vector2(-9,48),Vector2(12,45),Vector2(-14,41),Vector2(-6.8,54),Vector2(14,60),Vector2(13,87)]:
		boulder(pt,rr(1.15,2.14))
		for i in 8:boulder(pt+Vector2.from_angle(rr(0,TAU))*rr(1.5,3.7),rr(.08,.39))
	for i in 124:
		var p=Vector2(rr(-19,20),rr(36,56))
		if abs(p.x+.31*(p.y-64))>4.:tuft(p,rr(.52,1.24))
	for pt in [Vector2(-7,59),Vector2(13,63),Vector2(-12,68),Vector2(11,78),Vector2(-21,0),Vector2(9,15),Vector2(-4,5)]:
		for i in 29:tuft(pt+Vector2(rr(-3.6,3.6),rr(-1.,1.)),rr(.66,1.24))
	for b in bins.values():b.put(root,mat)
	bins.clear()
