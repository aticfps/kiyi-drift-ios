extends RefCounted
# Lunapark: dönme dolap, atlıkarınca, hız treni, sirk çadırı, büfeler, renkli ampuller.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const HUE:=[Color("e0432f"),Color("f3b83a"),Color("2f9fb8"),Color("e86fa8"),Color("5fb85a"),Color("8a6fd8")]
const CREAM:=Color("f3efe2")

static func build(c):
	var rng=c.rng
	var track=c.track
	c.beside([22.,9.],3,2.6,func(q,room,_k):
		if room<17.:return false
		wheel(c,q,minf(room,24.))
		return true,.2)
	c.beside([30.,18.],2,2.6,func(q,room,_k):
		if room<9.:return false
		coaster(c,q,minf(room,12.))
		return true,.45)
	c.beside([20.,17.],3,2.6,func(q,room,k):
		if room<10.:return false
		bigtop(c,q,minf(room,13.),k+1)
		return true,.7)
	c.beside([13.,13.],9,2.4,func(q,room,k):
		if room<6.4:return false
		if k%3==0:carousel(c,q)
		elif k%3==1:swings(c,q,minf(room,9.))
		else:cups(c,q)
		return true)
	c.beside([6.,6.],3,2.4,func(q,room,_k):
		if room<15.:return false
		drop(c,q,minf(room,19.))
		return true,.95)
	c.pack([[8.,6.],[6.,5.]],2.8,1.4,.55,func(q,room):
		if room<3.8 or track.beyond(q.get_center())>30.:return false
		booth(c,q,rng.randi()%5)
		return true)
	bulbs(c)
	c.sponsors(110.,1.5,true)
	# Kalabalık: tezgâhların arasında gezenler.
	for i in 260:
		var p=track.box.position+Vector2(rng.randf()*track.box.size.x,rng.randf()*track.box.size.y)
		if track.beyond(p)<2. or track.beyond(p)>24. or not c.empty(p,.5):continue
		for k in 1+rng.randi()%3:c.person(L.xyz(p+Vector2(k*.7,rng.randf()*.4)),Basis(Vector3.UP,rng.randf()*TAU))
		if i%9==0:balloons(c.at(p),L.xyz(p+Vector2(.4,.3)),rng)
		c.busy.append([p,1.])

# Ampul dizili direkler yolun iki yanında; aralarında renkli kordon.
static func bulbs(c):
	var rng=c.rng
	var tops={1.:[],-1.:[]}
	c.along_road(13.,1.4,func(p,out,i):
		var q=Vector2(p.x,p.z)
		var s=1. if out.dot(c.spot(c.track.first+(i+.5)*13.,0.).basis.z)>0. else -1.
		if not c.empty(q,.3):return
		var b=c.at(q)
		var col=HUE[i%6]
		for k in 5:b.rod(p+Vector3.UP*k*.94,p+Vector3.UP*(k+1)*.94,.1,col if k%2==0 else CREAM,6,-1.,false)
		Kit.glow(b,p+Vector3.UP*4.95,Vector3(.5,.5,.5),col.lerp(Color.WHITE,.35),Basis(Vector3.UP,.6),.8)
		tops[s].append([i,p+Vector3.UP*4.6,q])
		if i%2==0:c.light(p+Vector3.UP*4.4-out*1.6,col.lerp(Color(1.,.85,.6),.45))
		c.busy.append([q,.5]),true)
	for s in tops:
		for k in tops[s].size()-1:
			var a=tops[s][k]
			var z=tops[s][k+1]
			if z[0]-a[0]!=1 or a[1].distance_to(z[1])>19.:continue
			var b=c.at(a[2])
			for j in 7:
				var t=(j+.5)/7.
				var o=a[1].lerp(z[1],t)-Vector3.UP*sin(PI*t)*.7
				Kit.glow(b,o,Vector3(.2,.24,.2),HUE[(j+k)%6].lerp(Color.WHITE,.25),Basis.IDENTITY,.85)
				if j>0:b.rod(a[1].lerp(z[1],t-1./7.)-Vector3.UP*(sin(PI*(t-1./7.))*.7-.14),o+Vector3.UP*.14,.025,Kit.DARK,3,-1.,false)

