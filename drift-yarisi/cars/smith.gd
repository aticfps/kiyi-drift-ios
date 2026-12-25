extends RefCounted
# Gövde ustası: bir arabayı cars/list.gd içindeki ölçülerinden kurar. Gövde, boydan boya
# kesitlerden örülür; lamba, ızgara, çizgi ve ek yerleri bu yüzeye kaplanır, böylece
# her biri kendi arabasının kıvrımını izler. Ön -Z yönündedir, ölçüler metredir.
#
# "deck": gövde üst kenarının yandan çizgisi [z,y]; "wide": üstten yarı genişlik [z,x];
# "sill": alt kenar [z,y]; "waist": en geniş yerin yüksekliği 0..1; "tuck": üst kenar ne
# kadar içeride; "crown": kaputun ortası ne kadar yüksek; "rake": burnun ve kuyruğun yatıklığı;
# "shoulder": tekerlek üstündeki kabarıklığın içeri payı (.7; alçak burunda daha az);
# "hips": tekerlek üstü şişkinlik [ön,arka]; "smooth": kırık çizgi yerine eğri.
# "cab": camlı bölüm (bkz. cabin()). "parts": üstüne konanlar, [ad, ...] (bkz. fit()).
const PAINT=Color("fff8e9")
# car.gdshader bunu arabanın ikinci rengine çevirir.
const SECOND=Color(.1,.9,.5)
const GLASS=Color("26303b")
const BLACK=Color("272328")
const GREY=Color("55525a")
const CHROME=Color("c9c4bb")
const STEEL=Color("a89c91")
const LAMP=Color("fff5ce")
const TAIL=Color("dc3623")
const SIGNAL=Color(.925,.51,.11)
const FOG=Color("f2d27a")
const PLATE=Color("e6e0cf")
const HOLE=Color("0f0e10")
const SEAM=Color("4a4344")
const SEAT=Color("5a4a40")
const TYRE=Color("201d21")
const INKS:={"paint":PAINT,"second":SECOND,"glass":GLASS,"black":BLACK,"grey":GREY,"chrome":CHROME,"steel":STEEL,"lamp":LAMP,"tail":TAIL,
	"signal":SIGNAL,"fog":FOG,"plate":PLATE,"hole":HOLE,"seam":SEAM,"white":Color("f1ece0"),"red":Color("b8322a"),"gold":Color("c9973f"),"bronze":Color("8f6238"),
	"navy":Color("2b4c86"),"sky":Color("7fb0cf"),"orange":Color("e07a2c"),"carbon":Color("34323a"),"smoke":Color("6b2f33"),"silver":Color("c3c6cb")}
var b
var s:Dictionary
var z0:=0.
var z1:=0.
var arch:=.485
var axle:=.415

static func ink(what)->Color:
	return what if what is Color else (INKS[what] if INKS.has(what) else Color(what))

# --- Çizgiler ------------------------------------------------------------------------------
# Kırık çizgide bir değer; "smooth" ise noktalardan geçen yumuşak eğri.
static func on(line:Array,z:float,smooth:=false)->float:
	var n=line.size()
	if z<=line[0][0]:return line[0][1]
	if z>=line[n-1][0]:return line[n-1][1]
	for i in n-1:
		if z>line[i+1][0]:continue
		var a=line[i]
		var c=line[i+1]
		var t=(z-a[0])/(c[0]-a[0])
		if not smooth:return lerpf(a[1],c[1],t)
		# Tekdüze kübik: noktalar arasında taşmaz.
		var d=(c[1]-a[1])/(c[0]-a[0])
		var before=d if i==0 else (a[1]-line[i-1][1])/(a[0]-line[i-1][0])
		var after=d if i==n-2 else (line[i+2][1]-c[1])/(line[i+2][0]-c[0])
		var m0=0. if before*d<=0. else 2.*before*d/(before+d)
		var m1=0. if after*d<=0. else 2.*after*d/(after+d)
		var h=c[0]-a[0]
		var t2=t*t
		var t3=t2*t
		return a[1]*(2.*t3-3.*t2+1.)+m0*h*(t3-2.*t2+t)+c[1]*(-2.*t3+3.*t2)+m1*h*(t3-t2)
	return line[n-1][1]

func wide(z:float)->float:return on(s.wide,z,s.smooth)
func deck(z:float)->float:return on(s.deck,z,s.smooth)
func sill(z:float)->float:return on(s.sill,z)
func hip(z:float)->float:
	var f=clampf(1.-absf(z+s.fore)/.74,0.,1.)
	var r=clampf(1.-absf(z-s.aft)/.8,0.,1.)
	return s.hips[0]*f*f*(3.-2.*f)+s.hips[1]*r*r*(3.-2.*r)

# Tekerleğin üstünde 1, uzağında 0: çamurluk orada tekerleği saracak kadar yükselir.
func fender(z:float)->float:
	var d=minf(absf(z+s.fore),absf(z-s.aft))
	return 1.-smoothstep(.12,.62,d)

