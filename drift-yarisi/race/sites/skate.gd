extends RefCounted
# Kaykay parkı: dev yarım borular, çeyrek rampalar, basamak ve korkuluklar, grafiti duvarları, dev
# sprey kutuları, dev teyp, dev kaykay ve ayakkabı, kaykaycılar, hoparlörler.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Balloons=preload("res://race/sites/balloons.gd")
const Beach=preload("res://race/sites/beach.gd")
const PAINT:=[Color("f2603a"),Color("f6b83a"),Color("2fa8a8"),Color("e84a88"),Color("7a5ad8"),Color("8ac84a")]
const GREY:=Color("b9b6b0")
const DARK:=Color("2c2a32")
const PLY:=Color("c89a62")
const TAGS:=["APEX","SEND IT","DRIFT","SKID","NO GRIP","SIDEWAYS","FULL LOCK"]

static func build(c):
	var track=c.track
	c.beside([28.,14.],4,2.6,func(q,room,k):
		if room<6.:return false
		pipe(c,q,minf(room,8.),k)
		return true,.15,61)
	c.beside([15.,13.],2,2.6,func(q,room,k):
		if room<10.:return false
		cans(c,q,minf(room,16.),k)
		return true,.4,61)
	c.beside([19.,10.],2,2.6,func(q,room,k):
		if room<8.:return false
		boombox(c,q,minf(room,12.),k)
		return true,.6,61)
	c.beside([18.,12.],2,2.6,func(q,room,k):
		if room<7.:return false
		if k==0:deck(c,q,minf(room,10.),k)
		else:shoe(c,q,minf(room,10.),k)
		return true,.85,61)
	c.beside([20.,8.],6,2.4,func(q,room,k):
		if room<5.:return false
		wall(c,q,minf(room,7.),k)
		return true,.3,31)
	c.beside([17.,13.],2,2.6,func(q,room,_k):
		if room<3.:return false
		Beach.bowl(c,q)
		return true,.75,41)
	var n=[0]
	c.pack([[20.,8.],[14.,11.],[10.,8.]],2.6,2.6,.24,func(q,room):
		if room<3. or track.beyond(q.get_center())>32.:return false
		n[0]+=1
		var k=n[0]
		if q.size.x>18.:
			if room>5. and k%2==0:wall(c,q,minf(room,6.6),k)
			else:return false
		elif q.size.x>12.:
			if room>12. and k%4==0:cans(c,q,minf(room,14.),k)
			elif k%2==0:stairs(c,q,k)
			else:quarter(c,q,k)
		elif k%3==0:rail(c,q,k)
		elif k%3==1 and room>4.6:van(c,q,k)
		else:tires(c,q,k)
		return true)
	c.along_road(24.,1.4,func(p,out,_i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.7):return
		var tall=clampf(c.headroom(Rect2(q-Vector2(2.,.6),Vector2(4.,1.2)))-.6,6.,12.)
		c.light(Kit.mast(c.at(q),p,-out,tall),Color(1.2,1.1,.95))
		c.busy.append([q,1.2]))
	c.along_road(9.,2.,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.3):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		match i%5:
			0:
				for k in 2:skater(c,p+t*Vector3(k*1.6-.8,0.,.3),t*Basis(Vector3.UP,.4*k),i+k,0.)
			1:
				b.box(p+Vector3.UP*.4,Vector3(3.,.8,.9),GREY,t)
				b.box(p+Vector3.UP*.82,Vector3(3.1,.1,1.),PAINT[i%6],t)
				skater(c,p+Vector3.UP*.87,t,i,0.)
			2:
				for k in 3:b.box(p+t*Vector3(k*.9-.9,.7,.1*k),Vector3(.8,1.4,.7),DARK,t)
				for k in 3:
					for y in [.4,1.]:b.rod(p+t*Vector3(k*.9-.9,y,.1*k)-out*.36,p+t*Vector3(k*.9-.9,y,.1*k)-out*.42,.26,PAINT[(i+k)%6],9)
			3:
				# Dizili küçük spreyler.
				for k in 5:can(b,p+t*Vector3(k*.62-1.24,0.,.16*(k%2)),.24,.8,PAINT[(i+k)%6])
			_:
				for k in 3:c.person(p+t*Vector3(k-1.,0.,.2),Basis(t.x,Vector3.UP,-out))
		c.busy.append([q,1.6]))
	c.sponsors(70.,1.7,true)