# Dönme dolap: yüzü güneye. Tekerlek döner.
static func wheel(c,q:Rect2,high:float):
	var o=L.xyz(q.get_center())
	var b=c.at(q.get_center())
	var r=high*.5-1.2
	var hub=o+Vector3.UP*(r+1.8)
	b.box(o+Vector3.UP*.3,Vector3(21.,.6,8.),Color("4a525b"))
	for i in 10:b.box(o+Vector3(-9.4+i*2.1,.62,3.8),Vector3(1.05,.06,.4),HUE[i%6])
	for z in [-1.6,1.6]:
		for s in [-1.,1.]:b.rod(o+Vector3(s*r*.52,.5,z),hub+Vector3(0.,0.,z),.26,CREAM,7)
		b.rod(o+Vector3(-r*.3,r*.75,z),o+Vector3(r*.3,r*.75,z),.12,CREAM,5)
	b.rod(hub-Vector3(0.,0.,2.),hub+Vector3(0.,0.,2.),.5,HUE[1],10)
	var node=Node3D.new()
	node.position=hub
	c.add_child(node)
	var w=c.batch()
	var n=12
	for z in [-1.,1.]:
		for i in n*2:
			var a=TAU*i/(n*2.)
			var e=TAU*(i+1)/(n*2.)
			w.rod(Vector3(cos(a)*r,sin(a)*r,z),Vector3(cos(e)*r,sin(e)*r,z),.09,HUE[2],4,-1.,false)
			Kit.glow(w,Vector3(cos(a)*r,sin(a)*r,z*1.12),Vector3(.34,.34,.1),HUE[i%6].lerp(Color.WHITE,.3),Basis(Vector3.BACK,a),.85)
			if i%2==0:
				w.rod(Vector3.BACK*z*.6,Vector3(cos(a)*r,sin(a)*r,z),.05,CREAM,4,-1.,false)
				for k in [.35,.55,.75]:Kit.glow(w,Vector3(cos(a)*r*k,sin(a)*r*k,z*1.06),Vector3(.2,.2,.08),CREAM if i%4==0 else HUE[3],Basis.IDENTITY,.8)
	for i in n:
		var a=TAU*i/n
		var p=Vector3(cos(a)*r,sin(a)*r,0.)
		w.rod(p,p+Vector3(cos(a),sin(a),0.)*.05+Vector3(0.,0.,.9),.06,CREAM,4)
		w.rod(p-Vector3(0.,0.,.85),p+Vector3(0.,0.,.85),.85,HUE[i%6],8)
		w.rod(p-Vector3(0.,0.,.9),p+Vector3(0.,0.,.9),.5,CREAM,8)
	w.put(node,c.objects)
	c.spinners.append([node,.22])
	c.light(o+Vector3(0.,3.6,6.),Color(1.,.72,.62))

static func ringed(b,o:Vector3,r:float,y:float,rise:float,n:int,a:Color,z:Color):
	for i in n:
		var u=TAU*i/n
		var v=TAU*(i+1)/n
		b.tri(o+Vector3(cos(u)*r,y,sin(u)*r),o+Vector3(0.,y+rise,0.),o+Vector3(cos(v)*r,y,sin(v)*r),a if i%2==0 else z)
		b.quad(o+Vector3(cos(u)*r,y,sin(u)*r),o+Vector3(cos(v)*r,y,sin(v)*r),o+Vector3(cos(v)*r,y-.5,sin(v)*r),o+Vector3(cos(u)*r,y-.5,sin(u)*r),z if i%2==0 else a)

