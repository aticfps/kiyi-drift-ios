extends RefCounted
const Era=preload("res://world/era.gd")
# The grass that covers the land: one bunch of blades, drawn many hundred times per chunk.
# What stands where follows the land: meadows, steppe, the floor of open woods, and in the
# fields what was sown there and has been left to itself since (land.gd plot()).
# world/meadow.gdshader bends it in the wind and lays it flat under wheels and feet.
const L=preload("res://world/land.gd")
const CELL:=1.31
# Floats of one bunch: transform, colour, [chill, how much of a green plant it is, die, 0].
const STRIDE:=20
const TALLEST:=1.35

static var blades:ArrayMesh

# Twelve blades in a loose bunch, a metre high. UV2 is the foot of each blade.
static func bunch()->ArrayMesh:
	if blades!=null:return blades
	var rng=RandomNumberGenerator.new()
	rng.seed=77
	var verts=PackedVector3Array()
	var normals=PackedVector3Array()
	var colors=PackedColorArray()
	var feet=PackedVector2Array()
	for i in 12:
		var a=i*2.4+rng.randf_range(-.5,.5)
		var foot=Vector2.from_angle(a)*sqrt((i+.4)/12.)*.95
		var lean=Vector2.from_angle(a+rng.randf_range(-1.2,1.2))*rng.randf_range(.05,.36)
		var turn=rng.randf()*PI
		var side=Vector3(cos(turn),0,sin(turn))*rng.randf_range(.07,.115)
		var root=Vector3(foot.x,-.06,foot.y)
		var tone=rng.randf_range(.82,1.14)
		for v in [root-side,root+side,Vector3(foot.x+lean.x,rng.randf_range(.62,1.),foot.y+lean.y)]:
			verts.append(v)
			normals.append(Vector3.UP)
			colors.append(Color(tone,tone,tone))
			feet.append(foot)
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=verts
	a[Mesh.ARRAY_NORMAL]=normals
	a[Mesh.ARRAY_COLOR]=colors
	a[Mesh.ARRAY_TEX_UV2]=feet
	blades=ArrayMesh.new()
	blades.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return blades

const GREEN:=Color(.40,.51,.25)
const DEEP:=Color(.29,.41,.2)
const LIGHT:=Color(.53,.6,.31)
const STRAW:=Color(.74,.64,.37)
const GOLD:=Color(.79,.64,.32)
const OLIVE:=Color(.45,.47,.25)

