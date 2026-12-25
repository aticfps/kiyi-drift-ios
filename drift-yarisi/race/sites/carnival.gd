extends RefCounted
# Karnaval: dev maskeler, tüylü geçit arabaları, rengârenk balkonlu evler, flama dizileri, davullar,
# tüylü dansçılar, konfeti topları, sahne.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Balloons=preload("res://race/sites/balloons.gd")
const PURPLE:=Color("7a3ab0")
const GREEN:=Color("1f9a5a")
const GOLD:=Color("f0b82c")
const PINK:=Color("ee3f8a")
const TEAL:=Color("1fb0b8")
const FIRE:=Color("f0602c")
const MIX:=[PURPLE,GREEN,GOLD,PINK,TEAL,FIRE]
const HOUSE:=[Color("e87a5a"),Color("5ab0b0"),Color("f0c45a"),Color("c86a9a"),Color("7a9ad8"),Color("8ab86a")]
const IRON:=Color("2a2a34")

static func build(c):
	var track=c.track
	c.beside([13.,10.],5,2.6,func(q,room,k):
		if room<9.:return false
		mask(c,q,minf(room,14.),k)
		return true,.1,61)
	c.beside([20.,10.],6,2.6,func(q,room,k):
		if room<7.:return false
		float_(c,q,minf(room,11.),k)
		return true,.3,61)
	c.beside([18.,12.],2,2.6,func(q,room,k):
		if room<7.:return false
		stage(c,q,minf(room,11.),k)
		return true,.75,61)
	c.beside([14.,12.],9,2.4,func(q,room,k):
		if room<8.:return false
		house(c,q,minf(room,13.),k)
		return true,.5,31)
	var n=[0]
	c.pack([[20.,10.],[14.,12.],[10.,8.],[6.6,6.]],2.4,2.,.32,func(q,room):
		if room<3. or track.beyond(q.get_center())>30.:return false
		n[0]+=1
		var k=n[0]
		if q.size.x>19.:
			if room<7. or k%3!=0:return false
			float_(c,q,minf(room,10.),k)
		elif q.size.x>13.:
			if room>7.:house(c,q,minf(room,12.),k)
			else:return false
		elif q.size.x>9.:
			if k%3==0 and room>7.:mask(c,q,minf(room,9.),k)
			elif k%3==1:drums(c,q,k)
			else:stall(c,q,k)
		elif k%2==0:troupe(c,q,k)
		else:cannon(c,q,k)
		return true)
	# Direkler arası flamalar, tepede renkli ampul.
	c.along_road(12.,1.3,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.6):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		b.rod(p,p+Vector3.UP*4.4,.11,[PURPLE,GREEN,GOLD][i%3],6)
		for s in [-1.,1.]:
			for k in 6:
				var a=p+t.x*s*(k*.55+.1)+Vector3.UP*(4.3-1.*sin(k*.34))
				var e=p+t.x*s*(k*.55+.65)+Vector3.UP*(4.3-1.*sin((k+1)*.34))
				b.rod(a,e,.03,IRON,3)
				var m=a.lerp(e,.5)
				var u=t.x*.22
				b.tri(m-u,m-Vector3.UP*.6-out*.24,m+u,MIX[(k+i)%6])
				b.tri(m+u,m-Vector3.UP*.6-out*.24,m-u,MIX[(k+i)%6])
		Kit.glow(b,p+Vector3.UP*4.6,Vector3(.5,.5,.5),MIX[i%6].lerp(Color.WHITE,.3),Basis(Vector3(1.,1.,0.).normalized(),.7),1.)
		c.light(p+Vector3.UP*3.4-out*1.,MIX[i%6].lerp(Color(1.,.86,.6),.6))
		c.busy.append([q,1.2]))
	c.along_road(7.,2.,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.2):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(out),Vector3.UP,out)
		match i%4:
			0,2:
				for k in 3:
					var o=p+t*Vector3(k*.9-.9,0.,.2*(k%2))
					c.person(o,Basis(t.x,Vector3.UP,-out))
					if k%2==0:b.box(o+t*Vector3(.3,1.8,-.1),Vector3(.5,.5,.06),MIX[(i+k)%6],t)
			1:dancer(b,p,Basis(t.x,Vector3.UP,-out),i)
			_:
				for k in 2:drum(b,p+t.x*(k*1.3-.6),.5,.9,MIX[(i+k)%6])
		c.busy.append([q,1.5]))
	c.sponsors(110.,1.4,true)

