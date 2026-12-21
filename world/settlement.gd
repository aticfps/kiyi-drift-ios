extends RefCounted
const L=preload("res://world/land.gd")
const Batch=preload("res://world/batch.gd")
const Flora=preload("res://world/flora.gd")
var root
var mat
var entries={}
var structures=[]
var wires=[]
var fragments=[]
var moving=[]
var rng=RandomNumberGenerator.new()

func init(parent,material):
	root=parent
	mat=material
	intact.shader=preload("res://world/house.gdshader")
	rng.seed=7162
	for i in 44:
		var b=Batch.new()
		b.box(Vector3.ZERO,Vector3(.13,.09,.23+.089*(i%6)),[Color("784024"),Color("ceab76"),Color("553522")][i%3])
		var piece=b.put(root,mat,false)
		piece.hide()
		fragments.append([piece,Vector3.ZERO,0.])

func register(b,p,kind):
	var base=L.xyz(p)
	# Store geometry in its own frame so poles pivot about their roots.
	for i in b.verts.size():b.verts[i]-=base
	var node=MeshInstance3D.new()
	node.mesh=house_mesh(b) if kind=="house" else b.mesh()
	node.material_override=intact if kind=="house" else mat
	root.add_child(node)
	node.position=base
	var item={"node":node,"base":base,"kind":kind,"mesh":node.mesh,"marks":[],"wires":[],"health":1.,"axis":Vector3.RIGHT,"speed":0.,"angle":0.,"target":0.,"solid":Vector3.ZERO,"paint":null,"strength":1.,"broken":null,"solids":[]}
	structures.append(item)
	return item

# Houses carry each triangle's centre so house.gdshader can dent them in place.
func house_mesh(b)->ArrayMesh:
	var centres=PackedFloat32Array()
	centres.resize(b.verts.size()*4)
	for i in range(0,b.verts.size(),3):
		var c=(b.verts[i]+b.verts[i+1]+b.verts[i+2])/3.
		for k in 3:
			var at=(i+k)*4
			centres[at]=c.x
			centres[at+1]=c.y
			centres[at+2]=c.z
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=b.verts
	arrays[Mesh.ARRAY_NORMAL]=b.normals
	arrays[Mesh.ARRAY_COLOR]=b.colors
	arrays[Mesh.ARRAY_CUSTOM0]=centres
	var m=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	m.custom_aabb=m.get_aabb().grow(.8)
	return m

# Undamaged houses share one material with the dent shader, so the shader is
# compiled at load rather than on the first crash. Damaged houses get their own.
var intact=ShaderMaterial.new()
# Lit materials of houses that are currently damaged. game.gd feeds them daylight.
var damaged=[]

func dent(obj):
	if obj.paint==null:
		obj.paint=intact.duplicate()
	if obj.node.material_override!=obj.paint:
		obj.node.material_override=obj.paint
		damaged.append(obj.paint)
	var at=PackedVector4Array()
	var dir=PackedVector4Array()
	at.resize(10)
	dir.resize(10)
	for i in obj.marks.size():
		var m=obj.marks[i]
		at[i]=Vector4(m[0].x,m[0].y,m[0].z,m[2])
		dir[i]=Vector4(m[1].x,m[1].y,m[1].z,0.)
	obj.paint.set_shader_parameter("mark_at",at)
	obj.paint.set_shader_parameter("mark_dir",dir)
	obj.paint.set_shader_parameter("marks",obj.marks.size())

func register_house(b,p,scene):
	var obj=register(b,p,"house")
	for x in range(-2,3):
		for z in [-1,1]:
			scene.solid(p+Vector2(x,z),1.)
			entries[scene.obstacles.back()]=obj

