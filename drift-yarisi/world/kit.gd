extends RefCounted
# Yapı takımı: pistlerin çevresindeki binalar, tabelalar, araçlar, direkler. Hepsi b'ye
# (world/batch.gd) p noktasında kurulur; turn: x'i öne, z'yi yana çeviren taban.
const LIGHT:=8.
const FRONT:=9.
enum {FLATS,OFFICE,GLASS,SHOPS,WORKS,TIN,BRICK,DECKS}
const STEEL:=Color("59626b")
const DARK:=Color("2b3038")

# Beşe üçlük piksel harfler.
const FONT:={"A":"010101111101101","B":"110101110101110","C":"011100100100011","D":"110101101101110","E":"111100110100111","F":"111100110100100","G":"011100101101011","H":"101101111101101","I":"111010010010111","J":"001001001101010","K":"101101110101101","L":"100100100100111","M":"101111111101101","N":"110101101101101","O":"010101101101010","P":"110101110100100","Q":"010101101111011","R":"110101110101101","S":"011100010001110","T":"111010010010010","U":"101101101101111","V":"101101101101010","W":"101101111111101","X":"101101010101101","Y":"101101010010010","Z":"111001010100111",
	"0":"111101101101111","1":"010110010010111","2":"110001010100111","3":"110001010001110","4":"101101111001001","5":"111100110001110","6":"011100111101111","7":"111001010010010","8":"111101111101111","9":"111101111001110"," ":"000000000000000",":":"000010000010000","-":"000000111000000"}
const MAKERS:=[["HOSHIRO",Color("c8372d"),Color("f1ece0")],["RENZAKI",Color("1f3f78"),Color("ffc24a")],["FALKNER",Color("e8e4da"),Color("23344d")],["REDMOOR",Color("23262c"),Color("e2502f")],["NORRVIK",Color("2b6f8f"),Color("f1ece0")],["SERRAVELO",Color("f0b13a"),Color("23262c")],["APEX",Color("12242c"),Color("ffb33f")]]

# Yüzünde pencereleri gölgelendiricinin çizdiği duvar: a'dan c'ye, dibi low yüksekliğinde.
static func face(b,a:Vector3,c:Vector3,high:float,col:Color,style:int,seed_:int,low:=0.):
	var n=(c-a).cross(Vector3.UP).normalized()
	var run=a.distance_to(c)
	var up=Vector3.UP*high
	var tone=Color(col.r,col.g,col.b,(style+8*(seed_&31))/255.)
	for q in [[a,0.,0.],[c+up,run,high],[c,run,0.],[a,0.,0.],[a+up,0.,high],[c+up,run,high]]:
		b.verts.append(q[0])
		b.normals.append(n)
		b.colors.append(tone)
		b.uvs.append(Vector2(FRONT,q[2]+low))
		b.uv2s.append(Vector2(b.chill,q[1]))

# Işıklı kutu. day: gündüz ne kadar canlı görünür.
static func glow(b,p:Vector3,s:Vector3,col:Color,turn:=Basis.IDENTITY,day:=.8):
	var had=b.tag
	b.tag=Vector2(LIGHT,day)
	b.box(p,s,col,turn)
	b.tag=had

