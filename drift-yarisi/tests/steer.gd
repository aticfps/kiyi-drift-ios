extends SceneTree
# Direksiyon bırakılınca araba eski yöne çekmemeli, kısa dokunuşlarla drift sürmeli:
# uçsuz bucaksız düz zeminde ölçer. Sonda "N hata" yazar.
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
# plan: [süre, direksiyon, el freni]...; son satır direksiyonun bırakıldığı andır.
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
	for part in plan:
		for i in int(part[0]*120.):s.step(1./120.,1.,part[1],part[2])
	var from=s.yaw
	var way=s.v.angle()
	var deepest=absf(s.angle)
	var row=[]
	for i in 361:
		if i in [60,120,240,360]:row.append([rad_to_deg(angle_difference(from,s.yaw)),rad_to_deg(angle_difference(way,s.v.angle())),s.slide])
		s.step(1./120.,1.,0.,false)
	return [rad_to_deg(deepest),row]
func _init():
	for g in [["asfalt",3,0.],["toprak",1,0.],["kar",3,14.]]:
		for c in [["tutunan viraj",[[.7,1.,false]]],["uzun viraj",[[1.6,1.,false]]],["el freni, bırak",[[.35,1.,true],[.7,1.,false]]],["el freni, ters, bırak",[[.35,1.,true],[.7,1.,false],[.35,-1.,false]]],["kısa dokunuş",[[.15,1.,false]]]]:
			for v in [14.,24.]:
				var r=drive(g[1],g[2],v,c[1])
				# Bir saniyede toplanmış, sonra düz gidiyor olmalı.
				var good=not r[1][1][2]>.5 and absf(r[1][3][1]-r[1][1][1])<6. and absf(r[1][3][1])<32.
				bad+=int(not good)
				var line="%s %-7s %-22s %2d m/s açı %3d°"%["tamam" if good else "HATA ",g[0],c[0],v,r[0]]
				for k in r[1]:line+=" | burun %+4d° yol %+4d° %s"%[k[0],k[1],"kay" if k[2]>.5 else "   "]
				print(line)
		# Parmak basıp çekerek: .22 sn basılı, .12 sn boş.
		var plan=[[.35,1.,true]]
		for i in 8:plan.append_array([[.12,0.,false],[.22,1.,false]])
		for v in [14.,24.]:
			var r=drive(g[1],g[2],v,plan)
			bad+=int(r[0]<14.)
			print("%s %-7s dokunarak drift         %2d m/s açı %3d°"%["tamam" if r[0]>=14. else "HATA ",g[0],v,r[0]])
	print("%d hata"%bad)
	quit(bad)
