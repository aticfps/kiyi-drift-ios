extends RefCounted
# PART=fog: where fog lies, when it comes and goes, and what it leaves clear (world/fog.gd).
const L=preload("res://world/land.gd")
const Climate=preload("res://world/climate.gd")
const Weather=preload("res://world/weather.gd")
const Fog=preload("res://world/fog.gd")
var t
var g
var s

func _init(to):t=to

func run(tree:SceneTree):
	days()
	lie()
	price()
	g=load("res://coast.tscn").instantiate()
	tree.root.add_child(g)
	await tree.process_frame
	g.set_physics_process(false)
	g.set_process(false)
	s=g.life
	s.file=""
	preload("res://life/undead.gd").share=0.
	g.on_action("creative")
	seen()
	lamps()
	inside()
	g.queue_free()
	await tree.process_frame

# So many seconds of that weather at that hour, over damp land unless told otherwise.
func after(hour:float,forced:Array,humidity:=.8,seconds:=90.,wet:=0.,day:=9)->Weather:
	var c=Climate.new()
	c.forced=forced
	c.time=day+hour/24.
	c.refresh()
	var w=Weather.new()
	w.reset(c)
	w.wetness=wet
	for i in int(seconds*10.):w.tick(.1,c,Climate.MIDDLE,humidity)
	return w

func days():
	var clear=[0.,0.,0.,0.,0]
	var nights=[]
	var early=0.
	var noon=0.
	for day in range(4,16):
		nights.append(after(4.,clear,.8,60.,0.,day).low)
		early+=after(7.,clear,.8,60.,0.,day).low/12.
		noon=maxf(noon,after(12.5,clear,.8,60.,0.,day).low)
	var mean=nights.reduce(func(a,b):return a+b)/12.
	var dry=after(4.,clear,.1)
	var gale=after(4.,[1.,1.,1.,1.,Climate.GALE])
	print("Fog on the ground: night %.2f (%.2f to %.2f), at seven %.2f, noon %.2f, dry land %.2f, gale %.2f"%[mean,nights.min(),nights.max(),early,noon,dry.low,gale.low])
	t.test(mean>.4 and early>.25,"on clear calm nights fog lies on damp land and is still there in the morning")
	t.test(nights.max()-nights.min()>.25,"and no two nights are alike")
	t.test(noon<.02 and dry.low<.1 and gale.low<.05,"it is gone by noon, stays off dry land and does not stand a gale")
	var rained=after(14.,clear,.8,60.,.9)
	t.test(rained.steam>.3 and rained.low>.2,"wet ground steams after rain: %.2f"%rained.steam)
	var w=after(4.,clear)
	var c=Climate.new()
	c.forced=clear
	c.time=9.5
	c.refresh()
	var last=w.low
	var jump=0.
	for i in 900:
		w.tick(.1,c,Climate.MIDDLE,.8)
		jump=maxf(jump,absf(w.low-last))
		last=w.low
	t.test(w.low<.02 and jump<.003,"it thins out slowly and does not jump: %.4f"%jump)
	t.test(w.flow.length()>5.,"it moves with the air")
	w.reset()
	t.test(w.low==0. and w.steam==0.,"a new game begins without it")

