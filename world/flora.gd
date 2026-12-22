extends RefCounted
# Low-poly trees and rocks, built into a Batch with flat faces so they read
# cleanly through the pixel filter. Snow, autumn colour and moss are not baked
# in: objects.gdshader adds them from the tag, the face normal and the season.
const L=preload("res://world/land.gd")

const LEAVES:=1.
const NEEDLES:=2.
const ROCK:=3.
const GRASS:=4.
# Street furniture and stone; and lawns, weeds and hedges that follow the seasons but
# stand still, unlike GRASS. A stone tagged LEAVES would turn orange in autumn.
const STREET:=5.
const LAWN:=6.

const ICO_V:=[Vector3(-1,1.618,0),Vector3(1,1.618,0),Vector3(-1,-1.618,0),Vector3(1,-1.618,0),
	Vector3(0,-1,1.618),Vector3(0,1,1.618),Vector3(0,-1,-1.618),Vector3(0,1,-1.618),
	Vector3(1.618,0,-1),Vector3(1.618,0,1),Vector3(-1.618,0,-1),Vector3(-1.618,0,1)]
const ICO_F:=[[0,11,5],[0,5,1],[0,1,7],[0,7,10],[0,10,11],[1,5,9],[5,11,4],[11,10,2],[10,7,6],[7,1,8],
	[3,9,4],[3,4,2],[3,2,6],[3,6,8],[3,8,9],[4,9,5],[2,4,11],[6,2,10],[8,6,7],[9,8,1]]

enum {PINE,BROAD,DEAD}
static func tree(b,rng:RandomNumberGenerator,p:Vector2,height:float,kind:int):
	match kind:
		PINE:pine(b,rng,p,height)
		BROAD:broadleaf(b,rng,p,height)
		DEAD:dead_tree(b,rng,p,height)

static func dead_tree(b,rng:RandomNumberGenerator,p:Vector2,height:float):
	var base=L.xyz(p,-.2)
	var bark=Color("4a4038")
	var top=base+Vector3(rng.randf_range(-.4,.4),height,rng.randf_range(-.4,.4))
	b.rod(base,top,.2,bark,5,.06,false)
	for i in 4:
		var from=base.lerp(top,rng.randf_range(.45,.85))
		var a=rng.randf_range(0,TAU)
		b.rod(from,from+Vector3(cos(a)*1.4,rng.randf_range(.3,1.1),sin(a)*1.4),.07,bark,4,.02,false)

static var spheres:={}

# Batch.tri lights a face by (b-a)x(c-a). Order the corners so it faces along dir.
static func face(b,a:Vector3,c:Vector3,d:Vector3,col:Color,dir:Vector3):
	if (c-a).cross(d-a).dot(dir)<0.:b.tri(a,d,c,col)
	else:b.tri(a,c,d,col)

# Unit sphere as shared vertices and faces; one subdivision gives 80 faces.
static func sphere(level:int)->Array:
	if spheres.has(level):return spheres[level]
	var verts:Array=[]
	for v in ICO_V:verts.append(v.normalized())
	var faces:Array=ICO_F.duplicate(true)
	for l in level:
		var mids={}
		var next=[]
		for f in faces:
			var m=[]
			for e in 3:
				var a=f[e]
				var b=f[(e+1)%3]
				var key=Vector2i(mini(a,b),maxi(a,b))
				if not mids.has(key):
					mids[key]=verts.size()
					verts.append((verts[a]+verts[b]).normalized())
				m.append(mids[key])
			next.append([f[0],m[0],m[2]])
			next.append([f[1],m[1],m[0]])
			next.append([f[2],m[2],m[1]])
			next.append([m[0],m[1],m[2]])
		faces=next
	spheres[level]=[verts,faces]
	return spheres[level]

# A lumpy rock: displaced sphere, flattened, sunk into the ground, darker low down.
static func rock(b,rng:RandomNumberGenerator,p:Vector2,r:float,col:Color,level:=1,squash:=.68):
	var s=sphere(level)
	var base=L.xyz(p)
	var stretch=Vector3(rng.randf_range(.85,1.25),squash*rng.randf_range(.8,1.15),rng.randf_range(.85,1.25))
	var turn=Basis(Vector3.UP,rng.randf_range(0.,TAU))
	var lean=Basis(Vector3(1,0,0).rotated(Vector3.UP,rng.randf_range(0,TAU)),rng.randf_range(-.18,.18))
	var pts=[]
	for v in s[0]:
		var bump=1.+rng.randf_range(-.24,.2)
		# Flat cuts on top and one side make it read as stone rather than a blob.
		var q=v*bump
		if q.y>.55:q.y=lerpf(q.y,.55,.8)
		if q.x>.7:q.x=lerpf(q.x,.7,.6)
		pts.append(base+lean*(turn*(q*stretch*r))+Vector3.UP*r*(squash*.42-.1))
	var old=b.tag
	b.tag=Vector2(ROCK,rng.randf())
	for f in s[1]:
		var a=pts[f[0]]
		var c=pts[f[1]]
		var d=pts[f[2]]
		var mid=(a+c+d)/3.
		var low=clampf((mid.y-base.y)/(r*1.2)+.35,0.,1.)
		var shade=lerpf(.62,1.08,low)*rng.randf_range(.86,1.12)
		face(b,a,c,d,col*shade,mid-base-Vector3.UP*r*.2)
	b.tag=old