# Kaykaycı: çömelmiş, kolları açık. lean: rampadaki eğimi.
static func skater(c,p:Vector3,t:Basis,k:int,lean:float):
	var b=c.at(Vector2(p.x,p.z))
	var u=t*Basis(Vector3.BACK,lean)
	b.box(p+u*Vector3(0.,.18,0.),Vector3(1.5,.07,.42),PAINT[k%6],u)
	for x in [-.5,.5]:b.box(p+u*Vector3(x,.08,0.),Vector3(.18,.16,.44),Color("f2efe6"),u)
	var pants=[Color("39404c"),Color("6a5a44"),Color("2f5a7a")][k%3]
	for x in [-.4,.4]:b.rod(p+u*Vector3(x,.2,0.),p+u*Vector3(x*.4,.86,.1),.13,pants,5)
	b.box(p+u*Vector3(0.,1.14,.04),Vector3(.44,.62,.32),PAINT[(k+2)%6],u*Basis(Vector3.BACK,-.2))
	for x in [-1.,1.]:b.rod(p+u*Vector3(x*.2,1.36,.04),p+u*Vector3(x*.86,1.44+.12*x,.1),.08,PAINT[(k+2)%6]*.9,5)
	b.box(p+u*Vector3(.06,1.62,.04),Vector3(.28,.3,.28),Color("d09a74"),u)
	b.box(p+u*Vector3(.06,1.8,.04),Vector3(.32,.14,.34),PAINT[(k+4)%6],u)

static func can(b,p:Vector3,r:float,h:float,col:Color):
	b.rod(p,p+Vector3.UP*h*.72,r,col,12)
	b.rod(p+Vector3.UP*h*.72,p+Vector3.UP*h*.82,r,Color("d8dcde"),12,r*.5)
	b.rod(p+Vector3.UP*h*.82,p+Vector3.UP*h,r*.34,Color("f2efe6"),8)
	b.rod(p+Vector3.UP*h*.02,p+Vector3.UP*h*.07,r*1.04,Color("d8dcde"),12,-1.,false)

