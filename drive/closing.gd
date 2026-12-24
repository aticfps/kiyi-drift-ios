extends "res://drive/opening.gd"
# How the great story closes: three views out of the game's own world for each of its three
# endings, a line to each, and its name. Then he stands where he stood; the music goes on for
# a while. Passed over like the opening. What is chosen and what follows is in life/fate.gd.
const WHOLE:=46.
# from, to, left edge at first, at last (shares of what is spare).
const PANS:=[[2.2,14.6,.1,.7],[14.6,27.,.85,.3],[27.,38.6,.2,.75]]
const MOOD:={"dawn":[0.,.12],"truth":[.55,.7],"road":[0.,.15]}
var tale:=""

func show_end(which:String,music):
	tale=which
	score=music
	clock=0.
	touched=-9.
	running=true
	for k in 3:pictures[k]=load("res://art/end_%s%d.png"%[which,k+1])
	show()
	if DisplayServer.get_name()!="headless":
		wind.play()
		if MOOD[which][0]>0.:rain.play()
	score.play(which,true)

func _process(dt:float):
	if not running:return
	clock+=minf(dt,.1)
	var heard=score.where() if score.piece==tale else -1.
	if heard>0. and absf(heard-clock)>.08:clock=lerpf(clock,heard,.2) if absf(heard-clock)<1. else heard
	get_viewport().disable_3d=clock>.5 and clock<WHOLE-.6
	if clock>=WHOLE:
		end()
		return
	loud(wind,.26*window(clock,.4,WHOLE,3.))
	loud(rain,.4*MOOD[tale][0]*window(clock,.4,WHOLE,3.))
	view()
	page.queue_redraw()

func view():
	var k=-1
	for i in 3:if clock>=PANS[i][0] and clock<PANS[i][1]:k=i
	sheet.visible=k>=0
	if k<0:return
	var now=PANS[k]
	var m:ShaderMaterial=sheet.material
	if m.get_shader_parameter("scene")!=pictures[k]:
		m.set_shader_parameter("scene",pictures[k])
		m.set_shader_parameter("lamps",preload("res://art/film_dark.png"))
		m.set_shader_parameter("rain",MOOD[tale][0])
		m.set_shader_parameter("mist",MOOD[tale][1])
	var wide=minf(850.,ceilf(286.*size.x/maxf(1.,size.y)))
	var t=(clock-now[0])/(now[1]-now[0])
	m.set_shader_parameter("span",Vector2(wide,wide*size.y/maxf(1.,size.x)))
	m.set_shader_parameter("left",(850.-wide)*lerpf(now[2],now[3],t))
	m.set_shader_parameter("through",t)
	m.set_shader_parameter("clock",clock)
	m.set_shader_parameter("flash",0.)
	m.set_shader_parameter("light",smoothstep(0.,1.1,clock-now[0])*(1.-smoothstep(0.,1.1,clock-now[1]+1.1)))

func words():
	if tale=="":return
	var c=page
	var w=c.size.x
	var h=c.size.y
	for k in 3:
		var a=window(clock,PANS[k][0]+1.6,PANS[k][1]-1.4,1.)
		if a<=0.:continue
		c.draw_polygon(PackedVector2Array([Vector2(0,h*.62),Vector2(w,h*.62),Vector2(w,h),Vector2(0,h)]),PackedColorArray([Color(0,0,0,0),Color(0,0,0,0),Color(0,0,0,.72*a),Color(0,0,0,.72*a)]))
		line(Tale.get_("film."+tale)[k],Vector2(w*.5,h*.87),19,a)
	var a=window(clock,39.2,WHOLE,1.3)
	if a>0.:
		spaced(Tale.get_("film.name")[tale],Vector2(w*.5,h*.5),30,Color(PALE,a))
		spaced(Tale.say("film.after"),Vector2(w*.5,h*.62),11,Color(.62,.65,.65,window(clock,41.,WHOLE,1.)))
	var s=window(clock,touched,touched+4.,.3) if touched>=0. else 0.
	if s>0.:spaced(Tale.say("opening.skip"),Vector2(w-86.,h-30.),14,Color(PALE,.85*s))
