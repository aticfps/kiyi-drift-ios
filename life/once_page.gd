extends RefCounted
# What stands on the view during the days before (life/once.gd): the day, what to do, who
# speaks, the button and the choice that does not wait. Plain words without boxes, like the
# menu (drive/title.gd); drawn on drive/touch.gd.
const L=preload("res://world/land.gd")
const Tale=preload("res://life/tale.gd")
const PALE:=Color("d8d3c6")
const FAINT:=Color("8d9696")
const EMBER:=Color("c8553c")
const NIGHT:=Color(.012,.02,.026)
# The notch keeps this much free on both sides.
const EDGE:=62.
const GAP:=12.
const TALL:=66.
var hud
var once
var thin:Font

func setup(to,mode):
	hud=to
	once=mode
	thin=hud.title.thin

# --- Where things are ---------------------------------------------------------------------

func button()->Vector2:return Vector2(hud.size.x-119.,hud.size.y-89.)

func row(i:int)->Rect2:
	var n=once.ask.rows.size()
	var wide=(hud.size.x-EDGE*2.-GAP*(n-1))/n
	return Rect2(EDGE+i*(wide+GAP),hud.size.y-TALL-24.,wide,TALL)

func ends()->Rect2:return Rect2(hud.size.x*.5-90.,hud.size.y-62.,180.,42.)

# A finger that comes down. True when it was meant for something here.
func touch(p:Vector2)->bool:
	if once.ending:
		if once.dim>=1. and ends().has_point(p):hud.action.emit("home")
		return true
	if not once.ask.is_empty():
		for i in once.ask.rows.size():
			if row(i).has_point(p):
				once.ask.on=i
				once.choose(i)
				return true
		return true
	if once.busy():return true
	if not once.offer.is_empty() and p.distance_to(button())<67.:
		once.press()
		return true
	return false

# --- Drawing ------------------------------------------------------------------------------

func words(p:Vector2,t:String,px:int,col:Color,wide:=-1.,way:=HORIZONTAL_ALIGNMENT_LEFT):
	hud.draw_string_outline(thin,p,t,way,wide,px,4,Color(NIGHT,.6*col.a))
	hud.draw_string(thin,p,t,way,wide,px,col)

func size_of(t:String,px:int)->float:return thin.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x

# Broken into lines that fit.
func broken(t:String,px:int,wide:float)->Array:
	var out=[]
	var line=""
	for w in t.split(" "):
		var longer=w if line=="" else line+" "+w
		if line!="" and size_of(longer,px)>wide:
			out.append(line)
			line=w
		else:line=longer
	out.append(line)
	return out

func draw():
	if once.ending:
		dark(1.)
		if once.dim>=1.:the_end()
		return
	var open=1.-smoothstep(.2,.8,once.dim)
	if open>0.:
		hud.draw_plate()
		if once.ask.is_empty():
			hud.draw_stick()
			goal(open)
			var o=once.offer
			if not o.is_empty():hud.act(button(),o.text,o.name)
			said(open)
		else:choice()
	dark(once.dim)
	if once.head!="" and once.dim>0.:
		var a=smoothstep(.35,.9,once.dim)
		words(Vector2(0.,hud.size.y*.5+8.),once.head,34,Color(PALE,a),hud.size.x,HORIZONTAL_ALIGNMENT_CENTER)
		if once.beat().has("cut"):return
		if once.state.chapter<once.AFTER:words(Vector2(0.,hud.size.y*.5+34.),once.place.town.name,14,Color(EMBER,a),hud.size.x,HORIZONTAL_ALIGNMENT_CENTER)

func dark(a:float):
	if a>0.:hud.draw_rect(hud.whole(),Color(NIGHT,smoothstep(0.,1.,a)))

# What there is to do, under the clock, and an arrow at the rim where it lies.
func goal(a:float):
	var b=once.beat()
	if once.title_for>0. and once.head!="":
		var k=a*smoothstep(0.,1.2,once.title_for)
		words(Vector2(EDGE+4.,102.),once.head,24,Color(PALE,k))
	var y=126. if once.title_for>0. else 92.
	if b.get("goal","")=="":return
	words(Vector2(EDGE+4.,y),b.goal,15,Color(PALE,.95*a))
	hud.draw_rect(Rect2(EDGE-4.,y-12.,2.,15.),Color(EMBER,a))
	if not b.has("at"):return
	var way=b.at-once.game.walker.hero.p
	if way.length()<3.2:return
	var point=hud.spot(L.xyz(b.at,1.9))
	var inner=Rect2(Vector2(EDGE+24.,hud.size.y*.27),Vector2(hud.size.x-EDGE*2.-48.,hud.size.y*.5))
	if inner.has_point(point):
		# Over the place itself.
		var up=point+Vector2(0.,-6.-3.*sin(once.clock*3.))
		hud.pen.face(PackedVector2Array([up+Vector2(-6.,-8.),up+Vector2(6.,-8.),up]),Color(EMBER,.9*a))
		return
	var at=point.clamp(inner.position,inner.end)
	var dir=(point-hud.size*.5).normalized()
	var side=dir.orthogonal()
	hud.pen.face(PackedVector2Array([at+dir*11.,at-dir*5.+side*7.,at-dir*5.-side*7.]),Color(EMBER,.9*a))
	words(at+Vector2(-20.,24.),"%d m"%roundi(way.length()),12,Color(PALE,.9*a),40.,HORIZONTAL_ALIGNMENT_CENTER)

