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
# Başlangıcı ve bitişi ayrı yol ("sprint"): çizginin gerisinde RUN_UP, ilerisinde RUN_OUT metre
# daha yol vardır. Metre hep başlangıç çizgisinden sayılır; yol first'ten last'a uzanır, bir tur
# lap metredir.
const RUN_UP:=52.
const RUN_OUT:=132.
var open_:=false
var first:=0.
var last:=0.
var lap:=0.
# Kendi üstünden geçen yol: yukarıdaki yolun havada kaldığı aralıklar, [ilk nokta, son nokta,
# alttaki yolun noktası]. Yer iki katlıdır; soran hangi kattaysa deck onu söyler.
var bridges:=[]
var deck:=false
var aloft:={}
var lean:=PackedFloat32Array()
# Köprünün iki ucunda dolgu bu kadar içeri girer, araba bu kadar önce kata çıkar.
const HEEL:=8.
const EARLY:=6.

func build(of:Dictionary):
	data=of
	half=of.half
	wall=of.wall
	trace()
	cross()
	index()
	var rng=RandomNumberGenerator.new()
	rng.seed=of.seed
	waves=[]
	for i in 5:
		var a=rng.randf()*TAU
		var k=TAU/rng.randf_range(90.,210.)
		waves.append([cos(a)*k,sin(a)*k,rng.randf()*TAU,of.hills*rng.randf_range(.5,1.)])
	relief.clear()
	lean=blur(blur(bend,6,open_),6,open_)
	pools=of.get("lakes",[])
	if of.has("rim") or of.has("bank") or not bridges.is_empty():raise_land()

# Yolun çizgisi; harita için bu kadarı yeter.
func trace():
	open_=data.get("sprint",false)
	var tags=[]
	if open_:
		tack(ends(data.path,tags),tags)
		return
	resample(corners(data.path,tags),tags)

# Çokgenin köşelerini verilen yarıçapla yuvarlar. Köşenin dördüncü sayısı yolun orada kaç metre
# yüksekte, beşincisi yarı genişliğinin ne olduğudur. tags: her noktanın köşesi.
static func corners(path:Array,tags:=[])->PackedVector2Array:
	var out=PackedVector2Array()
	var m=path.size()
	for i in range(1,m+1):
		round_off(path,i,out,tags)
	return out

# Ucu açık yol: ilk ve son köşe yolun iki ucudur.
static func ends(path:Array,tags:=[])->PackedVector2Array:
	var out=PackedVector2Array([Vector2(path[0][0],path[0][1])])
	tags.append(0)
	for i in range(1,path.size()-1):round_off(path,i,out,tags)
	out.append(Vector2(path[-1][0],path[-1][1]))
	tags.append(path.size()-1)
	return out

static func round_off(path:Array,i:int,out:PackedVector2Array,tags:Array):
	var m=path.size()
	var c=path[i%m]
	var a=path[(i-1)%m]
	var b=path[(i+1)%m]
	var at=Vector2(c[0],c[1])
	var u=(Vector2(a[0],a[1])-at).normalized()
	var v=(Vector2(b[0],b[1])-at).normalized()
	if absf(u.cross(v))<.03:
		out.append(at)
		tags.append(i)
		return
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

func tack(line:PackedVector2Array,tags:Array):
	var total=0.
	for i in line.size()-1:total+=line[i].distance_to(line[i+1])
	n=roundi(total/1.5)+1
	step=total/(n-1)
	length=total
	first=-RUN_UP
	last=total-RUN_UP
	lap=last-RUN_OUT
	pts.clear()
	tall.resize(n)
	halves.resize(n)
	var i=0
	var walked=0.
	for k in n:
		var d=k*step
		while i<line.size()-2 and walked+line[i].distance_to(line[i+1])<d:
			walked+=line[i].distance_to(line[i+1])
			i+=1
		var t=clampf((d-walked)/maxf(.0001,line[i].distance_to(line[i+1])),0.,1.)
		pts.append(line[i].lerp(line[i+1],t))
		tall[k]=lerpf(mark(tags[i],3,0.),mark(tags[i+1],3,0.),t)
		halves[k]=lerpf(mark(tags[i],4,data.half),mark(tags[i+1],4,data.half),t)
	finish_line()

# Köşenin what'ıncı sayısı.
func mark(c:int,what:int,usual:float)->float:
	var q=data.path[c%data.path.size()]
	return q[what] if q.size()>what else usual