# Kesitin sağ yarısı, alttan üstün ortasına.
func section(z:float)->PackedVector2Array:
	var h=hip(z)
	var w=wide(z)+h
	var g=fender(z)
	var mid=deck(z)
	var d=lerpf(mid,maxf(mid,s.wheel.r*2.+.07),g)
	var u=minf(sill(z),d-.1)
	var y=lerpf(u,d,s.waist)
	var t=s.tuck+h*.8
	t=lerpf(t,minf(t,.06),g)
	return PackedVector2Array([Vector2(w-s.under,u),Vector2(w-s.under*.3,lerpf(u,y,.3)),Vector2(w,y),Vector2(w-t*.3,lerpf(y,d,.68)),Vector2(w-t,d),
		Vector2((w-t)*lerpf(.55,s.get("shoulder",.7),g),mid+s.crown*.8),Vector2(0.,mid+s.crown)])

# Burun ve kuyruk yüksekliğe göre ne kadar öne ya da arkaya yatar.
func shear(z:float,y:float)->float:
	var f=clampf(1.-(z-z0)/.6,0.,1.)
	var r=clampf(1.-(z1-z)/.5,0.,1.)
	return s.rake[0]*(y-.6)*f+s.rake[1]*(y-.6)*r

# Yan yüzey: bu boyda ve yükseklikte ortadan uzaklık, yoksa -1.
func girth(z:float,y:float)->float:
	var p=section(z)
	if y<p[0].y:return p[0].x if y>p[0].y-.03 else -1.
	for i in 6:
		if i>=4 and p[i+1].y<=p[i].y:return -1.
		if y<=p[i+1].y:return lerpf(p[i].x,p[i+1].x,(y-p[i].y)/maxf(.0001,p[i+1].y-p[i].y))
	return -1.

func roof_of(x:float,z:float)->float:
	var p=section(z)
	x=absf(x)
	for i in [5,4,3]:
		if x<=p[i].x:return lerpf(p[i+1].y,p[i].y,(x-p[i+1].x)/maxf(.0001,p[i].x-p[i+1].x))
	return p[3].y

# Burnun ya da kuyruğun yüzü: (x,y) noktasında z.
func face_at(x:float,y:float,front:bool)->float:
	var way=1. if front else -1.
	var z=z0 if front else z1
	x=absf(x)
	var i=0
	while girth(z,y)<x and i<90:
		z+=.016*way
		i+=1
	return z+shear(z,y)

func top(x:float,z:float,out:=0.)->Vector3:
	var y=roof_of(x,z)
	return Vector3(x,y+out,z+shear(z,y))

func flank(side:float,z:float,y:float,out:=0.)->Vector3:
	return Vector3(side*(maxf(girth(z,y),.1)+out),y,z+shear(z,y))

# --- Yüzeyler ------------------------------------------------------------------------------
func quad(a:Vector3,c:Vector3,d:Vector3,e:Vector3,col:Color,out:Vector3):
	var n=(c-a).cross(d-a)+(d-a).cross(e-a)
	if n.dot(out)<0.:b.quad(e,d,c,a,col)
	else:b.quad(a,c,d,e,col)

# Yüzeye kaplanan dış bükey çokgen: gövdenin üçgenleriyle tek tek kesilir, böylece kıvrımı
# birebir izler. where: "front","rear","left","right","top","roof" (tavan). Köşeler önde ve
# arkada (x,y), yanda (z,y), üstte (x,z).
var faces:={}
func note(from:int,name:String,skip:=[]):
	for i in range(from,b.verts.size(),3):
		if b.colors[i] in skip:continue
		var t=[b.verts[i],b.verts[i+2],b.verts[i+1]]
		var n=(t[1]-t[0]).cross(t[2]-t[0])
		if n.length_squared()<1e-9:continue
		n=n.normalized()
		var to=[]
		if name=="roof":
			if n.y>.45:to=["roof"]
		else:
			if n.y>.42:to.append("top")
			if n.x>.3:to.append("right")
			if n.x<-.3:to.append("left")
			if n.z<-.25 and t[0].z<z0+1.:to.append("front")
			if n.z>.25 and t[0].z>z1-1.:to.append("rear")
		for w in to:
			var flat=[flatten(w,t[0]),flatten(w,t[1]),flatten(w,t[2])]
			var box=Rect2(flat[0],Vector2.ZERO).expand(flat[1]).expand(flat[2])
			if not faces.has(w):faces[w]=[]
			faces[w].append([t,n,flat,box])

static func flatten(where:String,p:Vector3)->Vector2:
	match where:
		"front","rear":return Vector2(p.x,p.y)
		"left","right":return Vector2(p.z,p.y)
	return Vector2(p.x,p.z)