# Atlıkarınca: tablası ve atları döner.
static func carousel(c,q:Rect2):
	var o=L.xyz(q.get_center())
	var b=c.at(q.get_center())
	b.rod(o,o+Vector3.UP*.4,6.,Color("8a5a48"),16)
	ringed(b,o,5.8,4.3,1.9,16,HUE[0],CREAM)
	b.rod(o+Vector3.UP*6.2,o+Vector3.UP*7.,.1,HUE[1],5)
	Kit.glow(b,o+Vector3.UP*7.1,Vector3(.5,.5,.5),HUE[1],Basis.IDENTITY,.9)
	for i in 16:Kit.glow(b,o+Vector3(cos(TAU*i/16.)*5.9,3.75,sin(TAU*i/16.)*5.9),Vector3(.24,.24,.24),Color("ffdf8a"),Basis.IDENTITY,.9)
	var node=Node3D.new()
	node.position=o+Vector3.UP*.4
	node.rotation.x=-PI*.5
	c.add_child(node)
	var w=c.batch()
	var up=Basis(Vector3.RIGHT,Vector3.BACK,Vector3.DOWN)
	w.rod(Vector3.ZERO,up*Vector3(0.,.12,0.),5.5,Color("c98f5a"),16)
	w.rod(Vector3.ZERO,up*Vector3(0.,4.,0.),1.2,CREAM,10)
	for i in 10:
		var a=TAU*i/10.
		var t=up*Basis(Vector3.UP,-a)
		for ring in [[4.6,0],[3.1,1]]:
			if ring[1]==1 and i%2==0:continue
			var p=t*Vector3(ring[0],0.,0.)
			var h=t*Vector3(0.,1.1+.3*sin(i*2.4),0.)
			w.rod(p,p+t*Vector3(0.,3.8,0.),.05,HUE[1],5)
			var col=[CREAM,Color("5a4038"),Color("d8b07a"),HUE[4]][(i+ring[1])%4]
			w.box(p+h,Vector3(.4,.5,1.3),col,t)
			w.box(p+h+t*Vector3(0.,.5,.7),Vector3(.28,.8,.4),col,t)
			w.box(p+h+t*Vector3(0.,.8,1.),Vector3(.26,.3,.6),col,t)
			for z in [-.45,.45]:w.box(p+h+t*Vector3(0.,-.5,z),Vector3(.3,.6,.14),col*.86,t)
			w.box(p+h+t*Vector3(0.,.3,0.),Vector3(.46,.14,.5),HUE[(i+2)%6],t)
	w.put(node,c.objects)
	c.spinners.append([node,.55])
	c.light(o+Vector3(0.,3.2,7.),Color(1.,.84,.55))

# Zincirli salıncak: dönerken açılmış.
static func swings(c,q:Rect2,high:float):
	var o=L.xyz(q.get_center())
	var b=c.at(q.get_center())
	b.rod(o,o+Vector3.UP*.5,2.6,Color("4a525b"),12)
	b.rod(o+Vector3.UP*.5,o+Vector3.UP*(high-1.6),.6,HUE[3],10,.5)
	for i in 4:b.rod(o+Vector3.UP*(1.+i*1.3),o+Vector3.UP*(1.4+i*1.3),.66,CREAM,10,-1.,false)
	var node=Node3D.new()
	node.position=o+Vector3.UP*(high-1.6)
	node.rotation.x=-PI*.5
	c.add_child(node)
	var w=c.batch()
	var up=Basis(Vector3.RIGHT,Vector3.BACK,Vector3.DOWN)
	for i in 12:
		var a=TAU*i/12.
		var e=TAU*(i+1)/12.
		w.tri(up*Vector3(cos(a)*3.8,0.,sin(a)*3.8),up*Vector3(0.,1.5,0.),up*Vector3(cos(e)*3.8,0.,sin(e)*3.8),HUE[3] if i%2==0 else CREAM)
		Kit.glow(w,up*Vector3(cos(a)*3.8,-.1,sin(a)*3.8),Vector3(.24,.24,.24),HUE[i%6].lerp(Color.WHITE,.3),Basis.IDENTITY,.9)
		var p=Vector3(cos(a)*3.5,0.,sin(a)*3.5)
		var s=Vector3(cos(a)*5.3,-high*.42,sin(a)*5.3)
		w.rod(up*p,up*s,.03,Color("b9bdbf"),3,-1.,false)
		w.box(up*s,Vector3(.6,.5,.12),HUE[(i+1)%6],up*Basis(Vector3.UP,-a))
	w.put(node,c.objects)
	c.spinners.append([node,1.1])
	c.light(o+Vector3(0.,3.4,6.),Color(1.,.6,.8))