# Dört duvar, korkuluklu dam. p dibinin ortası, s boyutları.
static func block(b,p:Vector3,s:Vector3,col:Color,style:int,rng,turn:=Basis.IDENTITY,roof:=Color("6d6a68"),clutter:=true):
	var h=Vector3(s.x*.5,0.,s.z*.5)
	var q=[p+turn*Vector3(-h.x,0.,h.z),p+turn*Vector3(h.x,0.,h.z),p+turn*Vector3(h.x,0.,-h.z),p+turn*Vector3(-h.x,0.,-h.z)]
	var id=rng.randi()
	# Kuzey yüzü kameradan hiç görünmez, ama gölgesi vardır.
	for i in 4:face(b,q[i],q[(i+1)%4],s.y,col if i!=3 else col*.8,style if i==0 or style in [TIN,DECKS,GLASS] else (style if i%2==1 else BRICK),id)
	var up=Vector3.UP*s.y
	b.quad(q[0]+up,q[1]+up,q[2]+up,q[3]+up,roof)
	for i in 4:
		var a=q[i]+up
		var c=q[(i+1)%4]+up
		b.box((a+c)*.5+Vector3.UP*.22,Vector3(a.distance_to(c)+.3,.5,.3),col.lerp(Color.WHITE,.12),turn if i%2==0 else turn*Basis(Vector3.UP,PI*.5))
	if not clutter:return
	# Damda asansör kulesi, klimalar, su deposu, çatı penceresi.
	var top=p+up
	var put=func(size:Vector3,c:Color):
		var x=rng.randf_range(-1.,1.)*maxf(0.,h.x-size.x*.5-.7)
		var z=rng.randf_range(-1.,1.)*maxf(0.,h.z-size.z*.5-.7)
		b.box(top+turn*Vector3(x,size.y*.5,z),size,c,turn)
		return top+turn*Vector3(x,size.y,z)
	if s.y>9. and minf(s.x,s.z)>7.:put.call(Vector3(3.2,2.6,2.8),col*.9)
	for i in rng.randi_range(1,3):
		var at=put.call(Vector3(1.5,.9,1.2),Color("b9bdbf"))
		b.box(at+Vector3.UP*.03,Vector3(.8,.08,.8),DARK,turn)
	if rng.randf()<.3 and minf(s.x,s.z)>6.:
		var at=put.call(Vector3(.1,.1,.1),roof)
		b.rod(at,at+Vector3.UP*2.2,1.1,Color("7d5b43"),8)
		b.rod(at+Vector3.UP*2.2,at+Vector3.UP*3.,1.25,Color("5b4638"),8,.1)
	elif rng.randf()<.5:put.call(Vector3(2.6,.35,1.6),Color("8fb4c4"))

# Yazı; ortası p, yüzü turn.z yönünde. tall: harf boyu.
static func words(b,text:String,p:Vector3,tall:float,col:Color,turn:=Basis.IDENTITY,bright:=-1.):
	var k=tall/5.
	var x0=-(text.length()*4.-1.)*k*.5
	var had=b.tag
	if bright>=0.:b.tag=Vector2(LIGHT,bright)
	for i in text.length():
		var bits=FONT.get(text[i],FONT[" "])
		for r in 5:
			var c=0
			while c<3:
				if bits[r*3+c]=="0":
					c+=1
					continue
				var from=c
				while c<3 and bits[r*3+c]=="1":c+=1
				var a=Vector3(x0+(i*4+from)*k,(2.5-r-1.)*k,0.)
				var w=(c-from)*k
				b.quad(p+turn*a,p+turn*(a+Vector3(0.,k,0.)),p+turn*(a+Vector3(w,k,0.)),p+turn*(a+Vector3(w,0.,0.)),col)
	b.tag=had

static func width(text:String,tall:float)->float:return (text.length()*4.-1.)*tall/5.

# Reklam levhası; yüzü turn.z yönünde. lean: arkaya yatıklığı, yukarıdan okunsun diye.
static func board(b,p:Vector3,maker:Array,tall:float,turn:=Basis.IDENTITY,lift:=0.,lean:=.5,lit:=false):
	var wide=width(maker[0],tall*.56)+tall*.9
	var tip=turn*Basis(Vector3.RIGHT,-lean)
	var c=p+Vector3.UP*(lift+tall*.5*cos(lean))
	if lift>.2:
		for s in [-1.,1.]:b.rod(p+turn*Vector3(s*wide*.38,0.,-.2),c+turn*Vector3(s*wide*.38,0.,-.15),.09,STEEL,6)
	b.box(c,Vector3(wide,tall,.12),maker[1],tip)
	words(b,maker[0],c+tip*Vector3(0.,0.,.09),tall*.56,maker[2],tip,.9 if lit else -1.)
	return wide

# Sokak lambası; arm yönünde uzanır. Işığın yerini döndürür.
static func lamp(b,p:Vector3,arm:Vector3,tall:=6.4,reach:=2.4,col:=Color("4b5259"),light:=Color("ffd58a"))->Vector3:
	b.rod(p,p+Vector3.UP*tall,.1,col,6,.07)
	b.rod(p+Vector3.UP*(tall-.1),p+Vector3.UP*(tall+.25)+arm*reach,.06,col,5)
	var tip=p+Vector3.UP*(tall+.2)+arm*(reach+.2)
	b.box(tip,Vector3(.62,.14,.46),col)
	glow(b,tip-Vector3.UP*.1,Vector3(.5,.08,.36),light,Basis.IDENTITY,.7)
	return p+Vector3.UP*(tall-.4)+arm*(reach+.3)

