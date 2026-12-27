extends Node
# What the town sounds like in the days before (life/once.gd): people, cars, what drives with
# a siren, the engine of a waiting bus, and the voices out of radios and loudspeakers.
const Airtime=preload("res://life/airtime.gd")
const Throats=preload("res://life/throats.gd")
const LOOPS:={"crowd":preload("res://art/once_crowd.ogg"),"traffic":preload("res://art/once_traffic.ogg"),"siren":preload("res://art/once_siren.ogg"),"bus":preload("res://art/once_bus.ogg"),"line":preload("res://art/once_line.ogg"),"hiss":preload("res://art/cast_hiss.ogg")}
const SHOTS:={"panic":preload("res://art/once_panic.ogg")}
# So loud each may become.
const MOST:={"crowd":.55,"traffic":.5,"siren":.5,"bus":.42,"line":.35,"hiss":.12}
var once
var loops:={}
var shot:=AudioStreamPlayer.new()
var voice:=AudioStreamPlayer.new()
var throat:=AudioStreamPlayer.new()
# How loud each is meant to be, 0..1, set by the day; what is near is added by itself.
var want:={}
var has:={}

func setup(to):
	once=to
	for k in LOOPS:
		var p=AudioStreamPlayer.new()
		p.stream=LOOPS[k].duplicate()
		p.stream.loop=true
		p.volume_db=-80.
		add_child(p)
		loops[k]=p
		want[k]=0.
		has[k]=0.
	add_child(shot)
	add_child(voice)
	add_child(throat)
	for p in loops.values()+[shot,voice,throat]:p.bus="KiyiFX"

func heard()->bool:return DisplayServer.get_name()!="headless"

func stop():
	for k in loops:
		loops[k].stop()
		want[k]=0.
		has[k]=0.
	voice.stop()
	shot.stop()
	throat.stop()

func hold(on:bool):
	for p in loops.values()+[voice,shot,throat]:p.stream_paused=on

func speak(id:String):
	if not heard():return
	voice.stream=Airtime.tape(id)
	voice.volume_db=linear_to_db(.8)
	voice.play()

func hush():voice.stop()

func cry():
	if not heard():return
	shot.stream=SHOTS.panic
	shot.volume_db=linear_to_db(.55)
	shot.play()

# One of the dead (life/throats.gd).
func growl(take:String,gain:float,rate:=1.):
	if not heard():return
	throat.stream=Throats.recordings()[take]
	throat.pitch_scale=rate
	throat.volume_db=linear_to_db(gain)
	throat.play()

func tick():once.game.fx.play_sound("click",.3,.7)
func chosen():once.game.fx.play_sound("click",.35,.5)

func tick_all(dt:float):
	var ear=once.game.walker.hero.p
	var goal=want.duplicate()
	# Those around him who talk or run, and those who only stand.
	var crowd=0.
	for a in once.people.all:
		if a.get("gone",false):continue
		var d=a.p.distance_to(ear)
		if d<26. and not a.rest in ["down","feed"]:crowd+=(1. if a.clip in ["talk","tell","sitlook","phone"] else .35)/(1.+d*d/60.)
	goal.crowd=maxf(goal.crowd,clampf(crowd*.22,0.,1.))
	var traffic=0.
	for c in once.cars.cars:
		if not c.node.visible:continue
		var d=c.p.distance_to(ear)
		var near=1./(1.+d*d/140.)
		if c.flash:goal.siren=maxf(goal.siren,minf(1.,near*2.2))
		if c.get("runs",false):goal.bus=maxf(goal.bus,near)
		if c.v>1.:traffic+=near*minf(1.,c.v/6.)
	goal.traffic=clampf(maxf(goal.traffic,traffic),0.,1.)
	if once.tape.is_empty():voice.stop()
	else:goal.hiss=1.
	for k in loops:
		has[k]=lerpf(has[k],goal[k]*(1.-.85*once.dim),1.-exp(-dt*2.6))
		if not heard():continue
		var p=loops[k]
		if has[k]<.004:
			if p.playing:p.stop()
			continue
		p.volume_db=linear_to_db(MOST[k]*has[k])
		if not p.playing:p.play(randf()*maxf(0.,p.stream.get_length()-1.))
