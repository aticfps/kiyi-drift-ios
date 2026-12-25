extends RefCounted
# Dev atari salonu: ışıl ışıl oyun dolapları, tilt tamponları ve çelik toplar, piksel uzaylılar,
# kumanda kolu, jeton kuleleri, pençe makinesi, dökülen bloklar, rekor tablosu.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Toybox=preload("res://race/sites/toybox.gd")
const NEON:=[Color("ff3f8f"),Color("3fe0ff"),Color("ffe03f"),Color("7aff6a"),Color("b06aff"),Color("ff8a2f")]
const DARK:=Color("1c1a2c")
const STEEL:=Color("c4ccd6")
const GOLD:=Color("f0b83a")
# Kendi uzaylılarımız: satır satır delikli kart.
const ALIEN:=[
	["...##...","..####..",".######.","##.##.##","########",".#.##.#.","#......#",".#....#."],
	[".#....#.","..#..#..",".######.","##.##.##","########","#.####.#","#.#..#.#","...##..."],
	["..####..",".######.","########","#..##..#","########","..#..#..",".#.##.#.","#.#..#.#"],
	["...#....","..###...",".#####..","#######.","##.#.##.","#######.",".#.#.#..","#..#..#."]]

static func build(c):
	var rng=c.rng
	var track=c.track
	c.beside([13.,11.],9,2.6,func(q,room,k):
		if room<9.:return false
		cabinet(c,q,minf(room,17.),k)
		return true,.2,41)
	c.beside([26.,16.],2,2.6,func(q,room,k):
		if room<7.:return false
		table(c,q,minf(room,12.),k)
		return true,.55,61)
	c.beside([18.,10.],2,2.6,func(q,room,_k):
		if room<8.:return false
		scores(c,q,minf(room,14.))
		return true,.8,61)
	c.beside([11.,10.],3,2.6,func(q,room,k):
		if room<8.:return false
		claw(c,q,minf(room,13.),k)
		return true,.05,61)
	c.beside([12.,10.],3,2.6,func(q,room,k):
		if room<6.:return false
		stick(c,q,minf(room,10.),k)
		return true,.4,41)
	c.beside([9.,7.],8,2.4,func(q,room,k):
		if room<5.:return false
		alien(c,q,minf(room,9.),k)
		return true,.65)
	c.pack([[13.,11.],[11.,9.],[8.,7.],[6.,6.]],2.6,2.,.6,func(q,room):
		if track.beyond(q.get_center())>44. or room<2.6:return false
		var k=rng.randi()%24
		if q.size.x>12.:
			if room<8.:return false
			cabinet(c,q,minf(room,15.),k)
		elif q.size.x>10.:
			if room>7.5 and k%3==0:claw(c,q,minf(room,12.),k)
			elif room>5.6 and k%3==1:stick(c,q,minf(room,9.),k)
			else:bumpers(c,q,k)
		elif q.size.x>7.:
			if room>5. and k%3==0:alien(c,q,minf(room,8.),k)
			elif k%3==1:blocks(c,q,minf(room,7.),k)
			else:bumpers(c,q,k)
		elif k%2==0:coins(c,q,minf(room,6.),k)
		else:ball(c,q)
		return true)
	c.along_road(16.,1.4,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.8):return
		var b=c.at(q)
		var a=NEON[i%6]
		b.rod(p,p+Vector3.UP*.3,.6,DARK,10)
		b.rod(p,p+Vector3.UP*4.2,.16,STEEL,7)
		for y in 3:Kit.glow(b,p+Vector3.UP*(1.4+y),Vector3(.44,.2,.44),a,Basis.IDENTITY,1.)
		var had=b.tag
		b.tag=Vector2(Kit.LIGHT,.95)
		Toybox.ball(b,p+Vector3.UP*4.6,.56,a,Color.WHITE)
		b.tag=had
		c.light(p+Vector3.UP*4.2-out,Color(a.r,a.g,a.b)*1.1)
		c.busy.append([q,.8]))
	c.along_road(8.,2.1,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.3):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		match i%6:
			0:for k in 4:coin(b,p+Vector3.UP*(k*.26),.8)
			1,4:bumper(b,p,.9,NEON[(i/2)%6])
			2:for k in 3:c.person(p+t*Vector3(k-1.,0.,.2*(k%2)),Basis(t.x,Vector3.UP,-out))
			3:pixel(b,p+Vector3.UP*.1,.26,ALIEN[(i/6)%4],NEON[i%6],Basis(Vector3.UP.cross(-out),Vector3.UP,-out))
			_:Toybox.ball(b,p+Vector3.UP*.8,.8,STEEL,Color("eef4fa"))
		c.busy.append([q,1.4]))
	c.sponsors(90.,1.7,true)

