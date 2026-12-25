extends RefCounted
# Kış oyunları: kayakla atlama kuleleri, kıvrılan kızak pisti, buz sahası, kürsü, meşale, bayrak
# sıraları, dolu tribünler, zamanlama kuleleri, kar topçuları.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Icecity=preload("res://race/sites/icecity.gd")
const Stadium=preload("res://race/sites/stadium.gd")
const Village=preload("res://race/sites/village.gd")
const Resort=preload("res://race/sites/resort.gd")
const WHITE:=Color("eef3f6")
const ICE:=Color("a8dcee")
const NAVY:=Color("24406a")
const RED:=Color("d83a3a")
const STEEL:=Color("8a98a6")
const TEAMS:=[Color("d83a3a"),Color("2f7ad0"),Color("f0b030"),Color("3aa860"),Color("8a5ad0"),Color("f07a30")]

static func build(c):
	var track=c.track
	var flat=func(q)->bool:return Resort.rise(q)<3.2
	c.beside([20.,24.],3,2.8,func(q,room,k):
		if room<11. or not flat.call(q):return false
		jump(c,q,minf(room,24.),k)
		return true,.2,81)
	c.beside([30.,16.],2,2.8,func(q,room,k):
		if room<6. or not flat.call(q):return false
		sled(c,q,minf(room,9.),k)
		return true,.5,81)
	c.beside([18.,13.],2,2.8,func(q,room,_k):
		if room<4. or not flat.call(q):return false
		Icecity.rink(c,q)
		return true,.8,61)
	c.beside([14.,10.],2,2.8,func(q,room,k):
		if room<7. or not flat.call(q):return false
		podium(c,q,minf(room,11.),k)
		return true,.05,61)
	c.beside([11.,11.],2,2.8,func(q,room,k):
		if room<9. or not flat.call(q):return false
		torch(c,q,minf(room,19.),k)
		return true,.35,61)
	c.beside([18.,9.],6,2.6,func(q,room,k):
		if room<5. or not flat.call(q):return false
		stand(c,q,minf(room,8.),k)
		return true,.65,41)
	var n=[0]
	c.pack([[18.,9.],[12.,9.],[8.,7.]],2.6,2.6,.14,func(q,room):
		if room<3. or track.beyond(q.get_center())>30. or Resort.rise(q)>3.4 or n[0]>170:return false
		n[0]+=1
		var k=n[0]
		if q.size.x>17.:
			if k%2==0 and room>5.:stand(c,q,minf(room,7.),k)
			else:return false
		elif q.size.x>11.:
			match k%4:
				0:gates(c,q,k)
				1:
					if room<5.:return false
					cabin(c,q,k)
				2:
					if room<6.:return false
					screen(c,q,minf(room,9.),k)
				_:biathlon(c,q,k)
		elif k%3==0 and room>4.:gun(c,q,k)
		elif k%3==1:Village.snowman(c.at(q.get_center()),L.xyz(q.get_center()),Vector3.BACK,c.rng)
		else:racks(c,q,k)
		return true)
	# Bayrak sırası ve lambalar.
	c.along_road(13.,1.4,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.6):return
		if i%3==2:
			var b=c.at(q)
			b.rod(p,p+Vector3.UP*5.,.12,STEEL,6)
			b.box(p+Vector3.UP*5.-out*.5,Vector3(1.6,.24,1.1),NAVY,Basis(Vector3.UP.cross(out),Vector3.UP,out))
			Kit.glow(b,p+Vector3.UP*4.86-out*.5,Vector3(1.3,.08,.8),Color("f0f8ff"),Basis(Vector3.UP.cross(out),Vector3.UP,out),1.5)
			c.light(p+Vector3.UP*4.2-out*1.2,Color(.9,1.,1.15))
		else:c.flag(p,4.2,TEAMS[i%6])
		c.busy.append([q,1.]))
	c.along_road(9.,2.1,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.3):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		match i%4:
			0:
				# Bant: takım renginde koruma yastıkları.
				for k in 3:b.box(p+t*Vector3(k*1.25-1.25,.5,0.),Vector3(1.2,1.,.5),TEAMS[(i+k)%6],t)
				for k in 3:b.box(p+t*Vector3(k*1.25-1.25,1.05,0.),Vector3(1.1,.14,.5),WHITE,t)
			1,3:
				for k in 3:
					var o=p+t*Vector3(k*.9-.9,0.,.2*(k%2))
					c.person(o,Basis(t.x,Vector3.UP,-out))
					b.box(o+t*Vector3(.3,1.8,0.),Vector3(.5,.34,.04),TEAMS[(i+k)%6],t)
					b.rod(o+t*Vector3(.06,1.2,0.),o+t*Vector3(.06,2.,0.),.03,STEEL,3)
			_:
				for k in 3:
					b.box(p+t*Vector3(k*.6-.6,1.,0.),Vector3(.18,2.,.08),TEAMS[(i+k)%6],t*Basis(Vector3.BACK,.12*(k-1)))
				b.box(p+Vector3.UP*.8,Vector3(2.2,.12,.16),Color("8a6444"),t)
		c.busy.append([q,1.6]))
	c.sponsors(90.,1.7,true)

