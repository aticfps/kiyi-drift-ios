extends SceneTree
# Yolun derisi: aynı pist ve tohum her cihazda aynı harita; aynı virajda kuru, ıslak, buzlu ve karlı
# fren ve viraj tutuşu ayrı; kuru yolda sürüş derisiz haliyle bire bir; aşınma, dolma, eşitleme.
#   godot --headless --path . --script tests/skin.gd [-- <kaçıncı parça>/<kaç parça>]
const Crust=preload("res://race/skin.gd")
const L=preload("res://world/land.gd")
const Handling=preload("res://drive/handling.gd")
const Kit=preload("res://cars/kit.gd")
var Skies=load("res://race/sky.gd")
var all=load("res://race/tracks.gd").LIST
var bad:=0
func ok(what:String,good:bool,more:=""):
	if not good:bad+=1
	print(("  tamam  " if good else "  HATA   ")+what+("  "+more if more!="" else ""))

func track(i:int):
	var t=load("res://race/track.gd").new()
	t.build(all[i])
	L.use(t)
	return t
func skin(t,seed_:=5,id:="clear"):
	var s=Crust.new()
	s.lay(t,t.data,seed_,Skies.SKIES[Skies.index(id)])
	return s
func hash_of(s)->int:return hash([s.rows,s.stain,s.cells])

# Hepsi aynı yerde ve hızda: along metresinde off kadar yanda.
func car(t,s,what:String,along:float,off:float,v:float):
	var sim=Handling.new()
	sim.make(what)
	sim.skin=s
	sim.reset(t.place(along,off),Vector2.UP.angle_to(t.heading(along)))
	sim.v=Vector2.UP.rotated(sim.yaw)*v
	if s!=null and s.lying>.05:sim.snow=PackedFloat32Array([s.lying])
	return sim

# Yolu izleyerek durur.
func brake(t,s,what:String,along:float,off:float)->float:
	var sim=car(t,s,what,along,off,80./3.6)
	var gone=0.
	for i in 120*12:
		var was=sim.p
		var road=L.road_at(sim.p)
		sim.step(1./120.,-1.,clampf(Vector2.UP.rotated(sim.yaw).angle_to(t.place(road[3]+9.)-sim.p)*3.,-1.,1.),false,false)
		gone+=was.distance_to(sim.p)
		if sim.v.length()<.4:break
	return gone

# Uçsuz bucaksız düz bir alan: viraj tutuşu orada, tam kırılı döner. Yan ivme.
class Plain extends RefCounted:
	var data={"kind":3,"hills":0.,"sea":-9999.}
	var length:=1e6
	var open_:=false
	var deck:=false
	var first:=0.
	func seek(_p:Vector2):return PackedFloat32Array([0.,data.kind,0.,0.,0.,-1.,999.,0.,0.,0.,5.5,1e9])
	func height(_p):return 0.
	func shore(_p):return 99.
func corner(t,s,what:String)->float:
	var field=Plain.new()
	field.data.kind=t.data.kind
	L.use(field)
	var sim=Handling.new()
	sim.make(what)
	sim.skin=s
	sim.reset(Vector2.ZERO,0.)
	if s.lying>.05:sim.snow=PackedFloat32Array([s.lying])
	sim.v=Vector2.UP*22.2
	var sum=0.
	for i in 300:
		var was=sim.v
		sim.step(1./120.,clampf((22.2-sim.v.length())*.6,0.,1.),1.,false,false)
		if i>=150:sum+=sim.v.length()*absf(was.angle_to(sim.v))*120.
	L.use(t)
	return sum/150.

# Havayı zorla: her yer aynı.
func force(s,of:Dictionary,cell:=Color(.5,0.,0.,.5)):
	s.calm=false
	for k in ["wet","rain","glaze","lying"]:s.set(k,of.get(k,0.))
	for i in s.rows*s.W:
		for q in 4:s.cells[i*4+q]=int(cell[q]*255.)