func said(a:float):
	var l=once.line
	if l.is_empty():return
	var wide=minf(440.,hud.size.x-430.)
	var rows=broken(l.text,16,wide)
	var y=hud.size.y-30.-20.*(rows.size()-1)
	var x=hud.size.x*.5-wide*.5-10.
	var k=a*minf(1.,l.left*3.)
	if l.who!="":words(Vector2(x,y-21.),l.who,12,Color(EMBER.lerp(PALE,.25),k),wide,HORIZONTAL_ALIGNMENT_CENTER)
	for i in rows.size():words(Vector2(x,y+20.*i),("“" if i==0 and l.who!="" else "")+rows[i]+("”" if i==rows.size()-1 and l.who!="" else ""),16,Color(PALE,k),wide,HORIZONTAL_ALIGNMENT_CENTER)

func choice():
	var q=once.ask
	var a=smoothstep(0.,1.,q.shown)
	var w=hud.whole()
	var top=hud.size.y-TALL-24.-66.
	hud.draw_polygon(PackedVector2Array([Vector2(w.position.x,top-66.),Vector2(w.end.x,top-66.),Vector2(w.end.x,top+20.),Vector2(w.position.x,top+20.)]),PackedColorArray([Color(NIGHT,0.),Color(NIGHT,0.),Color(NIGHT,.84*a),Color(NIGHT,.84*a)]))
	hud.draw_rect(Rect2(w.position.x,top+20.,w.size.x,w.end.y-top-20.),Color(NIGHT,.84*a))
	words(Vector2(0.,top+32.),q.q,19,Color(PALE,a),hud.size.x,HORIZONTAL_ALIGNMENT_CENTER)
	# What is left of the time.
	hud.draw_rect(Rect2(hud.size.x*.5-120.,top+45.,240.,1.5),Color(FAINT,.3*a))
	hud.draw_rect(Rect2(hud.size.x*.5-120.*q.left,top+45.,240.*q.left,1.5),Color(EMBER,a))
	for i in q.rows.size():
		var r=row(i)
		hud.draw_rect(r,Color(Color(.09,.11,.12),.78*a))
		hud.draw_rect(Rect2(r.position,Vector2(r.size.x,1.5)),Color(FAINT,.45*a))
		words(r.position+Vector2(0.,29.),q.rows[i][0],16,Color(PALE,a),r.size.x,HORIZONTAL_ALIGNMENT_CENTER)
		words(r.position+Vector2(0.,49.),q.rows[i][1],12,Color(FAINT.lerp(PALE,.35),a),r.size.x,HORIZONTAL_ALIGNMENT_CENTER)

# The last page: what of all this can still be found.
func the_end():
	var left=once.words("once.end.left")
	var did=once.state.legacy.get("choices",[])
	words(Vector2(0.,64.),Tale.say("once.end.head"),24,PALE,hud.size.x,HORIZONTAL_ALIGNMENT_CENTER)
	words(Vector2(0.,88.),once.words("once.end.sub"),13,FAINT.lerp(PALE,.4),hud.size.x,HORIZONTAL_ALIGNMENT_CENTER)
	var x=hud.size.x*.5-130.
	for i in mini(left.size(),did.size()):
		var y=126.+i*29.
		words(Vector2(x,y),Tale.say("once.day",[once.DAYS[i]]),13,EMBER,76.,HORIZONTAL_ALIGNMENT_RIGHT)
		words(Vector2(x+96.,y),left[i][did[i]],16,PALE)
	words(Vector2(0.,126.+left.size()*29.+4.),Tale.say("once.end.seed",[once.Genesis.show(once.game.L.SEED)]),12,FAINT,hud.size.x,HORIZONTAL_ALIGNMENT_CENTER)
	var r=ends()
	hud.draw_rect(Rect2(r.position.x,r.position.y,r.size.x,1.5),EMBER)
	words(r.position+Vector2(0.,27.),"ANA MENÜ",16,Color.WHITE,r.size.x,HORIZONTAL_ALIGNMENT_CENTER)

# While the town is looked for.
func seek():
	hud.draw_rect(hud.whole(),NIGHT)
	words(Vector2(0.,hud.size.y*.5),Tale.say("once.seek"),24,PALE,hud.size.x,HORIZONTAL_ALIGNMENT_CENTER)
	words(Vector2(0.,hud.size.y*.5+26.),Tale.say("once.seek.sub"),13,FAINT,hud.size.x,HORIZONTAL_ALIGNMENT_CENTER)