# Projektör direği: tepesinde iki sıra lamba.
static func mast(b,p:Vector3,to:Vector3,tall:=15.)->Vector3:
	b.box(p+Vector3.UP*.3,Vector3(1.3,.6,1.3),Color("8b8b88"))
	b.rod(p,p+Vector3.UP*tall,.26,Color("8d959c"),7,.15)
	var z=Vector3(to.x,0.,to.z).normalized()
	var t=Basis(Vector3.UP.cross(z),Vector3.UP,z)
	for r in 2:
		var at=p+Vector3.UP*(tall-r*1.1)+z*.3
		b.box(at,Vector3(3.6,.14,.2),STEEL,t)
		for i in 4:glow(b,at+t*Vector3(-1.35+i*.9,.1,.22),Vector3(.7,.7,.18),Color("fff1cf"),t*Basis(Vector3.RIGHT,.5),.85)
	return p+Vector3.UP*4.6+z*9.

# Duran araba; biçimi gövde kutularından. x öne.
static func car(b,p:Vector3,turn:Basis,col:Color,rng):
	var long_=rng.randf_range(4.1,4.8)
	var glass=Color("1f2a33")
	var tall=rng.randf_range(.52,.6)
	for s in [-1.,1.]:
		for e in [-1.,1.]:
			var w=p+turn*Vector3(e*long_*.31,.33,s*.78)
			b.rod(w-turn.z*.12,w+turn.z*.12,.33,Color("1c1c1f"),7)
	b.box(p+turn*Vector3(0.,.55,0.),Vector3(long_,.52,1.74),col,turn)
	b.box(p+turn*Vector3(0.,.36,0.),Vector3(long_*.96,.2,1.7),DARK,turn)
	var back=-.35 if rng.randf()<.6 else -.62
	var van=rng.randf()<.16
	var from=b.verts.size()
	# Kabin: aşağısı geniş, damı dar.
	var lo=[[1.05,.8],[back-1.05,.8]]
	var hi=[[.45 if not van else .8,.62],[back-.55 if not van else back-1.2,.62]]
	var y0=.8
	var y1=.8+(tall if not van else 1.05)
	var q=func(set_:Array,i:int,s:float,y:float)->Vector3:return p+turn*Vector3(set_[i][0],y,s*set_[i][1])
	for s in [-1.,1.]:b.quad(q.call(lo,0,s,y0),q.call(hi,0,s,y1),q.call(hi,1,s,y1),q.call(lo,1,s,y0),glass)
	b.quad(q.call(lo,0,-1.,y0),q.call(hi,0,-1.,y1),q.call(hi,0,1.,y1),q.call(lo,0,1.,y0),glass)
	b.quad(q.call(lo,1,-1.,y0),q.call(hi,1,-1.,y1),q.call(hi,1,1.,y1),q.call(lo,1,1.,y0),glass if not van else col)
	b.quad(q.call(hi,0,-1.,y1),q.call(hi,1,-1.,y1),q.call(hi,1,1.,y1),q.call(hi,0,1.,y1),col*1.04)
	for s in [-1.,1.]:
		b.box(p+turn*Vector3(long_*.5,.6,s*.62),Vector3(.06,.17,.36),Color("e9e3cf"),turn)
		b.box(p+turn*Vector3(-long_*.5,.62,s*.62),Vector3(.06,.17,.36),Color("a5281f"),turn)

const COATS:=[Color("b9bdc1"),Color("2b3038"),Color("e6e2d8"),Color("9b2f28"),Color("2f557c"),Color("5d6a4c"),Color("c58a32"),Color("6a4d5f"),Color("3f7f86")]