# Eşit aralıklı noktalar; sıfırıncı nokta başlangıç düzlüğünün ortasıdır.
func resample(line:PackedVector2Array,tags:Array):
	var at=line[line.size()-1]
	var total=0.
	var m=line.size()
	for i in m:total+=line[i].distance_to(line[(i+1)%m])
	n=roundi(total/1.5)
	step=total/n
	length=total
	first=0.
	last=total
	lap=total
	var straight=at.distance_to(line[0])
	# line[0] ikinci köşenin yayının başı; ondan geriye gidilir.
	var want=-minf(straight*.36,34.)
	var i=0
	var walked=0.
	pts.clear()
	var need=fposmod(want,total)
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
		tall[k]=lerpf(mark(tags[i%m],3,0.),mark(tags[(i+1)%m],3,0.),t)
		halves[k]=lerpf(mark(tags[i%m],4,data.half),mark(tags[(i+1)%m],4,data.half),t)
	finish_line()

# Yolun yumuşatılması ve ondan çıkan sayılar; iki tür yol için aynı.
func finish_line():
	for turn in 3:tall=blur(tall,6,open_)
	for turn in 2:halves=blur(halves,5,open_)
	walls=halves.duplicate()
	for k in n:walls[k]+=data.wall-data.half
	# Yayların düzlüklere bağlandığı yerler hafifçe yumuşar.
	for round_ in 6:
		var soft=pts.duplicate()
		for k in n:soft[k]=pts[k]*.5+(pts[after(k,1)]+pts[after(k,-1)])*.25
		if open_:
			soft[0]=pts[0]
			soft[n-1]=pts[n-1]
		pts=soft
	dirs.resize(n)
	bend.resize(n)
	for k in n:dirs[k]=(pts[after(k,1)]-pts[after(k,-1)]).normalized()
	for k in n:bend[k]=dirs[after(k,-1)].angle_to(dirs[after(k,1)])/(2.*step)
	box=Rect2(pts[0],Vector2.ZERO)
	for p in pts:box=box.expand(p)

# k'nın by nokta sonrası: ucu açık yol uçta durur.
func after(k:int,by:int)->int:return clampi(k+by,0,n-1) if open_ else posmod(k+by,n)

# Yolun kendisiyle kesiştiği yerler: üstten geçen, yüksek olandır. "spans": altında yol olmayan
# köprüler, [x, z, x, z, ayak aralığı]: iki ucuna en yakın noktalar arası havadadır; altındaki
# yolun noktası yerine -1 yazılır. Ayak aralığı 0 ise ayakları çevre dosyası kurar.
func cross():
	bridges=[]
	if not data.has("flyover"):return
	for s in data.get("spans",[]):
		var a=closest(Vector2(s[0],s[1]))
		var b=closest(Vector2(s[2],s[3]))
		bridges.append([mini(a,b),maxi(a,b),-1,s[4]])
	for i in range(0,n-1):
		for j in range(i+20,n-1):
			if not open_ and i+n-j<20 or pts[i].distance_squared_to(pts[j])>9.:continue
			if Geometry2D.segment_intersects_segment(pts[i],pts[i+1],pts[j],pts[j+1])==null:continue
			var over=i if tall[i]>tall[j] else j
			var under=j if over==i else i
			var had=bridges.filter(func(b):return b[2]<0 and over>b[0] and over<b[1])
			if not had.is_empty():
				had[0][2]=under
				continue
			var sine=maxf(.3,absf(dirs[i].cross(dirs[j])))
			var reach_=(walls[under]+4.+walls[over]*absf(dirs[i].dot(dirs[j])))/sine+5.+HEEL
			var most=ceili(reach_/step)
			bridges.append([over-most,over+most,under])

func closest(p:Vector2)->int:
	var best=0
	for k in n:
		if p.distance_squared_to(pts[k])<p.distance_squared_to(pts[best]):best=k
	return best

# Bu metrede yol havada mı? grow: aralığın iki ucuna eklenen metre.
func on_deck(along:float,grow:=0.)->bool:
	for b in bridges:
		if along>=first+b[0]*step-grow and along<=first+b[1]*step+grow:return true
	return false

