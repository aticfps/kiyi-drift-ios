extends RefCounted
# Zafer yolu: ışıktan kemerler, dev kupalar, dolu tribünler, yerden fışkıran kıvılcımlar, şampiyon
# heykelleri, lazer kuleleri, geri sayım panoları, patlayan havai fişekler.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Balloons=preload("res://race/sites/balloons.gd")
const Stadium=preload("res://race/sites/stadium.gd")
const DARK:=Color("1c1e2a")
const NAVY:=Color("24305a")
const STEEL:=Color("8a94a8")
const GOLD:=Color("f0bc3c")
const SILVER:=Color("cdd6de")
const NEON:=[Color("ff3a7a"),Color("ffb02a"),Color("2ae0e8"),Color("9a5aff"),Color("5aff8a"),Color("ff6a2a")]

static func build(c):
	var track=c.track
	arches(c)
	c.beside([14.,13.],5,2.8,func(q,room,k):
		if room<9.:return false
		cup(c,q,minf(room,18.),k)
		return true,.14,61)
	c.beside([24.,12.],9,2.8,func(q,room,k):
		if room<7.:return false
		stand(c,q,minf(room,12.),k)
		return true,.04,61)
	c.beside([12.,12.],4,2.8,func(q,room,k):
		if room<9.:return false
		statue(c,q,minf(room,16.),k)
		return true,.4,61)
	c.beside([19.,10.],3,2.8,func(q,room,k):
		if room<8.:return false
		screen(c,q,minf(room,13.),k)
		return true,.7,61)
	c.beside([11.,11.],5,2.8,func(q,room,k):
		if room<12.:return false
		laser(c,q,minf(room,24.),k)
		return true,.55,61)
	c.beside([16.,14.],6,4.,func(q,room,k):
		if room<9.:return false
		burst(c,q,minf(room,17.),k)
		return true,.85,61)
	var n=[0]
	c.pack([[24.,12.],[14.,12.],[10.,8.]],2.8,2.8,.2,func(q,room):
		if room<3. or track.beyond(q.get_center())>36.:return false
		n[0]+=1
		var k=n[0]
		if q.size.x>23.:
			if room<6.:return false
			stand(c,q,minf(room,10.),k)
		elif q.size.x>13.:
			match k%4:
				0:
					if room<9.:return false
					burst(c,q,minf(room,14.),k)
				1:
					if room<8.:return false
					cup(c,q,minf(room,11.),k)
				2:camp(c,q,k)
				_:cars(c,q,k)
		elif k%3==0:fountain(c,q,minf(room,6.),k)
		elif k%3==1:pyre(c,q,k)
		else:crowd(c,q,k)
		return true)
	# Yol boyu ışık direkleri: renkli çubuk.
	c.along_road(15.,1.3,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.7):return
		var b=c.at(q)
		var col=NEON[i%6]
		b.box(p+Vector3.UP*.4,Vector3(.9,.8,.9),DARK)
		b.rod(p,p+Vector3.UP*4.6,.14,STEEL,6)
		Kit.glow(b,p+Vector3.UP*2.8-out*.18,Vector3(.24,3.2,.24),col,Basis(Vector3.UP.cross(out),Vector3.UP,out),1.6)
		b.box(p+Vector3.UP*4.7,Vector3(.6,.6,.6),GOLD,Basis(Vector3(1.,0.,1.).normalized(),.785))
		c.light(p+Vector3.UP*2.8-out*1.2,col.lerp(Color.WHITE,.45)*1.2)
		c.busy.append([q,1.1]))
	c.along_road(8.,2.1,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.3):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		match i%4:
			0,2:
				for k in 4:
					var o=p+t*Vector3(k*.8-1.2,0.,.24*(k%2))
					Stadium.fan(b,o,c.rng,-out)
					if k%2==0:
						b.rod(o+Vector3.UP*1.2,o+Vector3.UP*2.3,.03,STEEL,3)
						b.box(o+t*Vector3(.36,2.1,0.),Vector3(.7,.44,.05),NEON[(i+k)%6],t)
			1:
				# Yer fıskiyesi: kıvılcım.
				spark(b,p,2.6,NEON[i%6],i)
				c.light(p+Vector3.UP*1.8,NEON[i%6].lerp(Color.WHITE,.5))
			_:
				for k in 3:b.box(p+t*Vector3(k*1.1-1.1,.5,0.),Vector3(1.,1.,.3),[DARK,Color("f4f2ea")][k%2],t)
		c.busy.append([q,1.6]))
	c.sponsors(80.,2.,true)