# Yarım boru: iki karşılıklı kavis, üstte sahanlık, boruda kaykaycılar.
static func pipe(c,q:Rect2,high:float,k:int):
	var p=q.get_center()
	var b=c.at(p)
	var o=L.xyz(p)
	var w=q.size.x-2.
	var d=q.size.y-3.
	var h=clampf(high*.6,3.4,4.8)
	var col=[Color("5a7a98"),PLY,Color("8a6aa8")][k%3]
	var flat=w*.5-h-3.
	var prof=[]
	for i in 8:
		var a=PI*.5*i/7.
		prof.append(Vector2(flat+h*sin(a),h*(1.-cos(a))+.16))
	for s in [-1.,1.]:
		for i in 7:
			var u=prof[i]
			var v=prof[i+1]
			var tone=col*(1.12-.05*i)
			var a=[o+Vector3(s*u.x,u.y,d*.5),o+Vector3(s*v.x,v.y,d*.5),o+Vector3(s*v.x,v.y,-d*.5),o+Vector3(s*u.x,u.y,-d*.5)]
			if s>0.:b.quad(a[0],a[3],a[2],a[1],tone)
			else:b.quad(a[0],a[1],a[2],a[3],tone*1.06)
			# Yan yüz: tahta iskelet.
			var f=[o+Vector3(s*u.x,0.,d*.5),o+Vector3(s*v.x,0.,d*.5)]
			if s>0.:b.quad(a[0],a[1],f[1],f[0],PLY*(.8+.06*(i%2)))
			else:b.quad(f[0],f[1],a[1],a[0],PLY*(.8+.06*(i%2)))
			if i==3:b.quad(a[0]+Vector3.UP*.02,a[0]+Vector3.UP*.02,a[1]+Vector3.UP*.02,a[1]+Vector3.UP*.02,col)
		var x=flat+h
		b.box(o+Vector3(s*(x+1.3),(h+.16)*.5,0.),Vector3(2.6,h+.16,d),PLY*.9)
		b.box(o+Vector3(s*(x+1.3),h+.2,0.),Vector3(2.7,.12,d+.1),PLY*1.2)
		b.rod(o+Vector3(s*x,h+.2,-d*.5),o+Vector3(s*x,h+.2,d*.5),.12,Color("e2e6e8"),7)
		for i in 5:b.rod(o+Vector3(s*(x+2.5),h+.2,-d*.5+d*i/4.),o+Vector3(s*(x+2.5),h+1.3,-d*.5+d*i/4.),.07,PAINT[(k+1)%6],5)
		b.rod(o+Vector3(s*(x+2.5),h+1.3,-d*.5),o+Vector3(s*(x+2.5),h+1.3,d*.5),.07,PAINT[(k+1)%6],5)
		b.box(o+Vector3(s*(x+1.3),h*.5,d*.5+.04),Vector3(2.,h*.8,.06),PAINT[(k+3)%6])
		skater(c,o+Vector3(s*(x+1.2),h+.26,d*.2*s),Basis.IDENTITY,k+int(s),0.)
	b.box(o+Vector3.UP*.1,Vector3(flat*2.,.16,d),col*1.14)
	Kit.words(b,TAGS[k%7],o+Vector3(0.,.2,0.),minf(3.4,flat*2./(TAGS[k%7].length()*.8)),Color("f2efe6"),Basis(Vector3.RIGHT,-PI*.5))
	var u=prof[5]
	skater(c,o+Vector3(u.x-.2,u.y+.1,-1.),Basis.IDENTITY,k+2,1.)
	skater(c,o+Vector3(-prof[4].x,prof[4].y+.1,1.6),Basis.IDENTITY,k+3,-.9)
	c.light(o+Vector3(0.,4.,2.),Color(1.,.96,.88))