func power_line(scene):
	var last
	for i in range(-10,11):
		var pt=Vector2(18*i,46+i*2.7)
		var at=L.xyz(pt)
		var b=Batch.new()
		b.rod(at-Vector3.UP*.4,at+Vector3.UP*6.2,.145,Color("926041"),8,.105)
		b.box(at+Vector3.UP*5.85,Vector3(.13,.16,2.9),Color("5c4436"))
		for z in [-1.2,0.,1.2]:
			b.box(at+Vector3(0,6.03,z),Vector3(.14,.29,.14),Color("382e29"))
		var item=register(b,pt,"pole")
		scene.solid(pt,.18)
		item.solid=scene.obstacles.back()
		entries[item.solid]=item
		if last!=null:
			var cable=Batch.new()
			for z in [-1.2,0.,1.2]:
				var a=last.base+Vector3(0,6.03,z)
				var previous=a
				for j in range(1,9):
					var q=a.lerp(at+Vector3(0,6.03,z),j/8.)-Vector3.UP*(.83*sin(j*PI/8))
					cable.rod(previous,q,.023,Color("392e26"),3,-1,false)
					previous=q
			var wire=cable.put(root,mat)
			last.wires.append(wire)
			item.wires.append(wire)
			wires.append(wire)
		last=item

func cabin(scene,p,snow):
	var b=Batch.new()
	var at=L.xyz(p)
	var wall=[Color("9e5040"),Color("bd9060"),Color("558582"),Color("d7c4a2")][rng.randi_range(0,3)]
	var trim=Color("fae7c6")
	var dark=Color("342c2a")
	b.box(at+Vector3.UP*.03,Vector3(5.12,.65,4.12),Color("75706a"))
	for i in 11:
		var h=.4+i*.28
		for side in [-1,1]:
			b.box(at+Vector3(0,h,side*1.88),Vector3(5.,.273,.19),wall*(.9+.1*(i%2)))
			b.box(at+Vector3(side*2.43,h,0),Vector3(.19,.273,3.65),wall*.84)
	for side in [-1,1]:
		for x in [-1.56,1.56]:
			b.box(at+Vector3(x,1.91,side*2.),Vector3(1.18,1.23,.09),trim)
			b.box(at+Vector3(x,1.91,side*2.06),Vector3(.99,1.04,.05),Color("263b42"))
			b.box(at+Vector3(x,1.91,side*2.1),Vector3(.055,1.,.05),trim)
		b.box(at+Vector3(0,1.31,side*2.),Vector3(.98,2.34,.13),dark)
		b.box(at+Vector3(side*2.52,1.65,0),Vector3(.12,1.26,1.32),trim)
		b.box(at+Vector3(side*2.60,1.65,0),Vector3(.1,1.11,1.12),Color("2e4146"))
		b.tri(at+Vector3(side*2.49,3.,-2.),at+Vector3(side*2.49,4.52,0),at+Vector3(side*2.49,3.,2.),wall)
		for j in 18:
			var rot=Basis(Vector3.RIGHT,side*.56)
			b.box(at+Vector3(j*.325-2.76,3.72,side*1.22),Vector3(.33,.22,2.95),Color("e5f4fd") if snow else Color("664338")*(.92+.1*(j%2)),rot)
	b.box(at+Vector3(1.61,4.16,-.66),Vector3(.59,2.,.64),dark)
	register_house(b,p,scene)