func patch(where:String,q:Array,col,_nu:=2,_nv:=2,out:=.012):
	var c=ink(col)
	var poly=PackedVector2Array()
	for p in q:poly.append(Vector2(p[0],p[1]))
	# Hep aynı yöne kalkar ki parçaların arası açılmasın.
	var lift:Vector3={"front":Vector3(0.,.25,-1.),"rear":Vector3(0.,.25,1.),"left":Vector3(-1.,.3,0.),"right":Vector3(1.,.3,0.)}.get(where,Vector3.UP)
	var all=Rect2(poly[0],Vector2.ZERO)
	for p in poly:all=all.expand(p)
	for f in faces.get(where,[]):
		if not f[3].intersects(all,true):continue
		var a:Vector2=f[2][0]
		var e1:Vector2=f[2][1]-a
		var e2:Vector2=f[2][2]-a
		var area=e1.cross(e2)
		if absf(area)<1e-7:continue
		var cut=poly
		# Üçgenin üç kenarıyla sırayla kesilir.
		for k in 3:
			var from:Vector2=f[2][k]
			var edge:Vector2=(f[2][(k+1)%3]-from)*signf(area)
			var next=PackedVector2Array()
			for i in cut.size():
				var p=cut[i]
				var r=cut[(i+1)%cut.size()]
				var dp=edge.cross(p-from)
				var dr=edge.cross(r-from)
				if dp>=0.:next.append(p)
				if (dp>0. and dr<0.) or (dp<0. and dr>0.):next.append(p.lerp(r,dp/(dp-dr)))
			cut=next
			if cut.size()<3:break
		if cut.size()<3:continue
		var pts=[]
		for p in cut:
			var d=p-a
			var u=d.cross(e2)/area
			var v=e1.cross(d)/area
			pts.append(f[0][0]+(f[0][1]-f[0][0])*u+(f[0][2]-f[0][0])*v+lift*out)
		for i in range(1,pts.size()-1):
			var n=(pts[i]-pts[0]).cross(pts[i+1]-pts[0])
			if n.length_squared()<1e-11:continue
			if n.dot(f[1])<0.:b.tri(pts[0],pts[i+1],pts[i],c)
			else:b.tri(pts[0],pts[i],pts[i+1],c)

# Aynısı iki yanda. Önde ve arkada x, üstte x işaret değiştirir; yanda sol ve sağ.
func both(where:String,q:Array,col,nu:=2,nv:=2,out:=.012):
	if where=="side":
		patch("left",q,col,nu,nv,out)
		patch("right",q,col,nu,nv,out)
		return
	patch(where,q,col,nu,nv,out)
	patch(where,q.map(func(p):return [-p[0],p[1]]),col,nu,nv,out)

static func rect(x0:float,x1:float,y0:float,y1:float)->Array:return [[x0,y0],[x1,y0],[x1,y1],[x0,y1]]

# Cam: dört köşe, çerçeve payları (alt, sağ, üst, sol; 0..1) ve renkler.
func pane(p:Array,pad:Array,glass,frame,out:Vector3):
	var at=func(u:float,v:float)->Vector3:return p[0].lerp(p[1],u).lerp(p[3].lerp(p[2],u),v)
	var us=[0.,pad[3],1.-pad[1],1.]
	var vs=[0.,pad[0],1.-pad[2],1.]
	for j in 3:
		for i in 3:
			if us[i+1]-us[i]<.002 or vs[j+1]-vs[j]<.002:continue
			quad(at.call(us[i],vs[j]),at.call(us[i+1],vs[j]),at.call(us[i+1],vs[j+1]),at.call(us[i],vs[j+1]),ink(glass if i==1 and j==1 else frame),out)

# --- Gövde ---------------------------------------------------------------------------------
func build(batch,spec:Dictionary):
	b=batch
	s=spec
	z0=s.deck[0][0]
	z1=s.deck[-1][0]
	arch=s.wheel.r+.05
	axle=s.wheel.r+.02
	var from=b.verts.size()
	hull()
	note(from,"hull")
	from=b.verts.size()
	if s.has("cab"):cabin(s.cab)
	note(from,"roof",[GLASS])
	for p in s.parts:fit(p)

func hull():
	var at={z0:1,z1:1}
	for line in [s.deck,s.wide,s.sill]:
		for p in line:if p[0]>z0+.02 and p[0]<z1-.02:at[p[0]]=1
	for z in [-s.fore-.56,-s.fore-.34,-s.fore-.14,-s.fore+.14,-s.fore+.34,-s.fore+.56,s.aft-.56,s.aft-.34,s.aft-.14,s.aft+.14,s.aft+.34,s.aft+.56]:
		if z>z0+.05 and z<z1-.05:at[z]=1
	var zs=at.keys()
	zs.sort()
	var cut=[zs[0]]
	for z in zs:
		if z-cut.back()<.035:
			if z==z1:cut[-1]=z
			continue
		var gap=z-cut.back()
		var n=ceili(gap/(.2 if s.smooth else .6))
		var from=cut.back()
		for i in n:cut.append(from+gap*(i+1)/n)
	var skirt=ink(s.skirt)
	var rings=[]
	for z in cut:
		var ring=[]
		for p in section(z):ring.append(Vector3(p.x,p.y,z+shear(z,p.y)))
		rings.append(ring)
	for j in rings.size()-1:
		for i in 6:
			var col=skirt if i==0 else (PAINT if i>1 or not s.band else ink(s.band))
			for e in [-1.,1.]:
				var m=Vector3(e,1.,1.)
				var hint=Vector3(e,.05,0.) if i<4 else Vector3(e*.05,1.,0.)
				quad(rings[j][i]*m,rings[j+1][i]*m,rings[j+1][i+1]*m,rings[j][i+1]*m,col,hint)
	for k in 2:
		var ring=rings[0] if k==0 else rings.back()
		var out=Vector3(0.,.1,-1. if k==0 else 1.)
		for i in 6:
			quad(ring[i]*Vector3(-1,1,1),ring[i],ring[i+1],ring[i+1]*Vector3(-1,1,1),skirt if i==0 else PAINT,out)

