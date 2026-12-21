extends RefCounted
# Karaçam forest and the Boztepe mountains, west of the main road. A dirt track
# (world/land.gd trail) leaves Çam Vadisi and climbs to a logging camp.
# Saplings, trail posts and the fire tower topple; log piles collapse.
const L=preload("res://world/land.gd")
const Batch=preload("res://world/batch.gd")
const Flora=preload("res://world/flora.gd")
var rng=RandomNumberGenerator.new()
var saplings=[]
var piles=[]
var posts=[]
var tower
var cabin_at=Vector2.ZERO

func rr(a:float,b:float)->float:
	return rng.randf_range(a,b)

# Point on the track and the unit vector to its north side.
func along(x:float)->Array:
	var p=Vector2(x,L.trail(x))
	var tangent=Vector2(1.,.462*cos(x*.021)-.38).normalized()
	return [p,Vector2(-tangent.y,tangent.x)]

func build(scene):
	rng.seed=2291
	trees(scene)
	undergrowth(scene)
	fallen(scene)
	rocks(scene)
	track_side(scene)
	camp(scene)
	lookout(scene)

func forest_ground(p:Vector2)->bool:
	if L.outside(p,3.):return false
	if p.x>L.road(p.y)-24.:return false
	return p.y>188. or p.x< -179.

func trees(scene):
	var placed=0
	for i in 3000:
		if placed>=900:break
		var p=Vector2(rr(L.WEST+3.,-22.),rr(L.SOUTH_WEST+2.,458.))
		if not forest_ground(p) or L.track_gap(p)<5.5:continue
		var high=L.alpine(p.x,L.y(p))
		# Bare rock above the tree line; the forest thins on the way up.
		if high>100. or rng.randf()<high/120.:continue
		if L.slope(p).length()>1.15:continue
		if L.track_gap(p)>55. and rng.randf()<.4:continue
		var height=rr(4.,9.6)*(1.-high/240.)
		var leafy=(1.-smoothstep(-110.,-175.,p.x))*(1.-smoothstep(255.,315.,p.y))*.45
		var b=scene.batch(p)
		if rng.randf()<leafy:Flora.broadleaf(b,rng,p,height*.85)
		else:Flora.pine(b,rng,p,height)
		scene.solid(p,.23)
		placed+=1

# Ferns under the trees, tagged as grass so they turn brown in autumn and take snow.
func undergrowth(scene):
	for i in 700:
		var at=along(rr(L.TRAIL_END,-8.))
		var p=at[0]+at[1]*rr(4.,26.)*(1. if i%2 else -1.)+Vector2(rr(-3,3),rr(-3,3))
		if not forest_ground(p) or L.track_gap(p)<3.7:continue
		var b=scene.batch(p,false)
		b.tag=Vector2(Flora.GRASS,rng.randf())
		var base=L.xyz(p,-.05)
		var size=rr(.45,.95)
		var green=Color("4f6a37").lerp(Color("6b7d3a"),rng.randf())
		for j in 7:
			var a=j*TAU/7.+rr(-.2,.2)
			var dir=Vector3(cos(a),0,sin(a))
			var side=dir.cross(Vector3.UP)*.09*size
			var mid=base+dir*.45*size+Vector3.UP*.42*size
			var tip=base+dir*size+Vector3.UP*.18*size
			b.tri(base-side,base+side,mid,green*.8)
			b.quad(mid-side*1.4,mid+side*1.4,tip,tip,green)
		b.tag=Vector2.ZERO

# Mossy trunks lying in the forest. They block the car along their length.
func fallen(scene):
	var count=0
	for i in 200:
		if count>=34:break
		var p=Vector2(rr(-360.,-30.),rr(190.,440.))
		if not forest_ground(p) or L.track_gap(p)<9.:continue
		if L.alpine(p.x,L.y(p))>40.:continue
		var a=rr(0.,TAU)
		var dir=Vector2.from_angle(a)
		var length=rr(5.,9.)
		var r=rr(.22,.36)
		var b=scene.batch(p)
		var from=p-dir*length*.5
		var to=p+dir*length*.5
		if L.track_gap(from)<5. or L.track_gap(to)<5.:continue
		b.tag=Vector2(Flora.ROCK,rng.randf())
		b.rod(L.xyz(from,r*.8),L.xyz(to,r*.8),r,Color("5b4734"),7,r*.7)
		b.tag=Vector2.ZERO
		b.rod(L.xyz(from,r*.8),L.xyz(from,r*.8)-Vector3(dir.x,0,dir.y)*.03,r*.85,Color("c69a64"),7)
		for k in range(0,int(length/1.3)+1):
			scene.solid(from+dir*minf(k*1.3,length),r+.05)
		count+=1

func rocks(scene):
	for i in 420:
		var p=Vector2(rr(L.WEST+2.,-150.),rr(L.SOUTH_WEST+2.,460.))
		if L.outside(p,2.) or L.track_gap(p)<5.:continue
		var big=i<70
		var r=rr(2.2,4.6) if big else rr(.35,2.)
		if big and L.track_gap(p)<16.:continue
		var grey=Color("7b7d78").lerp(Color("8f8678"),rng.randf())*rr(.82,1.1)
		var b=scene.batch(p,r>.5)
		Flora.rock(b,rng,p,r,grey,1 if r>.5 else 0,rr(.5,.85))
		if r>.6:scene.solid(p,r*.88)
		for k in 3:
			var q=p+Vector2.from_angle(rr(0,TAU))*r*rr(1.1,1.6)
			if L.track_gap(q)>4.:Flora.rock(scene.batch(q,false),rng,q,r*rr(.15,.3),grey,0)