static func frame(b,m:Vector3,w:float,h:float,col:Color,t:=Basis.IDENTITY):
	for s in [-1.,1.]:
		Kit.glow(b,m+t*Vector3(0.,s*h*.5,0.),Vector3(w,.18,.18),col,t,1.)
		Kit.glow(b,m+t*Vector3(s*w*.5,0.,0.),Vector3(.18,h,.18),col,t,1.)

# Delikli karttan ışıklı küpler; alt kenarı p'de.
static func pixel(b,p:Vector3,s:float,rows:Array,col:Color,t:=Basis.IDENTITY,deep:=1.):
	var n=rows.size()
	for j in n:
		var row:String=rows[j]
		var from=-1
		for i in row.length()+1:
			var on=i<row.length() and row[i]=="#"
			if on and from<0:from=i
			elif not on and from>=0:
				Kit.glow(b,p+t*Vector3(((from+i)*.5-row.length()*.5)*s,(n-j-.5)*s,0.),Vector3((i-from)*s*.96,s*.96,s*deep),col,t,.85)
				from=-1

static func coin(b,p:Vector3,r:float):
	b.rod(p,p+Vector3.UP*.22,r,GOLD,16)
	b.rod(p+Vector3.UP*.22,p+Vector3.UP*.25,r*.74,GOLD*1.16,14)

static func bumper(b,p:Vector3,r:float,col:Color):
	b.rod(p,p+Vector3.UP*r*.4,r*1.2,DARK,14)
	b.rod(p+Vector3.UP*r*.4,p+Vector3.UP*r*1.1,r*.7,Color("f4f0ff"),12)
	var had=b.tag
	b.tag=Vector2(Kit.LIGHT,.9)
	b.rod(p+Vector3.UP*r*1.1,p+Vector3.UP*r*1.5,r*1.3,col,16,r*1.1)
	b.tag=had
	b.rod(p+Vector3.UP*r*1.5,p+Vector3.UP*r*1.6,r*.7,Color.WHITE,12)
	b.rod(p+Vector3.UP*r*1.6,p+Vector3.UP*r*1.66,r*.4,col,10)