# Dönen fincanlar.
static func cups(c,q:Rect2):
	var o=L.xyz(q.get_center())
	var b=c.at(q.get_center())
	b.rod(o,o+Vector3.UP*.3,6.,HUE[5],18)
	b.rod(o+Vector3.UP*.3,o+Vector3.UP*.34,5.4,Color("e8dfe8"),18)
	b.rod(o+Vector3.UP*.3,o+Vector3.UP*1.5,.9,HUE[1],10,.5)
	b.rod(o+Vector3.UP*1.5,o+Vector3.UP*2.3,.8,CREAM,10,.7)
	for i in 14:
		var a=TAU*i/14.
		b.rod(o+Vector3(cos(a)*6.,.3,sin(a)*6.),o+Vector3(cos(a)*6.,1.2,sin(a)*6.),.06,CREAM,5)
		Kit.glow(b,o+Vector3(cos(a)*6.,1.3,sin(a)*6.),Vector3(.24,.24,.24),HUE[i%6].lerp(Color.WHITE,.3),Basis.IDENTITY,.9)
	for i in 5:
		var node=Node3D.new()
		node.position=o+Vector3(cos(TAU*i/5.)*3.5,.36,sin(TAU*i/5.)*3.5)
		node.rotation.x=-PI*.5
		c.add_child(node)
		var w=c.batch()
		var z=Vector3.BACK
		w.rod(Vector3.ZERO,z*.14,1.45,CREAM,12)
		w.rod(z*.14,z*1.,.8,HUE[i],12,1.2,false)
		w.rod(z*.7,z*.72,.95,HUE[i]*.6,12)
		w.rod(z*.72,z*1.05,.3,CREAM,8)
		w.box(Vector3(1.35,0.,.6),Vector3(.5,.14,.5),HUE[i])
		w.put(node,c.objects)
		c.spinners.append([node,1.6 if i%2==0 else -1.3])
	c.light(o+Vector3(0.,2.8,6.),Color(.8,.7,1.))

# Hız treni: ayakların üstünde inip çıkan kapalı ray, üstünde vagonlar.
static func coaster(c,q:Rect2,high:float):
	var rng=c.rng
	var o=L.xyz(q.get_center())
	var b=c.batch()
	var n=54
	var rail_=func(i:float)->Vector3:
		var a=TAU*i/n
		var x=cos(a)*(q.size.x*.5-1.6)
		var z=sin(a)*(q.size.y*.5-1.6)*(1.-.32*cos(a*2.))
		var y=1.8+(high-3.4)*pow(.5+.5*sin(a*3.+.6),1.3)*(.55+.45*sin(a-.8))
		return o+Vector3(x,maxf(1.2,y),z)
	b.box(o+Vector3.UP*.06,Vector3(q.size.x-.5,.14,q.size.y-.5),Color("5f7a4a"))
	for i in n:
		var p=rail_.call(i)
		var w=rail_.call(i+1)
		var way=(w-p).normalized()
		var side=way.cross(Vector3.UP).normalized()*.55
		for s in [-1.,1.]:b.rod(p+side*s,w+side*s,.1,HUE[0],5,-1.,false)
		b.rod(p-Vector3.UP*.35,w-Vector3.UP*.35,.14,CREAM,5,-1.,false)
		b.box(p,Vector3(1.2,.08,.16),CREAM,Basis(side.normalized(),Vector3.UP,side.normalized().cross(Vector3.UP)))
		if i%3==0:
			b.rod(Vector3(p.x,o.y,p.z),p-Vector3.UP*.3,.13,CREAM,5,-1.,false)
			if p.y-o.y>4.:
				var e=rail_.call(i+3)
				b.rod(Vector3(p.x,o.y+.3,p.z),Vector3(e.x,e.y-.5,e.z),.05,CREAM*.9,4,-1.,false)
		if i%2==0:Kit.glow(b,p+side*1.3,Vector3(.2,.2,.2),Color("ffdf8a"),Basis.IDENTITY,.9)
	for k in 4:
		var p=rail_.call(8.+k*1.25)
		var way=(rail_.call(8.3+k*1.25)-p).normalized()
		var side=way.cross(Vector3.UP).normalized()
		var t=Basis(way,side.cross(way),side)
		b.box(p+t.y*.45,Vector3(2.,.7,1.2),HUE[k%6],t)
		for s in [-.3,.3]:b.box(p+t*Vector3(0.,1.05,s),Vector3(.4,.6,.34),c.COATS[rng.randi()%c.COATS.size()],t)
	b.box(o+Vector3(0.,1.3,q.size.y*.12),Vector3(8.,2.6,3.6),CREAM)
	b.box(o+Vector3(0.,2.8,q.size.y*.12),Vector3(9.,.3,4.8),HUE[0])
	b.box(o+Vector3(0.,4.,q.size.y*.12+1.9),Vector3(8.4,1.5,.2),Color("20232a"))
	Kit.words(b,"COMET",o+Vector3(0.,4.,q.size.y*.12+2.02),1.05,HUE[1],Basis.IDENTITY,.95)
	b.put(c,c.objects)
	c.light(o+Vector3(0.,3.,q.size.y*.4),Color(1.,.8,.5))

