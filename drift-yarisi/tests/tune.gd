extends SceneTree
# Mekanik parçaların ve sürgülerin sürüşe etkisi: düz zeminde ölçülür, fabrika çıkışıyla karşılaştırılır.
# Her parça, sözünü verdiği işi gerçekten yapmalı; hiçbiri drift hissini bozmamalı.
#   godot --headless --path . --script tests/tune.gd [-- araba]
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
const Kit=preload("res://cars/kit.gd")
const Racer=preload("res://race/racer.gd")
const Shop=preload("res://race/shop.gd")
const D:=1./120.
var ground=Plain.new()
var bad:=0
func fresh(id:String,kind:=3,slick:=1.,snow:=0.):
	ground.data.kind=kind
	var s=preload("res://drive/handling.gd").new()
	s.make(id)
	var t=Racer.trim(id)
	s.vigour=t[0]
	s.top=t[1]
	s.hold_on=t[2]
	s.reset(Vector2.ZERO,0.)
	s.slick=slick
	if snow>0.:s.snow=PackedFloat32Array([snow])
	for i in 60:s.step(D,0.,0.,false)
	return s
# Gazla bu hıza kaç saniyede.
func sprint(id:String,to:float,kind:=3,slick:=1.,snow:=0.)->float:
	var s=fresh(id,kind,slick,snow)
	for i in 4800:
		s.step(D,1.,0.,false)
		if s.v.length()>=to:return i*D
	return 40.
func top(id:String)->float:
	var s=fresh(id)
	for i in 5400:s.step(D,1.,0.,false)
	return s.v.length()*3.6
func brake(id:String,slick:=1.,snow:=0.)->float:
	var s=fresh(id,3,slick,snow)
	s.v=Vector2.UP*28.
	var from=s.p
	for i in 2400:
		s.step(D,-1.,0.,false)
		if s.v.length()<1.:break
	return from.distance_to(s.p)
# Gaz ayarıyla sabit hızda dönülen en dar daire: yan ivme, m/s².
func corner(id:String,kind:=3,slick:=1.,snow:=0.)->float:
	var s=fresh(id,kind,slick,snow)
	s.v=Vector2.UP*20.
	var sum=0.
	for i in 480:
		s.step(D,clampf((20.-s.v.length())*.6,0.,1.),1.,false)
		if i>=240:sum+=s.v.length()*absf(angle_difference(was,s.v.angle()))/D
		was=s.v.angle()
	return sum/240.
var was:=0.
# El freniyle girilen driftin tutulan açısı ve bırakınca toparlanma süresi.
func drift(id:String)->Array:
	var s=fresh(id)
	s.v=Vector2.UP*20.
	for i in 60:s.step(D,1.,1.,false)
	var rise=0.
	for i in 30:s.step(D,1.,1.,true)
	rise=absf(rad_to_deg(s.angle))
	var a=0.
	for i in 240:
		s.step(D,1.,1.,false)
		if i>120:a+=absf(rad_to_deg(s.angle))/119.
	var t=0
	while t<360 and (s.slide>.5 or absf(s.angle)>.06):
		s.step(D,1.,0.,false)
		t+=1
	return [a,t*D,rise]
func all(id:String)->Dictionary:
	var d=drift(id)
	return {"0-72":sprint(id,20.),"son hız":top(id),"fren":brake(id),"viraj":corner(id),"açı":d[0],"toparlama":d[1],"giriş":d[2],
		"ıslak viraj":corner(id,3,.72),"ıslak fren":brake(id,.72),"kar viraj":corner(id,3,1.,10.),"kar 0-60":sprint(id,16.7,3,1.,10.),"toprak viraj":corner(id,1)}
