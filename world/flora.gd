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

# What a tree is good for: `kind`. What it looks like: `sort`, one of the names below.
enum {PINE,BROAD,DEAD}
enum {USUAL,RED_PINE,POPLAR,BIRCH,WILLOW,BEECH}
static func tree(b,rng:RandomNumberGenerator,p:Vector2,height:float,kind:int,sort:=USUAL):
	match sort:
		RED_PINE:red_pine(b,rng,p,height)
		POPLAR:poplar(b,rng,p,height)
		BIRCH:birch(b,rng,p,height)
		WILLOW:willow(b,rng,p,height)
		BEECH:beech(b,rng,p,height)
		_:
			match kind:
				PINE:pine(b,rng,p,height)
				BROAD:broadleaf(b,rng,p,height)
				DEAD:dead_tree(b,rng,p,height)

# A faceted clump of leaves, lighter on top.
static func clump(b,rng:RandomNumberGenerator,c:Vector3,r:float,tall:float,leaf:Color,level:=1):
	var s=sphere(level)
	var pts=[]
	for v in s[0]:pts.append(c+v*Vector3(1.,tall,1.)*r*rng.randf_range(.86,1.14))
	for f in s[1]:
		var a=pts[f[0]]
		var d=pts[f[2]]
		var e=pts[f[1]]
		var out=(a+d+e)/3.-c
		face(b,a,d,e,leaf*lerpf(.7,1.12,out.normalized().y*.5+.5)*rng.randf_range(.92,1.07),out)

# Red pine of the warm coasts and dry hills: a bare, bent, reddish trunk and flat crowns.
static func red_pine(b,rng:RandomNumberGenerator,p:Vector2,height:float):
	var base=L.xyz(p,-.3)
	var old=b.tag
	b.tag=Vector2(0.,rng.randf())
	var bark=Color("7d4c30").lerp(Color("96603c"),rng.randf())
	var a=rng.randf_range(0.,TAU)
	var knee=base+Vector3(cos(a)*height*.05,height*.45,sin(a)*height*.05)
	var top=knee+Vector3(cos(a+2.)*height*.06,height*.42,sin(a+2.)*height*.06)
	var thick=.16+height*.014
	b.rod(base,knee,thick,bark*.8,5,thick*.75,false)
	b.rod(knee,top,thick*.75,bark,5,thick*.35,false)
	var ends=[top+Vector3.UP*height*.04]
	for i in 4:
		var from=knee.lerp(top,.15+i*.2)
		var out=Vector2.from_angle(a+i*2.3+rng.randf_range(-.4,.4))*height*lerpf(.27,.15,i/3.)*rng.randf_range(.8,1.15)
		var end=from+Vector3(out.x,height*.07,out.y)
		b.rod(from,end,thick*.32,bark*.9,3,thick*.15,false)
		ends.append(end)
	b.tag=Vector2(NEEDLES,rng.randf())
	var green=Color("4a6a3c").lerp(Color("5d7842"),rng.randf())
	# Every branch carries a big flat tuft and a smaller one beside it.
	for i in ends.size():
		var r=height*(.17 if i==0 else rng.randf_range(.13,.17))
		clump(b,rng,ends[i]+Vector3.UP*r*.2,r,.5,green*rng.randf_range(.92,1.08),0)
		var turn=rng.randf_range(0.,TAU)
		clump(b,rng,ends[i]+Vector3(cos(turn)*r*.95,r*rng.randf_range(-.15,.55),sin(turn)*r*.95),r*.72,.55,green*rng.randf_range(.88,1.04),0)
	b.tag=old

# Poplar: a tall narrow column.
static func poplar(b,rng:RandomNumberGenerator,p:Vector2,height:float):
	var base=L.xyz(p,-.25)
	var old=b.tag
	b.tag=Vector2(0.,rng.randf())
	b.rod(base,base+Vector3(0,height*.8,0),.15+height*.01,Color("8d8672"),5,.06,false)
	b.tag=Vector2(LEAVES,rng.randf())
	var leaf=Color("5d7c3a").lerp(Color("6f8a42"),rng.randf())
	for i in 3:
		var y=height*[.34,.58,.8][i]
		var r=height*[.105,.115,.08][i]*rng.randf_range(.92,1.08)
		clump(b,rng,base+Vector3(rng.randf_range(-.08,.08),y,rng.randf_range(-.08,.08)),r,1.75,leaf)
	b.tag=old