# Oyun dolabı: yan paneller, tente ışığı, ekranında ayrı bir oyun, kollar, jeton gözü.
static func cabinet(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())+Vector3(0.,0.,-.8)
	var s=high/15.
	var a=NEON[k%6]
	var z=NEON[(k+2)%6]
	var w=9.4*minf(s*1.1,1.)
	var side=[Color("c8324a"),Color("2f5fc8"),Color("2f9a6a"),Color("7a3fc0"),Color("e0862a"),Color("22222c")][k%6]
	b.box(o+Vector3(0.,2.6*s,-.6),Vector3(w,5.2*s,6.*s),DARK)
	b.box(o+Vector3(0.,9.*s,-1.8*s),Vector3(w,11.*s,3.6*s),DARK)
	for e in [-1.,1.]:
		b.box(o+Vector3(e*w*.5,2.8*s,-.4),Vector3(.5,5.6*s,6.6*s),side)
		b.box(o+Vector3(e*w*.5,9.6*s,-1.5*s),Vector3(.5,10.4*s,4.6*s),side)
		Kit.glow(b,o+Vector3(e*w*.5,9.6*s,.84*s),Vector3(.24,10.*s,.12),a,Basis.IDENTITY,1.)
	# Kumanda tablası.
	var t=Basis(Vector3.RIGHT,.24)
	var p=o+Vector3(0.,5.5*s,1.9*s)
	b.box(p,Vector3(w,.6*s,3.4*s),side*.8,t)
	for i in 2:
		var j=p+Vector3((-.32+.42*i)*w,.3*s,0.)
		b.rod(j,j+Vector3.UP*1.*s,.14*s,STEEL,6)
		Toybox.ball(b,j+Vector3.UP*1.2*s,.42*s,NEON[(k+i)%6],NEON[(k+i)%6])
		for e in 4:b.rod(j+Vector3(1.1+.7*(e%2),.0-.14*(e/2),.7*(e/2)-.2)*s,j+Vector3(1.1+.7*(e%2),.24-.14*(e/2),.7*(e/2)-.2)*s,.26*s,NEON[(k+e+1)%6],9)
	# Ekran.
	var m=o+Vector3(0.,9.2*s,.1*s)
	var sw=w-1.4
	var sh=5.6*s
	Kit.glow(b,m,Vector3(sw,sh,.14),Color("10183a"),Basis.IDENTITY,.7)
	screen(b,m+Vector3.BACK*.14,sw,sh,k)
	frame(b,m+Vector3.BACK*.06,sw+.3,sh+.3,z)
	# Tepe tabelası.
	var top=o+Vector3(0.,13.5*s,.5*s)
	Kit.glow(b,top,Vector3(w-.6,2.3*s,.5),z.lerp(DARK,.55),Basis.IDENTITY,.8)
	var name=["STAR RAID","DRIFT KING","MAZE","BLOCK FALL","TURBO","GALAXIA"][k%6]
	Kit.words(b,name,top+Vector3.BACK*.3,minf(1.5*s,1.5*s*(w-1.4)/Kit.width(name,1.5*s)),Color.WHITE if k%2==0 else a,Basis.IDENTITY,1.)
	frame(b,top+Vector3.BACK*.24,w-.5,2.3*s,a)
	for i in 5:Kit.glow(b,o+Vector3(0.,14.56*s,(-3.2+i*.6)*s),Vector3(w-1.2,.08,.2),a if i%2==0 else z,Basis.IDENTITY,.9)
	b.box(o+Vector3(0.,2.3*s,2.7*s),Vector3(w*.4,2.6*s,.2),Color("3a3a4a"))
	for e in [-1.,1.]:Kit.glow(b,o+Vector3(e*w*.09,2.7*s,2.84*s),Vector3(.7,.9,.1)*s,Color("ff7a3a"),Basis.IDENTITY,1.)
	for i in 3:c.person(o+Vector3(-1.6+i*1.6,0.,4.2),Basis(Vector3.UP,PI))
	c.light(o+Vector3(0.,4.,5.),Color(a.r,a.g,a.b)*1.2)

