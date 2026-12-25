extends SceneTree
# Drift hissi, uçsuz bucaksız düz zeminde: gazda bırakılan kayma ağır ağır söner ve araba eski
# yöne çekmez; gazı kesmek ya da ters dokunmak toplar; ters basılı tutmak öbür yana savurur;
# kısa direksiyon dokunuşu düz yolda drift açmaz, el freni açar. Sonda "N hata" yazar.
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
			var r=drive(g[1],g[2],v,into+[[4.,0.,false,1.]])
			# Yarım saniye sonra hâlâ yan gider, sonra kendiliğinden biter; yol artık bükülmez.
			say(absf(r[5][0])>.6*absf(r[0][0]) and absf(r[0][0])>30. and until(r)>1. and until(r)<3.2 and absf(r[40][1]-r[4][1])<9. and absf(r[40][1])<26.,name+"gazda bırak",r)
			r=drive(g[1],g[2],v,into+[[2.,0.,false,0.]])
			say(until(r)<1.1,name+"gazı da bırak",r)
			r=drive(g[1],g[2],v,into+[[.28,-1.,false,1.],[2.,0.,false,1.]])
			say(until(r)<1.2 and r.all(func(k):return k[0]>-20.),name+"ters dokun",r)
			r=drive(g[1],g[2],v,into+[[1.3,-1.,false,1.]])
			say(r[13][0]<-30. and r.all(func(k):return k[2]),name+"ters tut: öbür yana",r)
			r=drive(g[1],g[2],v,into+[[4.,1.,false,1.]])
			say(r.all(func(k):return k[2] and k[0]>30. and k[0]<70.) and r[40][1]!=0.,name+"tut",r,6)
			r=drive(g[1],g[2],v,[[.2,1.,false,1.],[1.5,0.,false,1.]])
			say(until(r)==0. and not r[0][2] and absf(r[15][1])<20.,name+"kısa dokunuş",r)
			r=drive(g[1],g[2],v,[[.25,1.,true,1.],[.3,1.,false,1.],[.8,0.,false,1.]])
			say(r[0][2] and r[4][2],name+"kısa el freni",r)
			# Parmak basıp çekerek açı korunur: .15 basılı, .25 boş.
			var plan=[[.3,1.,true,1.],[.4,1.,false,1.]]
			for i in 6:plan.append_array([[.25,0.,false,1.],[.15,1.,false,1.]])
			r=drive(g[1],g[2],v,plan+[[.1,0.,false,1.]])
			say(r[0][2] and r[0][0]>25.,name+"dokunarak",r)
	print("%d hata"%bad)
	quit(bad)
