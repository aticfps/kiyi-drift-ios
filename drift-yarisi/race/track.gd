extends RefCounted
# Bir pistin geometrisi: ortası, yönleri, bir noktanın pistteki yeri ve yerin yüksekliği.
# world/land.gd bütün soruları buraya sorar.
const CELL:=2.
const REACH:=26.
# Bundan uzakta pistin nerede olduğu kimseyi ilgilendirmez.
const FAR:=60.
var data:={}
var pts:=PackedVector2Array()
var dirs:=PackedVector2Array()
# Her noktada dönüşün eğriliği, sağa artı, 1/m.
var bend:=PackedFloat32Array()
var n:=0
var step:=1.
var length:=0.
var box:=Rect2()
var near:=PackedInt32Array()
var wide:=0
var high:=0
var half:=5.5
var wall:=9.
var waves:=[]
# Her noktada yolun yüksekliği, yarı genişliği ve duvarın uzaklığı.
var tall:=PackedFloat32Array()
var halves:=PackedFloat32Array()
var walls:=PackedFloat32Array()
# Yokuşlu ve yatık pistlerde arazinin yükseklikleri, GRAIN metrede bir.
const GRAIN:=4.
var relief:=PackedFloat32Array()
var across:=0
var down:=0
var origin:=Vector2.ZERO
var rough:=FastNoiseLite.new()

func build(of:Dictionary):
	data=of
	half=of.half
	wall=of.wall
	trace()
	index()
	var rng=RandomNumberGenerator.new()
	rng.seed=of.seed
	waves=[]
	for i in 5:
		var a=rng.randf()*TAU
		var k=TAU/rng.randf_range(90.,210.)
		waves.append([cos(a)*k,sin(a)*k,rng.randf()*TAU,of.hills*rng.randf_range(.5,1.)])
	relief.clear()
	if of.has("rim") or of.has("bank"):raise_land()

# Yolun çizgisi; harita için bu kadarı yeter.
func trace():
	var tags=[]
	resample(corners(data.path,tags),tags)

# Çokgenin köşelerini verilen yarıçapla yuvarlar. Köşenin dördüncü sayısı yolun orada kaç metre
# yüksekte, beşincisi yarı genişliğinin ne olduğudur. tags: her noktanın köşesi.
static func corners(path:Array,tags:=[])->PackedVector2Array:
	var out=PackedVector2Array()
	var m=path.size()
	for i in range(1,m+1):
		var c=path[i%m]
		var a=path[(i-1)%m]
		var b=path[(i+1)%m]
		var at=Vector2(c[0],c[1])
		var u=(Vector2(a[0],a[1])-at).normalized()
		var v=(Vector2(b[0],b[1])-at).normalized()
		if absf(u.cross(v))<.03:
			out.append(at)
			tags.append(i)
			continue
		var angle=acos(clampf(u.dot(v),-1.,1.))
		var r:float=c[2]
		var cut=r/tan(angle*.5)
		var middle=at+(u+v).normalized()*(r/sin(angle*.5))
		var from=at+u*cut-middle
		var turn=from.angle_to(at+v*cut-middle)
		var parts=maxi(2,ceili(absf(turn)*r))
		for k in parts+1:
			out.append(middle+from.rotated(turn*k/parts))
			tags.append(i)
	return out

# Eşit aralıklı noktalar; sıfırıncı nokta başlangıç düzlüğünün ortasıdır.
func resample(line:PackedVector2Array,tags:Array):
	var at=line[line.size()-1]
	var total=0.
	var m=line.size()
	for i in m:total+=line[i].distance_to(line[(i+1)%m])
	n=roundi(total/1.5)
	step=total/n
	length=total
	var first=at.distance_to(line[0])
	# line[0] ikinci köşenin yayının başı; ondan geriye gidilir.
	var want=-minf(first*.36,34.)
	var i=0
	var walked=0.
	pts.clear()
	var need=fposmod(want,total)
	var path=data.path
	var mark=func(c:int,what:int,usual:float)->float:
		var q=path[c%path.size()]
		return q[what] if q.size()>what else usual
	tall.resize(n)
	halves.resize(n)
	for k in n:
		var d=need+k*step
		while walked+line[i%m].distance_to(line[(i+1)%m])<d:
			walked+=line[i%m].distance_to(line[(i+1)%m])
			i+=1
		var a=line[i%m]
		var b=line[(i+1)%m]
		var t=(d-walked)/maxf(.0001,a.distance_to(b))
		pts.append(a.lerp(b,t))
		tall[k]=lerpf(mark.call(tags[i%m],3,0.),mark.call(tags[(i+1)%m],3,0.),t)
		halves[k]=lerpf(mark.call(tags[i%m],4,data.half),mark.call(tags[(i+1)%m],4,data.half),t)
	tall=blur(blur(blur(tall,6),6),6)
	halves=blur(blur(halves,5),5)
	walls=halves.duplicate()
	for k in n:walls[k]+=data.wall-data.half
	# Yayların düzlüklere bağlandığı yerler hafifçe yumuşar.
	for round_ in 6:
		var soft=pts.duplicate()
		for k in n:soft[k]=pts[k]*.5+(pts[(k+1)%n]+pts[(k-1+n)%n])*.25
		pts=soft
	dirs.resize(n)
	bend.resize(n)
	for k in n:dirs[k]=(pts[(k+1)%n]-pts[(k-1+n)%n]).normalized()
	for k in n:bend[k]=dirs[(k-1+n)%n].angle_to(dirs[(k+1)%n])/(2.*step)
	box=Rect2(pts[0],Vector2.ZERO)
	for p in pts:box=box.expand(p)

