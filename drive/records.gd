extends RefCounted
# What he has kept, to be read again: on the pause page under KAYITLAR. A list on the left,
# the words on the right. It only reads; nothing in it asks for anything.
const Tale=preload("res://life/tale.gd")
const LEFT:=62.
const TOP:=86.
const STEP:=42.
const LIST:=262.
const TEXT:=356.
const PALE:=Color("d9d4c6")
const FAINT:=Color("8b9090")
const EMBER:=Color("d9483b")
var hud
var chosen:=0
# "air" for broadcasts, "papers" for what he read.
var shelf:="air"
# How far the list and the text are pushed up, and the finger that does it.
var pushed:=0.
var read_on:=0.
var held:={}
var wrapped:=[]
var tall:=0.

func setup(to):hud=to

func saga():return hud.game.life.saga

func all_()->Array:
	return saga().entries() if shelf=="air" else hud.game.life.papers.entries()

func tab(k:int)->Rect2:
	return Rect2(TEXT-14.+k*150.,24.,140.,40.)

func turn_to(what:String):
	shelf=what
	pushed=0.
	choose(maxi(0,all_().size()-1))
	pushed=clampf(chosen*STEP-STEP*2.,0.,most())

func open():
	pushed=0.
	held={}
	shelf="air" if saga().fresh>0 or saga().read.is_empty() or not saga().kept.is_empty() and saga().kept[-1].time>saga().read[-1].time else "papers"
	if shelf=="papers":
		turn_to(shelf)
		return
	choose(maxi(0,saga().entries().size()-maxi(1,saga().fresh)))
	saga().fresh=0
	pushed=clampf(chosen*STEP-STEP*2.,0.,most())

func choose(i:int):
	chosen=i
	read_on=0.
	wrapped=[]
	tall=0.
	var all=all_()
	if all.is_empty():return
	for part in all[i].text:
		for row in split(part,room()):wrapped.append(row)
		wrapped.append("")
	tall=wrapped.size()*21.

func room()->float:
	return hud.size.x-TEXT-74.

func split(text:String,wide:float)->Array:
	var out=[]
	var line=""
	for word in text.split(" "):
		var longer=word if line=="" else line+" "+word
		if line!="" and hud.title.thin.get_string_size(longer,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x>wide:
			out.append(line)
			line=word
		else:line=longer
	out.append(line)
	return out

func back_box()->Rect2:
	return Rect2(LEFT-14.,hud.size.y-62.,140.,40.)

func row(i:int)->Rect2:
	return Rect2(LEFT-14.,TOP+i*STEP-pushed,LIST,STEP-2.)

func floor_()->float:
	return hud.size.y-72.

func most()->float:
	return maxf(0.,all_().size()*STEP-(floor_()-TOP))

func furthest()->float:
	return maxf(0.,tall-(floor_()-TOP))

func strike(e:InputEventKey):
	var n=all_().size()
	if e.keycode==KEY_ESCAPE:hud.action.emit("pause")
	elif e.keycode in [KEY_LEFT,KEY_RIGHT]:turn_to("air" if e.keycode==KEY_LEFT else "papers")
	elif e.keycode in [KEY_DOWN,KEY_UP] and n>0:choose(posmod(chosen+(1 if e.keycode==KEY_DOWN else -1),n))
	hud.queue_redraw()

func touch(id:int,p:Vector2,down:bool,drag:bool):
	if drag:
		if held.has(id):
			var by=held[id].y-p.y
			held[id]=p
			if p.x<TEXT-20.:pushed=clampf(pushed+by,0.,most())
			else:read_on=clampf(read_on+by,0.,furthest())
			held.far=held.get("far",0.)+absf(by)
	elif down:
		held={id:p,"far":0.,"at":p}
	elif held.has(id):
		var still=held.get("far",0.)<9.
		held={}
		if still:tap(p)
	hud.queue_redraw()

func tap(p:Vector2):
	if back_box().has_point(p):
		hud.action.emit("pause")
		return
	for k in 2:
		if tab(k).has_point(p):
			turn_to(["air","papers"][k])
			return
	if p.y<TOP-4. or p.y>floor_():return
	for i in all_().size():
		if row(i).has_point(p):choose(i)

func draw():
	var t=hud.title
	hud.draw_rect(hud.whole(),Color(.012,.02,.026,.93))
	t.spaced(Vector2(LEFT,52.),Tale.say("records"),22,PALE)
	for k in 2:
		var here=shelf==["air","papers"][k]
		var r=tab(k)
		t.spaced(r.position+Vector2(14.,25.),Tale.say(["papers.air","papers"][k]),14,PALE if here else FAINT)
		if here:hud.draw_rect(Rect2(r.position.x+14.,r.position.y+33.,26.,2.),EMBER)
	var all=all_()
	if all.is_empty():t.quiet(Vector2(LEFT,TOP+24.),Tale.say("records.none" if shelf=="air" else "papers.none"),15,FAINT)
	for i in all.size():
		var r=row(i)
		var a=smoothstep(TOP-30.,TOP-4.,r.position.y)*(1.-smoothstep(floor_()-34.,floor_()-8.,r.position.y))
		if a<=0.:continue
		var on=i==chosen
		if on:hud.draw_rect(Rect2(LEFT-14.,r.position.y+6.,2.,STEP-14.),Color(EMBER,a))
		t.quiet(Vector2(LEFT,r.position.y+18.),all[i].head,16,Color(PALE if on else PALE.darkened(.22),a))
		t.quiet(Vector2(LEFT,r.position.y+34.),all[i].sub,11,Color(FAINT,a))
	hud.draw_rect(Rect2(TEXT-26.,TOP,1.,floor_()-TOP),Color(PALE,.12))
	for k in wrapped.size():
		var y=TOP+18.+k*21.-read_on
		var a=smoothstep(TOP-4.,TOP+14.,y)*(1.-smoothstep(floor_()-14.,floor_()+2.,y))
		if a>0. and wrapped[k]!="":t.quiet(Vector2(TEXT,y),wrapped[k],16,Color(PALE,a))
	var c=back_box().position+Vector2(18.,20.)
	hud.pen.path(PackedVector2Array([c+Vector2(3.,-5.5),c+Vector2(-3.,0.),c+Vector2(3.,5.5)]),FAINT,1.8,true)
	t.spaced(back_box().position+Vector2(32.,25.),Tale.say("menu.back"),14,FAINT)