# Camlı bölüm. "x": bel çizgisindeki yarı genişlik; "taper": arkada ne kadar daralır;
# "lean": tavana doğru ne kadar içeri yatar; "cowl","front","back","tail": ön camın altı,
# üstü, arka camın üstü, altı; "roof": tavan çizgisi [z,y]; "bow": ön camın bombesi;
# "posts": yandaki direkler [alt z, üst z, kalınlık, renk]; "fill": boyalı ya da cam bölmeler;
# "rear": arka camın payları; "tint","rail","top": cam, çerçeve ve tavan rengi.
func cabin(c:Dictionary):
	var glass=c.get("tint","glass")
	var rail=c.get("rail","paint")
	var cover=ink(c.get("top","paint"))
	var span=c.tail-c.cowl
	var hx=func(z:float,y:float)->float:
		var base=c.x-c.get("taper",0.)*clampf((z-c.cowl)/span,0.,1.)
		return base-c.lean*maxf(0.,y-deck(z))
	var low=func(z:float)->float:return deck(z)-.012
	var ridge=func(z:float)->float:return on(c.roof,z,s.smooth)
	var bow:float=c.get("bow",.08)
	var crown:float=c.get("crown",.035)
	# Ön cam: altta ve üstte bombeli.
	var screens=[[c.cowl,c.front,-1.,bow,c.get("wind",[.05,.05,.07,.05])],[c.tail,c.back,1.,bow*.7,c.get("rear",[.08,.08,.08,.08])]]
	if c.get("open",false):screens.pop_back()
	for w in screens:
		var n=4
		var yb=low.call(w[0])
		var yt=ridge.call(w[1])
		var xb=hx.call(w[0],yb)
		var xt=hx.call(w[1],yt)
		var bent=func(u:float,v:float)->Vector3:
			var x=lerpf(xb,xt,v)*u
			var z=lerpf(w[0],w[1],v)+w[2]*w[3]*(1.-u*u)*(1.-.45*v)
			var under=roof_of(x,z)-.012 if v<=0. else 0.
			return Vector3(x,lerpf(under,yt+crown*(1.-u*u),v),z)
		for i in n:
			var u0=-1.+2.*i/n
			var u1=-1.+2.*(i+1)/n
			var pad=[w[4][0],w[4][1]*4. if i==n-1 else 0.,w[4][2],w[4][3]*4. if i==0 else 0.]
			pane([bent.call(u0,0.),bent.call(u1,0.),bent.call(u1,1.),bent.call(u0,1.)],pad,glass,w[4][4] if w[4].size()>4 else rail,Vector3(0.,.4,w[2]))
	if c.get("open",false):
		tub(c,hx)
		return
	# Tavan.
	var rz=[]
	for i in 5:rz.append(lerpf(c.front,c.back,i/4.))
	for i in 4:
		for e in [-1.,1.]:
			var pts=[]
			for z in [rz[i],rz[i+1]]:
				var y=ridge.call(z)
				var x=hx.call(z,y)
				pts.append([Vector3(e*(x+.018),y-.05,z),Vector3(e*x*.97,y+.006,z),Vector3(e*x*.55,y+crown*.75,z),Vector3(0.,y+crown,z)])
			for k in 3:quad(pts[0][k],pts[1][k],pts[1][k+1],pts[0][k+1],cover if k>0 else ink(c.get("gutter",rail)),Vector3(e*(1. if k==0 else .1),.3 if k==0 else 1.,0.))
	# Yan camlar, direkten direğe.
	var posts=[[c.cowl,c.front,.05]]+c.get("posts",[])+[[c.tail,c.back,.05]]
	for i in posts.size()-1:
		var a=posts[i]
		var d=posts[i+1]
		var fill=c.fill[i] if i<c.fill.size() else "glass"
		for e in [-1.,1.]:
			var p=[]
			for q in [[a[0],true],[d[0],true],[d[1],false],[a[1],false]]:
				var y=low.call(q[0]) if q[1] else ridge.call(q[0])-.05
				p.append(Vector3(e*(hx.call(q[0],y)+(0. if q[1] else .018)),y,q[0]))
			var wb=maxf(.05,d[0]-a[0])
			var pad=[c.get("belt",.07),d[2]*.5/wb,.07,a[2]*.5/wb]
			pane(p,pad,glass if fill=="glass" else fill,rail,Vector3(e,.2,0.))
	# Direklerin köşesi.
	var fat:float=c.get("pillar",.032)
	for e in [-1.,1.]:
		for k in [[c.cowl,c.front,fat],[c.tail,c.back,fat*c.get("sail",1.3)]]:
			var yb=low.call(k[0])
			var yt=ridge.call(k[1])
			b.rod(Vector3(e*hx.call(k[0],yb),yb,k[0]),Vector3(e*hx.call(k[1],yt),yt-.02,k[1]),k[2],ink(rail),5)