static func blur(of:PackedFloat32Array,r:int,open:=false)->PackedFloat32Array:
	var out=of.duplicate()
	var m=of.size()
	var sum=0.
	if open:
		for k in range(-r,r+1):sum+=of[clampi(k,0,m-1)]
		for k in m:
			out[k]=sum/(2.*r+1.)
			sum+=of[mini(k+r+1,m-1)]-of[maxi(k-r,0)]
		return out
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
				var k=footing(p)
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
		if level==2 and not bridges.is_empty():
			# Köprünün altı boş kalsın.
			for at in free:
				var k=overhead(origin+Vector2(at%nx,at/nx)*s)
				if k>=0:v[at]=minf(v[at],tall[k]-3.6)
		if level==2 and data.has("steep"):
			# Düz yerde dolgunun eteği uzamaz.
			for at in free:
				var p=origin+Vector2(at%nx,at/nx)*s
				v[at]=lerpf(v[at],lerpf(rim[0],rim[1],clampf((p.y-box.position.y)/box.size.y,0.,1.)),smoothstep(3.,data.steep,beyond(p)))
		if level==2 and not pools.is_empty():
			# Göller düz; kıyıları altıncı sayı kadar metrede araziye çıkar.
			for at in free:
				var p=origin+Vector2(at%nx,at/nx)*s
				for l in pools:v[at]=lerpf(l[4],v[at],smoothstep(0.,l[5],lake(p,l)))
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

# Metrenin noktası, kesirli. Ucu açık yolda uçların dışı uçtur.
func spot_of(along:float)->float:return clampf((along-first)/step,0.,n-1.001) if open_ else fposmod(along,length)/step
# Metrenin pistteki yeri.
func norm(along:float)->float:return clampf(along,first,last) if open_ else fposmod(along,length)
func half_at(along:float)->float:return halves[int(spot_of(along))%n]
func wall_at(along:float)->float:return walls[int(spot_of(along))%n]
# Duvardan dışarı kaç metre; uzaklarda 99.
func beyond(p:Vector2)->float:
	var k=nearest(p)
	var up=aloft.get(cell_of(p),-1)
	if up>=0:
		var off=p.distance_to(pts[up])-walls[up]
		return off if k<0 else minf(off,p.distance_to(pts[k])-walls[k])
	if k>=0:return p.distance_to(pts[k])-walls[k]
	# Dizinin dışı: 6 m'lik karelerde kabaca.
	var cell=Vector2i((p/6.).floor())
	if not distant.has(cell):
		var mid=(Vector2(cell)+Vector2(.5,.5))*6.
		# Yol parça parça aranır: ortası çok uzaktaki parçaya hiç bakılmaz.
		if lumps.is_empty():
			for i in range(0,n,48):
				var far=0.
				var m=pts[mini(i+24,n-1)]
				for j in range(i,mini(i+48,n),3):far=maxf(far,m.distance_to(pts[j]))
				lumps.append([m,far,i])
		var best=1e9
		for l in lumps:
			var least=maxf(0.,mid.distance_to(l[0])-l[1])
			if least*least>=best:continue
			for i in range(l[2],mini(l[2]+48,n),3):best=minf(best,mid.distance_squared_to(pts[i]))
		distant[cell]=sqrt(best)-wall
	return distant[cell]
var distant:={}
var lumps:=[]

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
	aloft.clear()
	for k in range(0,n,2):
		if hung(k,0):continue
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
	# Üst kat: yalnız köprülerin çevresi.
	var most={}
	for b in bridges:
		for k in range(b[0]-14,b[1]+15):
			var i=after(k,0)
			var reach_=ceili((walls[i]+7.)/CELL)
			var c=Vector2i(((pts[i]-corner)/CELL).floor())
			for y in range(c.y-reach_,c.y+reach_+1):
				for x in range(c.x-reach_,c.x+reach_+1):
					var at=y*wide+x
					var d=((Vector2(x,y)+Vector2(.5,.5))*CELL+corner).distance_squared_to(pts[i])
					if d<most.get(at,1e9):
						most[at]=d
						aloft[at]=i

# Nokta bir köprünün üstünde mi; inset kadar içeride.
func hung(k:int,inset:int)->bool:
	for b in bridges:
		if k>b[0]+inset and k<b[1]-inset or k+n>b[0]+inset and k+n<b[1]-inset or k-n>b[0]+inset and k-n<b[1]-inset:return true
	return false

func cell_of(p:Vector2)->int:
	var q=(p-corner)/CELL
	return -1 if q.x<0. or q.y<0. or q.x>=wide or q.y>=high else int(q.y)*wide+int(q.x)

# Arazinin yapıştığı nokta: dolgular köprünün iki ucunda biraz içeri girer.
func footing(p:Vector2)->int:
	var up=aloft.get(cell_of(p),-1)
	if up>=0 and hung(up,0) and not hung(up,roundi(HEEL/step)) and p.distance_to(pts[up])<walls[up]+2.:return up
	return nearest(p)

# Yalnız köprünün üstündeki yol, yoksa -1.
func overhead(p:Vector2)->int:
	var up=aloft.get(cell_of(p),-1)
	return up if up>=0 and hung(up,0) else -1