# Sirk çadırı: iki direkli, çizgili.
static func bigtop(c,q:Rect2,high:float,i:int):
	var o=L.xyz(q.get_center())
	var b=c.at(q.get_center())
	var col=HUE[0] if i==1 else HUE[2]
	var n=20
	var ring=[]
	for k in n:
		var a=TAU*k/n
		ring.append(Vector3(cos(a)*9.4,0.,sin(a)*7.8))
	var wall=high*.3
	for k in n:
		var a=ring[k]
		var z=ring[(k+1)%n]
		var tone=col if k%2==0 else CREAM
		b.quad(o+a,o+a+Vector3.UP*wall,o+z+Vector3.UP*wall,o+z,tone*.96)
		var ta=o+Vector3(clampf(a.x,-3.,3.),high-1.6,0.)
		var tz=o+Vector3(clampf(z.x,-3.,3.),high-1.6,0.)
		var ma=(o+a*1.05+Vector3.UP*wall).lerp(ta,.5)-Vector3.UP*.6
		var mz=(o+z*1.05+Vector3.UP*wall).lerp(tz,.5)-Vector3.UP*.6
		b.quad(o+a*1.05+Vector3.UP*wall,ma,mz,o+z*1.05+Vector3.UP*wall,tone)
		b.quad(ma,ta,tz,mz,tone*1.03)
		Kit.glow(b,o+a*1.06+Vector3.UP*(wall-.2),Vector3(.24,.24,.24),Color("ffdf8a"),Basis.IDENTITY,.9)
	for s in [-3.,3.]:
		b.rod(o+Vector3(s,high-1.7,0.),o+Vector3(s,high,0.),.09,Color("c9ccce"),5)
		b.box(o+Vector3(s+.6,high-.3,0.),Vector3(1.2,.6,.05),HUE[1])
	b.box(o+Vector3(0.,1.6,7.9),Vector3(3.8,3.2,.4),HUE[1])
	b.box(o+Vector3(0.,1.4,8.1),Vector3(2.6,2.8,.2),Color("3a1f2c"))
	b.box(o+Vector3(0.,3.9,8.1),Vector3(6.4,1.3,.2),Color("20232a"))
	Kit.words(b,"CIRCUS",o+Vector3(0.,3.9,8.24),.9,HUE[1],Basis.IDENTITY,.95)
	c.light(o+Vector3(0.,3.,10.5),Color(1.,.76,.5))