func _init():
	var arg=OS.get_cmdline_user_args()
	var part=0
	var parts=1
	if not arg.is_empty() and "/" in arg[0]:
		part=int(arg[0].get_slice("/",0))-1
		parts=int(arg[0].get_slice("/",1))
	if part==0:first()
	print("Her pist")
	var worst=0.
	for i in all.size():
		if i%parts!=part:continue
		var t=track(i)
		Crust.known.clear()
		var from=Time.get_ticks_usec()
		var a=skin(t,77,"rain")
		var took=(Time.get_ticks_usec()-from)/1000.
		worst=maxf(worst,took)
		var b=skin(t,77,"rain")
		Crust.known.clear()
		var c=skin(t,77,"rain")
		# Sağanakta bile yolun bir yanından geçilir; birikinti de vardır.
		a.calm=false
		a.wet=1.
		a.rain=1.
		var shut=0
		var pools=0
		for r in a.rows:
			var free=false
			for k in a.W:
				if absf(a.side(k))>1.:continue
				var w=a.water(a.pick((r*a.W+k)*4),1.,1.)
				if w<.76:free=true
				elif w>.8:pools+=1
			shut+=int(not free)
		var share=pools/float(a.rows*14)
		var good=hash_of(a)==hash_of(b) and hash_of(a)==hash_of(c) and shut<a.rows*.04 and share>.02 and share<.62
		if not good:ok(all[i].id,false,"aynı %s, kapalı sıra %d/%d, birikinti %%%d"%[hash_of(a)==hash_of(c),shut,a.rows,share*100.])
	print("  en uzun kurulum %.0f ms"%worst)
	print("%d hata"%bad)
	quit(bad)