func inland(scene):
	for z in [141,161,184,217,309,397,425]:
		for side in [-1,1]:
			if z==217 and side<0:continue
			var p=Vector2(L.road(z)+side*rng.randf_range(10.,14.),z)
			cabin(scene,p,z>285)
	for i in 676:
		var z=rng.randf_range(126.,484.)
		var x=rng.randf_range(-191.,191.)
		if i>=490:
			x=L.road(z)+(-1 if i%2 else 1)*rng.randf_range(8.3,21.)
			var crowded=false
			for site in [141.,161.,184.,217.,309.,397.,425.]:
				if absf(site-z)<7.:crowded=true
			if crowded:continue
		elif absf(x-L.road(z))<20.:continue
		var pt=Vector2(x,z)
		var b=scene.batch(pt)
		var height=rng.randf_range(3.4,8.4)
		if pt.distance_to(Vector2(16.,355.))<24. or L.track_gap(pt)<5.5:continue
		# Broadleaf trees thin out with altitude; the pass is all conifer.
		var leafy=1.-smoothstep(190.,285.,z)
		if rng.randf()<leafy*.5:Flora.broadleaf(b,rng,pt,height*.85)
		else:Flora.pine(b,rng,pt,height)
		scene.solid(pt,.23)
	for i in 630:
		var z=rng.randf_range(122.,475.)
		var p=Vector2(L.road(z)+(-1 if i%2 else 1)*rng.randf_range(5.65,22.),z)
		var base=L.xyz(p,-.12)
		var radius=rng.randf_range(.19,.82)
		if p.distance_to(Vector2(16.,355.))<22. or L.track_gap(p)<3.8:continue
		var stone=z>280. or i%3==0
		var b=scene.batch(p,stone)
		if stone:
			var grey=Color("7d7f78").lerp(Color("8a8170"),rng.randf())*rng.randf_range(.85,1.12)
			Flora.rock(b,rng,p,radius,grey,1 if radius>.5 else 0,rng.randf_range(.5,.8))
			if radius>.45:
				for k in 2:Flora.rock(b,rng,p+Vector2.from_angle(rng.randf_range(0,TAU))*radius*1.3,radius*rng.randf_range(.25,.4),grey,0)
		else:
			b.tag=Vector2(Flora.GRASS,0.)
			for j in 6:
				var v=Vector3(cos(float(j)),0,sin(float(j)))
				b.tri(base+v*.15,base+v*.32,base+Vector3.UP*radius+v*.53,Color("a2ac64"))
			b.tag=Vector2.ZERO
	for z in range(126,462,13):
		for side in [-1,1]:
			var p=Vector2(L.road(z)+side*5.55,z)
			if L.track_gap(p)<3.8:continue
			var b=scene.batch(p)
			var a=L.xyz(p)
			b.box(a+Vector3.UP*.4,Vector3(.145,.91,.145),Color("f3e7cf"))
			b.box(a+Vector3.UP*.66,Vector3(.15,.23,.15),Color("b63520"))
	for z in [159.,305.,424.]:
		var p=Vector2(L.road(z)+6.4,z)
		var base=L.xyz(p)
		var b=scene.batch(p)
		for j in 4:
			var angle=j*PI*.5
			var leg=Vector3(cos(angle),0,sin(angle))
			var other=leg.rotated(Vector3.UP,PI*.5)
			b.rod(base+leg,base+Vector3.UP*9.,.079,Color("6d4540"),5)
			for k in 8:
				b.rod(base+leg*(1.-k/9.)+Vector3.UP*k,base+other*(1.-(k+1)/9.)+Vector3.UP*(k+1),.044,Color("ab6254"),4)
		b.box(base+Vector3.UP*9.,Vector3(.43,.55,.43),Color("ff4213"))
		scene.solid(p,.82)

func strike(sim,scene):
	if not entries.has(sim.struck) or sim.hit<3.5:return
	var obj=entries[sim.struck]
	var normal=sim.inward.rotated(sim.yaw)
	var dir=Vector3(-normal.x,0,-normal.y)
	var pt=L.xyz(sim.p+sim.point.rotated(sim.yaw),.89)
	if obj.kind=="pile":
		if obj.health<=0.:return
		obj.health-=sim.energy*2.6
		if obj.health<=0.:
			obj.node.hide()
			obj.broken.show()
			for s in obj.solids:scene.obstacles.erase(s)
	elif obj.kind=="pole":
		if obj.health<=0.:return
		obj.health-=sim.energy*1.85
		obj.axis=Vector3.UP.cross(dir).normalized()
		obj.speed=sim.hit*.136
		obj.target=(1.-obj.health/obj.strength)*.29
		if obj.health<=0.:
			var end=obj.base+dir*6.
			obj.target=acos(clampf((L.y(Vector2(end.x,end.z))+.18-obj.base.y)/6.,-.35,.35))
			scene.obstacles.erase(obj.solid)
		if not moving.has(obj):moving.append(obj)
		for wire in obj.wires:wire.hide()
	else:
		if obj.marks.size()>=10:return
		obj.marks.append([pt-obj.base,dir,sim.energy])
		dent(obj)
	for i in mini(44,4+int(sim.energy*40)):
		var f=fragments[i]
		f[0].position=pt
		f[0].show()
		f[0].reset_physics_interpolation()
		f[1]=Vector3(rng.randf_range(-3,3),rng.randf_range(1.,5.),rng.randf_range(-3,3))-dir*2.
		f[2]=rng.randf_range(2.,5.)

