extends Control
# The opening: what the world was told, in six views out of the game's own world, and its name.
# It keeps step with its music. One touch shows how to pass over it, the next does.
signal over
const Tale=preload("res://life/tale.gd")
const LOGO:=preload("res://art/logo.png")
const LONG:=46.6
# [picture, from, to, left edge at first, at last], seconds and shares of what is spare.
const VIEWS:=[["road",7.6,11.7,.1,.75],["buses",11.7,15.6,.85,.35],["airport",15.6,19.5,.05,.6],["train",19.5,23.3,.9,.4],["post",23.3,27.1,.2,.6],["city",27.1,31.2,1.,.72]]
const WORDS:=[[9.4,14.6,0],[17.1,22.3,1],[24.9,30.3,2]]
const BLACK:=.55
const PALE:=Color("d8d3c6")
# Whether the world behind it is drawn: drive/coarse.gd show_land.
var land:=func(_on):pass
var clock:=0.
var running:=false
var touched:=-9.
var sheet:=ColorRect.new()
var page:=Control.new()
var pictures:={}
var hiss:AudioStreamPlayer
var rain:AudioStreamPlayer
var wind:AudioStreamPlayer
var score
var thin:FontVariation
var struck:=false
var thunder:AudioStreamPlayer

func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_IGNORE
	var ground=ColorRect.new()
	ground.color=Color.BLACK
	for c in [ground,sheet,page]:
		c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		c.mouse_filter=MOUSE_FILTER_IGNORE
		add_child(c)
	sheet.material=ShaderMaterial.new()
	sheet.material.shader=preload("res://drive/film.gdshader")
	sheet.hide()
	page.draw.connect(words)
	thin=FontVariation.new()
	thin.base_font=ThemeDB.fallback_font
	thin.variation_embolden=-.3
	hiss=voice(preload("res://art/radio.ogg"))
	rain=voice(preload("res://art/rain_soft.ogg"))
	wind=voice(preload("res://art/wind_open.ogg"))
	thunder=voice(preload("res://art/thunder_far1.ogg"))
	hide()

func voice(stream)->AudioStreamPlayer:
	var p=AudioStreamPlayer.new()
	p.stream=stream
	p.volume_db=-80.
	add_child(p)
	return p

func begin(music):
	score=music
	clock=0.
	touched=-9.
	struck=false
	running=true
	for v in VIEWS:pictures[v[0]]=[load("res://art/film_%s.png"%v[0]),load("res://art/film_%s_lit.png"%v[0])]
	show()
	if DisplayServer.get_name()!="headless":
		for p in [hiss,rain,wind]:p.play()
	score.play("opening",true)

func end():
	if not running:return
	running=false
	land.call(true)
	for p in [hiss,rain,wind,thunder]:p.stop()
	sheet.hide()
	hide()
	pictures.clear()
	for k in ["scene","lamps"]:sheet.material.set_shader_parameter(k,null)
	over.emit()

func touch():
	if clock-touched<4.:end()
	else:touched=clock

# How long its music is.
func music_long()->float:return preload("res://drive/score.gd").tape("opening").get_length()

static func window(t:float,a:float,b:float,soft:float)->float:
	return smoothstep(a,a+soft,t)*(1.-smoothstep(b-soft,b,t))

func _process(dt:float):
	if not running:return
	clock+=minf(dt,.1)
	# The ear is led by the music; a slow first second must not part them.
	var heard=score.where() if score.piece=="opening" else -1.
	if heard>0. and absf(heard-clock)>.08:clock=lerpf(clock,heard,.2) if absf(heard-clock)<1. else heard
	# The world behind it is not drawn meanwhile, once it has warmed up (game.warm_up).
	land.call(not (clock>1.5))
	if clock>=LONG:
		end()
		return
	loud(hiss,.05+.16*window(clock,.6,8.,2.)+.10*window(clock,31.6,37.4,.8))
	loud(rain,.42*window(clock,-1.,LONG,2.2)*(1.-.55*window(clock,31.,37.6,.6)))
	loud(wind,.30*window(clock,.4,LONG,3.)*(1.-.5*window(clock,31.,37.6,.6)))
	view()
	page.queue_redraw()

