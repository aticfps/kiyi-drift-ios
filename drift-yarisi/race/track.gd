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

func build(of:Dictionary):
	data=of
	half=of.half
	wall=of.wall
	var line=corners(of.path)
	resample(line)
	index()
	var rng=RandomNumberGenerator.new()
	rng.seed=of.seed
	waves=[]
	for i in 5:
		var a=rng.randf()*TAU
		var k=TAU/rng.randf_range(90.,210.)
		waves.append([cos(a)*k,sin(a)*k,rng.randf()*TAU,of.hills*rng.randf_range(.5,1.)])

# Çokgenin köşelerini verilen yarıçapla yuvarlar.
static func corners(path:Array)->PackedVector2Array:
	var out=PackedVector2Array()
	var m=path.size()
	for i in range(1,m+1):
		var c=path[i%m]
		var a=path[(i-1)%m]
		var b=path[(i+1)%m]
		var at=Vector2(c[0],c[1])
		var u=(Vector2(a[0],a[1])-at).normalized()
		var v=(Vector2(b[0],b[1])-at).normalized()
		var angle=acos(clampf(u.dot(v),-1.,1.))
		var r:float=c[2]
		var cut=r/tan(angle*.5)
		var middle=at+(u+v).normalized()*(r/sin(angle*.5))
		var from=at+u*cut-middle
		var turn=from.angle_to(at+v*cut-middle)
		var parts=maxi(2,ceili(absf(turn)*r))
		for k in parts+1:out.append(middle+from.rotated(turn*k/parts))
	return out

# Eşit aralıklı noktalar; sıfırıncı nokta başlangıç düzlüğünün ortasıdır.
func resample(line:PackedVector2Array):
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
	var fetch=func(d:float)->Vector2:
		while walked+line[i%m].distance_to(line[(i+1)%m])<d:
			walked+=line[i%m].distance_to(line[(i+1)%m])
			i+=1
		var a=line[i%m]
		var b=line[(i+1)%m]
		return a.lerp(b,(d-walked)/maxf(.0001,a.distance_to(b)))
	for k in n:pts.append(fetch.call(need+k*step))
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
# uzaklık; [8] eğrilik; [9] uzaklığın büyüklüğü.
func seek(p:Vector2)->PackedFloat32Array:
	var k=nearest(p)
	if k<0:return PackedFloat32Array([99.,data.kind,0.,0.,0.,1.,999.,99.,0.,99.])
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
	return PackedFloat32Array([off*4./half,data.kind,0.,(at+t)*step,dir.x,dir.y,999.,off,lerpf(bend[at],bend[next],t),absf(off)])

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
	if data.hills<=0.:return 0.
	var h=0.
	for w in waves:h+=sin(p.x*w[0]+p.y*w[1]+w[2])*w[3]
	h+=data.hills*1.6
	return maxf(h,0.)*smoothstep(2.,46.,shore(p)) if data.sea>-9000. else h