# On a worker, after everything else in the chunk stands.
static func sow(chunk)->PackedFloat32Array:
	var out=PackedFloat32Array()
	var rng=RandomNumberGenerator.new()
	rng.seed=hash(Vector3i(chunk.key.x,chunk.key.y,L.SEED+5))
	var n=int(chunk.SIZE/CELL)
	var cell=chunk.SIZE/n
	var side=chunk.N+3
	var grid=chunk.grid
	var lane=chunk.ground.lane
	var up=chunk.ground.normals
	var town=L.nearest_node(chunk.origin+Vector2.ONE*32.)
	var city=not town.is_empty() and town.size==4 and town.p.distance_to(chunk.origin+Vector2.ONE*32.)<town.radius+30.
	# Houses, sheds and laid-out courts keep their floor.
	var taken={}
	for c in chunk.occupied:mark(taken,c,6.9)
	for a in chunk.forecourts:mark(taken,Vector2(a.x,a.y),a.z)
	# Every cell once, but far apart one after the other: drawing only the first part of them
	# thins the grass evenly. 997 shares no factor with the number of cells.
	var step=0
	for turn in n*n:
		step=(step+997)%(n*n)
		var i=step%n
		var j=step/n
		var p=chunk.origin+(Vector2(i,j)+Vector2(rng.randf(),rng.randf()))*cell
		var roll=rng.randf()
		var die=rng.randf()
		var gi=clampi(roundi((p.x-chunk.origin.x)/chunk.STEP),0,chunk.N)
		var gj=clampi(roundi((p.y-chunk.origin.y)/chunk.STEP),0,chunk.N)
		var s=grid[(gj+1)*side+gi+1]
		var road=absf(s[7])
		var water=minf(s[1],s[10])
		if water<1.1 or s[2]>430.:continue
		if road<(3.3 if s[8]<1.5 else 5.4):
			reclaim(chunk,out,rng,p,s,road,roll,die)
			continue
		var at=gj*(chunk.N+1)+gi
		if up[at].y<.8:continue
		if s[1]<26. and roll>smoothstep(lerpf(9.,.8,lane[at*4+3]),lerpf(27.,4.,lane[at*4+3]),s[1]):continue
		if city:
			if road<8. or roll>.3:continue
			if chunk.footprints.any(func(f):return within(f,p)):continue
		if not taken.is_empty() and taken.has(Vector2i(p.floor())):continue
		if not chunk.paved.is_empty() and chunk.paved.has(Vector2i((p/4.).floor())):continue
		if not chunk.yard.is_empty() and chunk.yard.has(Vector2i((p/4.).floor())):continue
		var share=0.
		var high=.5
		var tone=GREEN
		var green=1.
		var patch=L.n_pool.get_noise_2dv(p*.32+Vector2(-93.,402.))
		var lush=smoothstep(-.3,.3,patch)
		var farm=s[5]+.35*L.n_pool.get_noise_2dv(p*.9)
		if s[4]>.35:
			# Sour grass in tufts; where the wood stands wet hardly any.
			var wet=chunk.Wildwood.wet(p)
			share=.62*(1.-.55*wet[1])*(.35+.65*lush)
			high=.4+.5*lush*die
			tone=OLIVE.lerp(STRAW,die*.55)
		elif farm>.47:
			var plot=L.plot(p)
			if plot[1]<1.5:
				# Nobody has mown between the fields.
				share=.95
				high=.62+.35*die
				tone=GREEN.lerp(STRAW,.45*die)
			else:
				match int(plot[0]):
					0:
						share=.4+.55*lush
						high=.6+.22*lush
						tone=GOLD.lerp(STRAW,die)
						green=.12
						if die>.84:
							tone=GREEN
							green=1.
							high+=.15
					1:
						share=.62+.35*lush
						high=.24+.16*lush
						tone=DEEP.lerp(GREEN,.35+.5*die)
					2:
						share=.1+.3*lush
						high=.22+.4*die*lush
						tone=GREEN.lerp(OLIVE,die)
					3:
						share=.5+.48*lush
						high=.42+.5*lush*die+.12
						tone=GREEN.lerp(LIGHT if die<.6 else STRAW,die)
						green=.8
					_:
						share=.55
						high=.2+.08*die
						tone=STRAW
						green=.1
						if die>.72:
							tone=GREEN
							green=1.
							high=.3+.3*lush
				# In rows, as far as they can still be told.
				if plot[0]!=3. and plot[1]>2.4:
					var way=Vector2(plot[2],plot[3])
					var off=p.dot(Vector2(-way.y,way.x))
					p-=Vector2(-way.y,way.x)*(off-roundf(off/1.05)*1.05)*.82
					if p.x<chunk.origin.x or p.y<chunk.origin.y or p.x>=chunk.origin.x+chunk.SIZE or p.y>=chunk.origin.y+chunk.SIZE:continue
		elif s[2]>318.:
			share=.5*(1.-smoothstep(345.,425.,s[2]))
			high=.2+.12*die
			tone=OLIVE.lerp(LIGHT,die*.5)
		elif s[6]>.42+.2*patch:
			share=.34+.3*lush
			high=.34+.34*die
			tone=STRAW.lerp(OLIVE,die*.7)
			green=.35
		elif s[3]>.5:
			var thick=chunk.thicket(p)
			var glade=chunk.Wildwood.stand(p)[1]
			share=lerpf(lerpf(.66,.2,thick),.85,glade)
			high=lerpf(.26+.26*die,.4+.5*die,glade)
			tone=DEEP.lerp(GREEN,die*.55).lerp(LIGHT.lerp(OLIVE,die),glade*.7)
		else:
			share=.26+.72*lush
			high=lerpf(.27,.95,lush*(.45+.55*die))
			tone=GREEN.lerp(LIGHT if patch>0. else OLIVE,die*.85)
			# Stalks gone to seed stand over the rest.
			if die>.8 and lush>.4:
				tone=LIGHT.lerp(STRAW,.55)
				high*=1.15
				green=.7
		# Where wheels once kept it down it is short, right beside that it grows best.
		if road<9.:
			var kerb=smoothstep(3.3 if s[8]<1.5 else 5.4,7.,road)
			share=lerpf(.3,maxf(share,.75),kerb)
			high*=lerpf(.5,1.1,kerb)
		if roll*1.02>share:continue
		var foot=chunk.floor_at(p)
		var a=die*41.
		var wide=rng.randf_range(.8,1.2)
		var c=cos(a)*wide
		var z=sin(a)*wide
		high=minf(high*rng.randf_range(.82,1.18),TALLEST)
		tone=tone*rng.randf_range(.88,1.1)
		if Era.whole>0.:
			var near=L.nearest_node(p)
			if not near.is_empty() and p.distance_to(near.p)<near.radius+10.:
				# Mown lawns, and none on the pavement.
				if road<8.6 or s[8]>2.5 and road<10.:continue
				high=minf(high,.2)
		out.append_array(PackedFloat32Array([c,0.,z,p.x,0.,high,0.,foot.y,-z,0.,c,p.y,tone.r,tone.g,tone.b,1.,s[2],green,die,0.]))
	return out

