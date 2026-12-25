extends RefCounted
# Kayak merkezi: telesiyej, dağ evleri, büyük otel, projektörler, slalom kapıları, kar ezme makineleri.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Mountain=preload("res://race/sites/mountain.gd")
const Flora=preload("res://world/flora.gd")
const WOOD:=[Color("8a5f3f"),Color("7a4f38"),Color("9c7048"),Color("6a4634")]

const SNOW:=Color("cdd6e2")
const MOONLIT:=Color("9db1d3")

static func build(c):
	var rng=c.rng
	var track=c.track
	var box=track.box
	lift(c,box.position+Vector2(box.size.x*.16,box.size.y+4.),box.position+Vector2(box.size.x*.3,-12.),Color("c8372d"))
	lift(c,box.position+Vector2(box.size.x+14.,box.size.y*.86),box.position+Vector2(box.size.x*.82,-8.),Color("2f6a8f"))
	var hotel=[0]
	c.pack([[38.,17.]],3.6,3.,.8,func(q,room):
		if hotel[0]>=3:return null
		if room<9. or track.beyond(q.get_center())>20. or rise(q)>5. or not c.share("lodge",q.get_center(),3,150.):return false
		hotel[0]+=1
		lodge(c,q,minf(room-3.,9.),hotel[0])
		return true)
	var left=[22]
	c.pack([[12.,9.],[9.,7.]],3.6,3.,.35,func(q,room):
		var p=q.get_center()
		if left[0]<=0:return null
		if room<6.6 or track.beyond(p)>24. or rise(q)>4.2 or not c.share("hut",p,24,20.):return false
		left[0]-=1
		chalet(c,q,left[0])
		return true)
	# Projektörler: gece kayağı.
	c.along_road(52.,3.2,func(p,out,_i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.4):return
		c.light(Kit.mast(c.at(q),p,-out,13.),Color(.86,.93,1.))
		c.busy.append([q,1.4]))
	gates(c)
	var pushers=[7]
	c.pack([[8.,6.]],3.,5.,.2,func(q,room):
		var p=q.get_center()
		if pushers[0]<=0:return null
		if room<3. or track.beyond(p)>12. or rise(q)>1.2 or not c.share("push",p,7,60.):return false
		pushers[0]-=1
		groomer(c.at(p),L.xyz(p),Basis(Vector3.UP,rng.randf_range(-.6,.6)))
		return true)
	var rocks=[]
	for look in 4:rocks.append([c.mesh_of(func(b,d):Flora.rock(b,d,Vector3.ZERO,1.,.8,[0,2][look%2]),look+140),[],true])
	for i in 260:
		var p=box.position+Vector2(rng.randf_range(-36.,box.size.x+36.),rng.randf_range(-36.,box.size.y+36.))
		var k=rng.randf_range(1.,2.8)
		if track.beyond(p)<k+1.4 or not c.empty(p,k) or not c.clear_of(p,k*1.3):continue
		rocks[rng.randi()%4][1].append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU)*Basis.from_scale(Vector3.ONE*k),L.xyz(p,-.25*k)))
		c.busy.append([p,k])
	c.plant(rocks)
	c.sponsors(90.,1.4,true)

static func rise(q:Rect2)->float:
	var low=1e9
	var high=-1e9
	for o in [q.position,q.end,Vector2(q.end.x,q.position.y),Vector2(q.position.x,q.end.y),q.get_center()]:
		low=minf(low,L.y(o))
		high=maxf(high,L.y(o))
	return high-low