# Üç dev sprey kutusu, biri devrik; önünde boya izi.
static func cans(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=minf(high/14.,1.1)
	for i in 2:
		var p=o+Vector3(-3.4+i*4.6,0.,-1.+.8*i)*s
		var h=(13.-3.*i)*s
		var r=(2.-.2*i)*s
		var col=PAINT[(k+i*2)%6]
		b.rod(p,p+Vector3.UP*h*.7,r,Color("dfe3e4"),16)
		b.rod(p+Vector3.UP*h*.1,p+Vector3.UP*h*.62,r*1.02,col,16,-1.,false)
		for j in 7:
			# Etikette zikzak.
			b.box(p+Vector3(-1.5+j*.5,h*.3+(.5 if j%2==0 else -.1),0.)*Vector3(s,1.,1.)+Vector3(0.,0.,sqrt(maxf(.1,r*r-pow((-1.5+j*.5)*s,2.)))+.06),Vector3(.7*s,.34,.1),Color("f6f2e6"),Basis(Vector3.BACK,.8 if j%2==0 else -.8))
		Kit.words(b,["APEX","SPRAY"][i],p+Vector3(0.,h*.5,r+.1),.95*s,Color("f6f2e6"))
		b.rod(p+Vector3.UP*h*.7,p+Vector3.UP*h*.8,r,Color("b8bec2"),16,r*.6)
		b.rod(p+Vector3.UP*h*.8,p+Vector3.UP*h*.95,r*.4,col if i==0 else Color("f6f2e6"),12)
		b.box(p+Vector3(0.,h*.9,r*.4),Vector3(.3,.3,.3)*s,DARK)
	var d=o+Vector3(3.6,1.6,3.4)*s
	var t=Basis(Vector3.UP,.4)
	var col=PAINT[(k+5)%6]
	b.rod(d-t.x*3.*s,d+t.x*2.6*s,1.5*s,col,14)
	b.rod(d+t.x*2.6*s,d+t.x*3.3*s,1.5*s,Color("b8bec2"),14,.8*s)
	b.rod(d+t.x*3.3*s,d+t.x*3.9*s,.5*s,Color("f6f2e6"),10)
	for i in 6:b.rod(d+t*Vector3(4.2+.5*(i%3),-1.55,.7*(i-2.))*s,d+t*Vector3(4.2+.5*(i%3),-1.5,.7*(i-2.))*s,(1.1-.13*i)*s,col*1.1,10)
	c.light(o+Vector3(0.,3.,5.),PAINT[k%6].lerp(Color.WHITE,.6))

# Dev teyp: iki hoparlör, kaset kapağı, ışıklı göstergeler, anten.
static func boombox(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=minf(high/11.,1.05)
	var t=Basis(Vector3.RIGHT,-.24)
	var at=func(x:float,y:float,z:float)->Vector3:return o+t*Vector3(x,y,z)*s
	b.box(at.call(0.,4.,0.),Vector3(16.,7.6,3.6)*s,Color("3a3c46"),t)
	b.box(at.call(0.,4.,1.84),Vector3(15.4,7.,.1)*s,Color("c8ccd0"),t)
	for x in [-5.,5.]:
		b.rod(at.call(x,3.8,1.8),at.call(x,3.8,2.1),2.6*s,DARK,20)
		b.rod(at.call(x,3.8,2.),at.call(x,3.8,2.2),2.1*s,Color("5a5e68"),20,1.*s)
		b.rod(at.call(x,3.8,2.1),at.call(x,3.8,2.4),.9*s,PAINT[k%6],12)
		for i in 12:
			var a=TAU*i/12.
			Kit.glow(b,at.call(x+cos(a)*2.72,3.8+sin(a)*2.72,2.),Vector3(.7,.2,.2)*s,PAINT[(k+1)%6],t*Basis(Vector3.BACK,a+PI*.5),1.)
	b.box(at.call(0.,3.,1.95),Vector3(4.,2.6,.2)*s,DARK,t)
	b.box(at.call(0.,3.,2.08),Vector3(3.4,2.,.1)*s,Color("e8e0cc"),t)
	for x in [-.8,.8]:b.rod(at.call(x,3.,2.1),at.call(x,3.,2.24),.5*s,DARK,10)
	for i in 9:
		for y in 1+[2,3,1,3,2,3,1,2,3][(i+k)%9]:Kit.glow(b,at.call(-1.8+i*.45,5.2+y*.36,1.96),Vector3(.32,.26,.1)*s,[PAINT[5],PAINT[1],PAINT[0]][mini(2,y)],t,1.)
	for i in 6:b.box(at.call(-3.+i*1.2,8.,.6),Vector3(.8,.5,.8)*s,PAINT[(i+k)%6],t)
	for x in [-6.6,6.6]:b.box(at.call(x,8.6,-.6),Vector3(.6,2.,.6)*s,DARK,t)
	b.box(at.call(0.,9.5,-.6),Vector3(13.8,.6,.8)*s,DARK,t)
	b.rod(at.call(7.,7.8,-1.),at.call(9.4,12.,-1.),.08*s,Color("d8dcde"),5)
	for i in 3:c.person(o+Vector3(-3.+i*3.,0.,3.4),Basis.IDENTITY)
	c.light(o+Vector3(0.,4.,6.),PAINT[(k+1)%6].lerp(Color.WHITE,.4)*1.2)

# Dev kaykay, bir ucu rampaya dayalı: altındaki resim görünür.
static func deck(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=minf(high/8.4,1.1)
	var t=Basis(Vector3.BACK,.2)*Basis(Vector3.RIGHT,.62)
	var m=o+Vector3(0.,4.,0.)*s
	var n=9
	for i in n:
		var u=i/float(n-1)*2.-1.
		var x=u*6.6
		var y=(.5+1.5*(absf(u)-.72)/.28*.8 if absf(u)>.72 else .5)
		var w=4.*(1. if absf(u)<.8 else .72)
		b.box(m+t*Vector3(x,y,0.)*s,Vector3(1.72,.3,w)*s,DARK,t*Basis(Vector3.BACK,(0. if absf(u)<.72 else signf(u)*.5)))
		b.box(m+t*Vector3(x,y,0.)*s+t.y*.17*s,Vector3(1.7,.08,w*.96)*s,PAINT[(i+k)%6],t*Basis(Vector3.BACK,(0. if absf(u)<.72 else signf(u)*.5)))
	for x in [-3.6,3.6]:
		b.box(m+t*Vector3(x,-.3,0.)*s,Vector3(1.2,1.,1.)*s,Color("b8bec2"),t)
		b.rod(m+t*Vector3(x,-.7,-2.)*s,m+t*Vector3(x,-.7,2.)*s,.26*s,Color("d8dcde"),7)
		for z in [-1.8,1.8]:b.rod(m+t*Vector3(x,-.7,z-.5)*s,m+t*Vector3(x,-.7,z+.5)*s,.9*s,Color("f6e8b8"),14)
	b.box(o+Vector3(5.,2.2,-2.)*s,Vector3(3.,4.4,3.)*s,GREY)
	Kit.words(b,"APEX",o+Vector3(5.,2.4,-.44)*s,1.*s,PAINT[k%6])
	c.light(o+Vector3(0.,4.,5.),Color(1.,.95,.86))

# Dev spor ayakkabı.
static func shoe(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=minf(high/8.4,1.1)
	var red=PAINT[k%6]
	var white=Color("f2efe6")
	for i in 11:
		var x=-6.+i*1.2
		b.box(o+Vector3(x,.7,0.)*s,Vector3(1.22,1.4,4.6-.24*absf(i-3.)*(1. if i<3 else .3))*s,white)
		b.box(o+Vector3(x,.7,2.24-.1*maxf(0.,i-8.))*s,Vector3(1.22,.3,.3)*s,red)
	for i in 6:
		# Burun: basamaklı kubbe.
		b.box(o+Vector3(4.6-.3*i,1.4+.3*i,0.)*s,Vector3(3.4-.4*i,.5,3.8-.5*i)*s,white if i<4 else red)
	b.box(o+Vector3(-3.4,3.8,0.)*s,Vector3(5.,5.,3.8)*s,red)
	b.box(o+Vector3(0.6,2.8,0.)*s,Vector3(4.,3.,3.6)*s,red)
	b.box(o+Vector3(-3.4,6.4,0.)*s,Vector3(4.,.4,2.8)*s,DARK)
	b.box(o+Vector3(-.7,5.,0.)*s,Vector3(1.,4.4,2.2)*s,red*1.14,Basis(Vector3.BACK,.5))
	for i in 5:
		var p=o+Vector3(-.5+i*.62,5.6-i*.72,0.)*s
		b.box(p,Vector3(.26,.24,2.7)*s,white,Basis(Vector3.BACK,.5))
	b.rod(o+Vector3(-3.2,4.4,1.9)*s,o+Vector3(-3.2,4.4,2.)*s,1.1*s,white,16)
	b.rod(o+Vector3(-3.2,4.4,2.)*s,o+Vector3(-3.2,4.4,2.06)*s,.5*s,PAINT[(k+2)%6],5)
	for z in [-1.,1.]:b.rod(o+Vector3(-.6,6.2,z*.6)*s,o+Vector3(1.6,2.,z*2.4+.6)*s,.13*s,white,5)
	c.person(o+Vector3(7.4,0.,2.8),Basis.IDENTITY)
	c.light(o+Vector3(0.,4.,5.),Color(1.,.95,.86))

# Grafiti duvarı: kabarcık harfler, damlayan boya, oklar, taçlar.
static func wall(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var h=high-1.8
	var w=q.size.x-1.4
	var t=Basis(Vector3.RIGHT,-.34)
	var m=o+Vector3(0.,h*.5+.1,-1.)
	var back=[Color("d8d2c6"),Color("4a5a74"),Color("7a4a5a"),Color("3f6a6a")][k%4]
	b.box(m-t.z*.3,Vector3(w,h,.6),back,t)
	b.box(m+t*Vector3(0.,h*.5+.1,-.3),Vector3(w+.3,.24,.9),GREY,t)
	for i in 5:b.rod(o+Vector3(-w*.46+i*w*.23,0.,-3.),m+t*Vector3(-w*.46+i*w*.23,h*.2,-.6),.12,GREY*.8,5)
	for i in 9:
		var x=-w*.46+i*w*.115
		b.box(m+t*Vector3(x,h*(-.12+.3*sin(i*1.7+k)),.02),Vector3(2.6,1.2+.4*(i%3),.04),PAINT[(i+k)%6].lerp(back,.35),t*Basis(Vector3.BACK,.5*sin(i*2.3)))
	var text=TAGS[k%7]
	var tall=minf(h*.62,w*.9/(text.length()*.8))
	for e in [[-.14,-.14,DARK],[0.,0.,Color("f6f2e6")],[.05,.08,PAINT[(k+1)%6]]]:Kit.words(b,text,m+t*Vector3(e[0],e[1],.08+.05*absf(e[0]*10.)*(0. if e[2]==DARK else 1.)+(.06 if e[2]!=DARK else 0.)),tall,e[2],t)
	for i in 8:b.box(m+t*Vector3(-w*.36+i*w*.1,-h*.32-.2*(i%3),.1),Vector3(.13,.8+.4*(i%3),.05),PAINT[(k+1)%6],t)
	var s=m+t*Vector3(w*.4,h*.22,.12)
	for i in 3:b.tri(s+t*Vector3(-.8+i*.55,0.,0.),s+t*Vector3(-.52+i*.55,.8,0.),s+t*Vector3(-.25+i*.55,0.,0.),PAINT[1])
	b.box(s+t*Vector3(0.,-.14,0.),Vector3(1.7,.3,.04),PAINT[1],t)
	for i in 3:can(b,o+Vector3(-w*.3+i*.8,0.,1.8+.2*(i%2)),.24,.8,PAINT[(k+i)%6])
	# Merdivende boyayan biri.
	if k%2==0:c.person(o+Vector3(w*.24,0.,1.6),Basis(Vector3.UP,PI))
	c.light(o+Vector3(0.,3.4,3.),Color(1.,.94,.84)*.9)

static func stairs(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var col=PAINT[k%6]
	for i in 6:b.box(o+Vector3(0.,.16*(6-i),-3.+i*.7),Vector3(9.,.32*(6-i),.72),GREY*(1. if i%2==0 else .92))
	b.box(o+Vector3(0.,.98,-4.2),Vector3(12.,1.96,1.8),GREY)
	for x in [-5.3,5.3]:
		b.quad(o+Vector3(x-.7,1.98,-3.3),o+Vector3(x+.7,1.98,-3.3),o+Vector3(x+.7,.1,1.6),o+Vector3(x-.7,.1,1.6),col) if false else b.box(o+Vector3(x,1.,-.9),Vector3(1.4,.3,5.2),col,Basis(Vector3.RIGHT,.37))
	for x in [-1.8,1.8]:
		b.rod(o+Vector3(x,2.9,-3.6),o+Vector3(x,.9,1.7),.1,PAINT[(k+1)%6],6)
		for z in [[-3.6,2.,2.9],[-1.,.7,1.9],[1.6,0.,.94]]:b.rod(o+Vector3(x,z[1],z[0]),o+Vector3(x,z[2],z[0]),.08,PAINT[(k+1)%6],5)
	skater(c,o+Vector3(-1.8,2.3,-1.6),Basis(Vector3.UP,-PI*.5),k,-.36)
	skater(c,o+Vector3(3.2,0.,3.4),Basis(Vector3.UP,.4),k+1,0.)
	c.person(o+Vector3(-4.2,2.,-4.2),Basis.IDENTITY)

static func quarter(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var h=2.6
	var w=q.size.x-2.
	for i in 6:
		var a=PI*.5*i/6.
		var e=PI*.5*(i+1)/6.
		var y0=h*(1.-cos(a))+.1
		var y1=h*(1.-cos(e))+.1
		var z0=1.6-h*sin(a)
		var z1=1.6-h*sin(e)
		b.quad(o+Vector3(-w*.5,y0,z0),o+Vector3(-w*.5,y1,z1),o+Vector3(w*.5,y1,z1),o+Vector3(w*.5,y0,z0),PAINT[(k+i/2)%6].lerp(GREY,.3))
		for s in [-1.,1.]:b.box(o+Vector3(s*w*.5,y0*.5,(z0+z1)*.5),Vector3(.2,maxf(.2,y0),z0-z1+.02),PLY)
	b.box(o+Vector3(0.,(h+.1)*.5,1.6-h-1.),Vector3(w+.2,h+.1,2.),PLY*.9)
	b.rod(o+Vector3(-w*.5,h+.1,1.6-h),o+Vector3(w*.5,h+.1,1.6-h),.11,Color("e2e6e8"),6)
	for i in 6:b.rod(o+Vector3(-w*.5+w*i/5.,h,-2.9),o+Vector3(-w*.5+w*i/5.,h+1.1,-2.9),.07,DARK,4)
	b.rod(o+Vector3(-w*.5,h+1.1,-2.9),o+Vector3(w*.5,h+1.1,-2.9),.07,DARK,4)
	skater(c,o+Vector3(1.,1.7,-.9),Basis(Vector3.UP,PI*.5),k+1,-.7)
	skater(c,o+Vector3(-3.,h+.2,-2.1),Basis.IDENTITY,k+2,0.)

static func rail(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	b.box(o+Vector3(0.,.35,-1.),Vector3(7.,.7,1.6),GREY)
	b.box(o+Vector3(0.,.72,-.2),Vector3(7.,.1,.14),PAINT[k%6])
	b.rod(o+Vector3(-3.4,1.,1.6),o+Vector3(3.4,1.,1.6),.09,PAINT[(k+2)%6],6)
	for x in [-3.,0.,3.]:b.rod(o+Vector3(x,0.,1.6),o+Vector3(x,1.,1.6),.08,DARK,5)
	skater(c,o+Vector3(.6,1.04,1.6),Basis.IDENTITY,k,0.)

static func tires(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for i in 6:
		var p=o+Vector3(-2.6+(i%3)*2.6,0.,-1.2+int(i/3.)*2.2)
		for j in 2+(i+k)%3:
			b.rod(p+Vector3.UP*j*.42,p+Vector3.UP*(j*.42+.38),.9,PAINT[(i+j+k)%6],12)
			b.rod(p+Vector3.UP*(j*.42+.38),p+Vector3.UP*(j*.42+.4),.45,DARK,9)

# Boyalı minibüs, damında hoparlörler.
static func van(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var col=PAINT[k%6]
	b.box(o+Vector3(0.,1.7,-.4),Vector3(6.6,2.4,2.6),col)
	b.box(o+Vector3(0.,.6,-.4),Vector3(6.8,.4,2.5),DARK)
	b.box(o+Vector3(2.6,2.2,.92),Vector3(1.1,.9,.06),Color("24303a"))
	b.box(o+Vector3(3.32,2.1,-.4),Vector3(.06,1.,2.2),Color("24303a"))
	for x in [-2.,2.1]:b.rod(o+Vector3(x,.5,.7),o+Vector3(x,.5,1.),.52,DARK,11)
	for i in 5:b.box(o+Vector3(-2.6+i*.95,1.6+.4*sin(i*2.+k),.93),Vector3(1.1,.7,.05),PAINT[(k+1+i)%6],Basis(Vector3.BACK,.6*sin(i*3.)))
	Kit.words(b,"SKID",o+Vector3(-.8,1.8,.98),1.3,Color("f6f2e6"))
	for x in [-2.2,-.6]:
		b.box(o+Vector3(x,3.6,-.4),Vector3(1.4,1.4,1.2),DARK)
		b.rod(o+Vector3(x,3.6,.2),o+Vector3(x,3.6,.3),.5,GREY,10)
	for i in 2:c.person(o+Vector3(-1.6+i*2.2,0.,2.2),Basis.IDENTITY)
	c.light(o+Vector3(0.,2.8,2.6),Color(1.,.9,.8)*.8)