# Kamyon: çekici ve kasa.
static func truck(b,p:Vector3,turn:Basis,cab:Color,load_:Color,text:=[]):
	for x in [4.2,-1.6,-2.8,-4.]:
		for s in [-1.,1.]:
			var w=p+turn*Vector3(x,.5,s*1.02)
			b.rod(w-turn.z*.18,w+turn.z*.18,.5,Color("1c1c1f"),7)
	b.box(p+turn*Vector3(-.4,.85,0.),Vector3(10.4,.3,1.),DARK,turn)
	b.box(p+turn*Vector3(4.4,1.75,0.),Vector3(2.1,2.1,2.4),cab,turn)
	b.box(p+turn*Vector3(4.9,2.2,0.),Vector3(1.2,.75,2.44),Color("1f2a33"),turn)
	b.box(p+turn*Vector3(-1.2,2.45,0.),Vector3(8.2,2.9,2.5),load_,turn)
	for i in 8:b.box(p+turn*Vector3(-4.8+i*1.03,3.93,0.),Vector3(.09,.05,2.4),load_*.86,turn)
	if not text.is_empty():
		for s in [-1.,1.]:words(b,text[0],p+turn*Vector3(-1.2,2.5,s*1.27),1.15,text[2],turn if s>0. else turn*Basis(Vector3.UP,PI))

# Kamp çadırı ya da pit gölgeliği.
static func tent(b,p:Vector3,turn:Basis,s:Vector3,col:Color):
	for x in [-1.,1.]:
		for z in [-1.,1.]:b.rod(p+turn*Vector3(x*s.x*.48,0.,z*s.z*.48),p+turn*Vector3(x*s.x*.48,s.y,z*s.z*.48),.05,Color("c9ccce"),5)
	var top=p+Vector3.UP*(s.y+1.1)
	var q=[Vector3(-1,0,1),Vector3(1,0,1),Vector3(1,0,-1),Vector3(-1,0,-1)].map(func(v):return p+turn*Vector3(v.x*s.x*.5,s.y,v.z*s.z*.5))
	for i in 4:
		b.tri(q[i],q[(i+1)%4],top,col*(1. if i%2==0 else .88))
		var m=(q[i]+q[(i+1)%4])*.5
		b.box(m-Vector3.UP*.16,Vector3(q[i].distance_to(q[(i+1)%4]),.34,.05),col*.9,turn if i%2==0 else turn*Basis(Vector3.UP,PI*.5))

# Uçak: gövde, kanatlar, kuyruk. k boyu; k=1 yaklaşık 26 m.
static func plane(b,p:Vector3,turn:Basis,k:float,col:Color,props:=false):
	var white=Color("e9e7e0")
	var at=func(x:float,y:float,z:float)->Vector3:return p+turn*Vector3(x,y,z)*k
	var r=1.55
	var y=2.7
	b.rod(at.call(-6.5,y,0.),at.call(8.6,y,0.),r*k,white,10)
	b.rod(at.call(8.6,y,0.),at.call(12.,y-.35,0.),r*k,white,10,.35*k)
	b.rod(at.call(-6.5,y,0.),at.call(-13.,y+.9,0.),r*k,white,10,.3*k)
	b.box(at.call(10.4,y+.62,0.),Vector3(1.1,.45,1.7)*k,DARK,turn)
	# Pencereler ve boydan boya şerit.
	for s in [-1.,1.]:
		b.box(at.call(1.,y+.1,s*r*.985),Vector3(15.,.34,.08)*k,col,turn)
		b.box(at.call(1.,y+.55,s*r*.93),Vector3(14.,.2,.08)*k,DARK,turn)
		var root=[at.call(3.4,y-.7,s*1.2),at.call(-1.6,y-.7,s*1.2)]
		var tip=[at.call(-3.4,y+.1,s*13.),at.call(-5.2,y+.1,s*13.)]
		if props:tip=[at.call(2.4,y+.1,s*11.5),at.call(.6,y+.1,s*11.5)]
		for d in [0.,.22*k]:b.quad(root[0]+Vector3.UP*d,tip[0]+Vector3.UP*d,tip[1]+Vector3.UP*d,root[1]+Vector3.UP*d,Color("cfd0cd")*(1. if d>0. else .7))
		b.quad(root[0],tip[0],tip[0]+Vector3.UP*.22*k,root[0]+Vector3.UP*.22*k,Color("b4b7b8"))
		var pod=at.call(1.6 if not props else 3.4,y-1.35 if not props else y-.4,s*4.9)
		b.rod(pod-turn.x*1.5*k,pod+turn.x*1.3*k,.72*k,col if not props else white,8)
		b.rod(pod+turn.x*1.3*k,pod+turn.x*1.35*k,.6*k,DARK,8)
		if props:b.box(pod+turn.x*1.5*k,Vector3(.08,3.6,.22)*k,DARK,turn*Basis(Vector3.RIGHT,.6))
		var a=[at.call(-10.2,y+.8,s*.4),at.call(-12.2,y+.8,s*.4)]
		var c=[at.call(-12.3,y+1.,s*4.6),at.call(-13.3,y+1.,s*4.6)]
		b.quad(a[0],c[0],c[1],a[1],Color("cfd0cd"))
	b.quad(at.call(-8.8,y+1.2,0.),at.call(-12.2,y+6.2,0.),at.call(-13.8,y+6.2,0.),at.call(-12.6,y+1.,0.),col)
	b.quad(at.call(-8.8,y+1.2,.14),at.call(-12.2,y+6.2,.14),at.call(-13.8,y+6.2,.14),at.call(-12.6,y+1.,.14),col)
	b.box(at.call(-13.,y+6.2,.07),Vector3(1.7,.12,.3)*k,white,turn)
	for w in [[8.,0.],[-1.2,2.],[-1.2,-2.]]:
		b.rod(at.call(w[0],0.4,w[1]),at.call(w[0],y-1.,w[1]),.13*k,STEEL,5)
		b.rod(at.call(w[0],.45,w[1]-.25),at.call(w[0],.45,w[1]+.25),.45*k,Color("1c1c1f"),7)