# Nobody drives here any more: grass comes through the cracks, along the kerb and between
# the ruts, more in some stretches than in others (the shader paints the same).
static func reclaim(chunk,out:PackedFloat32Array,rng:RandomNumberGenerator,p:Vector2,s:PackedFloat32Array,road:float,roll:float,die:float):
	var lost=L.forsaken(p)
	var share=0.
	var high=.3
	if s[8]>2.5:
		share=.012+.1*lost
		if road>3.7 and road<4.75:share=.1+.5*lost
		high=.16+.3*die*(.4+.6*lost)
	else:
		var strip=road<.5 or road>(2.1 if s[8]<1.5 else 3.7)
		share=(.12+.6*lost) if strip else .015+.05*lost
		high=.13+.3*lost*die
	if roll>share or L.on_bridge(p) or chunk.on_forecourt(p) and s[8]>2.5:return
	var foot=chunk.floor_at(p)
	var a=die*41.
	var wide=rng.randf_range(.5,.85)
	var tone=GREEN.lerp(OLIVE if die<.6 else STRAW,die)*rng.randf_range(.86,1.06)
	if Era.whole>0.:return
	out.append_array(PackedFloat32Array([cos(a)*wide,0.,sin(a)*wide,p.x,0.,high,0.,foot.y,-sin(a)*wide,0.,cos(a)*wide,p.y,tone.r,tone.g,tone.b,1.,s[2],.7,die,0.]))

static func mark(taken:Dictionary,c:Vector2,r:float):
	for x in range(floori(c.x-r),floori(c.x+r)+1):
		for y in range(floori(c.y-r),floori(c.y+r)+1):
			if Vector2(x+.5,y+.5).distance_to(c)<r:taken[Vector2i(x,y)]=true

# Whether a point lies on a footprint [centre, yaw, half width, half depth].
static func within(f:Array,p:Vector2)->bool:
	var q=(p-f[0]).rotated(-f[1]).abs()
	return q.x<f[2]+.4 and q.y<f[3]+.4

# The grass of a chunk in four squares, each [buffer, box], so that those out of the picture
# are not drawn. In each the order stays, so its first part is still spread evenly.
static func split(buffer:PackedFloat32Array,origin:Vector2,size:float)->Array:
	var out=[]
	var half=size*.5
	var parts=[PackedFloat32Array(),PackedFloat32Array(),PackedFloat32Array(),PackedFloat32Array()]
	for i in range(0,buffer.size(),STRIDE):
		parts[int(buffer[i+3]>=origin.x+half)+2*int(buffer[i+11]>=origin.y+half)].append_array(buffer.slice(i,i+STRIDE))
	for k in 4:
		if not parts[k].is_empty():out.append([parts[k],box(parts[k],origin+Vector2(k%2,k/2)*half,half)])
	return out

# The node for one of them.
static func stand(square:Array,material:Material)->MultiMeshInstance3D:
	var buffer:PackedFloat32Array=square[0]
	var m=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.use_colors=true
	m.use_custom_data=true
	m.mesh=bunch()
	m.custom_aabb=square[1]
	m.instance_count=buffer.size()/STRIDE
	m.buffer=buffer
	var node=MultiMeshInstance3D.new()
	node.multimesh=m
	node.material_override=material
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

static func box(buffer:PackedFloat32Array,origin:Vector2,size:float)->AABB:
	var low=INF
	var high=-INF
	for i in range(7,buffer.size(),STRIDE):
		low=minf(low,buffer[i])
		high=maxf(high,buffer[i])
	return AABB(Vector3(origin.x-1.,low-1.,origin.y-1.),Vector3(size+2.,high-low+3.,size+2.))