func sapling(scene,p:Vector2):
	var b=Batch.new()
	Flora.pine(b,rng,p,rr(2.2,3.4))
	saplings.append(scene.settlement.topple(scene,b,p,.16,.55))

func post(scene,p:Vector2):
	var b=Batch.new()
	var a=L.xyz(p)
	b.box(a+Vector3.UP*.55,Vector3(.16,1.3,.16),Color("6d4a2e"))
	b.box(a+Vector3.UP*1.02,Vector3(.17,.2,.17),Color("e8641c"))
	posts.append(scene.settlement.topple(scene,b,p,.14,.35))

func track_side(scene):
	var x=-12.
	var i=0
	while x>L.TRAIL_END+6.:
		var at=along(x)
		var side=1. if i%2 else -1.
		if i%3==0:post(scene,at[0]+at[1]*side*4.2)
		elif rng.randf()<.7:sapling(scene,at[0]+at[1]*side*rr(4.,4.8))
		if i%11==5:
			var p=at[0]+at[1]*side*rr(7.,8.5)
			var t=at[1].rotated(PI*.5)
			piles.append(scene.settlement.pile(scene,p,atan2(t.y,t.x)+rr(-.3,.3),2+i%2))
		x-=rr(8.,12.)
		i+=1
	# Junction sign on the main road verge, pointing west.
	var j=along(-9.)
	var p=j[0]+j[1]*4.6
	var b=Batch.new()
	var a=L.xyz(p)
	for k in [-.5,.5]:b.box(a+Vector3(k,.9,0),Vector3(.13,1.8,.13),Color("5c3d26"))
	b.box(a+Vector3(0,1.55,0),Vector3(1.6,.55,.09),Color("2f5a3c"))
	b.box(a+Vector3(-.95,1.55,0),Vector3(.3,.3,.09),Color("2f5a3c"),Basis(Vector3.BACK,PI*.25))
	b.box(a+Vector3(.06,1.55,.05),Vector3(1.2,.08,.03),Color("f1e6c8"))
	posts.append(scene.settlement.topple(scene,b,p,.4,.5))

func camp(scene):
	var c=L.camp()
	cabin_at=c+Vector2(-7.,-8.)
	scene.settlement.cabin(scene,cabin_at,true)
	for k in 4:
		var p=c+Vector2.from_angle(.4+k*1.3)*rr(7.,9.5)
		piles.append(scene.settlement.pile(scene,p,rr(0,PI),3))
	# Open sawmill shed: posts, a roof and the saw bench.
	var at=c+Vector2(6.,6.)
	var b=scene.batch(at)
	var base=L.xyz(at)
	for x in [-2.6,2.6]:
		for z in [-1.6,1.6]:
			b.box(base+Vector3(x,1.4,z),Vector3(.2,3.2,.2),Color("5e3f28"))
			scene.solid(at+Vector2(x,z),.2)
	b.box(base+Vector3(0,3.05,0),Vector3(6.,.16,4.),Color("d9e6ee"))
	b.box(base+Vector3(0,.5,0),Vector3(4.2,.8,.9),Color("6d4a2e"))
	b.rod(base+Vector3(0,1.1,-.3),base+Vector3(0,1.1,.3),.45,Color("9aa1a6"),12)
	# Campfire ring.
	var fire=c+Vector2(-2.,3.)
	for k in 9:
		var q=fire+Vector2.from_angle(k*TAU/9.)*.8
		Flora.rock(scene.batch(q,false),rng,q,.22,Color("6e6a64"),0)
	b=scene.batch(fire,false)
	for k in 3:
		var a=k*PI/3.
		var d=Vector3(cos(a),0,sin(a))*.55
		var f=L.xyz(fire,.12)
		b.rod(f-d,f+d,.07,Color("2a211b"),5)

# Wooden fire lookout on a spur above the track. Strong, but it goes over eventually.
func lookout(scene):
	var at=along(-236.)
	var p=at[0]+at[1]*11.
	var base=L.xyz(p)
	var b=Batch.new()
	var wood=Color("7a5236")
	var h=10.5
	for x in [-1,1]:
		for z in [-1,1]:
			b.rod(base+Vector3(x*1.6,-.3,z*1.6),base+Vector3(x*.9,h,z*.9),.11,wood,5)
	for k in 5:
		var y0=k*2.
		var y1=y0+2.
		var w0=1.6-.7*y0/h
		var w1=1.6-.7*y1/h
		for s in [-1,1]:
			b.rod(base+Vector3(-w0,y0,s*w0),base+Vector3(w1,y1,s*w1),.05,wood*.85,4,-1,false)
			b.rod(base+Vector3(s*w0,y0,-w0),base+Vector3(s*w1,y1,w1),.05,wood*.85,4,-1,false)
	b.box(base+Vector3(0,h,0),Vector3(2.6,.2,2.6),wood)
	b.box(base+Vector3(0,h+.55,0),Vector3(2.2,.9,2.2),Color("8d6a4a"))
	b.box(base+Vector3(0,h+1.25,0),Vector3(2.0,.5,2.04),Color("23343b"))
	for s in [-1,1]:
		b.box(base+Vector3(0,h+1.9,s*.75),Vector3(2.9,.14,1.7),Color("4a2f24"),Basis(Vector3.RIGHT,s*.45))
	tower=scene.settlement.topple(scene,b,p,1.5,2.2)