# Baca, kırmızı beyaz kuşaklı.
static func chimney(b,p:Vector3,tall:float,r:float,col:=Color("a39a90")):
	var n=6
	for i in n:
		var a=lerpf(r,r*.62,i/float(n))
		var c=lerpf(r,r*.62,(i+1)/float(n))
		b.rod(p+Vector3.UP*tall*i/n,p+Vector3.UP*tall*(i+1)/n,a,(Color("b8402f") if i%2==1 else Color("ded9cd")) if i>=n-3 else col,10,c,i==n-1)
	b.rod(p+Vector3.UP*(tall-.05),p+Vector3.UP*(tall+.04),r*.5,Color("1b1a1c"),10)
	glow(b,p+Vector3.UP*(tall*.8)+Vector3(0.,0.,r*.75),Vector3(.3,.3,.3),Color("ff4632"),Basis.IDENTITY,.6)

# Silo ya da yakıt deposu.
static func tank(b,p:Vector3,r:float,tall:float,col:Color,dome:=true):
	b.rod(p,p+Vector3.UP*tall,r,col,12,-1.,false)
	for i in range(1,int(tall/2.2)):b.rod(p+Vector3.UP*i*2.2,p+Vector3.UP*(i*2.2+.14),r+.05,col*.86,12,-1.,false)
	b.rod(p+Vector3.UP*tall,p+Vector3.UP*(tall+(r*.42 if dome else .1)),r,col*1.05,12,r*.2)
	# Merdiven.
	b.box(p+Vector3(0.,tall*.5,r+.12),Vector3(.5,tall,.1),STEEL)

# Çelik kafes direk; a'dan c'ye üç köşeli.
static func lattice(b,a:Vector3,c:Vector3,w:float,col:Color):
	var d=(c-a).normalized()
	var x=d.cross(Vector3.FORWARD if absf(d.z)<.9 else Vector3.UP).normalized()
	var z=d.cross(x)
	var run=a.distance_to(c)
	var n=maxi(2,roundi(run/(w*1.6)))
	for s in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		var o=(x*s.x+z*s.y)*w*.5
		b.rod(a+o,c+o,.06,col,4,-1.,false)
	for i in n:
		var s=1. if i%2==0 else -1.
		var p=a+d*run*i/n
		var q=a+d*run*(i+1)/n
		b.rod(p+(x*s+z)*w*.5,q+(-x*s+z)*w*.5,.04,col,4,-1.,false)
		b.rod(p+(z*s+x)*w*.5,q+(-z*s+x)*w*.5,.04,col,4,-1.,false)