# Birch of the cold edge: thin white stems with dark marks and a light, loose crown.
static func birch(b,rng:RandomNumberGenerator,p:Vector2,height:float):
	var base=L.xyz(p,-.25)
	var old=b.tag
	var stems=2 if rng.randf()<.35 else 1
	var ends=[]
	b.tag=Vector2(0.,rng.randf())
	for k in stems:
		var a=rng.randf_range(0.,TAU)
		var top=base+Vector3(cos(a)*height*.09,height*.9,sin(a)*height*.09)
		b.rod(base,top,.09+height*.007,Color("d9d3c4"),5,.035,false)
		for i in 4:
			var y=rng.randf_range(.08,.55)
			var at=base.lerp(top,y)
			b.rod(at,at+Vector3(0,.09,0),.1+height*.0072,Color("3f3a35"),5,-1.,false)
		for i in 6 if stems==1 else 4:
			var from=base.lerp(top,.44+i*(.09 if stems==1 else .13))
			var turn=a+i*2.4+rng.randf_range(-.5,.5)
			ends.append(from+Vector3(cos(turn),.25,sin(turn))*height*rng.randf_range(.07,.13)*(1.15-i*.12))
		ends.append(top)
	b.tag=Vector2(LEAVES,rng.randf_range(.72,1.))
	var leaf=Color("7d9a48").lerp(Color("8fa652"),rng.randf())
	for c in ends:clump(b,rng,c,height*rng.randf_range(.075,.105),1.25,leaf*rng.randf_range(.9,1.08),0)
	b.tag=old

# Willow of the wet ground: short, wide, with leaves hanging down like a curtain.
static func willow(b,rng:RandomNumberGenerator,p:Vector2,height:float):
	var base=L.xyz(p,-.25)
	var old=b.tag
	b.tag=Vector2(0.,rng.randf())
	var bark=Color("5b4a38")
	var fork=base+Vector3(rng.randf_range(-.3,.3),height*.42,rng.randf_range(-.3,.3))
	b.rod(base,fork,.2+height*.022,bark,5,.17,false)
	var crowns=[]
	var spin=rng.randf_range(0.,TAU)
	for i in 3:
		var a=spin+i*TAU/3.
		var end=fork+Vector3(cos(a)*height*.24,height*.24,sin(a)*height*.24)
		b.rod(fork,end,.12,bark,4,.05,false)
		crowns.append(end)
	b.tag=Vector2(LEAVES,rng.randf_range(0.,.4))
	var leaf=Color("6d8342").lerp(Color("7f9250"),rng.randf())
	for c in crowns:clump(b,rng,c+Vector3.UP*height*.06,height*.25,.62,leaf)
	for i in 15:
		var a=spin+i*TAU/15.+rng.randf_range(-.1,.1)
		var out=Vector3(cos(a),0,sin(a))
		var side=Vector3(-out.z,0,out.x)*height*.07
		var from=fork+out*height*rng.randf_range(.33,.44)+Vector3.UP*height*.27
		var to=from+out*height*.05-Vector3.UP*height*rng.randf_range(.26,.44)
		var tone=leaf*rng.randf_range(.72,.98)
		face(b,from-side,from+side,to,tone,out)
	b.tag=old

# Beech of the deep, damp woods: a tall grey trunk that only branches high up.
static func beech(b,rng:RandomNumberGenerator,p:Vector2,height:float):
	var base=L.xyz(p,-.3)
	var old=b.tag
	b.tag=Vector2(0.,rng.randf())
	var bark=Color("756f66").lerp(Color("86796a"),rng.randf())
	var top=base+Vector3(rng.randf_range(-.3,.3),height*.62,rng.randf_range(-.3,.3))
	var thick=.19+height*.015
	b.rod(base,base+Vector3(0,.5,0),thick*1.5,bark*.8,6,thick,false)
	b.rod(base,top,thick,bark,6,thick*.55,false)
	b.tag=Vector2(LEAVES,rng.randf_range(.1,.7))
	var leaf=Color("40602f").lerp(Color("527236"),rng.randf())
	var spin=rng.randf_range(0.,TAU)
	for i in 3:
		var a=spin+i*TAU/3.
		clump(b,rng,top+Vector3(cos(a)*height*.13,-height*rng.randf_range(.0,.07),sin(a)*height*.13),height*rng.randf_range(.17,.21),.85,leaf*.94)
	clump(b,rng,top+Vector3.UP*height*.18,height*.19,1.05,leaf)
	b.tag=old