func loud(p:AudioStreamPlayer,level:float):
	p.volume_db=linear_to_db(maxf(.0001,level))

func view():
	var now=[]
	for v in VIEWS:if clock>=v[1] and clock<v[2]:now=v
	sheet.visible=not now.is_empty()
	if now.is_empty():return
	var m:ShaderMaterial=sheet.material
	var t=(clock-now[1])/(now[2]-now[1])
	if m.get_shader_parameter("scene")!=pictures[now[0]][0]:
		m.set_shader_parameter("scene",pictures[now[0]][0])
		m.set_shader_parameter("lamps",pictures[now[0]][1])
	var wide=minf(850.,ceilf(286.*size.x/maxf(1.,size.y)))
	m.set_shader_parameter("span",Vector2(wide,wide*size.y/maxf(1.,size.x)))
	m.set_shader_parameter("left",(850.-wide)*lerpf(now[3],now[4],t))
	m.set_shader_parameter("through",t)
	m.set_shader_parameter("clock",clock)
	m.set_shader_parameter("light",smoothstep(0.,BLACK,clock-now[1])*(1.-smoothstep(0.,BLACK*(.12 if now[0]=="city" else 1.),clock-now[2]+BLACK*(.12 if now[0]=="city" else 1.))))
	# Over the dark city the storm shows once what is left of it.
	var s=clock-VIEWS[5][1]-3.05
	m.set_shader_parameter("flash",maxf(1.-smoothstep(0.,.12,s),.7*(1.-smoothstep(.17,.5,s))*float(s>.17)) if s>0. and now[0]=="city" else 0.)
	if s>.3 and not struck:
		struck=true
		thunder.volume_db=-7.
		if DisplayServer.get_name()!="headless":thunder.play()

func words():
	var c=page
	var w=c.size.x
	var h=c.size.y
	line(Tale.say("opening.first"),Vector2(w*.5,h*.52),21,window(clock,3.6,7.4,1.1))
	for q in WORDS:
		var a=window(clock,q[0],q[1],.8)
		if a<=0.:continue
		c.draw_polygon(PackedVector2Array([Vector2(0,h*.62),Vector2(w,h*.62),Vector2(w,h),Vector2(0,h)]),PackedColorArray([Color(0,0,0,0),Color(0,0,0,0),Color(0,0,0,.62*a),Color(0,0,0,.62*a)]))
		line(Tale.get_("opening.lies")[q[2]],Vector2(w*.5,h*.86),19,a)
	line(Tale.say("opening.last"),Vector2(w*.5,h*.52),21,window(clock,33.4,37.2,.9))
	var a=smoothstep(37.6,39.4,clock)*(1.-smoothstep(LONG-1.6,LONG-.1,clock))
	if a>0.:
		var wide=minf(w*.62,520.)
		c.draw_texture_rect(LOGO,Rect2(w*.5-wide*.5,h*.45-wide*.175,wide,wide*.35),false,Color(1.,1.,1.,a))
		spaced("THE WORLD ENDED. YOUR STORY DIDN’T.",Vector2(w*.5,h*.80),11,Color(.62,.65,.65,smoothstep(40.2,41.6,clock)*(1.-smoothstep(LONG-1.6,LONG-.1,clock))))
	var s=window(clock,touched,touched+4.,.3) if touched>=0. else 0.
	if s>0.:spaced(Tale.say("opening.skip"),Vector2(w-86.,h-30.),14,Color(PALE,.85*s))

func line(t:String,p:Vector2,px:int,a:float):
	if a<=0.:return
	p.x-=thin.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5
	page.draw_string(thin,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color(PALE,a))

func spaced(t:String,p:Vector2,px:int,col:Color):
	var wide=-2.4
	for k in t:wide+=thin.get_string_size(k,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x+2.4
	p.x-=wide*.5
	for k in t:
		page.draw_string(thin,p,k,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)
		p.x+=thin.get_string_size(k,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x+2.4
