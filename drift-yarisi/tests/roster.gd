extends SceneTree
# Her arabanın sürüşü sayıyla: hızlanma, son hız, frenleme, drift açısı, bırakınca sürmesi, ters kırınca toplanması
# ve sürücünün pistlerdeki tur süresi. Sonda "N hata".
#   godot --headless --path . --script tests/roster.gd -- [kaçıncı/kaça] [id ...] [from=<ilk pist>] [to=<son pist, hariç>]
const L=preload("res://world/land.gd")
class Plain extends RefCounted:
	var data={"kind":3,"hills":0.,"sea":-9999.}
	var wall:=9.
	var half:=5.5
	var length:=1e6
	var open_:=false
	var deck:=false
	func seek(_p:Vector2):return PackedFloat32Array([0.,data.kind,0.,0.,0.,-1.,999.,0.,0.,0.,6.,1e9])
	func height(_p):return 0.
	func shore(_p):return 99.
var bad:=0
func fresh(id:String)->Object:
	var s=preload("res://drive/handling.gd").new()
	s.make(id)
	var T=preload("res://race/racer.gd").TRIM
	if T.has(id):
		s.vigour=T[id][0]
		s.top=T[id][1]
		s.hold_on=T[id][2]
	s.reset(Vector2.ZERO,0.)
	for i in 60:s.step(1./120.,0.,0.,false)
	return s
func lap(id:String,t)->Array:
	L.use(t)
	var s=fresh(id)
	s.reset(t.place(0.,0.),Vector2.UP.angle_to(t.heading(0.)))
	var brain=preload("res://race/brain.gd").new()
	brain.setup(3,.8,0.)
	var travel=0.
	var along=0.
	var clock=0.
	var first=0.
	var slow=0.
	var wide_=0.
	while clock<240.:
		t.deck=not t.bridges.is_empty() and t.on_deck(along,t.EARLY)
		if int(clock*120.+.5)%2==0:brain.think(1./60.,s)
		s.step(1./120.,brain.gas,brain.steer,brain.brake,false)
		clock+=1./120.
		var r=L.road_at(s.p)
		if r[9]<90.:
			travel+=wrapf(r[3]-along,-t.length*.5,t.length*.5)
			along=r[3]
		if s.v.length()<2. and clock>3.:slow+=1./120.
		if s.slide>.5:wide_+=1./120.
		if t.open_ and travel>=t.lap:return [clock,slow,s.damage,wide_/clock]
		if first==0. and travel>=t.length:first=clock
		if travel>=t.length*2.:return [clock-first,slow,s.damage,wide_/clock]
	return [999.,slow,s.damage,0.]
func _init():
	var a=Array(OS.get_cmdline_user_args())
	var skip=0
	var last=999
	for x in a:
		if x.begins_with("from="):skip=int(x.substr(5))
		if x.begins_with("to="):last=int(x.substr(3))
	a=a.filter(func(x):return not "=" in x)
	var ids=["coupe","pickup","van"]+load("res://cars/list.gd").CARS.map(func(c):return c.id)
	if not a.is_empty() and "/" in a[0]:
		var k=int(a[0].get_slice("/",0))
		var n=int(a[0].get_slice("/",1))
		ids=range(ids.size()).filter(func(i):return i%n==k).map(func(i):return ids[i])
	elif not a.is_empty():ids=a
	var tracks=[]
	for d in load("res://race/tracks.gd").LIST.slice(skip,last):
		var t=load("res://race/track.gd").new()
		t.build(d)
		tracks.append(t)
	for id in ids:
		var flat=Plain.new()
		L.use(flat)
		var s=fresh(id)
		var t20=0.
		var shifts=0
		for i in 120*14:
			s.step(1./120.,1.,0.,false)
			shifts+=int(s.shifted>0)
			if t20==0. and s.v.length()>=20.:t20=i/120.
		var top=s.v.length()
		var from=s.p
		while s.v.length()>.3:s.step(1./120.,-1.,0.,false)
		var stop=s.p.distance_to(from)/(top*top)*400.
		# El freniyle girilen, içe kırık direksiyonla tutulan drift; sonra bırakılır.
		s=fresh(id)
		s.v=Vector2.UP*17.
		for i in 40:s.step(1./120.,1.,1.,true)
		var most=0.
		for i in 200:
			s.step(1./120.,1.,.8,false)
			if i>80:most=maxf(most,absf(s.angle))
		var held=rad_to_deg(absf(s.angle))
		var way=s.v.angle()
		var clear=0.
		var pull=0.
		for i in 360:
			s.step(1./120.,1.,0.,false)
			if s.slide>.5:clear=i/120.
			if i==60:way=s.v.angle()
		pull=absf(rad_to_deg(angle_difference(way,s.v.angle())))
		# Gazda bırakılınca kayma sürer ama yol eski yana bükülmez; ters bir dokunuş toplar.
		s=fresh(id)
		s.v=Vector2.UP*17.
		for i in 40:s.step(1./120.,1.,1.,true)
		for i in 120:s.step(1./120.,1.,1.,false)
		for i in 34:s.step(1./120.,1.,-1.,false)
		var out=0.
		for i in 240:
			s.step(1./120.,1.,0.,false)
			if s.slide>.5:out=i/120.
		var good=held>18. and held<42. and clear>.4 and clear<1.4 and out<1. and pull<6. and t20>0.
		var line="%-9s 0-72: %.1f sn  son %3d km/sa  %d vites  fren(20) %.0f m  drift %2.0f°  sürer %.2f sn  ters %.2f sn  çekme %.0f°  |"%[id,t20,top*3.6,shifts+1,stop,held,clear,out,pull]
		for k in tracks.size():
			var r=lap(id,tracks[k])
			good=good and r[0]<200. and r[1]<3. and r[2]<.5
			line+=" %.1f"%r[0]
			if r[1]>=3.:line+="(durdu %.0f sn)"%r[1]
			if r[2]>.05:line+="(h%.2f)"%r[2]
		bad+=int(not good)
		print(("tamam " if good else "HATA  ")+line)
	print("%d hata"%bad)
	quit(bad)