# Tüy yelpazesi: uçları kıvrık, iki renkli. t.z öne bakar.
static func plume(b,p:Vector3,t:Basis,n:int,r:float,spread:float,a:Color,e:Color):
	for i in n:
		var u=(i/float(n-1)-.5)*spread
		var d=t*Vector3(sin(u),cos(u),0.)
		var s=t*Vector3(cos(u),-sin(u),0.)*r*spread/n*.62
		var m=p+d*r*.62
		var tip=p+d*r+t.z*r*.1
		var col=a if i%2==0 else e
		for f in [1.,-1.]:
			b.tri(m-s*f,p,m+s*f,col*.86)
			b.tri(m+s*f,tip,m-s*f,col*1.08)
		b.box(p+d*r*.7+t.z*.05,Vector3(r*.1,r*.1,.05),GOLD,t*Basis(Vector3.BACK,-u+.785))

# Dev maske: yarısı bir, yarısı öbür renk, göz delikleri ışıklı, tepesinde tüyler.
static func mask(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var s=high/13.
	var t=Basis(Vector3.RIGHT,-.62)
	var m=o+Vector3(0.,4.8,-.4)*s
	var a=MIX[k%6]
	var e=MIX[(k+2)%6]
	b.box(o+Vector3(0.,.5,-.6),Vector3(8.4*s,1.,4.),PURPLE*.7)
	for i in 8:Kit.glow(b,o+Vector3((-3.6+i*1.03)*s,.6,1.44),Vector3(.32,.32,.1),MIX[i%6],Basis.IDENTITY,1.2)
	for x in [-2.4,2.4]:b.rod(o+Vector3(x*s,0.,-3.4),m+t*Vector3(x,0.,-.8)*s,.24*s,IRON,6)
	plume(b,m+t*Vector3(0.,1.4,-.5)*s,t,13,7.6*s,2.5,a,GOLD)
	plume(b,m+t*Vector3(0.,1.2,-.2)*s,t,11,5.4*s,2.1,e,Color("f6f0e4"))
	# Yüz: dilim dilim bombeli oval.
	var rows=9
	for j in rows:
		var y0=-3.6+j*.8
		var y1=y0+.8
		var w=func(y):return 3.2*sqrt(maxf(0.,1.-pow((y-.2)/4.2,2.)))*(1.-.12*maxf(0.,-y)/3.)
		for i in 8:
			var x0=i/4.-1.
			var x1=(i+1)/4.-1.
			var f=func(x,y):return m+t*Vector3(x*w.call(y),y,1.5*sqrt(maxf(0.,1.-x*x*.9-pow(y/5.4,2.))))*s
			b.quad(f.call(x0,y1),f.call(x1,y1),f.call(x1,y0),f.call(x0,y0),(a if i<4 else e)*(1. if (i+j)%2==0 else .95)) if false else b.quad(f.call(x0,y0),f.call(x1,y0),f.call(x1,y1),f.call(x0,y1),(a if i<4 else e)*(1. if (i+j)%2==0 else .95))
	var f=func(x:float,y:float,z:float)->Vector3:return m+t*Vector3(x,y,z)*s
	for x in [-1.,1.]:
		# Göz: badem delik, altın çerçeve; k çiftse gülen, tekse ağlayan.
		b.box(f.call(x*1.3,.8,1.3),Vector3(1.9,1.,.3)*s,GOLD,t*Basis(Vector3.BACK,x*.25))
		Kit.glow(b,f.call(x*1.3,.8,1.48),Vector3(1.5,.6,.1)*s,Color("fff2b0") if k%2==0 else Color("9af0ff"),t*Basis(Vector3.BACK,x*.25),1.)
		b.box(f.call(x*1.3,1.8,1.3),Vector3(1.9,.3,.3)*s,GOLD,t*Basis(Vector3.BACK,x*.45))
		b.rod(f.call(x*1.9,-.6,1.),f.call(x*1.9,-.6,1.3),.5*s,PINK,10)
		if k%2==1:b.box(f.call(x*1.2,-.3,1.4),Vector3(.3,.8,.1)*s,Color("9af0ff"),t)
	b.rod(f.call(0.,.6,1.3),f.call(0.,-.8,2.1),.3*s,GOLD,7,.5*s)
	for i in 7:
		var u=(i-3)/3.
		var y=-2.2+(.7*u*u if k%2==0 else -.7*u*u)
		b.box(f.call(u*1.4,y,1.24-.3*u*u),Vector3(.56,.4,.3)*s,Color("c8243a"),t*Basis(Vector3.BACK,(.5 if k%2==0 else -.5)*u))
	for i in 5:b.box(f.call(-1.6+i*.8,2.8-.12*absf(i-2.),1.),Vector3(.44,.44,.3)*s,[TEAL,PINK][i%2],t*Basis(Vector3.BACK,.785))
	for x in [-1.,1.]:
		for i in 3:b.box(f.call(x*(3.1+.2*i),-1.4-i*1.,.2),Vector3(.3,1.,.1)*s,MIX[(k+i)%6],t*Basis(Vector3.BACK,x*.3))
	c.light(o+Vector3(0.,3.,5.),Color(1.,.84,.6)*1.2)
	c.light(m+Vector3(0.,1.,4.*s),a.lerp(Color.WHITE,.5))

static func dancer(b,p:Vector3,t:Basis,k:int):
	var col=MIX[k%6]
	var skin=[Color("8a5a3c"),Color("c98f68"),Color("6a4430")][k%3]
	plume(b,p+t*Vector3(0.,1.,-.16),t*Basis(Vector3.RIGHT,-.5),9,1.7,3.6,col,GOLD)
	for s in [-1.,1.]:
		b.rod(p+t*Vector3(s*.16,0.,0.),p+t*Vector3(s*.12,.9,0.),.1,skin,5)
		b.rod(p+t*Vector3(s*.24,1.4,0.),p+t*Vector3(s*.8,1.7,.1),.08,skin,5)
	b.box(p+t*Vector3(0.,.94,0.),Vector3(.44,.3,.3),GOLD,t)
	b.box(p+t*Vector3(0.,1.24,0.),Vector3(.36,.4,.24),col,t)
	b.box(p+t*Vector3(0.,1.66,0.),Vector3(.26,.3,.26),skin,t)
	plume(b,p+t*Vector3(0.,1.76,0.),t*Basis(Vector3.RIGHT,-.4),5,.8,1.6,MIX[(k+2)%6],GOLD)

static func drum(b,p:Vector3,r:float,h:float,col:Color):
	b.rod(p+Vector3.UP*.1,p+Vector3.UP*h,r,col,12)
	for y in [.12,h-.12]:b.rod(p+Vector3.UP*y,p+Vector3.UP*(y+.12),r*1.08,GOLD,12,-1.,false)
	b.rod(p+Vector3.UP*h,p+Vector3.UP*(h+.04),r*.96,Color("f4ead4"),12)
	for i in 6:
		var a=TAU*i/6.
		b.rod(p+Vector3(cos(a)*r*1.03,.2,sin(a)*r*1.03),p+Vector3(cos(a+.5)*r*1.03,h-.1,sin(a+.5)*r*1.03),.03,Color("f4ead4"),3)

# Geçit arabası: k%3 tavus kuşu, soytarı başı, timsah.
static func float_(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x-3.
	var s=high/11.
	var way=1. if k%2==0 else -1.
	var a=MIX[k%6]
	var e=MIX[(k+3)%6]
	# Etekli kasa.
	b.box(o+Vector3(0.,1.1,0.),Vector3(w,1.5,6.),a)
	b.box(o+Vector3(0.,2.,0.),Vector3(w*.72,.8,4.6),e)
	for i in 11:
		var x=-w*.5+w*(i+.5)/11.
		b.rod(o+Vector3(x,1.5,3.02),o+Vector3(x,1.5,3.1),w/24.,GOLD if i%2==0 else e,10)
		Kit.glow(b,o+Vector3(x,.5,3.05),Vector3(.3,.3,.1),MIX[i%6].lerp(Color.WHITE,.3),Basis.IDENTITY,1.2)
	for x in [-w*.34,w*.34]:
		for z in [-2.6,2.6]:b.rod(o+Vector3(x,.45,z-.3),o+Vector3(x,.45,z+.3),.45,IRON,10)
	b.box(o+Vector3(way*(w*.5+.6),1.,0.),Vector3(1.6,1.6,2.6),IRON*1.4)
	Kit.glow(b,o+Vector3(way*(w*.5+1.42),.9,0.),Vector3(.06,.3,2.),Color("fff0c8"),Basis.IDENTITY,1.)
	match k%3:
		0:
			var t=Basis(Vector3.RIGHT,-.55)
			var m=o+Vector3(0.,2.6,-.6)
			plume(b,m,t,17,7.4*s,2.9,GREEN,TEAL)
			plume(b,m+t.z*.3,t,13,5.*s,2.5,PURPLE,TEAL)
			Balloons.lathe(b,m+Vector3(0.,-.2,.8),[[0.,.8*s],[1.2*s,1.4*s],[2.6*s,.9*s],[3.8*s,.44*s],[4.4*s,.5*s],[5.*s,.1]],12,func(i,_r):return TEAL*(1. if i%2==0 else .9))
			for x in [-1.,1.]:b.box(m+Vector3(x*.24*s,4.3*s,1.2),Vector3(.2,.24,.2)*s,Color("f6f2e6"))
			b.rod(m+Vector3(0.,4.1*s,1.2),m+Vector3(0.,3.8*s,1.9),.24*s,GOLD,5,.02)
			for i in 3:b.rod(m+Vector3(0.,4.7*s,.8),m+Vector3((i-1)*.6*s,5.9*s,.7),.08*s,GOLD,4,.2*s)
		1:
			var h=o+Vector3(0.,2.4,0.)
			Balloons.lathe(b,h,[[0.,1.*s],[.8*s,2.*s],[2.4*s,2.2*s],[3.6*s,1.5*s],[4.1*s,.1]],14,func(i,_r):return Color("f2dcc0")*(1. if i%2==0 else .96))
			for x in [-1.,1.]:
				b.box(h+Vector3(x*.8*s,2.5*s,1.94*s),Vector3(.6,.8,.3)*s,IRON)
				b.box(h+Vector3(x*.8*s,3.3*s,1.6*s),Vector3(.9,.2,.3)*s,PURPLE,Basis(Vector3.BACK,x*.3))
				b.rod(h+Vector3(x*1.2*s,1.5*s,1.7*s),h+Vector3(x*1.2*s,1.5*s,1.9*s),.4*s,PINK,9)
			b.rod(h+Vector3(0.,2.*s,2.*s),h+Vector3(0.,1.8*s,2.7*s),.4*s,FIRE,9,.5*s)
			for i in 5:b.box(h+Vector3((i-2)*.5*s,(1.-.0+.16*absf(i-2.))*s,1.86*s),Vector3(.52,.26,.2)*s,Color("c8243a"),Basis(Vector3.BACK,(i-2)*.22))
			for i in 3:
				var had=h+Vector3((i-1)*1.1*s,3.6*s,0.)
				for j in 4:
					var u=(j+1)/4.
					var p=h+Vector3((i-1)*(1.1+2.6*u)*s,(3.6+2.6*sin(u*2.4))*s,.5*u*s)
					b.rod(had,p,(.9-.2*j)*s,[PURPLE,GREEN,GOLD][i],8,(.7-.2*j)*s)
					had=p
				b.box(had,Vector3.ONE*.7*s,GOLD,Basis(Vector3(1.,1.,0.).normalized(),.8))
			for i in 9:
				var a0=PI*i/8.
				b.tri(h+Vector3(cos(a0)*1.2,.3,sin(a0)*1.2)*s+Vector3(-.4,0.,0.),h+Vector3(cos(a0)*2.8,-.4,sin(a0)*2.8)*s,h+Vector3(cos(a0)*1.2,.3,sin(a0)*1.2)*s+Vector3(.4,0.,0.),[PURPLE,GREEN,GOLD][i%3])
		_:
			for i in 9:
				var u=i/8.
				var p=o+Vector3(way*(-w*.44+w*.62*u),2.9+.5*sin(u*3.)*s,.3*sin(u*6.))
				var r=(.5+1.2*sin(u*2.6))*s
				Balloons.lathe(b,p-Vector3.UP*r*.6,[[0.,r],[r,r*1.05],[r*1.6,.6*r],[r*1.9,.05]],10,func(j,_r):return GREEN*(1. if (j+i)%2==0 else .86))
				b.tri(p+Vector3(-.4,r*1.1,0.),p+Vector3(.4,r*1.1,0.),p+Vector3(0.,r*1.9,.1),GOLD)
			var h=o+Vector3(way*w*.3,3.7,.3)
			b.box(h+Vector3(way*1.4,-.2,0.)*s,Vector3(4.2,.6,1.8)*s,GREEN)
			b.box(h+Vector3(way*1.4,1.1,0.)*s,Vector3(4.2,.6,1.8)*s,GREEN*1.1,Basis(Vector3.BACK,way*.3))
			for i in 6:b.box(h+Vector3(way*(-.2+i*.6),.26,.86)*s,Vector3(.24,.4,.16)*s,Color("f6f2e6"))
			for z in [-.6,.6]:
				b.box(h+Vector3(way*-.3,1.7,z)*s,Vector3(.8,.8,.7)*s,Color("f6f2e6"))
				b.box(h+Vector3(way*-.1,1.8,z+.2)*s,Vector3(.4,.4,.5)*s,IRON)
			b.rod(h+Vector3(way*-.8,1.9,0.)*s,h+Vector3(way*-.8,3.2,0.)*s,.7*s,PURPLE,12)
			b.rod(h+Vector3(way*-.8,1.9,0.)*s,h+Vector3(way*-.8,2.1,0.)*s,1.2*s,PURPLE*.8,12)
	for x in [-w*.38,w*.38]:dancer(b,o+Vector3(x,1.86,1.4),Basis.IDENTITY,k+int(x))
	for i in 3:c.person(o+Vector3(-w*.3+i*w*.3,0.,4.2),Basis(Vector3.UP,PI))
	c.light(o+Vector3(0.,3.4,5.),Color(1.,.82,.56)*1.3)
	c.light(o+Vector3(0.,6.,2.),e.lerp(Color.WHITE,.5))

# Balkonlu ev: dökme demir korkuluk, ışıklı panjurlu pencereler, sarkan flamalar, balkonda insanlar.
static func house(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var w=q.size.x-2.4
	var d=q.size.y-5.
	var h=high-1.6
	var col=HOUSE[(k*5+int(q.position.x))%6] if q.position.x>0. else HOUSE[(k*5+3)%6]
	var z=-1.2+d*.5
	b.box(o+Vector3(0.,h*.5,-1.2),Vector3(w,h,d),col)
	b.box(o+Vector3(0.,h+.3,-1.2),Vector3(w+.8,.6,d+.8),Color("f2ead8"))
	b.box(o+Vector3(0.,h+.62,-1.2),Vector3(w-.4,.1,d-.4),col*.6)
	for i in 4:b.box(o+Vector3(-w*.36+i*w*.24,h+.9,-1.2-d*.2),Vector3(.9,.7,.9),Color("8a4a3a"))
	var floors=2 if h<8. else 3
	var fh=h/floors
	for f in floors:
		for i in 4:
			var x=-w*.36+i*w*.24
			var y=f*fh+fh*.5
			Kit.glow(b,o+Vector3(x,y,z+.04),Vector3(1.1,fh*.6,.06),[Color("ffd88a"),Color("ffc070"),Color("ffe4a8")][(i+f+k)%3],Basis.IDENTITY,.5)
			for s in [-1.,1.]:b.box(o+Vector3(x+s*.8,y,z+.08),Vector3(.42,fh*.62,.12),HOUSE[(k+3)%6]*.7)
		if f>0:
			var y=f*fh+.1
			b.box(o+Vector3(0.,y,z+1.),Vector3(w+.4,.2,2.),Color("d8d0c0"))
			b.box(o+Vector3(0.,y+1.1,z+1.95),Vector3(w+.4,.1,.1),IRON)
			for i in 13:b.box(o+Vector3(-w*.5+w*i/12.,y+.55,z+1.95),Vector3(.07,1.1,.07),IRON)
			for i in 6:
				var x=-w*.42+w*.168*i
				var u=Vector3(w*.075,0.,0.)
				b.tri(o+Vector3(x,y,z+2.02)-u,o+Vector3(x,y-.9,z+2.2),o+Vector3(x,y,z+2.02)+u,[PURPLE,GREEN,GOLD][(i+f)%3])
			for i in 3:c.person(o+Vector3(-w*.3+i*w*.3,y+.1,z+1.4),Basis.IDENTITY)
			for i in 5:b.box(o+Vector3(-w*.4+i*w*.2,y+1.24,z+1.95),Vector3(.5,.3,.3),MIX[(i+k+f)%6])
	for x in [-w*.5,0.,w*.5]:b.rod(o+Vector3(x,0.,z+1.9),o+Vector3(x,(floors-1)*fh,z+1.9),.1,IRON,5)
	c.light(o+Vector3(0.,fh*.7,z+2.8),Color(1.,.8,.5))

static func stage(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	b.box(o+Vector3(0.,.7,-1.),Vector3(16.,1.4,7.),PURPLE*.6)
	for i in 16:Kit.glow(b,o+Vector3(-7.5+i,.9,2.54),Vector3(.4,.4,.1),MIX[i%6].lerp(Color.WHITE,.3),Basis.IDENTITY,1.2)
	var t=Basis(Vector3.RIGHT,-.4)
	var p=o+Vector3(0.,high*.52,-3.8)
	for i in 12:
		var a=PI*(i+.5)/12.
		var had=p+t*(Vector3(cos(PI*i/12.),sin(PI*i/12.),0.)*high*.56)
		var e=p+t*(Vector3(cos(PI*(i+1)/12.),sin(PI*(i+1)/12.),0.)*high*.56)
		b.tri(p,had,e,[PURPLE,GREEN,GOLD][i%3])
		b.tri(e,had,p,IRON)
		Kit.glow(b,p+t*(Vector3(cos(a),sin(a),0.02)*high*.57),Vector3(.5,.5,.3),Color("fff0c0"),t,1.2)
	b.box(p+t*Vector3(0.,-high*.1,-.1),Vector3(high*1.12,high*.24,.2),PURPLE,t)
	Kit.words(b,"CARNAVAL",p+t*Vector3(0.,-high*.09,.1),high*.13,GOLD,t,1.2)
	for i in 5:
		var x=-5.2+i*2.6
		if i%2==0:dancer(b,o+Vector3(x,1.4,.6),Basis.IDENTITY,i+k)
		else:
			drum(b,o+Vector3(x,1.4,.8),.6,1.,MIX[(i+k)%6])
			c.person(o+Vector3(x,1.4,-.4),Basis.IDENTITY)
	for s in [-1.,1.]:
		for j in 3:b.box(o+Vector3(s*7.2,2.+j*1.2,-1.4),Vector3(1.5,1.1,1.3),IRON)
	for i in 7:c.person(o+Vector3(-5.+i*1.7,0.,4.),Basis(Vector3.UP,PI))
	for i in 3:c.light(o+Vector3(-5.+i*5.,3.4,2.),[PINK,GOLD,TEAL][i].lerp(Color.WHITE,.4)*1.3)

static func drums(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for i in 4:
		var p=o+Vector3(-3.3+i*2.2,0.,.6*(i%2))
		drum(b,p+Vector3(0.,0.,.8),.7+.16*((i+k)%2),1.2,MIX[(i+k)%6])
		c.person(p+Vector3(0.,0.,-.5),Basis.IDENTITY)
	dancer(b,o+Vector3(-1.,0.,-2.2),Basis.IDENTITY,k)
	dancer(b,o+Vector3(2.,0.,-2.2),Basis.IDENTITY,k+1)
	c.light(o+Vector3(0.,2.6,2.),MIX[k%6].lerp(Color(1.,.86,.6),.6))

static func troupe(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	for i in 3:dancer(b,o+Vector3(-1.9+i*1.9,0.,.7*(i%2)-.3),Basis(Vector3.UP,.3*(i-1)),i+k)
	for i in 14:b.box(o+Vector3(sin(i*2.4)*2.6,.04,cos(i*3.1)*2.2),Vector3(.24,.04,.18),MIX[i%6],Basis(Vector3.UP,i))
	c.light(o+Vector3(0.,2.8,1.6),MIX[(k+1)%6].lerp(Color.WHITE,.5)*.8)

static func stall(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var a=MIX[k%6]
	b.box(o+Vector3(0.,.6,.8),Vector3(7.,1.2,1.4),a)
	for s in [-3.4,3.4]:
		for z in [-2.,1.6]:b.rod(o+Vector3(s,0.,z),o+Vector3(s,2.9,z),.09,GOLD,5)
	for i in 8:b.box(o+Vector3(-3.3+i*.94,3.,-.1),Vector3(.94,.1,4.6),a if i%2==0 else Color("f6f0e4"),Basis(Vector3.RIGHT,.14))
	for i in 6:
		var p=o+Vector3(-2.8+i*1.12,1.5,1.2)
		b.box(p,Vector3(.7,.44,.1),MIX[(i+k)%6],Basis(Vector3.RIGHT,-.5))
		for s in [-.16,.16]:b.box(p+Vector3(s,.04,.06),Vector3(.16,.12,.06),IRON,Basis(Vector3.RIGHT,-.5))
	c.person(o+Vector3(0.,0.,-.8),Basis.IDENTITY)
	for i in 2:c.person(o+Vector3(-1.4+i*2.6,0.,2.7),Basis(Vector3.UP,PI))
	c.light(o+Vector3(0.,2.2,2.4),Color(1.,.84,.54))

# Konfeti topu ve saçılan konfeti.
static func cannon(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var way=Vector3(.6 if k%2==0 else -.6,.8,.2).normalized()
	b.box(o+Vector3.UP*.4,Vector3(1.8,.8,1.4),MIX[k%6])
	for z in [-.8,.8]:b.rod(o+Vector3(0.,.6,z-.12),o+Vector3(0.,.6,z+.12),.7,GOLD,12)
	b.rod(o+Vector3.UP*.8,o+Vector3.UP*.8+way*2.,.5,MIX[(k+2)%6],12,.66)
	b.rod(o+Vector3.UP*.8+way*2.,o+Vector3.UP*.8+way*2.2,.74,GOLD,12)
	for i in 26:
		var u=.3+i*.09
		var p=o+Vector3.UP*.8+way*(2.2+u*1.4)+Vector3(sin(i*2.4)*u*.7,cos(i*1.7)*u*.4,cos(i*2.9)*u*.7)
		Kit.glow(b,p,Vector3(.24,.05,.16),MIX[i%6],Basis(Vector3(sin(i),1.,cos(i)).normalized(),i),.9)
	c.light(o+Vector3(0.,3.,1.4),Color(1.,.8,.6)*.8)