# Ağaç dikili saksı, bank, çöp kutusu, yangın musluğu gibi sokak eşyası.
static func bench(b,p:Vector3,turn:Basis):
	b.box(p+Vector3.UP*.45,Vector3(1.7,.08,.5),Color("8a6846"),turn)
	b.box(p+turn*Vector3(0.,.8,-.22),Vector3(1.7,.4,.07),Color("94714d"),turn)
	for s in [-1.,1.]:b.box(p+turn*Vector3(s*.7,.22,0.),Vector3(.08,.44,.44),DARK,turn)

static func bin_(b,p:Vector3,col:Color):
	b.rod(p,p+Vector3.UP*.85,.26,col,7,.3)
	b.rod(p+Vector3.UP*.85,p+Vector3.UP*.95,.32,DARK,7)

# Trafik ışığı; kolu arm yönünde.
static func signal_(b,p:Vector3,arm:Vector3):
	b.rod(p-Vector3.UP*.4,p+Vector3.UP*5.2,.09,DARK,6)
	b.rod(p+Vector3.UP*5.1,p+Vector3.UP*5.3+arm*3.4,.06,DARK,5)
	var turn=Basis(arm,Vector3.UP,arm.cross(Vector3.UP))
	for at in [p+Vector3.UP*5.1+arm*3.4,p+Vector3.UP*2.8]:
		b.box(at,Vector3(.4,1.15,.4),Color("23262b"),turn)
		for i in 3:
			for s in [-1.,1.]:glow(b,at+turn*Vector3(0.,.36-.36*i,s*.21),Vector3(.24,.24,.04),[Color("ff3b2c"),Color("4a3a16"),Color("1c4a2a")][i],turn,1.)

# Ahşap kulübe, beşik çatılı.
static func hut(b,p:Vector3,turn:Basis,s:Vector3,wall:Color,roof:Color,rng):
	var h=s*.5
	var q=[Vector3(-h.x,0,h.z),Vector3(h.x,0,h.z),Vector3(h.x,0,-h.z),Vector3(-h.x,0,-h.z)].map(func(v):return p+turn*v)
	for i in 4:
		var a=q[i]-Vector3.UP
		var c=q[(i+1)%4]-Vector3.UP
		b.quad(a,a+Vector3.UP*(s.y+1.),c+Vector3.UP*(s.y+1.),c,wall*(1. if i%2==0 else .9))
	var ridge=s.y+s.z*.42
	for e in [-1.,1.]:b.tri(p+turn*Vector3(e*h.x,s.y,h.z),p+turn*Vector3(e*h.x,ridge,0.),p+turn*Vector3(e*h.x,s.y,-h.z),wall*.92)
	for z in [-1.,1.]:
		for d in [0.,.18]:b.quad(p+turn*Vector3(-h.x-.5,s.y-.3+d,z*(h.z+.6)),p+turn*Vector3(-h.x-.5,ridge+.05+d,0.),p+turn*Vector3(h.x+.5,ridge+.05+d,0.),p+turn*Vector3(h.x+.5,s.y-.3+d,z*(h.z+.6)),roof*(1. if z>0. else .9)*(1. if d>0. else .7))
	# Kiremit sıraları.
	for i in 4:b.box(p+turn*Vector3(0.,lerpf(s.y-.1,ridge+.2,i/4.),(h.z+.45)*(1.-i/4.)),Vector3(s.x+1.,.07,.12),roof*.8,turn)
	b.box(p+turn*Vector3(h.x*.35,1.05,h.z+.03),Vector3(1.,2.1,.08),Color("4f3626"),turn)
	for x in [-.5,-.05]:
		b.box(p+turn*Vector3(h.x*x,1.5,h.z+.03),Vector3(1.05,1.05,.06),Color("e5dcc8"),turn)
		glow(b,p+turn*Vector3(h.x*x,1.5,h.z+.06),Vector3(.86,.86,.05),Color("ffc673"),turn,.22)
	b.box(p+turn*Vector3(-h.x*.5,ridge+.3,-h.z*.3),Vector3(.7,1.5,.7),Color("8b6f5f"),turn)