# Conifer: a short trunk and drooping, star-edged tiers. Upper faces catch snow,
# undersides stay dark green.
static func pine(b,rng:RandomNumberGenerator,p:Vector2,height:float):
	var base=L.xyz(p,-.3)
	var lean=Vector3(rng.randf_range(-.05,.05),1.,rng.randf_range(-.05,.05)).normalized()
	var old=b.tag
	b.tag=Vector2(0.,rng.randf())
	b.rod(base,base+lean*height*.45,.17+height*.012,Color("4d3322"),5,.1,false)
	b.tag=Vector2(NEEDLES,rng.randf())
	var tiers=4 if height<5.5 else 5
	var green=Color("2d5444").lerp(Color("3b5e3a"),rng.randf())*rng.randf_range(.9,1.08)
	var spin=rng.randf_range(0.,TAU)
	for t in tiers:
		var k=float(t)/(tiers-1)
		var y0=height*lerpf(.2,.74,k)
		var y1=y0+height*lerpf(.34,.24,k)
		if t==tiers-1:y1=height
		var radius=height*lerpf(.3,.1,k)*rng.randf_range(.92,1.08)
		var n=7 if t<tiers-1 else 6
		var apex=base+lean*y1
		var ring=[]
		var inner=[]
		for i in n*2:
			var a=spin+t*.45+i*PI/n+rng.randf_range(-.08,.08)
			var tip=i%2==0
			var rr=radius*(1. if tip else .66)
			var droop=(-.2 if tip else -.04)*radius
			ring.append(base+lean*y0+Vector3(cos(a)*rr,droop,sin(a)*rr))
			inner.append(base+lean*(y0+radius*.22)+Vector3(cos(a),0,sin(a))*rr*.35)
		var tone=green*lerpf(.82,1.08,k)
		for i in n*2:
			var j=(i+1)%(n*2)
			var mid=(ring[i]+ring[j])*.5
			var axis=base+lean*y0
			face(b,apex,ring[j],ring[i],tone*(1.04 if i%2==0 else .94),mid-axis+Vector3.UP*radius*.3)
			face(b,ring[i],ring[j],inner[j],tone*.62,Vector3.DOWN)
			face(b,ring[i],inner[j],inner[i],tone*.62,Vector3.DOWN)
	b.tag=old

# Broadleaf: a forked trunk under a few faceted leaf clumps. The shader turns
# the clumps orange and red in autumn.
static func broadleaf(b,rng:RandomNumberGenerator,p:Vector2,height:float):
	var base=L.xyz(p,-.25)
	var old=b.tag
	b.tag=Vector2(0.,rng.randf())
	var top=base+Vector3(rng.randf_range(-.3,.3),height*.55,rng.randf_range(-.3,.3))
	var bark=Color("5a4331")
	b.rod(base,top,.2+height*.015,bark,5,.12,false)
	var crowns=[]
	for i in 4:
		var a=rng.randf_range(0.,TAU)
		var out=Vector3(cos(a),0,sin(a))*height*rng.randf_range(.12,.2)
		var end=top+out+Vector3.UP*height*rng.randf_range(.12,.25)
		if i<2:b.rod(top,end,.11,bark,4,.05,false)
		crowns.append(end)
	crowns.append(top+Vector3.UP*height*.3)
	b.tag=Vector2(LEAVES,rng.randf())
	var leaf=Color("4c6b34").lerp(Color("5f7a37"),rng.randf())
	var s=sphere(1)
	for c in crowns:
		var r=height*rng.randf_range(.19,.26)
		var pts=[]
		for v in s[0]:pts.append(c+v*Vector3(1.,.82,1.)*r*rng.randf_range(.88,1.12))
		for f in s[1]:
			var a=pts[f[0]]
			var d=pts[f[2]]
			var e=pts[f[1]]
			var out=(a+d+e)/3.-c
			face(b,a,d,e,leaf*lerpf(.72,1.1,out.normalized().y*.5+.5)*rng.randf_range(.93,1.06),out)
	b.tag=old