# Üstü açık araba: koltuklar, direksiyon, takla demirleri.
func tub(c:Dictionary,hx:Callable):
	var from:float=c.front+.02
	var to:float=c.back
	var w:float=c.x-.05
	for i in 3:
		var za=lerpf(from-.2,to,i/3.)
		var zb=lerpf(from-.2,to,(i+1)/3.)
		quad(Vector3(-w,roof_of(w,za)+.01,za),Vector3(w,roof_of(w,za)+.01,za),Vector3(w,roof_of(w,zb)+.01,zb),Vector3(-w,roof_of(w,zb)+.01,zb),HOLE,Vector3.UP)
	var y=deck(to)
	for e in [-1.,1.]:
		b.box(Vector3(e*w*.5,y+.1,to-.16),Vector3(w*.62,.3,.13),ink(c.get("trim",SEAT)),Basis(Vector3.RIGHT,.2))
		b.box(Vector3(e*w*.5,y+.02,to-.42),Vector3(w*.6,.06,.42),ink(c.get("trim",SEAT)))
		b.box(Vector3(e*w*.5,y+.3,to-.1),Vector3(w*.3,.13,.09),ink(c.get("trim",SEAT)))
		b.rod(Vector3(e*hx.call(c.cowl,deck(c.cowl)),deck(c.cowl)-.02,c.cowl),Vector3(e*hx.call(c.front,on(c.roof,c.front)),on(c.roof,c.front),c.front),.032,ink(c.get("rail","black")),5)
		if c.get("hoops",false):
			b.rod(Vector3(e*w*.24,y,to+.06),Vector3(e*w*.3,y+.4,to+.06),.028,CHROME,6)
			b.rod(Vector3(e*w*.76,y,to+.06),Vector3(e*w*.7,y+.4,to+.06),.028,CHROME,6)
			b.rod(Vector3(e*w*.3,y+.4,to+.06),Vector3(e*w*.7,y+.4,to+.06),.028,CHROME,6)
	b.rod(Vector3(-w*.5,y+.1,from+.12),Vector3(-w*.5,y+.115,from+.15),.17,BLACK,12)
	b.box(Vector3(0.,y+.02,from-.02),Vector3(w*2.,.08,.16),BLACK)

# --- Parçalar ------------------------------------------------------------------------------
func fit(p:Array):
	var m=p[0]
	match m:
		# Yüzeye kaplama: [ad, yer, köşeler ya da [x0,x1,y0,y1], renk, (kabartı)]
		"patch","pair":
			var q=p[2] if p[2][0] is Array else rect(p[2][0],p[2][1],p[2][2],p[2][3])
			var out:float=p[4] if p.size()>4 else .012
			var nu=clampi(ceili(absf(q[1][0]-q[0][0])/.3),1,8)
			var nv=clampi(ceili(absf(q[3][1]-q[0][1])/(.3 if p[1]=="top" else .16)),1,10)
			if m=="pair" or p[1]=="side":both(p[1],q,p[3],nu,nv,out)
			else:patch(p[1],q,p[3],nu,nv,out)
		# Kutu: [box, orta, boy, renk, (x ekseninde dönüş)]; "boxes" iki yanda.
		"box","boxes":
			var turn=Basis(Vector3.RIGHT,p[4]) if p.size()>4 else Basis.IDENTITY
			for e in ([-1.,1.] if m=="boxes" else [1.]):b.box(Vector3(p[1][0]*e,p[1][1],p[1][2]),Vector3(p[2][0],p[2][1],p[2][2]),ink(p[3]),turn)
		"rod","rods":
			for e in ([-1.,1.] if m=="rods" else [1.]):b.rod(Vector3(p[1][0]*e,p[1][1],p[1][2]),Vector3(p[2][0]*e,p[2][1],p[2][2]),p[3],ink(p[4]),p[5] if p.size()>5 else 8)
		"round":round_lamp(p)
		"seam":seam(p)
		"arches":arches(p)
		"wing":wing(p)
		"lip":lip(p)
		"pipes":pipes(p)
		"mirrors":mirrors(p)
		"louvre":louvre(p)
		"splitter":splitter(p)
		"grille":grille(p)
		"bumper":bumper(p)
		"arms":arms(p)
		"guard":guard(p)

# Yuvarlak lamba: [round, "front"/"rear", x, y, yarıçap, renk, çerçeve, (çıkıntı)]
func round_lamp(p:Array):
	var front=p[1]=="front"
	var way=-1. if front else 1.
	var out:float=p[7] if p.size()>7 else .02
	for e in [-1.,1.]:
		var z=face_at(p[2],p[3],front)
		var inner=face_at(maxf(0.,p[2]-p[4]),p[3],front)
		z=lerpf(z,inner,.5)
		var at=Vector3(e*p[2],p[3],z)
		b.rod(at-Vector3(0,0,way*.1),at+Vector3(0,0,way*(out+.01)),p[4]+.022,ink(p[6]),14)
		b.rod(at+Vector3(0,0,way*out),at+Vector3(0,0,way*(out+.024)),p[4],ink(p[5]),14)

# Ek yeri: [seam, yer, noktalar, (kalınlık), (renk)]. Yüzeyde ince bir çizgi.
func seam(p:Array):
	var w:float=p[3] if p.size()>3 else .014
	var col=p[4] if p.size()>4 else SEAM
	var line=p[2]
	for i in line.size()-1:
		var a=Vector2(line[i][0],line[i][1])
		var d=Vector2(line[i+1][0],line[i+1][1])
		var n=(d-a).normalized().orthogonal()*w*.5
		var q=[[a.x-n.x,a.y-n.y],[d.x-n.x,d.y-n.y],[d.x+n.x,d.y+n.y],[a.x+n.x,a.y+n.y]]
		var k=clampi(ceili(a.distance_to(d)/.2),1,8)
		if p[1]=="side" or p[1]=="top2" or p[1]=="front2" or p[1]=="rear2":both(p[1].trim_suffix("2"),q,col,k,1,.008)
		else:patch(p[1],q,col,k,1,.008)