# [ad, kurulum, [ölçü, yön (+1 artmalı, -1 azalmalı), en az yüzde]...]
const PLAN:=[
	["Motor 3",{"motor":3},[["0-72",-1,6.]]],
	["Turbo hızlı",{"turbo":1},[["0-72",-1,1.5]]],["Turbo büyük",{"turbo":2},[["0-72",-1,2.],["son hız",1,1.]]],["Kompresör",{"turbo":3},[["0-72",-1,2.5]]],
	["Dörtlü egzoz",{"exhaust":3},[["0-72",-1,.4]]],
	["Hafifletme çok",{"light":3},[["0-72",-1,5.],["viraj",1,.5]]],
	["Yarı kaygan",{"tyre":1},[["viraj",1,1.],["ıslak viraj",-1,1.]]],["Drift lastiği",{"tyre":2},[["açı",1,3.]]],
	["Yağmur lastiği",{"tyre":3},[["ıslak viraj",1,8.],["ıslak fren",-1,5.],["viraj",-1,.5]]],["Kar lastiği",{"tyre":4},[["kar viraj",1,8.],["kar 0-60",-1,8.],["viraj",-1,1.]]],
	["Arazi lastiği",{"tyre":5},[["toprak viraj",1,1.],["viraj",-1,1.]]],
	["Hamur 3",{"grip":3},[["viraj",1,4.]]],["Fren yarış",{"brake":2},[["fren",-1,8.]]],
	["Çift kanat",{"wing":5},[["ıslak viraj",1,.5],["toparlama",-1,1.5]]],
	["Alçak",{"height":-4},[["viraj",1,.4]]],["Yüksek",{"height":4},[["toprak viraj",1,.3]]],
	["Kamber 3°",{"camber":3},[["viraj",1,.5],["fren",1,.5]]],
	["Açı +6",{"lock":6},[["açı",1,6.]]],["Dif. kilitli",{"lsd":3},[["açı",1,2.],["toparlama",1,2.]]],["Dif. açık",{"lsd":-3},[["toparlama",-1,2.]]],
	["El freni sert",{"hand":3},[["giriş",1,5.]]],["El freni kısa",{"hand":-3},[["giriş",-1,3.]]],
	["Denge önde",{"bias":4},[["toparlama",-1,1.]]],["Denge arkada",{"bias":-4},[["toparlama",1,1.]]],
	["Tam yarış",{"arches":2,"split":3,"canard":1,"skirt":2,"wing":4,"hood":5,"diff":1,"width":2,"motor":3,"turbo":2,"light":3,"tyre":1,"grip":3,"brake":2,"camber":3,"height":-2},[["0-72",-1,20.],["viraj",1,8.]]]]
func _init():
	L.use(ground)
	var args=OS.get_cmdline_user_args()
	var car=args[0] if args.size()>0 else "coupe"
	var stock=all(car)
	print(car,"  ",stock)
	for p in PLAN:
		var b={}
		for k in p[1]:if Kit.allowed(car,k,p[1][k]):b[k]=p[1][k]
		if b.is_empty():continue
		var id=Kit.write(car,b)
		var now=all(id)
		var line=""
		for k in now:
			var per=(now[k]/maxf(stock[k],.001)-1.)*100.
			if absf(per)>=.3:line+="  %s %+.1f%%"%[k,per]
		var miss=[]
		for w in p[2]:if (now[w[0]]/maxf(stock[w[0]],.001)-1.)*100.*w[1]<w[2]:miss.append(w[0])
		if now["açı"]<18. or now["açı"]>48. or now["toparlama"]>1.7:miss.append("drift hissi %.0f° %.1f sn"%[now["açı"],now["toparlama"]])
		bad+=miss.size()
		var pt=Shop.points(id)
		print("%s %-15s%s  | %d/%d/%d%s"%["tamam" if miss.is_empty() else "HATA ",p[0],line,pt.race,pt.drift,pt.arena,"  EKSİK: "+", ".join(miss) if not miss.is_empty() else ""])
	print("AYAR %s: %d hata"%[car,bad])
	quit(1 if bad>0 else 0)