# Telesiyej: direkler, iki tel, koltuklar; uçlarda istasyon.
static func lift(c,a:Vector2,z:Vector2,col:Color):
	var track=c.track
	var rng=c.rng
	var n=maxi(5,roundi(a.distance_to(z)/38.))
	var feet=[]
	var highs=[]
	for i in n+1:
		var p=a.lerp(z,i/float(n))
		for k in 10:
			if track.beyond(p)>2.4 and c.empty(p,1.6):break
			p+=(z-a).normalized()*3.4
		feet.append(L.xyz(p,-.4))
		highs.append(9.)
	# Tel yere yaklaşıyorsa iki direk uzar.
	for turn in 3:
		for i in n:
			var least=99.
			for k in 7:
				var u=(feet[i] as Vector3).lerp(feet[i+1],k/6.)
				least=minf(least,u.y+lerpf(highs[i],highs[i+1],k/6.)-1.1-L.y(Vector2(u.x,u.z)))
			for e in [i,i+1]:highs[e]+=clampf(7.6-least,0.,5.)
	var tops=[]
	for i in n+1:
		var o:Vector3=feet[i]
		var p=Vector2(o.x,o.z)
		var b=c.at(p)
		var high:float=highs[i]
		b.rod(o,o+Vector3.UP*high,.42,Color("9aa3aa"),8,.3)
		b.box(o+Vector3.UP*high,Vector3(4.4,.3,.5),col)
		for s in [-1.,1.]:b.box(o+Vector3(s*2.,high-.3,0.),Vector3(.3,.4,1.7),Kit.DARK)
		tops.append(o+Vector3.UP*(high-.1))
		c.busy.append([p,1.6])
	for i in n:
		for s in [-2.,2.]:
			var from=tops[i]+Vector3(s,0.,0.)
			var to=tops[i+1]+Vector3(s,0.,0.)
			for k in 5:
				var u=from.lerp(to,k/5.)-Vector3.UP*sin(PI*k/5.)*1.1
				var w=from.lerp(to,(k+1)/5.)-Vector3.UP*sin(PI*(k+1)/5.)*1.1
				c.at(Vector2(u.x,u.z)).rod(u,w,.07,Color("23262b"),4,-1.,false)
				if k in [1,3]:
					# Yolun üstünde koltuk durmaz.
					if track.beyond(Vector2(u.x,u.z-(u.y-L.y(Vector2(u.x,u.z)))*.754))<1. or track.beyond(Vector2(u.x,u.z))<1.:continue
					var b=c.at(Vector2(u.x,u.z))
					b.rod(u,u-Vector3.UP*2.,.05,Color("3b3f48"),4)
					b.box(u-Vector3.UP*2.,Vector3(1.9,.1,.5),col)
					b.box(u-Vector3(0.,1.7,.22),Vector3(1.9,.5,.08),col*.86)
					if rng.randf()<.5:
						b.box(u-Vector3(.4,1.6,0.),Vector3(.42,.66,.36),[Color("f0b63e"),Color("3f9b8f"),Color("d9577a")][rng.randi()%3])
						b.box(u-Vector3(.4,1.14,0.),Vector3(.26,.28,.26),Color("e3b48f"))
	for e in [0,n]:
		var p=Vector2(tops[e].x,tops[e].z)+(a-z).normalized()*(5. if e==0 else -5.)
		if track.beyond(p)<5.:continue
		var o=L.xyz(p,-.2)
		var b=c.at(p)
		Kit.hut(b,o,Basis.IDENTITY,Vector3(7.,3.6,6.),WOOD[1],SNOW,rng)
		c.busy.append([p,5.5])

static func chalet(c,q:Rect2,i:int):
	var rng=c.rng
	var p=q.get_center()
	var b=c.at(p)
	var o=c.pad(q)
	var s=q.size
	b.box(o-Vector3.UP*1.4,Vector3(s.x-1.,3.,s.y-1.),Color("85817a"))
	Kit.hut(b,o+Vector3.UP*.1,Basis.IDENTITY,Vector3(s.x-2.2,3.4,s.y-2.2),WOOD[i%4],SNOW,rng)
	# Balkon ve ışık dizisi.
	var f=o+Vector3(0.,2.6,s.y*.5-.7)
	b.box(f,Vector3(s.x-2.,.14,1.1),WOOD[(i+1)%4])
	for k in int(s.x/1.1):b.box(f+Vector3(-s.x*.5+1.3+k*1.05,.4,.5),Vector3(.1,.75,.08),WOOD[(i+2)%4])
	for k in int(s.x-2.):Kit.glow(b,f+Vector3(-s.x*.5+1.5+k,1.5,.75),Vector3(.18,.18,.18),[Color("ffcf6a"),Color("ff7a5a"),Color("7fd8ff")][k%3],Basis.IDENTITY,.9)
	for k in 3:Kit.glow(b,o+Vector3((k-1)*(s.x-3.4)*.36,3.3 if k==1 else 1.7,s.y*.5-1.04),Vector3(1.1,1.,.08),Color("ffc673"),Basis.IDENTITY,.9)
	blanket(b,o+Vector3.UP*.1,Vector3(s.x-2.2,3.4,s.y-2.2))
	c.vents.append([o+Vector3(-s.x*.2,7.,-.8),.5])
	c.light(o+Vector3(0.,3.,s.y*.5+1.4))

# Damdaki kar: ay ışığında yerdeki kar gibi mavi parlar.
static func blanket(b,o:Vector3,s:Vector3):
	var ridge=s.y+s.z*.42+.34
	var had=b.tag
	b.tag=Vector2(Kit.LIGHT,.16)
	for z in [-1.,1.]:b.quad(o+Vector3(-s.x*.5-.6,s.y+.02,z*(s.z*.5+.7)),o+Vector3(-s.x*.5-.6,ridge,0.),o+Vector3(s.x*.5+.6,ridge,0.),o+Vector3(s.x*.5+.6,s.y+.02,z*(s.z*.5+.7)),MOONLIT*(1. if z>0. else .92))
	b.tag=had