# Eklenmiş çamurluk: [arches, ön çıkıntı, arka çıkıntı, bant genişliği, renk, (köşeli mi)]
func arches(p:Array):
	var col=ink(p[4])
	var boxy:bool=p.size()>5 and p[5]
	for w in [[-s.fore,p[1]],[s.aft,p[2]]]:
		if w[1]<=0.:continue
		for e in [-1.,1.]:
			var before=[]
			var n=10
			for i in n+1:
				var a=lerpf(-.18,PI+.18,float(i)/n)
				var dir=Vector2(cos(a),sin(a))
				var r1=arch+p[3]
				if boxy:r1=minf(arch+p[3]*1.45,(arch+p[3])/maxf(absf(dir.x),absf(dir.y))*1.02)
				var inn=Vector2(w[0],axle)+dir*(arch+.004)
				var out=Vector2(w[0],axle)+dir*r1
				var gi=maxf(girth(inn.x,minf(inn.y,deck(inn.x)-.02)),.3)
				var go=maxf(girth(out.x,minf(out.y,deck(out.x)-.02)),.3)
				var x=maxf(gi,go)+w[1]
				var now=[Vector3(e*x,inn.y,inn.x),Vector3(e*(x-.012),lerpf(inn.y,out.y,.72),lerpf(inn.x,out.x,.72)),Vector3(e*(go-.01),out.y,out.x)]
				if not before.is_empty():
					quad(before[0],now[0],now[1],before[1],col,Vector3(e,0.,0.))
					quad(before[1],now[1],now[2],before[2],col,Vector3(e*.6,dir.y,dir.x))
				before=now

# Açıkta duran tekerleğin salıncakları: [arms, ön uzaklık, arka uzaklık, renk]. Uzaklık stance() içinde de sayılır.
func arms(p:Array):
	for w in [[-s.fore,p[1],s.wheel.w[0]],[s.aft,p[2],s.wheel.w[1]]]:
		for e in [-1.,1.]:
			var from=wide(w[0])-.06
			var to=wide(w[0])+w[1]-w[2]*.8
			for y in [.1,-.1]:
				for z in [-.24,.24]:b.rod(Vector3(e*from,s.wheel.r+y*1.2,w[0]+z),Vector3(e*to,s.wheel.r+y,w[0]),.018,ink(p[3]),5)
			b.rod(Vector3(e*from,s.wheel.r+.3,w[0]+.06),Vector3(e*to,s.wheel.r-.06,w[0]+.02),.034,ink("red"),7)

# Tekerlekle dönen dar çamurluk: [guard, z, x, genişlik, renk, ilk açı, son açı]; açı önden (0) arkaya (π).
func guard(p:Array):
	var n=9
	var r:float=s.wheel.r+.06
	for e in [-1.,1.]:
		for i in n:
			var q=[]
			for k in 2:
				var a=lerpf(p[5],p[6],float(i+k)/n)
				var at=Vector3(e*p[2],s.wheel.r+sin(a)*r,p[1]-cos(a)*r)
				q+=[at-Vector3(p[3]*.5,0,0),at+Vector3(p[3]*.5,0,0)]
			var up=Vector3(0.,sin(lerpf(p[5],p[6],(i+.5)/n)),-cos(lerpf(p[5],p[6],(i+.5)/n)))
			quad(q[0],q[1],q[3],q[2],ink(p[4]),up)
			quad(q[0]-up*.015,q[1]-up*.015,q[3]-up*.015,q[2]-up*.015,ink("hole"),-up)

# Kanat: [wing, z, y, yarı genişlik, derinlik, ayak x, renk, ayak rengi, (yan levha boyu)]
func wing(p:Array):
	var y:float=p[2]
	var z:float=p[1]
	var col=ink(p[6])
	b.box(Vector3(0.,y,z),Vector3(p[3]*2.,.03,p[4]),col,Basis(Vector3.RIGHT,.12))
	b.box(Vector3(0.,y+.035,z+p[4]*.46),Vector3(p[3]*2.,.03,.05),col)
	var end:float=p[8] if p.size()>8 else 0.
	for e in [-1.,1.]:
		if p[5]>0.:
			var foot=roof_of(p[5],minf(z-.02,z1-.06))
			b.box(Vector3(e*p[5],(foot+y)*.5-.02,z-.02),Vector3(.03,y-foot-.01,p[4]*.55),ink(p[7]))
		if end>0.:b.box(Vector3(e*p[3],y-.02,z+.02),Vector3(.025,end,p[4]*1.25),col)

