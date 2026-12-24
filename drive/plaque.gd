extends RefCounted
# A new achievement comes down from the upper edge, stays a few seconds and goes up again. It
# waits while something is after him, while he sleeps and while a page is open.
const Feats=preload("res://life/feats.gd")
const WIDE:=316.
const HIGH:=62.
const TOP:=12.
const COMES:=.62
const STAYS:=4.6
const GOES:=.5
var hud
var feats
var id:=""
var t:=0.
var drawn:=-1

func setup(to,with):
	hud=to
	feats=with

func busy()->bool:
	var l=hud.game.life
	return hud.mode not in ["foot","drive"] or l.over!="" or l.body.asleep or l.undead.chasing>0 or hud.life_screen.open!="" or hud.looks.stirred("place") or hud.looks.stirred("warning")

func tick(dt:float):
	# Once to a picture, however often the page is looked after.
	if drawn==Engine.get_process_frames():return
	drawn=Engine.get_process_frames()
	if id=="":
		if feats.queue.is_empty() or busy():return
		id=feats.queue.pop_front()
		t=0.
		hud.game.fx.play_sound("click",.3)
	# A page was opened meanwhile: it comes again afterwards, unless it could be read already.
	if hud.mode not in ["foot","drive"] or hud.life_screen.open!="":
		if t<COMES+1.6:feats.queue.push_front(id)
		id=""
		return
	t+=dt
	if t>COMES+STAYS+GOES:id=""

# How far it is out, a little past its place and back again.
static func out(t_:float)->float:
	if t_<COMES:
		var x=t_/COMES-1.
		return 1.+2.1*x*x*x+1.1*x*x
	return 1.-smoothstep(0.,1.,(t_-COMES-STAYS)/GOES)**1.6

func draw():
	if id=="":return
	var n=Feats.number(id)
	var a=Feats.ALL[n]
	var tone=Feats.TONE[a[4]-1]
	var x=hud.size.x*.5-WIDE*.5
	var y=lerpf(-HIGH-10.,TOP,out(t))
	var r=Rect2(x,y,WIDE,HIGH)
	hud.frame(r,Color(.018,.038,.048,.95),Color(1.,1.,1.,.13),6)
	# The picture on its own dark plate, lit for a moment as it arrives.
	var p=Rect2(x+7.,y+7.,48.,48.)
	var flash=exp(-maxf(0.,t-COMES*.8)*3.2)*smoothstep(COMES*.5,COMES*.8,t)
	hud.draw_rect(p,Color(tone.darkened(.72),1.))
	hud.draw_rect(p,Color(tone,.8),false,1.)
	hud.draw_texture_rect_region(Feats.SHEET,Rect2(p.position+Vector2(4.,4.),Vector2(40.,40.)),Feats.icon(n))
	if flash>.01:hud.draw_rect(p,Color(1.,.9,.72,.55*flash))
	var ink=hud.title
	var show=smoothstep(COMES*.55,COMES*1.15,t)
	var word="BAŞARIM"+["","  ·  ZOR","  ·  NADİR"][a[4]-1]
	ink.spaced(Vector2(x+66.,y+17.),word,9,Color(tone,show))
	hud.draw_string(hud.font,Vector2(x+66.,y+35.),a[2],HORIZONTAL_ALIGNMENT_LEFT,-1,hud.fit(a[2],16,WIDE-76.),Color("ece6d6",show))
	hud.draw_string(ink.thin,Vector2(x+66.,y+51.),a[3],HORIZONTAL_ALIGNMENT_LEFT,-1,small(a[3],ink.thin,WIDE-74.),Color("a9b0ac",show))
	# A voice drawn along the lower edge that falls silent.
	var many=60
	var calm=exp(-maxf(0.,t-COMES)*1.1)
	var line=PackedVector2Array()
	for k in many+1:
		var u=k/float(many)
		if u>smoothstep(COMES*.4,COMES*1.8,t):break
		var h=sin(k*2.1+t*31.)*sin(k*.73-t*17.)*4.*calm*sin(u*PI)
		line.append(Vector2(x+6.+u*(WIDE-12.),y+HIGH-2.5+minf(0.,h)))
	for k in line.size()-1:hud.draw_line(line[k],line[k+1],Color(tone,.95),1.4)

func small(text:String,font:Font,w:float)->int:
	var px=11
	while px>8 and font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:px-=1
	return px
