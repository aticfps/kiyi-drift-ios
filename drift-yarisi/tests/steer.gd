extends SceneTree
# Drift hissi, uçsuz bucaksız düz zeminde: araba el freni olmadan yapışıktır, tam direksiyonda bile
# savrulmaz; el freni kaydırır, direksiyon basılıyken orta açıda kalır, bırakılınca bir saniye
# içinde yumuşakça toplanır ve eski yöne çekmez; ters kırmak toplar ama öbür yana savurmaz. Sonda "N hata" yazar.
#   godot --headless --path . --script tests/steer.gd
class Plain extends RefCounted:
	var data={"kind":3,"hills":0.,"sea":-9999.}
	var wall:=9.
	var half:=5.5
	var length:=1e6
	var open_:=false
	var deck:=false
	func seek(p:Vector2):return PackedFloat32Array([0.,data.kind,0.,0.,0.,-1.,999.,0.,0.,0.,6.,1e9])
	func height(_p):return 0.
	func shore(_p):return 99.
const L=preload("res://world/land.gd")
var bad:=0
# plan: [süre, direksiyon, el freni, gaz]...; son parça boyunca .1 sn'de bir [açı, yolun dönüşü, kayıyor mu].
func drive(kind:int,snow:float,start:float,plan:Array)->Array:
	var t=Plain.new()
	t.data.kind=kind
	L.use(t)
	var s=preload("res://drive/handling.gd").new()
	s.make("coupe")
	s.reset(Vector2.ZERO,0.)
	if snow>0.:s.snow=PackedFloat32Array([snow])
	for i in 60:s.step(1./120.,0.,0.,false)
	s.v=Vector2.UP*start
	for i in 60:s.step(1./120.,1.,0.,false)
	for part in plan.slice(0,-1):
		for i in int(part[0]*120.):s.step(1./120.,part[3],part[1],part[2])
	var last=plan[-1]
	var way=s.v.angle()
	var row=[]
	for i in int(last[0]*120.)+1:
		if i%12==0:row.append([rad_to_deg(s.angle),rad_to_deg(angle_difference(way,s.v.angle())),s.slide>.5])
		s.step(1./120.,last[3],last[1],last[2])
	return row
# Viraja girilmiş, el freni .25 sn çekilmiş: ilk 1.2 saniye.
func entry(kind:int,snow:float,start:float)->Array:
	var a=drive(kind,snow,start,[[.3,1.,false,1.],[.25,1.,true,1.]])
	return a+drive(kind,snow,start,[[.3,1.,false,1.],[.25,1.,true,1.],[.95,1.,false,1.]]).slice(1)
func until(row:Array)->float:
	var last=0.
	for i in row.size():
		if row[i][2]:last=i*.1
	return last
func say(good:bool,what:String,row:Array,step:=3):
	bad+=int(not good)
	var line="%s %-34s"%["tamam" if good else "HATA ",what]
	for i in range(0,row.size(),step):line+=" %d°%s/%d°"%[row[i][0],"*" if row[i][2] else "",row[i][1]]
	print(line)
func _init():
	print("açı (* kayıyor) / yolun dönüşü, son hareketten sonra 0.3 sn arayla")
	for g in [["asfalt",3,0.],["toprak",1,0.],["kar",3,14.]]:
		for v in [14.,22.]:
			var name="%s %d m/s "%[g[0],v]
			var into=[[.3,1.,true,1.],[.9,1.,false,1.]]
			var r=drive(g[1],g[2],v,[[3.,1.,false,1.]])
			say(r.all(func(k):return absf(k[0])<14. and not k[2]) and absf(r[20][1])>30.,name+"tam direksiyon: yapışık",r)
			r=drive(g[1],g[2],v,[[1.,1.,false,1.],[1.5,0.,false,1.]])
			say(until(r)==0. and absf(r[15][0])<2. and absf(r[15][1]-r[6][1])<4.,name+"düz dönüşü bırak",r)
			r=drive(g[1],g[2],v,into+[[3.,1.,false,1.]])
			say(r.all(func(k):return k[2] and k[0]>22. and k[0]<40.),name+"tut: orta açı",r)
			# Giriş yumuşak: açı .1 sn'de 7°'den çok büyümez, duraksamaz, hedefi taşmaz.
			r=entry(g[1],g[2],v)
			var steps=range(1,r.size()).map(func(k):return r[k][0]-r[k-1][0])
			say(steps.max()<7. and steps.slice(0,7).min()>1. and r[10][0]>24. and r.all(func(k):return k[0]<34.),name+"el freniyle giriş",r,1)
			r=drive(g[1],g[2],v,into+[[3.,0.,false,1.]])
			# Çeyrek saniye sonra hâlâ yan gider, birden düzelmez; bir saniyede biter, yol bükülmez.
			say(r[3][0]>.6*r[0][0] and until(r)>.5 and until(r)<1.3 and absf(r[30][1])<14. and r.all(func(k):return k[0]>-4.),name+"bırak",r)
			r=drive(g[1],g[2],v,into+[[1.5,-1.,false,1.]])
			say(until(r)<1. and r.all(func(k):return k[0]>-14.),name+"ters kır: toplar",r)
			r=drive(g[1],g[2],v,into+[[.35,-1.,true,1.],[1.,-1.,false,1.]])
			say(r[10][0]<-20. and r[10][2],name+"ters + el freni: öbür yan",r)
			r=drive(g[1],g[2],v,[[.25,1.,true,1.],[2.,0.,false,1.]])
			say(r.any(func(k):return k[2]) and until(r)<1.2 and absf(r[20][0])<3.,name+"kısa el freni",r)
	print("%d hata"%bad)
	quit(bad)