# Bagaj ucundaki dudak: [lip, z, yarı genişlik, yükseklik, derinlik, renk]
func lip(p:Array):
	var n=6
	for i in n:
		var xa=lerpf(-p[2],p[2],float(i)/n)
		var xb=lerpf(-p[2],p[2],float(i+1)/n)
		var pts=[]
		for x in [xa,xb]:
			var ya=roof_of(x,p[1]-p[4])
			var yb=roof_of(x,p[1])
			pts.append([Vector3(x,ya+.004,p[1]-p[4]),Vector3(x,yb+p[3],p[1]+.02),Vector3(x,yb-.01,p[1]+.03)])
		quad(pts[0][0],pts[1][0],pts[1][1],pts[0][1],ink(p[5]),Vector3.UP)
		quad(pts[0][1],pts[1][1],pts[1][2],pts[0][2],ink(p[5]),Vector3(0,.2,1))

# Egzoz: [pipes, [x...], y, yarıçap, renk]
func pipes(p:Array):
	for x in p[1]:
		var z=z1+shear(z1,p[2])
		b.rod(Vector3(x,p[2],z-.2),Vector3(x,p[2],z+.05),p[3],ink(p[4]),10)
		b.rod(Vector3(x,p[2],z+.05),Vector3(x,p[2],z+.055),p[3]*.72,HOLE,10)

# Aynalar: [mirrors, z, y, dışarı, boy [x,y,z], renk]
func mirrors(p:Array):
	for e in [-1.,1.]:
		var x=(s.cab.x if s.has("cab") else wide(p[1]))+p[3]
		b.box(Vector3(e*x,p[2],p[1]),Vector3(p[4][0],p[4][1],p[4][2]),ink(p[5]))
		b.rod(Vector3(e*(x-p[4][0]*.3),p[2]-p[4][1]*.3,p[1]),Vector3(e*(s.cab.x-.05),deck(p[1])-.01,p[1]-.02),.018,BLACK,5)

# Yarıklar: [louvre, yer, [x0,x1,y0,y1], kaç, renk, (iki yanda)]
func louvre(p:Array):
	var r=p[2]
	var n:int=p[3]
	for i in n:
		var a=lerpf(r[2],r[3],(i+.18)/n)
		var c=lerpf(r[2],r[3],(i+.82)/n)
		var q=rect(r[0],r[1],a,c)
		if p.size()>5 and p[5]:both(p[1],q,p[4],1,1,.014)
		elif p[1]=="side":both("side",q,p[4],2,1,.014)
		else:patch(p[1],q,p[4],3,1,.014)

# Ön dudak: [splitter, çıkıntı, y, kalınlık, renk, (yarı genişlik)]
func splitter(p:Array):
	var w:float=p[5] if p.size()>5 else wide(z0+.2)
	var n=6
	var y:float=p[2]
	for i in n:
		var pts=[]
		for k in 2:
			var x=lerpf(-w,w,float(i+k)/n)
			var z=face_at(minf(absf(x),wide(z0+.35)*.97),maxf(sill(z0)+.02,y),true)-p[1]
			pts.append([Vector3(x,y,z+.3),Vector3(x,y,z),Vector3(x,y-p[3],z),Vector3(x,y-p[3],z+.3)])
		quad(pts[0][0],pts[1][0],pts[1][1],pts[0][1],ink(p[4]),Vector3.UP)
		quad(pts[0][1],pts[1][1],pts[1][2],pts[0][2],ink(p[4]),Vector3.FORWARD)

# Izgara: [grille, köşeler ya da rect, zemin, çubuk rengi, kaç çubuk, (dikey)]
func grille(p:Array):
	var q=p[1] if p[1][0] is Array else rect(p[1][0],p[1][1],p[1][2],p[1][3])
	patch("front",q,p[2],6,2,.014)
	var n:int=p[4]
	var up:bool=p.size()>5 and p[5]
	for i in n:
		var t=(i+.5)/n
		var g=.13/n
		var at=func(u:float,v:float)->Array:
			return [lerpf(lerpf(q[0][0],q[1][0],u),lerpf(q[3][0],q[2][0],u),v),lerpf(lerpf(q[0][1],q[1][1],u),lerpf(q[3][1],q[2][1],u),v)]
		if up:patch("front",[at.call(t-g,0.),at.call(t+g,0.),at.call(t+g,1.),at.call(t-g,1.)],p[3],1,2,.022)
		else:patch("front",[at.call(0.,t-g),at.call(1.,t-g),at.call(1.,t+g),at.call(0.,t+g)],p[3],6,1,.022)

# Tampon çubuğu: [bumper, "front"/"rear", y0, y1, çıkıntı, renk, yarı genişlik]
func bumper(p:Array):
	var front=p[1]=="front"
	var way=-1. if front else 1.
	var n=8
	var rows=[]
	for i in n+1:
		var x=lerpf(-p[6],p[6],float(i)/n)
		var ym=(p[2]+p[3])*.5
		var z=face_at(x*.985,ym,front)
		rows.append([Vector3(x,p[3],z-way*.03),Vector3(x,p[3],z+way*p[4]),Vector3(x,p[2],z+way*p[4]),Vector3(x,p[2],z-way*.03)])
	for i in n:
		for k in 3:quad(rows[i][k],rows[i+1][k],rows[i+1][k+1],rows[i][k+1],ink(p[5]),[Vector3.UP,Vector3(0,.1,way),Vector3.DOWN][k])
	for r in [rows[0],rows[n]]:quad(r[0],r[1],r[2],r[3],ink(p[5]),Vector3(signf(r[0].x),0.,0.))