static func skier(b,p:Vector3,t:Basis,k:int):
	var col=TEAMS[k%6]
	for s in [-.16,.16]:
		b.box(p+t*Vector3(.1,.05,s),Vector3(2.2,.06,.14),TEAMS[(k+2)%6],t)
		b.rod(p+t*Vector3(0.,.08,s),p+t*Vector3(-.1,.7,s),.11,NAVY,5)
	b.box(p+t*Vector3(.12,1.02,0.),Vector3(.5,.62,.44),col,t*Basis(Vector3.BACK,-.4))
	b.box(p+t*Vector3(.36,1.46,0.),Vector3(.32,.32,.32),WHITE,t)
	b.box(p+t*Vector3(.5,1.46,0.),Vector3(.1,.14,.3),Color("26303a"),t)
	for s in [-1.,1.]:b.rod(p+t*Vector3(.2,1.1,s*.24),p+t*Vector3(-.3,.9,s*.5),.08,col*.9,4)

# Atlama kulesi: yüksekten başlayıp kavisle inen rampa, önünde iniş pisti (güneye, kameraya doğru).
static func jump(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var d=q.size.y
	var h=high-3.
	var z0=-d*.5+3.4
	var col=TEAMS[k*2%6]
	# Kule.
	for x in [-2.4,2.4]:
		b.box(o+Vector3(x,h*.5,z0-.6),Vector3(1.1,h,2.),WHITE*.92)
		for i in 5:b.box(o+Vector3(x,h*(.12+.18*i),z0+.44),Vector3(.7,h*.07,.1),NAVY)
	for i in 5:b.box(o+Vector3(0.,h*(.1+.18*i),z0-.6),Vector3(4.6,.3,1.2),STEEL)
	b.box(o+Vector3(0.,h+.9,z0-.6),Vector3(7.4,2.,3.6),WHITE)
	Kit.glow(b,o+Vector3(0.,h+1.,z0+1.24),Vector3(6.6,1.,.1),Color("bfe6ff"),Basis.IDENTITY,.7)
	b.box(o+Vector3(0.,h+2.,z0-.6),Vector3(8.,.3,4.2),col)
	Kit.words(b,"JUMP %d"%(k%9+1),o+Vector3(0.,h+2.2,z0-.4),1.1,WHITE,Basis(Vector3.RIGHT,-1.2))
	# Rampa: üstten bakınca kar şerit, yanlarında renkli bordür.
	var n=12
	var pts=[]
	for i in n+1:
		var u=i/float(n)
		var y=lerpf(h+.1,2.4,sin(u*PI*.5)) if u<.95 else 2.5
		pts.append(o+Vector3(0.,y,lerpf(z0+.8,d*.5-7.4,u)))
	for i in n:
		var a=pts[i]
		var e=pts[i+1]
		var x=Vector3(1.9,0.,0.)
		b.quad(a-x,e-x,e+x,a+x,WHITE*(1. if i%2==0 else .95))
		b.quad(e-x-Vector3.UP*.5,a-x-Vector3.UP*.5,a+x-Vector3.UP*.5,e+x-Vector3.UP*.5,STEEL)
		for s in [-1.,1.]:
			b.rod(a+x*s*1.05+Vector3.UP*.3,e+x*s*1.05+Vector3.UP*.3,.2,col,5)
			b.rod(a+x*s*.4+Vector3.UP*.05,e+x*s*.4+Vector3.UP*.05,.06,ICE,3)
		if i%3==1:
			for s in [-1.,1.]:b.rod(Vector3(a.x+s*1.6,o.y,a.z),a+x*s*.85-Vector3.UP*.4,.2,STEEL,6)
	b.box(pts[n]+Vector3(0.,-.4,.1),Vector3(4.4,.8,.3),RED)
	# İniş alanı: renkli mesafe çizgileri.
	var land=o+Vector3(0.,.1,d*.5-3.4)
	b.box(land,Vector3(9.,.2,6.),WHITE)
	for i in 3:b.box(land+Vector3(0.,.12,-2.+i*1.8),Vector3(8.6,.04,.24),[TEAMS[1],TEAMS[3],RED][i])
	# Havadaki sporcu.
	skier(b,pts[n]+Vector3(.6,1.8,2.2),Basis(Vector3.UP,-PI*.5)*Basis(Vector3.BACK,-.1),k)
	skier(b,pts[2]+Vector3.UP*.1,Basis(Vector3.UP,-PI*.5)*Basis(Vector3.BACK,-.8),k+1)
	for i in 3:
		c.flag(land+Vector3(-5.4,0.,-2.4+i*2.2),2.8,TEAMS[(i+k)%6])
		c.flag(land+Vector3(5.4,0.,-2.4+i*2.2),2.8,TEAMS[(i+k+3)%6])
	c.light(land+Vector3(0.,3.,0.),Color(.9,1.,1.15))
	c.light(o+Vector3(0.,h*.6,z0+4.),Color(.9,1.,1.15)*.8)

# Kızak pisti: yükseklik kaybederek kıvrılan buz oluğu, içinde ekip kızağı.
static func sled(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var h=high-2.6
	var w=q.size.x*.5-3.6
	var d=q.size.y*.5-2.4
	var pts=[]
	var n=44
	for i in n+1:
		var u=i/float(n)
		var a=u*3.
		var x=w*cos(PI*a)*(1. if u>0. else 1.)
		var z=lerpf(-d,d,u)+1.*sin(PI*a*2.)*.4
		pts.append(o+Vector3(x,lerpf(h,.8,u),z))
	for i in n:
		var a=pts[i]
		var e=pts[i+1]
		var way=(e-a).normalized()
		var s=way.cross(Vector3.UP).normalized()
		var bank=clampf(absf(a.x-o.x)/w-.72,0.,.28)*4.
		var f=signf(a.x-o.x)*signf(s.x)
		var had=pts[maxi(0,i-1)]
		var s0=(e-had).normalized().cross(Vector3.UP).normalized()
		var s1=(pts[mini(n,i+2)]-a).normalized().cross(Vector3.UP).normalized()
		for j in 4:
			var l0=[-1.3,-.7,.7,1.3][j] if j<3 else 0.
			if j==3:break
			var l1=[-1.3,-.7,.7,1.3][j+1]
			var hi=func(l):return (.75 if absf(l)>1. else 0.)+(bank*1.1 if l*f>1. else 0.)
			b.quad(a+s0*l0+Vector3.UP*hi.call(l0),a+s0*l1+Vector3.UP*hi.call(l1),e+s1*l1+Vector3.UP*hi.call(l1),e+s1*l0+Vector3.UP*hi.call(l0),(ICE if j==1 else WHITE)*(1. if i%2==0 else .95))
			b.quad(a+s0*l1+Vector3.UP*(hi.call(l1)-.24),a+s0*l0+Vector3.UP*(hi.call(l0)-.24),e+s1*l0+Vector3.UP*(hi.call(l0)-.24),e+s1*l1+Vector3.UP*(hi.call(l1)-.24),STEEL)
		for l in [-1.36,1.36]:
			var up=Vector3.UP*(.75+(bank*1.1 if l*f>0. else 0.))
			b.rod(a+s0*l+up,e+s1*l+up,.13,TEAMS[(k*2+int(l>0.))%6],4)
		if i%4==0 and a.y-o.y>1.2:
			for l in [-.9,.9]:b.rod(Vector3(a.x+s0.x*l,o.y,a.z+s0.z*l),a+s0*l-Vector3.UP*.2,.16,STEEL,5)
	# Start kulübesi.
	var st=pts[0]
	b.box(Vector3(st.x+1.8,o.y+(h+1.4)*.5,st.z),Vector3(3.,h+1.4,3.4),NAVY)
	b.box(Vector3(st.x+1.8,o.y+h+1.5,st.z),Vector3(3.6,.3,4.),RED)
	Kit.words(b,"START",Vector3(st.x+1.8,o.y+h+.6,st.z+1.76),.7,WHITE)
	for m in [12,30]:
		var p=pts[m]
		var way=(pts[m+1]-p).normalized()
		var t=Basis(way,way.cross(Vector3.UP).normalized().cross(way),way.cross(Vector3.UP).normalized())
		b.box(p+t*Vector3(0.,.4,0.),Vector3(2.6,.6,.9),TEAMS[(m+k)%6],t)
		b.box(p+t*Vector3(1.4,.36,0.),Vector3(.6,.4,.7),WHITE,t)
		for i in 3:b.box(p+t*Vector3(.6-i*.7,.84,0.),Vector3(.42,.4,.42),[WHITE,NAVY,WHITE][i],t)
	Kit.words(b,"SNOWCREST",o+Vector3(0.,.12,d+1.8),1.2,NAVY,Basis(Vector3.RIGHT,-PI*.5))
	for i in 5:c.person(o+Vector3(-4.+i*1.8,0.,d+.9),Basis(Vector3.UP,PI))
	c.light(o+Vector3(0.,h+1.,2.),Color(.86,1.,1.18))

static func podium(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	b.box(o+Vector3.UP*.2,Vector3(12.,.4,7.),NAVY)
	for e in [[0.,2.,Color("f0c040"),"1"],[-3.,1.4,Color("cfd8de"),"2"],[3.,1.,Color("c8804a"),"3"]]:
		b.box(o+Vector3(e[0],.4+e[1]*.5,0.),Vector3(2.9,e[1],2.8),WHITE)
		b.box(o+Vector3(e[0],.4+e[1],0.),Vector3(3.,.14,2.9),e[2])
		Kit.words(b,e[3],o+Vector3(e[0],.4+e[1]*.5,1.44),e[1]*.7,e[2]*.9)
		var p=o+Vector3(e[0],.5+e[1],0.)
		var t=Basis.IDENTITY
		for s in [-.18,.18]:b.rod(p+Vector3(s,0.,0.),p+Vector3(s,.9,0.),.15,NAVY,6)
		b.box(p+Vector3.UP*1.24,Vector3(.72,.8,.44),TEAMS[(k+int(e[1]*3.))%6],t)
		b.box(p+Vector3.UP*1.86,Vector3(.42,.42,.4),Color("e0b08c"))
		b.box(p+Vector3.UP*2.1,Vector3(.48,.2,.46),TEAMS[(k+int(e[1]*3.))%6])
		for s in [-1.,1.]:b.rod(p+Vector3(s*.4,1.5,0.),p+Vector3(s*.76,2.3,0.),.12,TEAMS[(k+int(e[1]*3.))%6],5)
		b.box(p+Vector3(0.,1.2,.26),Vector3(.26,.26,.06),e[2])
	var h=high-1.
	b.box(o+Vector3(0.,h*.56,-3.),Vector3(12.,h*.8,.4),NAVY,Basis(Vector3.RIGHT,-.2))
	Kit.words(b,"SNOWCREST",o+Vector3(0.,h*.78,-2.6),1.3,WHITE,Basis(Vector3.RIGHT,-.2),.5)
	for i in 7:
		# Kar tanesi motifi.
		var a=PI*i/3.
		b.box(o+Vector3(-4.4+cos(a)*.6,h*.44+sin(a)*.6,-2.62),Vector3(1.1,.16,.1),ICE,Basis(Vector3.RIGHT,-.2)*Basis(Vector3.BACK,a))
		b.box(o+Vector3(4.4+cos(a)*.6,h*.44+sin(a)*.6,-2.62),Vector3(1.1,.16,.1),ICE,Basis(Vector3.RIGHT,-.2)*Basis(Vector3.BACK,a))
	for i in 24:b.box(o+Vector3(sin(i*2.4)*5.6,.44,2.+cos(i*3.7)*1.4),Vector3(.24,.04,.16),TEAMS[i%6],Basis(Vector3.UP,i))
	for s in [-1.,1.]:c.flag(o+Vector3(s*6.4,0.,1.4),4.4,TEAMS[(k+int(s)+2)%6])
	c.light(o+Vector3(0.,4.,4.),Color(1.,.98,.92)*1.2)

# Meşale: burgulu beyaz kule, tepesinde yanan çanak.
static func torch(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var h=high-3.
	for i in 3:b.rod(o+Vector3.UP*.4*i,o+Vector3.UP*.4*(i+1),5.-.9*i,WHITE*(1.-.04*i),18)
	var n=10
	for a0 in 3:
		for i in n:
			var u=i/float(n)
			var v=(i+1)/float(n)
			var f=func(x):
				var a=TAU*a0/3.+x*3.4
				var r=2.8*(1.-.62*sin(x*PI*.6))
				return o+Vector3(cos(a)*r,1.2+(h-1.2)*x,sin(a)*r)
			b.rod(f.call(u),f.call(v),.46-.2*u,[WHITE,ICE,TEAMS[1]][a0],7,.46-.2*v)
	var p=o+Vector3.UP*h
	b.rod(p-Vector3.UP*.4,p+Vector3.UP*.7,.9,Color("d8b04a"),14,2.)
	b.rod(p+Vector3.UP*.7,p+Vector3.UP*.8,1.7,Color("5a3020"),14)
	for i in 9:
		var a=i*2.4
		var r=.16*i
		Kit.glow(b,p+Vector3(cos(a)*r,1.7-.11*i,sin(a)*r),Vector3(.7,1.9-.14*i,.7),[Color("ffe070"),Color("ffa030"),Color("ff6a2a")][i%3],Basis(Vector3.UP,a),1.8)
	for i in 6:
		var a=TAU*i/6.
		c.flag(o+Vector3(cos(a)*4.7,.2,sin(a)*4.7),2.6,TEAMS[i])
	c.light(p+Vector3(0.,1.,2.),Color(1.,.66,.3)*1.8)
	c.light(o+Vector3(0.,2.4,5.),Color(1.,.84,.62))

static func stand(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x-1.6
	var col=TEAMS[k%6]
	for i in 5:
		var y=.6+.62*i
		var z=2.6-1.*i
		b.box(o+Vector3(0.,y*.5,z),Vector3(w,y,1.),STEEL if i%2==0 else STEEL*.9)
		b.box(o+Vector3(0.,y+.1,z+.1),Vector3(w,.2,.6),col if i%2==0 else WHITE)
		for j in int(w/1.05):
			if (j*7+i*3+k)%9>6:continue
			Stadium.fan(b,o+Vector3(-w*.5+.6+j*1.05,y+.2,z+.05),c.rng,Vector3.BACK)
	if high>5.6:
		for x in 4:b.rod(o+Vector3(-w*.46+x*w*.307,0.,-3.4),o+Vector3(-w*.46+x*w*.307,high-.6,-3.4),.16,NAVY,6)
		b.box(o+Vector3(0.,high-.6,-2.4),Vector3(w+.6,.24,3.),WHITE,Basis(Vector3.RIGHT,-.1))
		b.box(o+Vector3(0.,high-.5,-.86),Vector3(w+.6,.4,.12),col)
	for s in [-1.,1.]:c.flag(o+Vector3(s*(w*.5+.2),0.,-3.),high-1.,TEAMS[(k+2+int(s))%6])

# Slalom kapıları ve sporcu.
static func gates(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for i in 4:
		var x=-4.2+i*2.7
		var z=-1.6 if i%2==0 else 1.6
		for s in [-.8,.8]:
			var p=o+Vector3(x,0.,z+s)
			b.rod(p,p+Vector3.UP*2.2,.07,RED if i%2==0 else TEAMS[1],5)
		b.box(o+Vector3(x,1.6,z),Vector3(.06,.8,1.5),RED if i%2==0 else TEAMS[1])
	for i in 12:
		var x=-5.+i*.86
		b.box(o+Vector3(x,.04,1.5*sin(x*1.16+.4)),Vector3(.9,.03,.34),ICE,Basis(Vector3.UP,-cos(x*1.16+.4)))
	skier(b,o+Vector3(1.8,.05,-.6),Basis(Vector3.UP,-.7),k)

static func cabin(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	b.box(o+Vector3(0.,1.5,-.6),Vector3(9.,3.,4.6),Color("8a5a3c"))
	for i in 4:b.box(o+Vector3(0.,.5+.7*i,1.74),Vector3(9.1,.08,.06),Color("6a4430"))
	b.box(o+Vector3(0.,3.2,-.6),Vector3(10.2,.5,6.),WHITE)
	b.box(o+Vector3(0.,2.9,2.3),Vector3(10.2,.24,.2),TEAMS[k%6])
	for x in [-3.,.2,3.2]:Kit.glow(b,o+Vector3(x,1.6,1.76),Vector3(1.6,1.1,.06),Color("ffd68a"),Basis.IDENTITY,.8)
	Kit.words(b,["WAX","TIMING","COCOA"][k%3],o+Vector3(0.,3.52,.6),1.3,NAVY,Basis(Vector3.RIGHT,-1.3))
	for i in 5:b.box(o+Vector3(-4.+i*.4,1.,2.1),Vector3(.16,2.,.08),TEAMS[i],Basis(Vector3.RIGHT,-.2))
	for i in 3:c.person(o+Vector3(-1.4+i*1.7,0.,3.),Basis.IDENTITY)
	c.vents.append([o+Vector3(3.6,4.,-1.4),.3])
	c.light(o+Vector3(0.,1.8,3.),Color(1.,.8,.5))

static func screen(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var t=Basis(Vector3.RIGHT,-.34)
	var h=high*.5
	for x in [-3.6,3.6]:b.rod(o+Vector3(x,0.,-2.),o+Vector3(x,high*.6,-1.4),.22,STEEL,7)
	var p=o+Vector3(0.,high*.55,-1.)
	b.box(p,Vector3(9.6,h+.6,.5),NAVY,t)
	Kit.glow(b,p+t.z*.3,Vector3(9.,h,.06),Color("16304e"),t,.7)
	for i in 3:
		Kit.words(b,["1  0:58.21","2  0:58.64","3  0:59.07"][i],p+t*Vector3(.4,h*(.3-.3*i),.36),h*.2,[Color("ffd84a"),Color("e6eef4"),Color("f0a060")][i],t,1.4)
		b.box(p+t*Vector3(-3.9,h*(.3-.3*i),.36),Vector3(.8,h*.16,.05),TEAMS[(k+i)%6],t)
	c.light(p+Vector3(0.,-.4,3.),Color(.7,.88,1.2))

static func biathlon(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for i in 4:
		var x=-4.2+i*2.8
		b.box(o+Vector3(x,1.,-2.6),Vector3(2.3,1.4,.3),WHITE,Basis(Vector3.RIGHT,-.4))
		for j in 5:b.rod(o+Vector3(x-.8+j*.4,1.06,-2.44),o+Vector3(x-.8+j*.4,1.12,-2.34),.14,Color("26303a") if (i+j+k)%3!=0 else WHITE*.8,8)
		b.box(o+Vector3(x,.05,1.8),Vector3(1.6,.1,2.2),TEAMS[(i+k)%6])
		if i%2==0:skier(b,o+Vector3(x,.1,1.9),Basis(Vector3.UP,PI*.5),i+k)

static func gun(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	b.box(o+Vector3.UP*.4,Vector3(2.4,.6,1.8),TEAMS[k%6])
	b.rod(o+Vector3.UP*.6,o+Vector3.UP*1.8,.2,STEEL,6)
	var way=Vector3(.8 if k%2==0 else -.8,.5,.3).normalized()
	b.rod(o+Vector3.UP*2.-way,o+Vector3.UP*2.+way,.9,TEAMS[k%6],12,1.1)
	b.rod(o+Vector3.UP*2.+way,o+Vector3.UP*2.+way*1.06,.8,Color("26303a"),12)
	c.vents.append([o+Vector3.UP*2.+way*1.6,.5])
	for i in 3:b.rod(o+way*Vector3(3.+i*.8,0.,2.),o+way*Vector3(3.+i*.8,0.,2.)+Vector3.UP*(.8-.2*i),1.1-.2*i,WHITE,9,.3)

static func racks(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for r in 2:
		var z=-1.+r*2.2
		b.box(o+Vector3(0.,1.1,z),Vector3(5.6,.14,.14),Color("8a6444"))
		for s in [-2.7,2.7]:b.rod(o+Vector3(s,0.,z),o+Vector3(s,1.3,z),.1,Color("8a6444"),5)
		for i in 8:b.box(o+Vector3(-2.4+i*.68,1.1,z+.2),Vector3(.18,2.3,.08),TEAMS[(i+k+r)%6],Basis(Vector3.RIGHT,-.24))
	for i in 2:c.person(o+Vector3(-1.+i*2.,0.,2.4),Basis.IDENTITY)