static func blur(of:PackedFloat32Array,r:int)->PackedFloat32Array:
	var out=of.duplicate()
	var m=of.size()
	var sum=0.
	for k in range(-r,r+1):sum+=of[posmod(k,m)]
	for k in m:
		out[k]=sum/(2.*r+1.)
		sum+=of[(k+r+1)%m]-of[posmod(k-r,m)]
	return out

# Yolun altı ve kıyısı yolun yüksekliğindedir; arası gergin bir örtü gibi dolar. "rim": pistin
# kuzeyinde ve güneyinde arazinin yüksekliği, "crag": kayalıkların kabartısı, "ledge": yamacın
# basamaklarının boyu, "bank": virajların
# en çok ne kadar yattığı.
func raise_land():
	var rim=data.get("rim",[0.,0.])
	var crag:float=data.get("crag",0.)
	var bank:float=data.get("bank",0.)
	rough.seed=data.seed
	rough.frequency=.021
	var lean=blur(blur(bend,6),6)
	origin=box.position-Vector2(72.,72.)
	var span=box.size+Vector2(144.,144.)
	var had=PackedFloat32Array()
	var wide_=0
	var high_=0
	for level in 3:
		var s=GRAIN*[4.,2.,1.][level]
		var nx=int(span.x/s)+2
		var ny=int(span.y/s)+2
		var v=PackedFloat32Array()
		v.resize(nx*ny)
		var free=PackedInt32Array()
		for j in ny:
			for i in nx:
				var p=origin+Vector2(i,j)*s
				var at=j*nx+i
				var k=nearest(p)
				if k>=0:
					var d=p-pts[k]
					var off=dirs[k].cross(d)
					if absf(off)<walls[k]+3.+s*.4:
						v[at]=tall[k]-clampf(off,-walls[k],walls[k])*clampf(lean[k]*4.,-bank,bank)
						continue
				if i==0 or j==0 or i==nx-1 or j==ny-1:
					v[at]=lerpf(rim[0],rim[1],clampf((p.y-box.position.y)/box.size.y,0.,1.))
					continue
				free.append(at)
				if level==0:v[at]=lerpf(rim[0],rim[1],clampf((p.y-box.position.y)/box.size.y,0.,1.))
				else:
					var x=mini(i/2,wide_-2)
					var y=mini(j/2,high_-2)
					var u=i*.5-x
					var w=j*.5-y
					v[at]=lerpf(lerpf(had[y*wide_+x],had[y*wide_+x+1],u),lerpf(had[(y+1)*wide_+x],had[(y+1)*wide_+x+1],u),w)
		for turn in [24,8,3][level]:
			for at in free:v[at]=(v[at-1]+v[at+1]+v[at-nx]+v[at+nx])*.25
		if level==2 and crag>0.:
			for at in free:
				var p=origin+Vector2(at%nx,at/nx)*s
				var k=nearest(p)
				var away=99. if k<0 else p.distance_to(pts[k])-walls[k]
				v[at]+=crag*smoothstep(4.,24.,away)*(rough.get_noise_2dv(p)*1.6+.25)
		if level==2 and data.has("ledge"):
			# Yamaç basamak basamaktır: düzlükler ve aralarında dik kaya.
			var tread:float=data.ledge
			for at in free:
				var p=origin+Vector2(at%nx,at/nx)*s
				var k=nearest(p)
				var away=99. if k<0 else p.distance_to(pts[k])-walls[k]
				var up=v[at]/tread+.35*rough.get_noise_2dv(p*.6)
				v[at]=lerpf(v[at],(floorf(up)+smoothstep(.42,.58,up-floorf(up)))*tread,smoothstep(1.5,5.,away))
		had=v
		wide_=nx
		high_=ny
	relief=had
	across=wide_
	down=high_

# Yumuşak eğri: ışık yolda kırılmadan akar.
func risen(p:Vector2)->float:
	var q=(p-origin)/GRAIN
	var i=clampi(roundi(q.x),1,across-2)
	var j=clampi(roundi(q.y),1,down-2)
	var u=clampf(q.x-i,-.5,.5)
	var w=clampf(q.y-j,-.5,.5)
	var a=.5*(.5-u)*(.5-u)
	var b=.75-u*u
	var c=.5*(.5+u)*(.5+u)
	var k=j*across+i
	return .5*(.5-w)*(.5-w)*(a*relief[k-across-1]+b*relief[k-across]+c*relief[k-across+1])+(.75-w*w)*(a*relief[k-1]+b*relief[k]+c*relief[k+1])+.5*(.5+w)*(.5+w)*(a*relief[k+across-1]+b*relief[k+across]+c*relief[k+across+1])