var corner:=Vector2.ZERO

func nearest(p:Vector2)->int:
	var q=(p-corner)/CELL
	if deck:
		var up=aloft.get(int(q.y)*wide+int(q.x),-1)
		if up>=0:return up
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
	for j in range(maxi(0,k-2),mini(n-1,k+3)) if open_ else range(k-2,k+3):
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
	return PackedFloat32Array([off*4./h,data.kind,0.,first+(at+t)*step,dir.x,dir.y,999.,off,lerpf(bend[at],bend[next],t),absf(off),h,lerpf(walls[at],walls[next],t)])

func place(along:float,off:=0.)->Vector2:
	var k=spot_of(along)
	var i=int(k)%n
	var j=(i+1)%n
	var t=k-floorf(k)
	var dir=dirs[i].lerp(dirs[j],t).normalized()
	return pts[i].lerp(pts[j],t)+dir.orthogonal()*-off

func heading(along:float)->Vector2:
	var k=spot_of(along)
	return dirs[int(k)%n].lerp(dirs[(int(k)+1)%n],k-floorf(k)).normalized()

func bend_at(along:float)->float:
	return bend[int(spot_of(along))%n]

# Metre olarak denize uzaklık, denizde eksi.
func shore(p:Vector2)->float:
	var d=minf(p.y-data.sea+2.6*sin(p.x*.031)+1.3*sin(p.x*.083+1.3),99.)
	for l in pools:d=minf(d,lake(p,l))
	return d

# "lakes": göller, [x, z, yarı en, yarı boy, su yüzü, kıyının genişliği]. Kıyıya metre, içeride eksi.
var pools:=[]
func lake(p:Vector2,l:Array)->float:
	var q=p-Vector2(l[0],l[1])
	var r=Vector2(l[2],l[3])
	var a=(q/r).length()
	var b=(q/(r*r)).length()
	return (a*(a-1.)/b if b>.0001 else -minf(r.x,r.y))+1.5*sin(p.x*.13+p.y*.05)+1.1*sin(p.y*.17-p.x*.07+2.)

# Bitkiler ve kum için kıyıya uzaklık: gölün kıyısı denizinkinden dardır.
func bank(p:Vector2)->float:
	var d=minf(p.y-data.sea+2.6*sin(p.x*.031)+1.3*sin(p.x*.083+1.3),99.)
	var wide_=1. if data.get("lagoon",false) else 4.
	for l in pools:d=minf(d,lake(p,l)*wide_)
	return d

func height(p:Vector2)->float:
	var up=risen(p) if across>0 and not relief.is_empty() else 0.
	if deck:
		var k=aloft.get(cell_of(p),-1)
		if k>=0:return deck_height(p,k,up)
	if data.hills<=0.:return up
	var h=0.
	for w in waves:h+=sin(p.x*w[0]+p.y*w[1]+w[2])*w[3]
	h+=data.hills*1.6
	return maxf(h,0.)*smoothstep(2.,46.,shore(p)) +up if data.sea>-9000. else h+up

# Köprünün üstü: arazi değil yolun kendi yüksekliği; uçlarda birinden ötekine geçer.
func deck_height(p:Vector2,k:int,ground:float)->float:
	var ab=pts[after(k,1)]-pts[after(k,-1)]
	var t=clampf((p-pts[k]).dot(ab)/ab.length_squared()*2.,-1.,1.)
	var j=after(k,1 if t>0. else -1)
	var most:float=data.get("bank",0.)
	var top=lerpf(tall[k],tall[j],absf(t))-clampf(dirs[k].cross(p-pts[k]),-walls[k],walls[k])*clampf(lean[k]*4.,-most,most)
	var inside=-99.
	for b in bridges:
		for turn in [-n,0,n]:inside=maxf(inside,minf(k+t+turn-b[0],b[1]-k-t-turn)*step)
	return lerpf(ground,top,smoothstep(-3.,2.,inside))

# Ucu açık yolun ucundaki engele göre: içerideyse eksi, geçtiyse artı metre.
func beyond_end(p:Vector2)->float:
	# Yalnız ucun yakınında: yol kıvrılıp ucun hizasına başka yerde de gelebilir.
	var most=-99.
	if p.distance_to(pts[0])<walls[0]+10.:most=(pts[0]-p).dot(dirs[0])+3.
	if p.distance_to(pts[n-1])<walls[n-1]+10.:most=maxf(most,(p-pts[n-1]).dot(dirs[n-1])+3.)
	return most