# Düşme kulesi.
static func drop(c,q:Rect2,high:float):
	var o=L.xyz(q.get_center())
	var b=c.at(q.get_center())
	b.box(o+Vector3.UP*.3,Vector3(5.4,.6,5.4),Color("4a525b"))
	Kit.lattice(b,o+Vector3.UP*.5,o+Vector3.UP*(high-1.),1.5,CREAM)
	for i in int(high/1.6):
		for s in [-1.,1.]:Kit.glow(b,o+Vector3(s*.86,1.4+i*1.6,.86),Vector3(.24,.5,.24),HUE[i%6].lerp(Color.WHITE,.25),Basis.IDENTITY,.9)
	b.rod(o+Vector3.UP*(high-1.2),o+Vector3.UP*(high-.7),1.8,HUE[1],10)
	b.rod(o+Vector3.UP*(high-.7),o+Vector3.UP*(high+.6),1.2,HUE[0],10,.1)
	var y=high*.62
	b.rod(o+Vector3.UP*y,o+Vector3.UP*(y+.6),2.2,HUE[2],12)
	for i in 10:
		var a=TAU*i/10.
		b.box(o+Vector3(cos(a)*2.4,y-.2,sin(a)*2.4),Vector3(.5,1.1,.5),HUE[(i+3)%6],Basis(Vector3.UP,-a))
	c.light(o+Vector3(0.,3.,5.),Color(.6,.9,1.))

# Büfe ya da oyun tezgâhı.
static func booth(c,q:Rect2,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	var col=HUE[rng.randi()%6]
	var s=Vector3(q.size.x-1.4,2.5,q.size.y-1.6)
	b.box(o+Vector3(0.,.06,0.),Vector3(s.x+.6,.12,s.z+.8),Color("6a6d70"))
	b.box(o+Vector3(0.,s.y*.5,-s.z*.3),Vector3(s.x,s.y,s.z*.4),CREAM)
	for e in [-1.,1.]:b.box(o+Vector3(e*s.x*.5,s.y*.5,0.),Vector3(.14,s.y,s.z),col)
	b.box(o+Vector3(0.,.55,s.z*.44),Vector3(s.x,1.1,.3),col)
	for i in 5:b.box(o+Vector3((i-2)*s.x*.2,.55,s.z*.44+.16),Vector3(s.x*.1,1.1,.03),CREAM)
	Kit.glow(b,o+Vector3(0.,1.7,-s.z*.09),Vector3(s.x-.4,.9,.06),Color("ffd58a"),Basis.IDENTITY,.5)
	for i in 6:b.rod(o+Vector3((i-2.5)*s.x*.15,1.15,s.z*.3),o+Vector3((i-2.5)*s.x*.15,1.6,s.z*.3),.16,HUE[(i+k)%6],6,.1)
	var n=maxi(4,int(s.x/.8))
	for i in n:b.box(o+Vector3((i+.5)*(s.x+.8)/n-(s.x+.8)*.5,s.y+.3,.2),Vector3((s.x+.8)/n,.1,s.z+1.2),col if i%2==0 else CREAM,Basis(Vector3.RIGHT,.2))
	var name_=["POPCORN","TICKETS","CANDY","PRIZES","TARGET"][k]
	var tall=minf(.72,(s.x-.4)/Kit.width(name_,1.))
	b.box(o+Vector3(0.,s.y+1.1,.2),Vector3(s.x*.94,tall+.44,.14),Color("20232a"))
	Kit.words(b,name_,o+Vector3(0.,s.y+1.1,.3),tall,HUE[(k+1)%6].lerp(Color.WHITE,.2),Basis.IDENTITY,.95)

static func balloons(b,o:Vector3,rng):
	for i in 5:
		var p=o+Vector3(cos(i*1.3)*.5,2.5+.35*(i%3),sin(i*1.3)*.5)
		b.rod(o+Vector3.UP*1.1,p,.02,CREAM,3,-1.,false)
		b.rod(p,p+Vector3.UP*.3,.16,HUE[(i+rng.randi())%6],7,.32,false)
		b.rod(p+Vector3.UP*.3,p+Vector3.UP*.6,.32,HUE[i%6],7,.12)