func tick(dt):
	for i in range(moving.size()-1,-1,-1):
		var obj=moving[i]
		obj.speed+=dt*2.3*sin(obj.angle)
		obj.angle+=obj.speed*dt
		if obj.angle>=obj.target:
			obj.angle=obj.target
			obj.speed*=-.14
			if absf(obj.speed)<.17 or obj.health>0.:moving.remove_at(i)
		obj.node.basis=Basis(obj.axis,obj.angle)
	for f in fragments:
		if f[2]<=0.:continue
		f[2]-=dt
		var node=f[0]
		f[1].y-=dt*11.
		node.position+=dt*f[1]
		var h=L.y(Vector2(node.position.x,node.position.z))+.09
		if node.position.y<h:
			node.position.y=h
			f[1]*=Vector3(.62,-.29,.62)
		else:node.rotate_x(6.*dt)
		if f[2]<=0.:node.hide()

func restore(scene):
	for obj in structures:
		if obj.kind=="pole" and obj.health<=0.:scene.obstacles.append(obj.solid)
		if obj.kind=="pile" and obj.health<=0.:
			scene.obstacles.append_array(obj.solids)
			obj.node.show()
			obj.broken.hide()
		obj.health=obj.strength
		obj.angle=0.
		obj.node.basis=Basis.IDENTITY
		if obj.kind=="house":obj.node.material_override=intact
		obj.marks.clear()
	for wire in wires:wire.show()
	damaged.clear()
	moving.clear()
	for f in fragments:
		f[2]=0.
		f[0].hide()

# A stack of logs that collapses into loose logs on a hard hit.
func pile(scene,p:Vector2,yaw:float,rows:=3):
	var along=Vector3(cos(yaw),0,sin(yaw))
	var across=Vector3(-along.z,0,along.x)
	var base=L.xyz(p)
	var length=rng.randf_range(2.6,3.4)
	var b=Batch.new()
	var r=.19
	for row in rows:
		var count=rows+1-row
		for i in count:
			var at=base+across*((i-(count-1)*.5)*r*2.05)+Vector3.UP*(r+row*r*1.75)
			var shift=along*rng.randf_range(-.15,.15)
			b.rod(at-along*length*.5+shift,at+along*length*.5+shift,r*rng.randf_range(.88,1.08),Color("6b4a30")*rng.randf_range(.85,1.1),7)
			b.rod(at+along*(length*.5+.01)+shift,at+along*(length*.5+.03)+shift,r*.8,Color("d8b07a"),7)
	b.box(base+across*(rows*r*1.1+.1)+Vector3.UP*.6,Vector3(.12,1.3,.12),Color("4d3322"))
	b.box(base-across*(rows*r*1.1+.1)+Vector3.UP*.6,Vector3(.12,1.3,.12),Color("4d3322"))
	var item=register(b,p,"pile")
	var loose=Batch.new()
	for i in int(rows*(rows+3)*.5):
		var a=yaw+rng.randf_range(-.9,.9)
		var dir=Vector3(cos(a),0,sin(a))
		var at=Vector2(p.x,p.y)+Vector2(rng.randf_range(-2.2,2.2),rng.randf_range(-2.2,2.2))
		var y=L.xyz(at,r*.9)
		loose.rod(y-dir*length*.5-base,y+dir*length*.5-base,r,Color("6b4a30")*rng.randf_range(.8,1.05),7)
	var node=MeshInstance3D.new()
	node.mesh=loose.mesh()
	node.material_override=mat
	node.position=base
	node.hide()
	root.add_child(node)
	item.broken=node
	for k in [-.6,.6]:
		var at=p+Vector2(along.x,along.z)*length*.5*k
		scene.solid(at,.62+rows*.08)
		item.solids.append(scene.obstacles.back())
		entries[scene.obstacles.back()]=item
	return item

# Anything that topples as a whole about its root: saplings, signs, the fire tower.
func topple(scene,b,p:Vector2,radius:float,strength:=1.):
	var item=register(b,p,"pole")
	scene.solid(p,radius)
	item.solid=scene.obstacles.back()
	item.strength=strength
	item.health=strength
	entries[item.solid]=item
	return item