func half_at(along:float)->float:return halves[int(fposmod(along,length)/step)%n]
func wall_at(along:float)->float:return walls[int(fposmod(along,length)/step)%n]
# Duvardan dışarı kaç metre; uzaklarda 99.
func beyond(p:Vector2)->float:
	var k=nearest(p)
	if k>=0:return p.distance_to(pts[k])-walls[k]
	# Dizinin dışı: 6 m'lik karelerde kabaca.
	var cell=Vector2i((p/6.).floor())
	if not distant.has(cell):
		var mid=(Vector2(cell)+Vector2(.5,.5))*6.
		var best=1e9
		for i in range(0,n,3):best=minf(best,mid.distance_squared_to(pts[i]))
		distant[cell]=sqrt(best)-wall
	return distant[cell]
var distant:={}

# Hangi noktanın en yakın olduğu, 2 m'lik karelerde bir kez hesaplanır.
func index():
	var from=box.grow(REACH+4.)
	wide=ceili(from.size.x/CELL)
	high=ceili(from.size.y/CELL)
	near.resize(wide*high)
	near.fill(-1)
	var best=PackedFloat32Array()
	best.resize(wide*high)
	best.fill(REACH*REACH)
	var r=ceili(REACH/CELL)
	for k in range(0,n,2):
		var q=(pts[k]-from.position)/CELL
		var cx=int(q.x)
		var cy=int(q.y)
		for y in range(maxi(0,cy-r),mini(high,cy+r+1)):
			for x in range(maxi(0,cx-r),mini(wide,cx+r+1)):
				var d=((x+.5-q.x)*(x+.5-q.x)+(y+.5-q.y)*(y+.5-q.y))*CELL*CELL
				var at=y*wide+x
				if d<best[at]:
					best[at]=d
					near[at]=k
	corner=from.position
var corner:=Vector2.ZERO

func nearest(p:Vector2)->int:
	var q=(p-corner)/CELL
	if q.x<0. or q.y<0. or q.x>=wide or q.y>=high:return -1
	return near[int(q.y)*wide+int(q.x)]

# Biçimi oyundaki yollarınkiyle aynı: [0] yolun yarı genişliği 4 sayılarak ortaya uzaklık,
# sağa artı; [1] zemin; [2] yükseklik; [3] başlangıçtan metre; [4],[5] yön; [7] metre olarak
# uzaklık; [8] eğrilik; [9] uzaklığın büyüklüğü; [10] yolun yarı genişliği; [11] duvar.
func seek(p:Vector2)->PackedFloat32Array:
	var k=nearest(p)
	if k<0:return PackedFloat32Array([99.,data.kind,0.,0.,0.,1.,999.,99.,0.,99.,half,wall])
	var best=1e9
	var at=k
	var t=0.
	for j in range(k-2,k+3):
		var a=pts[posmod(j,n)]
		var b=pts[posmod(j+1,n)]
		var ab=b-a
		var s=clampf((p-a).dot(ab)/ab.length_squared(),0.,1.)
		var d=p.distance_squared_to(a+ab*s)
		if d<best:
			best=d
			at=posmod(j,n)
			t=s
	var next=(at+1)%n
	var dir=dirs[at].lerp(dirs[next],t).normalized()
	var off=dir.cross(p-pts[at].lerp(pts[next],t))
	var h=lerpf(halves[at],halves[next],t)
	return PackedFloat32Array([off*4./h,data.kind,0.,(at+t)*step,dir.x,dir.y,999.,off,lerpf(bend[at],bend[next],t),absf(off),h,lerpf(walls[at],walls[next],t)])

func place(along:float,off:=0.)->Vector2:
	var k=fposmod(along,length)/step
	var i=int(k)%n
	var j=(i+1)%n
	var t=k-floorf(k)
	var dir=dirs[i].lerp(dirs[j],t).normalized()
	return pts[i].lerp(pts[j],t)+dir.orthogonal()*-off

func heading(along:float)->Vector2:
	var k=fposmod(along,length)/step
	return dirs[int(k)%n].lerp(dirs[(int(k)+1)%n],k-floorf(k)).normalized()

func bend_at(along:float)->float:
	return bend[int(fposmod(along,length)/step)%n]

# Metre olarak denize uzaklık, denizde eksi.
func shore(p:Vector2)->float:
	return minf(p.y-data.sea+2.6*sin(p.x*.031)+1.3*sin(p.x*.083+1.3),99.)

func height(p:Vector2)->float:
	var up=risen(p) if across>0 and not relief.is_empty() else 0.
	if data.hills<=0.:return up
	var h=0.
	for w in waves:h+=sin(p.x*w[0]+p.y*w[1]+w[2])*w[3]
	h+=data.hills*1.6
	return maxf(h,0.)*smoothstep(2.,46.,shore(p)) +up if data.sea>-9000. else h+up