# Otel: üç katlı, kademeli, damları karlı.
static func lodge(c,q:Rect2,high:float,i:int):
	var rng=c.rng
	var o=c.pad(q)
	var b=c.at(q.get_center())
	b.box(o-Vector3.UP*1.8,Vector3(38.,3.9,17.),Color("85817a"))
	o+=Vector3.UP*.15
	for k in 3:
		var w=[13.,14.,11.][k]
		var h=high*[.72,1.,.62][k]
		var p=o+Vector3([-12.4,0.,12.4][k],0.,-3.)
		Kit.face(b,p+Vector3(-w*.5,0.,4.5),p+Vector3(w*.5,0.,4.5),h,WOOD[k],Kit.FLATS,i*7+k)
		b.box(p+Vector3(0.,h*.5,-.1),Vector3(w,h,9.),WOOD[k])
		var ridge=h+3.4
		var had=b.tag
		b.tag=Vector2(Kit.LIGHT,.16)
		for s in [-1.,1.]:b.quad(p+Vector3(-w*.5-.6,h-.3,s*5.3),p+Vector3(-w*.5-.6,ridge,0.),p+Vector3(w*.5+.6,ridge,0.),p+Vector3(w*.5+.6,h-.3,s*5.3),MOONLIT*(1. if s>0. else .9))
		b.tag=had
		for s in [-1.,1.]:b.tri(p+Vector3(s*w*.5,h,4.5),p+Vector3(s*w*.5,ridge-.2,0.),p+Vector3(s*w*.5,h,-4.5),WOOD[k]*.9)
		for f in int(h/3.):b.box(p+Vector3(0.,3.*f+3.,4.9),Vector3(w-.6,.12,.9),WOOD[(k+2)%4])
		c.vents.append([p+Vector3(w*.2,ridge+1.2,-1.),.6])
		b.box(p+Vector3(w*.2,ridge+.3,-1.),Vector3(.9,1.6,.9),Color("8b6f5f"))
	Kit.board(b,o+Vector3(0.,0.,2.6),["FROSTHOLM" if i==1 else "SUMMIT LODGE",Color("1d3a46"),Color("ffe2a8")],1.8,Basis.IDENTITY,high*.5,.5,true)
	for k in 9:
		if rng.randf()<.7:Kit.car(b,o+Vector3(-15.+k*3.6,0.,5.6),Basis(Vector3.UP,PI*.5),Kit.COATS[rng.randi()%Kit.COATS.size()],rng)
	c.light(o+Vector3(-9.,3.6,5.))
	c.light(o+Vector3(9.,3.6,5.))

# Bariyerin ardında slalom kapıları: kırmızı ve mavi bayraklar.
static func gates(c):
	c.along_road(13.,2.3,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.5) or not c.clear_of(q,2.):return
		var b=c.at(q)
		var col=Color("d8372d") if i%4<2 else Color("2f7fd0")
		var x=Vector3.UP.cross(out)
		for s in [-.7,.7]:b.rod(p+x*s,p+x*s+Vector3.UP*2.1,.045,col,5)
		b.quad(p-x*.7+Vector3.UP*2.,p+x*.7+Vector3.UP*2.,p+x*.7+Vector3.UP*1.2,p-x*.7+Vector3.UP*1.2,col)
		c.busy.append([q,.8]))

static func groomer(b,o:Vector3,turn:Basis):
	for s in [-1.,1.]:
		b.box(o+turn*Vector3(0.,.55,s*1.35),Vector3(4.6,.9,.9),Color("2b2d31"),turn)
		for k in 6:b.box(o+turn*Vector3(-2.+k*.8,1.03,s*1.35),Vector3(.18,.08,1.),Color("9aa3aa"),turn)
	b.box(o+turn*Vector3(-.3,1.3,0.),Vector3(3.8,.8,2.),Color("d8372d"),turn)
	b.box(o+turn*Vector3(.7,2.2,0.),Vector3(1.6,1.2,1.9),Color("d8372d"),turn)
	b.box(o+turn*Vector3(.9,2.3,0.),Vector3(1.5,.8,1.96),Color("1f2a33"),turn)
	b.box(o+turn*Vector3(3.1,.8,0.),Vector3(.3,1.2,4.6),Color("e0b03a"),turn*Basis(Vector3.BACK,.25))
	b.box(o+turn*Vector3(-3.1,.5,0.),Vector3(1.,.5,4.2),Color("6b7278"),turn)
	Kit.glow(b,o+turn*Vector3(1.6,2.9,0.),Vector3(.2,.26,1.5),Color("fff1cf"),turn,.8)
	Kit.glow(b,o+turn*Vector3(.2,3.,0.),Vector3(.3,.3,.3),Color("ffb13b"),turn,.9)