# Işık kemerleri: yolun iki yanından yükselen parlak yay; yalnız düzlüklerde.
static func arches(c):
	var track=c.track
	var m=26.
	var i=0
	while m<track.last-14.:
		var calm=0.
		for k in 5:calm=maxf(calm,absf(track.bend_at(m+k*4.-8.)))
		if calm>.014:
			m+=6.
			continue
		var a=track.place(m,-(track.wall_at(m)+1.3))
		var e=track.place(m,track.wall_at(m)+1.3)
		var pa=L.xyz(a)
		var pe=L.xyz(e)
		var b=c.at(a.lerp(e,.5))
		var col=NEON[i%6]
		var had=pa
		var n=18
		var side=(pe-pa).normalized()
		for j in n:
			var u=(j+1)/float(n)
			var p=pa.lerp(pe,(1.-cos(u*PI))*.5)+Vector3.UP*8.6*sin(u*PI)
			b.rod(had,p,.2,DARK,5,-1.,false)
			var d=(p-had)
			var t=Basis(d.normalized(),d.normalized().cross(side.cross(Vector3.UP).normalized()).normalized()*-1.,side.cross(Vector3.UP).normalized())
			t.y=t.z.cross(t.x)
			Kit.glow(b,had.lerp(p,.5),Vector3(d.length()*.72,.34,.5),col if j%2==0 else NEON[(i+1)%6],t,1.7)
			had=p
		for q in [pa,pe]:
			b.box(q+Vector3.UP*.7,Vector3(1.4,1.4,1.4),NAVY)
			b.box(q+Vector3.UP*1.46,Vector3(1.6,.14,1.6),GOLD)
			c.light(q+Vector3.UP*2.6,col.lerp(Color.WHITE,.4)*1.3)
			c.busy.append([Vector2(q.x,q.z),1.8])
		i+=1
		m+=40.

static func spark(b,p:Vector3,h:float,col:Color,k:int):
	b.rod(p,p+Vector3.UP*.4,.4,DARK,8,.26)
	# Kıvılcım saçakları: dipten yelpaze açılıp uçta düşen çizgiler, ucu altın.
	for i in 13:
		var a=i*2.4+k
		var out=Vector3(cos(a),0.,sin(a))
		var r=h*(.1+.034*i)
		var had=p+Vector3.UP*.4
		for j in 4:
			var u=(j+1)/4.
			var e=p+out*r*u+Vector3.UP*(.4+h*(1.-.03*i)*(1.7*u-.95*u*u))
			var d=(e-had).normalized()
			var x=d.cross(Vector3.BACK).normalized()
			Kit.glow(b,had.lerp(e,.5),Vector3(.17,had.distance_to(e)*.8,.17),(col*.85 if j<3 else Color("ffc84a")),Basis(x,d,x.cross(d)),1.)
			had=e