# A bush, about `size` metres high. sort: 0 hazel and hornbeam, 1 maquis of the coast,
# 2 juniper of the heights, 3 thorn of the steppe.
static func bush(b,rng:RandomNumberGenerator,p:Vector2,size:float,sort:int):
	var base=L.xyz(p,-.12)
	var old=b.tag
	b.tag=Vector2([LEAVES,NEEDLES,NEEDLES,LAWN][sort],rng.randf())
	var col=[Color("5a7636"),Color("4f6338"),Color("3f5a48"),Color("8b8a58")][sort].lerp([Color("6f8a3e"),Color("66743f"),Color("4d6a50"),Color("a09a68")][sort],rng.randf())
	var n=rng.randi_range(2,3)
	var a=rng.randf_range(0.,TAU)
	for i in n:
		var r=size*rng.randf_range(.5,.68)
		var off=Vector3(cos(a+i*TAU/n),0,sin(a+i*TAU/n))*size*(.5 if n>1 else 0.)
		clump(b,rng,base+off+Vector3.UP*r*(.72 if sort!=3 else .45),r,[1.05,.8,.72,.62][sort],col*rng.randf_range(.9,1.08),0)
	b.tag=old

# A trunk that fell long ago, mossy, along the slope: [far end, half thickness].
static func fallen(b,rng:RandomNumberGenerator,p:Vector2,dir:Vector2,length:float,r:float):
	var old=b.tag
	var bark=Color("57462f").lerp(Color("6b5a43"),rng.randf())
	var a=L.xyz(p,r*.62)
	var c=L.xyz(p+dir*length,r*.45)
	b.tag=Vector2(0.,rng.randf())
	b.rod(a,c,r,bark,7,r*.7)
	# Broken end and stubs of branches.
	b.rod(a-(c-a).normalized()*.01,a-(c-a).normalized()*.05,r*.72,Color("a58a5e"),6)
	var side=Vector3(-dir.y,0,dir.x)
	for i in 3:
		var from=a.lerp(c,.3+.22*i)
		b.rod(from,from+(side*(1. if i%2==0 else -1.)*rng.randf_range(.3,.8)+Vector3.UP*rng.randf_range(.25,.7)),r*.3,bark*.9,4,r*.12,false)
	# Moss on its back.
	b.tag=Vector2(LAWN,rng.randf())
	for i in 3:
		var from=a.lerp(c,.12+i*.28)
		var to=a.lerp(c,.12+i*.28+rng.randf_range(.12,.24))
		var up=Vector3.UP*r*1.02
		var w=side*r*.62
		var drop=Vector3.UP*r*.28
		var moss=Color("6d8a3c").lerp(Color("56743a"),rng.randf())
		face(b,from+up,to+up,to+up+w-drop,moss,Vector3.UP+side)
		face(b,from+up,to+up+w-drop,from+up+w-drop,moss,Vector3.UP+side)
		face(b,from+up,to+up,to+up-w-drop,moss*.94,Vector3.UP-side)
		face(b,from+up,to+up-w-drop,from+up-w-drop,moss*.94,Vector3.UP-side)
	b.tag=old

static func dead_tree(b,rng:RandomNumberGenerator,p:Vector2,height:float):
	var base=L.xyz(p,-.2)
	var bark=Color("4a4038")
	var top=base+Vector3(rng.randf_range(-.4,.4),height,rng.randf_range(-.4,.4))
	b.rod(base,top,.2,bark,5,.06,false)
	for i in 5:
		var from=base.lerp(top,rng.randf_range(.4,.9))
		var a=rng.randf_range(0,TAU)
		var long=height*rng.randf_range(.16,.3)
		var end=from+Vector3(cos(a)*long,rng.randf_range(.2,.9),sin(a)*long)
		b.rod(from,end,.075,bark,4,.03,false)
		b.rod(from.lerp(end,.6),end+Vector3(sin(a),.6,-cos(a))*long*.35,.035,bark*1.1,3,.015,false)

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