func first():
	var t=track(0)
	print("Kuru yol eskisi gibi")
	for what in ["coupe","pickup","van","sturm"]:
		var s=skin(t)
		s.tick(0.,load("res://world/weather.gd").new(),0.,15.)
		var two=[]
		for k in 2:
			var sim=car(t,s if k==0 else null,what,-40.,0.,6.)
			var trace=[]
			for i in 120*14:
				var turn=sin(i*.011)*1.3
				sim.step(1./120.,1. if i%700<610 else -1.,clampf(turn,-1.,1.),i%430<40,i%900>820)
				if i%60==0:trace.append([sim.p,sim.yaw,sim.v])
			two.append(trace)
		ok(what,two[0]==two[1])
	print("Aynı viraj, 80 km/sa hızdan fren")
	var at=0.
	for k in int(t.length):if absf(t.bend_at(k))>absf(t.bend_at(at)):at=k
	at-=34.
	var states={"kuru":{},"ıslak":{"wet":.9,"rain":.5},"karlı":{"lying":9.},"buzlu":{"glaze":.85}}
	var far={}
	var hold={}
	for id in states:
		var s=skin(t)
		force(s,states[id],Color(.45,0.,0.,.5))
		far[id]=brake(t,s,"kite",at,0.)
		hold[id]=corner(t,s,"kite")
	print("  fren: "+", ".join(far.keys().map(func(k):return "%s %.1f m"%[k,far[k]])))
	print("  viraj: "+", ".join(hold.keys().map(func(k):return "%s %.1f m/s²"%[k,hold[k]])))
	ok("dördü ayrı",far["kuru"]+2.<far["ıslak"] and far["ıslak"]+2.<far["karlı"] and far["karlı"]+6.<far["buzlu"])
	ok("virajda da",hold["kuru"]>hold["ıslak"]+1. and hold["ıslak"]>hold["karlı"]+1. and hold["ıslak"]>hold["buzlu"]+1.)
	print("Lastikler")
	var rows=[["kuru",{},Color(.45,0,0,.5)],["ıslak",{"wet":.9,"rain":.5},Color(.45,0,0,.5)],["birikinti",{"wet":1.,"rain":.8},Color(.8,0,0,.5)],["taze kar",{"lying":9.},Color(.4,0,0,.5)],["ezik kar",{"lying":9.},Color(.4,1,0,.5)],["buz",{"glaze":.85},Color(.4,0,0,.7)]]
	var names=Kit.SLOTS.tyre.opts.map(func(o):return o[0])
	var got={}
	for r in rows:
		got[r[0]]=[]
		for v in names.size():
			var s=skin(t)
			force(s,r[1],r[2])
			var what=Kit.write("kite",{"tyre":v})
			got[r[0]].append([brake(t,s,what,at,0.),corner(t,s,what)])
		print("  %-10s"%r[0]+"  ".join(range(names.size()).map(func(v):return "%s %.0f m %.1f"%[names[v],got[r[0]][v][0],got[r[0]][v][1]])))
	var best=func(road):
		var b=0
		for v in names.size():if got[road][v][1]>got[road][b][1]:b=v
		return b
	ok("kuruda yarı kaygan, suda yağmur, karda kar lastiği",best.call("kuru")==1 and best.call("ıslak")==3 and best.call("birikinti")==3 and best.call("taze kar")==4 and best.call("ezik kar")==4 and best.call("buz")==4)
	var soil=track(1)
	var mud=[]
	for v in names.size():
		var s=skin(soil)
		force(s,{"wet":1.,"rain":.7},Color(.6,0,0,.5))
		mud.append(corner(soil,s,Kit.write("kite",{"tyre":v})))
	print("  çamur     "+"  ".join(range(names.size()).map(func(v):return "%s %.1f"%[names[v],mud[v]])))
	ok("çamurda arazi lastiği",mud[5]==mud.max())
	L.use(t)
	print("Aşınma ve dolma")
	var w=load("res://world/weather.gd").new()
	var s=skin(t,5,"rain")
	w.wetness=.75
	s.tick(0.,w,0.,12.)
	var c0=s.read(100.,0.)
	for i in 160:s.press(100.,0.,t.half_at(100.),.01)
	var c1=s.read(100.,0.)
	ok("geçilen yer kurur",s.water(c1,.75,0.)<s.water(c0,.75,0.)-.3,"%.2f -> %.2f"%[s.water(c0,.75,0.),s.water(c1,.75,0.)])
	w.rain=1.
	for i in 30*45:s.tick(1./30.,w,0.,12.)
	ok("yağmur yeniden örter",s.read(100.,0.).g<c1.g*.35,"%.2f -> %.2f"%[c1.g,s.read(100.,0.).g])
	var other=skin(t,5,"rain")
	var n=0
	while n<s.rows:
		other.patch(n,s.slice(n))
		n+=s.SLICE
	ok("odada aşınma aynı",other.cells==s.cells)
	other.patch(-4,PackedByteArray([1,2]))
	other.patch(99999,s.slice(0))
	ok("bozuk dilim atılır",other.cells==s.cells)
	var road=L.road_at(t.place(100.,1.))
	var from=Time.get_ticks_usec()
	for i in 20000:s.feel(road,20.,0.,0.,0.)
	print("  bir sorgu %.2f us"%((Time.get_ticks_usec()-from)/20000.))
	from=Time.get_ticks_usec()
	for i in 600:s.tick(1./30.,w,0.,12.)
	print("  bir adım %.0f us, saniyede 30 kez"%((Time.get_ticks_usec()-from)/600.))
	print("Yarış içinde değişen hava")
	var kinds={}
	var wrong=[]
	for d in all:
		for i in 40:
			var p=Skies.plan(d,{"how":["track","random"][i%2]},i*13+1)
			if p.turn=="":continue
			kinds[p.sky+">"+p.turn]=kinds.get(p.sky+">"+p.turn,0)+1
			if p!=Skies.plan(d,{"how":["track","random"][i%2]},i*13+1) or p.turn in d.get("never",[]):wrong.append(p)
	print("  "+", ".join(kinds.keys().map(func(k):return "%s %d"%[k,kinds[k]])))
	ok("aynı tohum aynı dönüş",wrong.is_empty() and kinds.size()>8)
	var lost=[]
	for k in kinds:
		var from_=k.get_slice(">",0)
		var to_=k.get_slice(">",1)
		var i=0
		var p
		while true:
			var d=all[i%all.size()]
			p=Skies.plan(d,{"how":"random"},i)
			if p.sky==from_ and p.turn==to_:
				var sky=Skies.new()
				sky.begin(d,JSON.parse_string(JSON.stringify(p)))
				var was=[sky.weather.rain,sky.weather.snowfall,sky.weather.wetness]
				for q in 30*110:sky.tick(1./30.,true)
				var now=[sky.weather.rain,sky.weather.snowfall,sky.weather.wetness]
				var fell=Skies.SKIES[Skies.index(to_)].force[0]
				# Kuru yer bulutun daha azını alır.
				if absf(maxf(now[0]+.45*sky.weather.hail,now[1])-fell)>.34 or sky.name()!=sky.turned.name:lost.append("%s %s: %s -> %s"%[d.id,k,was,now])
				break
			i+=1
			if i>60000:break
	ok("döndüğü havaya varır",lost.is_empty(),"\n".join(lost))
