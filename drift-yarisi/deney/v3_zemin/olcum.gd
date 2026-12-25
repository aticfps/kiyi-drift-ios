extends SceneTree
class Plain extends RefCounted:
	var data={"kind":3,"hills":0.,"sea":-9999.}
	var wall:=9.
	var half:=5.5
	var length:=1e6
	var open_:=false
	var deck:=false
	func seek(_p:Vector2):return PackedFloat32Array([0.,data.kind,0.,0.,0.,-1.,999.,0.,0.,0.,5.5,1e9])
	func height(_p):return 0.
	func shore(_p):return 99.
class One extends "res://race/skin.gd":
	var cell:=Color(0.,0.,0.,0.)
	func read(_a:float,_o:float)->Color:return cell
const D:=1./120.
const SURF:=[["Kuru asfalt",3,{},0.],["Islak asfalt",3,{"wet":.9,"rain":.7,"r":.35},0.],["Kuruyan çizgi",3,{"wet":.5,"r":.35,"g":.8},0.],["Birikinti",3,{"wet":1.,"rain":.7,"r":.8},0.],["Yağ",3,{"b":1.,"stain":1},0.],["Buz",3,{"glaze":.85,"a":1.},0.],["Taze kar",3,{},12.],["Ezik kar",3,{"g":1.},12.],["Toprak",1,{},0.],["Çamur",1,{"wet":1.,"rain":.6,"r":.7},0.],["Kumlu asfalt",3,{"b":1.,"stain":2},0.]]
const TYRES:=[["Fabrika",0],["Yarı kaygan",1],["Yağmur",3],["Kar",4],["Arazi",5]]
var ground=Plain.new()
var was:=0.
func fresh(id,s_):
	ground.data.kind=s_[1]
	var s=load("res://drive/handling.gd").new()
	s.make(id)
	var t=load("res://race/racer.gd").trim(id)
	s.vigour=t[0];s.top=t[1];s.hold_on=t[2]
	s.reset(Vector2.ZERO,0.)
	if s_[3]>0.:s.snow=PackedFloat32Array([s_[3]])
	var k=One.new()
	var o=s_[2]
	k.cell=Color(o.get("r",.2),o.get("g",0.),o.get("b",0.),o.get("a",0.))
	k.wet=o.get("wet",0.);k.rain=o.get("rain",0.);k.glaze=o.get("glaze",0.);k.stain=o.get("stain",1);k.lying=s_[3]
	if not "ESKI" in OS.get_cmdline_user_args():s.skin=k
	for i in 30:s.step(D,0.,0.,false)
	return s
func _init():
	load("res://world/land.gd").use(ground)
	var K=load("res://cars/kit.gd")
	for m in ["fren","viraj"]:
		print("== ",m)
		for s_ in SURF:
			var row=s_[0].rpad(15)
			for t in TYRES:
				var id="kite" if t[1]==0 else "kite#"+K.code(K.write("kite",{"tyre":t[1]}))
				var s=fresh(id,s_)
				s.v=Vector2.UP*22.2
				if m=="fren":
					var from=s.p
					for i in 3600:
						s.step(D,-1.,0.,false)
						if s.v.length()<.6:break
					row+=("%.0f m"%from.distance_to(s.p)).rpad(10)
				else:
					var sum=0.
					for i in 360:
						s.step(D,clampf((22.2-s.v.length())*.6,0.,1.),1.,false)
						if i>=180:sum+=s.v.length()*absf(angle_difference(was,s.v.angle()))/D
						was=s.v.angle()
					row+=("%.1f"%(sum/180.)).rpad(10)
			print(row," ",(fresh("kite",s_).felt_front[4]))
	quit()