# Dev kupa: kaide, kulplar, yıldız; altın ve gümüş.
static func cup(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=high/16.
	var col=GOLD if k%2==0 else SILVER
	b.box(o+Vector3.UP*.9*s,Vector3(9.,1.8,8.)*s,NAVY)
	b.box(o+Vector3.UP*2.2*s,Vector3(6.6,1.,6.)*s,DARK)
	Kit.words(b,["APEX","NO 1","CHAMPION"][k%3],o+Vector3(0.,1.,4.06)*s,1.2*s,GOLD,Basis.IDENTITY,1.)
	Balloons.lathe(b,o+Vector3.UP*2.7*s,[[0.,2.4*s],[.6*s,1.9*s],[1.6*s,.6*s],[3.*s,.6*s],[3.6*s,1.4*s],[5.*s,3.1*s],[8.4*s,3.7*s],[9.6*s,4.1*s],[9.9*s,4.1*s]],20,func(i,r):return col*([1.14,.96,.82,1.02][i%4])*(1.+.03*r))
	b.rod(o+Vector3.UP*12.5*s,o+Vector3.UP*12.54*s,3.8*s,col*.6,18)
	for e in [-1.,1.]:
		var had=o+Vector3(e*3.6,11.2,0.)*s
		for i in 8:
			var a=PI*(i+1)/8.
			var p=o+Vector3(e*(3.4+2.4*sin(a)),11.2-2.6*(1.-cos(a)),0.)*s
			b.rod(had,p,.36*s,col*1.04,7)
			had=p
	# Yıldız.
	var m=o+Vector3(0.,9.2,3.72)*s
	for i in 5:
		var a=PI*.5+TAU*i/5.
		var x=Vector3(cos(a),sin(a),0.)
		var l=Vector3(cos(a-.63),sin(a-.63),0.)*.42
		var r=Vector3(cos(a+.63),sin(a+.63),0.)*.42
		b.tri(m+l*1.7*s,m+x*1.7*s,m+r*1.7*s,NEON[k%6])
		b.tri(m,m+l*1.7*s,m+r*1.7*s,NEON[k%6])
	for i in 10:
		var a=TAU*i/10.
		Kit.glow(b,o+Vector3(cos(a)*3.4,2.76,sin(a)*3.)*s,Vector3(.5,.24,.5)*s,Color("fff0c0"),Basis.IDENTITY,1.5)
	for e in [-1.,1.]:spark(b,o+Vector3(e*5.6*s,0.,2.6),5.*s,NEON[(k+1)%6],k)
	c.light(o+Vector3(0.,6.*s,5.5),Color(1.3,1.1,.7)*1.4)
	c.light(o+Vector3(0.,2.,5.),NEON[k%6].lerp(Color.WHITE,.4))

# Tribün: iki kat, ışıklı basamak, bayraklar, üstünde ışık şeridi.
static func stand(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x-1.6
	var rows=6
	for i in rows:
		var y=.7+.74*i
		var z=q.size.y*.5-1.6-1.15*i
		b.box(o+Vector3(0.,y*.5,z),Vector3(w,y,1.16),NAVY*(1.+.1*(i%2)))
		Kit.glow(b,o+Vector3(0.,y+.02,z+.56),Vector3(w,.1,.08),NEON[(k+i/2)%6],Basis.IDENTITY,1.3)
		for j in int(w/.96):
			if (j*5+i*7+k)%11>8:continue
			Stadium.fan(b,o+Vector3(-w*.5+.5+j*.96,y,z),c.rng,Vector3.BACK)
	if high>8.:
		for x in 4:b.rod(o+Vector3(-w*.47+x*w*.313,0.,-q.size.y*.5+.8),o+Vector3(-w*.47+x*w*.313,high-.4,-q.size.y*.5+.8),.2,STEEL,6)
		b.box(o+Vector3(0.,high-.4,-q.size.y*.5+2.2),Vector3(w+.8,.3,3.6),DARK,Basis(Vector3.RIGHT,-.12))
		Kit.glow(b,o+Vector3(0.,high-.1,-q.size.y*.5+4.),Vector3(w+.8,.5,.16),NEON[(k+2)%6],Basis.IDENTITY,1.5)
	for e in [-1.,1.]:c.flag(o+Vector3(e*(w*.5+.3),0.,0.),7.,NEON[(k+int(e)+1)%6])
	for x in [-1.,1.]:c.light(o+Vector3(x*w*.28,5.,q.size.y*.5),Color(1.,.94,.84)*1.1)

# Şampiyon heykeli: kolunda kask, öbür elinde kupa.
static func statue(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=high/14.
	var col=[GOLD,Color("c07a4a"),SILVER][k%3]
	b.box(o+Vector3.UP*1.2*s,Vector3(6.4,2.4,5.4)*s,NAVY)
	b.box(o+Vector3.UP*2.5*s,Vector3(7.,.3,6.)*s,GOLD)
	Kit.words(b,["LEGEND","SIDEWAYS","KING"][k%3],o+Vector3(0.,1.3,2.76)*s,1.*s,GOLD,Basis.IDENTITY,1.)
	var m=o+Vector3.UP*2.6*s
	for e in [-1.,1.]:
		b.rod(m+Vector3(e*.8,0.,0.)*s,m+Vector3(e*.6,3.4,0.)*s,.62*s,col*.94,9,.72*s)
		b.box(m+Vector3(e*.85,.3,.4)*s,Vector3(1.,.6,1.8)*s,col*.86)
	Balloons.lathe(b,m+Vector3.UP*3.*s,[[0.,1.3*s],[1.4*s,1.2*s],[3.*s,1.8*s],[3.7*s,1.4*s],[4.*s,.6*s]],12,func(i,_r):return col*(1. if i%2==0 else .9))
	b.rod(m+Vector3(0.,4.,1.3)*s,m+Vector3(0.,6.4,1.6)*s,.2*s,col*1.2,5)
	Balloons.lathe(b,m+Vector3.UP*6.9*s,[[0.,.6*s],[.5*s,.9*s],[1.2*s,.9*s],[1.7*s,.1]],10,func(i,_r):return col*(1.06 if i%2==0 else .96))
	b.rod(m+Vector3(1.6,6.3,0.)*s,m+Vector3(2.6,8.6,.4)*s,.5*s,col,8,.4*s)
	Balloons.lathe(b,m+Vector3(2.6,8.8,.4)*s,[[0.,.7*s],[.4*s,.3*s],[.9*s,.3*s],[1.4*s,.9*s],[2.4*s,1.1*s]],10,func(i,_r):return GOLD*(1.1 if i%2==0 else .92))
	b.rod(m+Vector3(-1.6,6.3,0.)*s,m+Vector3(-2.2,4.2,.7)*s,.5*s,col,8)
	Balloons.lathe(b,m+Vector3(-1.9,3.2,1.4)*s,[[0.,.7*s],[.6*s,1.*s],[1.3*s,.8*s],[1.7*s,.1]],10,func(_i,_r):return NEON[k%6])
	b.box(m+Vector3(-1.9,3.9,2.3)*s,Vector3(1.2,.4,.3)*s,DARK)
	for i in 4:spark(b,o+Vector3([-4.2,4.2,-4.2,4.2][i]*s,0.,[-2.,-2.,3.,3.][i]),3.,NEON[(i+k)%6],i)
	c.light(o+Vector3(0.,5.*s,5.),Color(1.3,1.1,.8)*1.3)

# Dev pano: geri sayım, dama kenar.
static func screen(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var t=Basis(Vector3.RIGHT,-.36)
	var h=high*.56
	var p=o+Vector3(0.,high*.52,-1.6)
	for x in [-5.6,5.6]:Kit.lattice(b,o+Vector3(x,0.,-3.),o+Vector3(x,high*.8,-2.4),.8,STEEL)
	b.box(p,Vector3(16.4,h+.8,.6),DARK,t)
	Kit.glow(b,p+t.z*.34,Vector3(15.6,h,.08),NAVY,t,1.)
	Kit.words(b,["GRANDFINALE","3  2  1  GO","APEX","CHAMPIONS"][k%4],p+t*Vector3(0.,h*.12,.44),minf(h*.4,15./(9.*.8)),[Color("fff0c0"),NEON[1],NEON[2],NEON[0]][k%4],t,1.7)
	for i in 26:
		for r in 2:
			if (i+r)%2==0:Kit.glow(b,p+t*Vector3(-7.5+i*.6,-h*.32-r*.5,.42),Vector3(.58,.48,.04),Color("f4f4f0"),t,1.2)
	for i in 14:Kit.glow(b,p+t*Vector3(-7.8+i*1.2,h*.5+.2,.36),Vector3(.4,.4,.2),NEON[i%6],t,1.6)
	for i in 4:c.person(o+Vector3(-4.+i*2.6,0.,3.6),Basis(Vector3.UP,PI))
	c.light(p+Vector3(0.,-.6,4.),Color(.9,1.,1.3)*1.4)

# Lazer kulesi: kafes direk, dönen iki ışın.
static func laser(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var h=high*.55
	b.box(o+Vector3.UP*.5,Vector3(6.,1.,6.),NAVY)
	for e in [[-1.6,-1.6],[1.6,-1.6],[1.6,1.6],[-1.6,1.6]]:b.rod(o+Vector3(e[0],1.,e[1]),o+Vector3(e[0]*.4,h,e[1]*.4),.2,STEEL,6)
	for i in 5:
		var u=(i+.5)/5.
		var r=lerpf(1.6,.64,u)
		var y=1.+(h-1.)*u
		b.box(o+Vector3(0.,y,r),Vector3(r*2.,.16,.16),STEEL)
		b.box(o+Vector3(0.,y,-r),Vector3(r*2.,.16,.16),STEEL)
		Kit.glow(b,o+Vector3(0.,y,r+.12),Vector3(r*1.4,.2,.08),NEON[(k+i)%6],Basis.IDENTITY,1.5)
	b.rod(o+Vector3.UP*h,o+Vector3.UP*(h+1.4),1.2,DARK,12,.9)
	var node=Node3D.new()
	node.position=o+Vector3.UP*(h+1.)
	node.basis=Basis(Vector3.RIGHT,-PI*.5)
	c.add_child(node)
	var g=c.batch()
	for e in [-1.,1.]:
		g.box(Vector3(e*1.2,0.,0.),Vector3(1.2,.8,.8),DARK)
		Kit.glow(g,Vector3(e*4.4,0.,.5),Vector3(5.2,.16,.16),NEON[(k+int(e>0.)*2)%6],Basis(Vector3.UP,-e*.14),1.8)
	g.put(node,c.objects)
	c.spinners.append([node,.7 if k%2==0 else -.7])
	c.light(o+Vector3(0.,h*.6,3.),NEON[k%6].lerp(Color.WHITE,.4)*1.3)

# Havai fişek: ince direklerde patlamış ışık küresi, altında fırlatma düzeneği.
static func burst(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	b.box(o+Vector3(0.,.4,2.),Vector3(5.,.8,1.8),DARK)
	for i in 5:
		b.rod(o+Vector3(-1.8+i*.9,.8,2.),o+Vector3(-1.8+i*.9+.2*(i-2),2.,1.8),.24,NEON[(i+k)%6],8)
	for e in [[-3.4,.62,-2.,.9],[3.2,.8,-2.6,1.]]:
		var m=o+Vector3(e[0],high*e[1],e[2])
		var r=minf(3.6,high*.24)*e[3]
		var col=NEON[(k+int(e[0]>0.))%6]
		for i in 26:
			var y=1.-2.*(i+.5)/26.
			var a=i*2.4
			var d=Vector3(cos(a)*sqrt(1.-y*y),y,sin(a)*sqrt(1.-y*y))
			var x=d.cross(Vector3(.3,1.,.2)).normalized()
			var t=Basis(x,d,x.cross(d))
			Kit.glow(b,m+d*r*.6,Vector3(.12,r*.42,.12),col,t,1.8)
			Kit.glow(b,m+d*r-Vector3.UP*.2,Vector3(.24,.34,.24),Color("fff4c8") if i%2==0 else col,t,2.)
		for i in 5:Kit.glow(b,Vector3(m.x*.0+lerpf(o.x+e[0]*.3,m.x,(i+.4)/5.),lerpf(o.y+2.,m.y-r,(i+.4)/5.),lerpf(o.z+1.8,m.z,(i+.4)/5.)),Vector3(.12,.7,.12),Color("ffd890"),Basis.IDENTITY,1.4)
		c.light(m+Vector3(0.,-1.,2.),col.lerp(Color.WHITE,.3)*1.5)
	c.vents.append([o+Vector3(0.,2.2,2.),.4])

static func fountain(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	b.rod(o,o+Vector3.UP*.6,3.2,NAVY,18)
	b.rod(o+Vector3.UP*.6,o+Vector3.UP*.64,2.8,Color("2a7ab0"),18)
	for i in 7:
		var a=TAU*i/7.
		var p=o+Vector3(cos(a)*2.,.6,sin(a)*2.)
		for j in 5:
			var u=(j+.5)/5.
			Kit.glow(b,p.lerp(o+Vector3.UP*.8,u)+Vector3.UP*3.*sin(u*PI)*.8,Vector3(.16,.6,.16),NEON[(i+k)%6].lerp(Color("c8f0ff"),.5),Basis.IDENTITY,1.3)
	for j in 5:Kit.glow(b,o+Vector3.UP*(1.+j*.7),Vector3(.5-.07*j,.6,.5-.07*j),Color("d8f4ff"),Basis(Vector3.UP,j),1.4)
	c.light(o+Vector3(0.,2.6,3.),NEON[k%6].lerp(Color.WHITE,.4)*1.2)

static func pyre(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for i in 3:
		var p=o+Vector3(-3.+i*3.,0.,.6*(i%2))
		if i==1:Stadium.flame(c,p)
		else:spark(b,p,4.,NEON[(k+i)%6],i+k)
	c.light(o+Vector3(0.,2.8,2.),NEON[(k+1)%6].lerp(Color.WHITE,.4))

static func crowd(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for i in 14:
		var p=o+Vector3(-3.6+(i%7)*1.2,0.,-.9+int(i/7.)*1.6+.3*(i%2))
		Stadium.fan(b,p,c.rng,Vector3.BACK)
		if i%3==0:
			b.rod(p+Vector3.UP*1.2,p+Vector3.UP*2.6,.03,STEEL,3)
			b.box(p+Vector3(.4,2.3,0.),Vector3(.8,.5,.05),NEON[(i+k)%6])
	c.light(o+Vector3(0.,2.8,2.4),Color(1.,.9,.75)*.8)

# Sergi: turntable üstünde yarış arabaları, spot ışıklı.
static func cars(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for i in 2:
		var p=o+Vector3(-3.3+i*6.6,0.,0.)
		b.rod(p,p+Vector3.UP*.5,3.,NAVY,20)
		b.rod(p+Vector3.UP*.5,p+Vector3.UP*.56,2.8,DARK,20)
		for j in 12:
			var a=TAU*j/12.
			Kit.glow(b,p+Vector3(cos(a)*3.02,.3,sin(a)*3.02),Vector3(.3,.2,.3),NEON[(j+k)%6],Basis(Vector3.UP,-a),1.4)
		Kit.car(b,p+Vector3.UP*.56,Basis(Vector3.UP,.5+i*1.7+k),NEON[(k+i*2)%6]*.85,c.rng)
		c.light(p+Vector3(0.,3.4,2.),Color(1.1,1.05,.95))
	for i in 3:c.person(o+Vector3(-1.4+i*1.4,0.,4.4),Basis(Vector3.UP,PI))

static func camp(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var col=NEON[k%6]
	for i in 8:b.box(o+Vector3(-5.2+i*1.5,3.1,-1.),Vector3(1.5,.12,6.),col*.8 if i%2==0 else Color("f0eee6"),Basis(Vector3.RIGHT,.1))
	for x in [-5.6,5.6]:
		for z in [-3.6,1.8]:b.rod(o+Vector3(x,0.,z),o+Vector3(x,3.,z),.1,STEEL,5)
	Kit.car(b,o+Vector3(-1.,0.,2.),Basis(Vector3.UP,.14),col*.9,c.rng)
	for i in 4:b.rod(o+Vector3(3.4+.8*(i%2),0.,1.4+int(i/2.)*.9),o+Vector3(3.4+.8*(i%2),.9,1.4+int(i/2.)*.9),.36,DARK,10)
	for i in 3:c.person(o+Vector3(-4.4+i*3.6,0.,4.2),Basis.IDENTITY)
	c.light(o+Vector3(0.,2.6,3.),Color(1.,.94,.8))