static func screen(b,m:Vector3,w:float,h:float,k:int):
	var u=h/9.
	match k%6:
		0,5:
			for j in 2:
				for i in 3:pixel(b,m+Vector3((i-1)*w*.3,h*(.02+.2*j),0.),u*.19,ALIEN[(j+k)%4],NEON[(j*2+k)%6],Basis.IDENTITY,.3)
			Kit.glow(b,m+Vector3(.1*w,-h*.38,0.),Vector3(u*1.4,u*.5,.05),NEON[3],Basis.IDENTITY,1.)
			Kit.glow(b,m+Vector3(.1*w,-h*.31,0.),Vector3(u*.4,u*.5,.05),NEON[3],Basis.IDENTITY,1.)
			for i in 3:Kit.glow(b,m+Vector3(.1*w,-h*(.2-.09*i),0.),Vector3(.1,u*.4,.05),Color.WHITE,Basis.IDENTITY,1.)
		1,4:
			# Ufka giden yol ve kırmızı araba.
			Kit.glow(b,m+Vector3(0.,h*.3,0.),Vector3(w*.98,h*.36,.02),Color("5a2f8a"),Basis.IDENTITY,.9)
			Kit.glow(b,m+Vector3(w*.2,h*.22,.01),Vector3(u*2.,u*1.4,.04),NEON[5],Basis.IDENTITY,1.)
			for i in 6:Kit.glow(b,m+Vector3(0.,h*(.08-.1*i),.02),Vector3(w*(.1+.14*i),h*.1,.04),Color("4a4a5a") if i%2==0 else Color("5a5a6c"),Basis.IDENTITY,.8)
			for i in 5:Kit.glow(b,m+Vector3(0.,h*(.05-.1*i),.05),Vector3(.1+.05*i,h*.05,.04),NEON[2],Basis.IDENTITY,1.)
			Kit.glow(b,m+Vector3(w*.12,-h*.3,.09),Vector3(u*2.2,u*.7,.05),NEON[0],Basis.IDENTITY,1.)
			Kit.glow(b,m+Vector3(w*.12,-h*.23,.09),Vector3(u*1.3,u*.6,.05),Color("cfe8ff"),Basis.IDENTITY,1.)
		2:
			for i in 5:
				Kit.glow(b,m+Vector3(0.,h*(.4-.2*i),0.),Vector3(w*(.9 if i%2==0 else .5),.12,.05),NEON[1],Basis.IDENTITY,1.)
				if i<4:Kit.glow(b,m+Vector3(w*(.45 if i%2==0 else -.25),h*(.3-.2*i),0.),Vector3(.12,h*.2,.05),NEON[1],Basis.IDENTITY,1.)
			for i in 7:Kit.glow(b,m+Vector3(w*(-.36+.12*i),h*.1,0.),Vector3(.2,.2,.05),NEON[2],Basis.IDENTITY,1.)
			pixel(b,m+Vector3(-w*.1,-h*.17,0.),u*.17,ALIEN[2],NEON[0],Basis.IDENTITY,.3)
		_:
			for i in 26:
				var x=i%8
				var y=int(i/8.)
				if (i*7+k)%5==0:continue
				Kit.glow(b,m+Vector3((x-3.5)*w*.11,-h*.42+y*h*.1,0.),Vector3(w*.1,h*.09,.05),NEON[(i*5+y)%6],Basis.IDENTITY,1.)
			for i in 4:Kit.glow(b,m+Vector3((mini(i,2)-1.)*w*.11,h*(.24 if i<3 else .34),0.),Vector3(w*.1,h*.09,.05),NEON[4],Basis.IDENTITY,1.)