# The map of the land: hollows fill, slopes and heights do not.
func lie():
	var f=Fog.new()
	var p=L.node(8,-8).p
	f.look(p)
	var bad=[]
	var level={}
	for x in range(-Fog.N/2,Fog.N/2):for y in range(-Fog.N/2,Fog.N/2):
		var c=f.middle+Vector2i(x,y)
		var px=f.image.get_pixel(posmod(c.x,Fog.N),posmod(c.y,Fog.N))
		var ground=f.place(c)[0]
		var over=px.r+f.base-ground
		level[c]=over
		if not is_finite(px.r) or over>1.2 or over<-3.6 or px.g<.29 or px.g>1.51:bad.append([c,over,px.g])
	t.test(bad.is_empty() and level.size()==Fog.N*Fog.N,"it is never far over the ground nor below it, all around: %s"%[bad.slice(0,3)])
	# One step on, only the new edge is asked for, a little each frame.
	var before=f.middle
	f.look(p+Vector2(Fog.CELL,0))
	t.test(f.middle==before+Vector2i(1,0) and f.queue.size()==Fog.N-Fog.SOME,"on the way only the new edge is worked out, a few places a frame: %d"%f.queue.size())
	for i in 4:f.look(p+Vector2(Fog.CELL,0))
	t.test(f.queue.is_empty(),"and is done after some frames")
	var took=0
	for i in 40:
		var a=Time.get_ticks_usec()
		f.look(p+Vector2(Fog.CELL*(2+i*.25),0))
		took=maxi(took,Time.get_ticks_usec()-a)
	print("Longest look at the land for the fog: %d us"%took)
	# Damp gathers over water, streets are dry.
	var wet=0.
	var street=9.
	for i in 1500:
		var q=p+Vector2.from_angle(i*2.399)*sqrt(i)*40.
		var c=Vector2i((q/Fog.CELL).floor())
		var a=f.place(c)
		if L.dist((Vector2(c)+Vector2(.5,.5))*Fog.CELL)<2.:wet=maxf(wet,a[1])
	# The nearest city; a village has no streets to speak of.
	for k in 900:
		var n=L.node(8+k%30-15,-8+k/30-15)
		if n.is_empty() or L.urban(n.p)<.99:continue
		var c=Vector2i((n.p/Fog.CELL).floor())
		if L.urban((Vector2(c)+Vector2(.5,.5))*Fog.CELL)>.9:street=minf(street,f.place(c)[1])
	t.test(wet>1. and street<.9,"over water it is thick, in streets thin: %.2f, %.2f"%[wet,street])
	# Another world is not that of before.
	var home=L.SEED
	L.SEED=home+5
	f.look(p)
	t.test(f.seed_==L.SEED and f.queue.is_empty() and f.held.size()==Fog.N*Fog.N,"a new world gets a new map at once")
	L.SEED=home
	f.free()

# It lies over the whole picture, so each dot has to be cheap on a phone.
func price():
	var code=FileAccess.get_file_as_string("res://world/fog.gdshader")
	var body=code.substr(code.find("void fragment()"))
	t.test(body.count("texture(")<=6 and not body.contains("for(int i=0;i<4"),"a dot of fog reads five pictures and one more in a storm: %d"%body.count("texture("))
	t.test(not body.contains("while"),"and never goes round in it")

func seen():
	var w=g.weather
	w.reset()
	g.paint()
	t.test(not g.fog.visible,"clear air costs nothing: no fog is drawn")
	w.low=.6
	g.paint()
	t.test(g.fog.visible and g.fog.material.get_shader_parameter("low")>.5,"fog on the ground alone is drawn")
	w.low=0.
	w.mist=.7
	g.paint()
	var haze=g.fog.material.get_shader_parameter("haze")
	w.mist=.3
	g.paint()
	t.test(haze>g.fog.material.get_shader_parameter("haze")*2.,"in thick fog he sees less far")
	var eye=g.fog.material.get_shader_parameter("eye")
	t.test(Vector2(eye.x,eye.z).distance_to(g.here())<.1,"what is near him stays clear")

func lamps():
	var m=g.fog.material
	t.test(m.get_shader_parameter("low_lamp")==0. and m.get_shader_parameter("glare")==0.,"on foot no lamp of a car shines in it")
	g.on_action("free")
	g.weather.mist=.7
	g.set_date(9.+1./24.)
	var kind=g.sim.kind
	g.lights.fog=true
	for i in 20:g.advance(.05)
	g.weather.mist=.7
	g.paint()
	var nose=m.get_shader_parameter("nose")
	t.test(nose.distance_to(g.sim.p)<3. and m.get_shader_parameter("way").is_equal_approx(Vector2.UP.rotated(g.sim.yaw)),"it knows where the car points")
	t.test(is_equal_approx(m.get_shader_parameter("low_lamp"),g.lights.fog_power),"fog lamps shine in under it: %.2f of car %s"%[g.lights.fog_power,kind])
	g.lights.state=g.lights.LOW_BEAM
	g.lights.tick(.1,g)
	g.paint()
	var low=m.get_shader_parameter("glare")
	g.lights.state=g.lights.HIGH_BEAM
	g.lights.tick(.1,g)
	g.paint()
	t.test(low>0. and m.get_shader_parameter("glare")>low*2.,"a high beam is thrown back by it: %.2f, %.2f"%[low,m.get_shader_parameter("glare")])

func inside():
	var out=[PackedVector4Array(),PackedVector3Array()]
	s.house.room_of({"p":Vector2(10,20),"w":8.,"d":6.,"yaw":.5,"y":3.},3.,out)
	t.test(out[0][0]==Vector4(10,20,4,3) and out[1][0].y<out[1][0].z,"a house is told by its middle, half its size and its storey")
	t.test(s.house.inside or s.house.closed_in()[0].size()<=4,"at most four houses are kept free of it")