# --- Tekerlek ------------------------------------------------------------------------------
# side: hangi yan; w: {"r","w" [ön,arka],"rim" biçim,"col","lip","size" jantın payı}
static func wheel(side:float,w:Dictionary,rear:bool)->Object:
	var b=preload("res://world/batch.gd").new()
	var r:float=w.r
	var h:float=(w.w[1] if rear else w.w[0])*.5
	var col=ink(w.col)
	var edge=ink(w.get("lip",w.col))
	var in_=r*w.get("size",.68)
	# Lastik: yuvarlatılmış omuz.
	b.rod(Vector3(-h*.8,0,0),Vector3(h*.8,0,0),r,TYRE,22,r,false)
	b.rod(Vector3(h*.8,0,0),Vector3(h,0,0),r,TYRE,22,r*.93)
	b.rod(Vector3(-h*.8,0,0),Vector3(-h,0,0),r,TYRE,22,r*.93)
	var at=func(x:float)->Vector3:return Vector3(side*(h+x),0,0)
	b.rod(at.call(0.),at.call(.008),in_,edge,18)
	var deep=ink("hole") if w.rim!="disc" else col
	b.rod(at.call(.008),at.call(.012),in_*.88,deep,18)
	var spoke=func(a:float,wide_:float,from:float,to:float,c:Color,thin:=1.):
		# Göbekten kenara uzanan yassı kol.
		var d=Vector3(0.,cos(a),sin(a))
		var n=Vector3(0.,-sin(a),cos(a))
		var x=side*(h+.02)
		var p=[d*from-n*wide_,d*from+n*wide_,d*to+n*wide_*thin,d*to-n*wide_*thin].map(func(v):return v+Vector3(x,0,0))
		if side>0.:b.quad(p[3],p[2],p[1],p[0],c)
		else:b.quad(p[0],p[1],p[2],p[3],c)
	match w.rim:
		"five":for j in 5:spoke.call(TAU*j/5,.05,.0,in_*.92,col,.8)
		"six":for j in 6:spoke.call(TAU*j/6,.042,.0,in_*.92,col)
		"twin":
			for j in 5:for k in [-.17,.17]:spoke.call(TAU*j/5+k,.02,.04,in_*.92,col)
		"ten":for j in 10:spoke.call(TAU*j/10,.021,.03,in_*.92,col)
		"split":
			# Yarış jantı: uca doğru ikiye ayrılan kollar.
			for j in 8:
				spoke.call(TAU*j/8,.022,.05,in_*.55,col)
				for k in [-.14,.14]:spoke.call(TAU*j/8+k,.014,in_*.48,in_*.92,col)
		"mesh":
			for j in 12:
				var a=TAU*j/12
				for k in [-1.,1.]:
					var d0=Vector3(0,cos(a),sin(a))*in_*.25
					var d1=Vector3(0,cos(a+k*.42),sin(a+k*.42))*in_*.9
					b.rod(d0+at.call(.018),d1+at.call(.018),.012,col,3,.012,false)
		"steel":
			b.rod(at.call(.012),at.call(.02),in_*.84,col,16)
			for j in 8:
				var a=TAU*j/8
				b.rod(Vector3(0,cos(a),sin(a))*in_*.6+at.call(.018),Vector3(0,cos(a),sin(a))*in_*.6+at.call(.026),.026,HOLE,6)
		"dish":
			# Derin jant: geniş parlak kenar, küçük göbek yıldızı.
			b.rod(at.call(.012),at.call(.018),in_*.62,col,14)
			for j in 5:spoke.call(TAU*j/5,.03,.05,in_*.7,col)
		"wire":
			for j in 16:
				var a=TAU*j/16
				b.rod(Vector3(0,cos(a),sin(a))*.05+at.call(.024),Vector3(0,cos(a+.25*(1 if j%2 else -1)),sin(a+.25*(1 if j%2 else -1)))*in_*.9+at.call(.016),.007,col,3,.007,false)
		"star":
			# Kalın, tok beş kollu: aralarında yuvarlak boşluklar.
			b.rod(at.call(.012),at.call(.02),in_*.9,col,18)
			for j in 5:
				var a=TAU*(j+.5)/5
				b.rod(Vector3(0,cos(a),sin(a))*in_*.6+at.call(.018),Vector3(0,cos(a),sin(a))*in_*.6+at.call(.027),in_*.19,HOLE,8)
		"turbine":for j in 9:spoke.call(TAU*j/9,.036,.03,in_*.9,col,.45)
		"disc":
			for j in 10:spoke.call(TAU*j/10,.011,in_*.4,in_*.82,HOLE)
	b.rod(at.call(.014),at.call(.034),w.get("hub",.055),ink(w.get("cap",w.col)),8)
	return b

# Tekerleklerin yeri: dış yüzü gövdenin (varsa eklenmiş çamurluğun) kenarına gelir.
static func stance(spec:Dictionary)->Array:
	var m=new()
	m.s=spec
	var add=[0.,0.]
	for p in spec.parts:if p[0] in ["arches","arms"]:add=[p[1],p[2]]
	return [m.wide(-spec.fore)+m.hip(-spec.fore)+add[0]-spec.wheel.w[0]*.5-.012,m.wide(spec.aft)+m.hip(spec.aft)+add[1]-spec.wheel.w[1]*.5-.012]