# Eğik tilt masası: tamponlar, kanatçıklar, rampa, çelik top.
static func table(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x-3.
	var d=q.size.y-3.
	var t=Basis(Vector3.RIGHT,.16)
	var m=o+Vector3(0.,2.3,.4)
	for x in [-1.,1.]:
		for z in [-1.,1.]:
			var p=m+t*Vector3(x*w*.46,0.,z*d*.46)
			b.rod(Vector3(p.x,o.y,p.z),p,.4,STEEL,8)
	b.box(m-t.y*.4,Vector3(w,1.4,d),[Color("7a2f8a"),Color("2f4fa8")][k%2],t)
	b.box(m+t.y*.32,Vector3(w-1.,.06,d-1.),Color("20204a"),t)
	for s in [-1.,1.]:
		b.box(m+t*Vector3(s*w*.5,.5,0.),Vector3(.5,1.2,d),STEEL,t)
		b.box(m+t*Vector3(0.,.5,s*d*.5),Vector3(w,1.2,.5),STEEL,t)
	for i in 14:
		var a=i*2.4
		Kit.glow(b,m+t*Vector3(cos(a)*w*.4*sqrt(i/14.),.38,sin(a)*d*.38*sqrt(i/14.)),Vector3(1.1,.05,1.1),NEON[i%6],t*Basis(Vector3.UP,.785*(i%2)),.9)
	for i in 5:bumper(b,m+t*Vector3([-5.,0.,5.,-2.6,2.8][i]*w/23.,.34,[-3.,-3.8,-3.,-.6,-.6][i]*d/13.),1.05,NEON[(i+k)%6])
	for s in [-1.,1.]:
		b.box(m+t*Vector3(s*2.3,.8,d*.34),Vector3(3.4,.7,.7),Color("f4f0ff"),t*Basis(Vector3.UP,s*-.4))
		Kit.glow(b,m+t*Vector3(s*2.3,1.18,d*.34),Vector3(3.,.08,.4),NEON[0],t*Basis(Vector3.UP,s*-.4),1.)
		b.box(m+t*Vector3(s*w*.34,.8,d*.2),Vector3(4.2,.7,.6),NEON[(k+1)%6]*.8,t*Basis(Vector3.UP,s*-.7))
	Toybox.ball(b,m+t*Vector3(1.4,1.2,d*.12),.9,STEEL,Color("eef4fa"))
	# Yay ve arkadaki skor dolabı.
	b.rod(m+t*Vector3(w*.5-1.,.6,d*.5),m+t*Vector3(w*.5-1.,.6,d*.5+1.),.3,STEEL,8)
	Toybox.ball(b,m+t*Vector3(w*.5-1.,.6,d*.5+1.2),.5,NEON[0],NEON[0])
	var h=high-4.6
	if h>2.:
		var p=o+Vector3(0.,3.8+h*.5,-d*.5)
		b.box(p,Vector3(w*.8,h,1.4),DARK)
		Kit.glow(b,p+Vector3.BACK*.72,Vector3(w*.76,h*.9,.1),Color("3a1f6a"),Basis.IDENTITY,.7)
		Kit.words(b,"TILT" if h<4. else "MULTIBALL",p+Vector3(0.,h*.16,.82),h*.3,NEON[(k+2)%6],Basis.IDENTITY,1.)
		Kit.words(b,"8 450 120",p+Vector3(0.,-h*.26,.82),h*.18,NEON[5],Basis.IDENTITY,1.)
		frame(b,p+Vector3.BACK*.8,w*.78,h*.94,NEON[(k+4)%6])
	for x in [-1.,1.]:c.light(o+Vector3(x*w*.3,5.,3.),Color(NEON[(k+int(x))%6].r,NEON[(k+int(x))%6].g,NEON[(k+int(x))%6].b))

static func scores(c,q:Rect2,high:float):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var h=high-2.4
	for s in [-1.,1.]:Kit.lattice(b,o+Vector3(s*7.,0.,-1.),o+Vector3(s*7.,high-1.,-1.),1.,STEEL)
	var m=o+Vector3(0.,2.+h*.5,0.)
	b.box(m,Vector3(16.4,h,.7),DARK)
	Kit.words(b,"HIGH SCORE",m+Vector3(0.,h*.36,.42),h*.13,NEON[2],Basis.IDENTITY,1.)
	for i in 5:
		var y=h*(.18-.13*i)
		Kit.words(b,["1 AXL","2 KAI","3 ZED","4 MIA","5 REX"][i],m+Vector3(-4.6,y,.42),h*.085,NEON[(i+1)%6],Basis.IDENTITY,1.)
		Kit.words(b,["999 950","870 200","745 600","613 080","500 000"][i],m+Vector3(2.8,y,.42),h*.085,Color.WHITE,Basis.IDENTITY,1.)
	frame(b,m+Vector3.BACK*.4,16.,h-.3,NEON[1])
	for i in 6:Kit.glow(b,o+Vector3(-7.+i*2.8,high-.2,0.),Vector3(.5,.5,.5),NEON[i],Basis(Vector3.UP,.785),1.)
	for i in 5:c.person(o+Vector3(-4.+i*2.,0.,3.4+.4*(i%2)),Basis(Vector3.UP,PI))
	c.light(o+Vector3(0.,4.,5.),Color(.6,.9,1.)*1.2)

# Pençe makinesi: camlı dolapta oyuncaklar.
static func claw(c,q:Rect2,high:float,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())+Vector3(0.,0.,-.4)
	var a=NEON[k%6]
	var w=7.4
	var d=6.
	var y=high*.3
	var top=high*.82
	b.box(o+Vector3.UP*y*.5,Vector3(w,y,d),a.lerp(DARK,.25))
	b.box(o+Vector3(0.,y*.5,d*.5+.4),Vector3(w*.6,.6,1.),DARK)
	Toybox.ball(b,o+Vector3(-1.,y*.5+.8,d*.5+.4),.34,NEON[0],NEON[0])
	b.box(o+Vector3(w*.28,y*.4,d*.5+.04),Vector3(1.5,y*.5,.1),DARK)
	for x in [-1.,1.]:
		for z in [-1.,1.]:b.box(o+Vector3(x*w*.48,(y+top)*.5,z*d*.48),Vector3(.3,top-y,.3),STEEL)
	Kit.glow(b,o+Vector3(0.,(y+top)*.5,-d*.46),Vector3(w-.4,top-y,.1),Color("3a5aa0"),Basis.IDENTITY,.7)
	for i in 18:
		var p=o+Vector3(-w*.38+(i%6)*w*.15,y+.5+.8*(i/12),-1.8+1.6*((i/6)%3))
		if i%3==0:pixel(b,p-Vector3.UP*.4,.13,ALIEN[i%4],NEON[(i/3+k)%6],Basis.IDENTITY,2.)
		else:Toybox.ball(b,p,rng.randf_range(.46,.66),NEON[(i+k)%6],Color.WHITE)
	var m=o+Vector3(.6,top-1.8,.3)
	b.rod(m,Vector3(m.x,o.y+top,m.z),.1,STEEL,5)
	b.rod(m-Vector3.UP*.3,m+Vector3.UP*.2,.4,STEEL,9)
	for i in 3:
		var e=TAU*i/3.
		var u=Vector3(cos(e),0.,sin(e))
		b.rod(m-Vector3.UP*.2,m+u*.8-Vector3.UP*.8,.09,STEEL,4)
		b.rod(m+u*.8-Vector3.UP*.8,m+u*.3-Vector3.UP*1.5,.09,STEEL,4)
	b.box(o+Vector3.UP*(top+(high-top)*.5),Vector3(w+.4,high-top,d+.4),a.lerp(DARK,.25))
	pixel(b,o+Vector3(0.,high+.1,1.9),.42,ALIEN[(k+1)%4],Color.WHITE,Basis(Vector3.RIGHT,-PI*.5),.2)
	Kit.words(b,"LUCKY CLAW",o+Vector3(0.,(top+high)*.5,d*.5+.28),minf((high-top)*.5,1.),Color.WHITE,Basis.IDENTITY,1.)
	frame(b,o+Vector3(0.,(top+high)*.5,d*.5+.24),w+.2,high-top-.1,NEON[(k+2)%6])
	frame(b,o+Vector3(0.,(y+top)*.5,d*.5),w-.2,top-y,a)
	for i in 2:c.person(o+Vector3(-1.4+i*2.4,0.,d*.5+1.6),Basis(Vector3.UP,PI))
	c.light(o+Vector3(0.,y+1.8,d*.5+1.4),Color(.7,.8,1.)*1.2)

static func stick(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	b.box(o+Vector3.UP*.8,Vector3(q.size.x-1.6,1.6,q.size.y-2.),DARK)
	Kit.glow(b,o+Vector3(0.,1.3,q.size.y*.5-.96),Vector3(q.size.x-1.8,.16,.12),NEON[k%6],Basis.IDENTITY,1.)
	var p=o+Vector3(-2.2,1.6,-.4)
	b.rod(p,p+Vector3.UP*.5,1.7,Color("3a3a4a"),14,1.1)
	var e=p+Vector3(.9,high-3.4,0.)
	b.rod(p+Vector3.UP*.3,e,.42,STEEL,9)
	Toybox.ball(b,e+Vector3(.1,.7,0.),1.4,[NEON[0],Color("e03a3a"),NEON[1]][k%3],[NEON[0],Color("e03a3a"),NEON[1]][k%3]*1.1)
	var had=b.tag
	for i in 4:
		var m=o+Vector3(1.4+2.1*(i%2),1.6,-1.6+2.3*(i/2))
		b.rod(m,m+Vector3.UP*.3,1.,Color("3a3a4a"),12)
		b.tag=Vector2(Kit.LIGHT,.9)
		b.rod(m+Vector3.UP*.3,m+Vector3.UP*.7,.78,NEON[(k+i)%6],12,.7)
		b.tag=had
	Kit.words(b,"INSERT COIN",o+Vector3(0.,.66,q.size.y*.5-.96),.62,NEON[(k+2)%6],Basis.IDENTITY,1.)
	c.light(o+Vector3(0.,3.4,4.4),Color(1.,.7,.9))

static func alien(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var a=NEON[k%6]
	var s=minf((high-1.6)/8.,.86)
	b.box(o+Vector3(0.,.25,-1.2),Vector3(7.4,.5,5.),DARK)
	Kit.glow(b,o+Vector3(0.,.52,-1.2),Vector3(6.8,.06,4.4),a.lerp(DARK,.75),Basis.IDENTITY,.9)
	# Uzaylı havada hafifçe salınır.
	var node=Node3D.new()
	node.position=o+Vector3.UP*1.1
	c.add_child(node)
	var g=c.batch()
	pixel(g,Vector3.ZERO,s,ALIEN[k%4],a,Basis(Vector3.RIGHT,-.62),1.2)
	g.put(node,c.objects)
	c.waves.append([node,k*1.1,.07,node.position.y])
	c.light(o+Vector3(0.,3.4,3.4),Color(a.r,a.g,a.b)*1.2)

static func bumpers(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	bumper(b,o+Vector3(-2.,0.,-1.),1.2,NEON[k%6])
	bumper(b,o+Vector3(1.9,0.,-.8),1.,NEON[(k+1)%6])
	bumper(b,o+Vector3(0.,0.,1.7),.86,NEON[(k+3)%6])
	Toybox.ball(b,o+Vector3(2.6,.7,1.8),.7,STEEL,Color("eef4fa"))
	c.light(o+Vector3(0.,2.6,1.4),Color(NEON[k%6].r,NEON[k%6].g,NEON[k%6].b)*.8)

# Dört küplük bloklar, üst üste düşmüş.
static func blocks(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=1.15
	var forms=[[[0,0],[1,0],[2,0],[2,1]],[[3,0],[4,0],[3,1],[4,1]],[[0,1],[1,1],[1,2],[0,2]],[[2,2],[3,2],[4,2],[3,3]]]
	for f in 4:
		var col=NEON[(f+k)%6]
		for e in forms[f]:
			if (e[1]+1)*s>high:continue
			var p=o+Vector3((e[0]-2.)*s,(e[1]+.5)*s,0.)
			b.box(p,Vector3.ONE*s*.96,col*.74)
			Kit.glow(b,p+Vector3.BACK*s*.49,Vector3(s*.7,s*.7,.06),col,Basis.IDENTITY,.8)
	c.light(o+Vector3(0.,2.6,2.6),Color(.9,.8,1.)*.7)

static func coins(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for i in 3:
		var p=o+Vector3([-1.4,1.3,.1][i],0.,[-.6,-.8,1.4][i])
		for e in int((high-.6)*[.9,.6,.4][(i+k)%3]/.27):coin(b,p+Vector3(.08*sin(e*2.),e*.27,.08*cos(e*3.)),1.1)

static func ball(c,q:Rect2):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	b.rod(o,o+Vector3.UP*.4,2.,DARK,14)
	Kit.glow(b,o+Vector3.UP*.44,Vector3(2.4,.08,2.4),NEON[1],Basis(Vector3.UP,.785),1.)
	Toybox.ball(b,o+Vector3.UP*2.,1.7,STEEL,Color("eef4fa"))
