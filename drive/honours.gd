extends RefCounted
# The page of the achievements: the groups on the left, the ones of a group on the right, two
# beside each other. What is not his yet is dim, what is secret says nothing.
const Feats=preload("res://life/feats.gd")
const Tale=preload("res://life/tale.gd")
const LEFT:=62.
const TOP:=84.
const STEP:=36.
const GRID:=262.
const ROW:=62.
const PALE:=Color("d9d4c6")
const FAINT:=Color("8b9090")
const EMBER:=Color("d9483b")
var hud
var feats
var group:=0
var pushed:=0.
var held:={}
var from:="pause"

func setup(to,with):
	hud=to
	feats=with

func open(back:String):
	from=back
	pushed=0.
	held={}

func groups()->Array:return [["","HEPSİ"]]+Feats.GROUPS
func list()->Array:
	var all=Feats.of(groups()[group][0])
	# His own first, the newest before the others.
	var mine=all.filter(func(k):return feats.has(Feats.ALL[k][0]))
	mine.sort_custom(func(a,b):return feats.got[Feats.ALL[a][0]].time>feats.got[Feats.ALL[b][0]].time)
	var open_=all.filter(func(k):return not feats.has(Feats.ALL[k][0]) and not Feats.ALL[k][5])
	return mine+open_+all.filter(func(k):return not feats.has(Feats.ALL[k][0]) and Feats.ALL[k][5])

func floor_()->float:return hud.size.y-14.
func wide()->float:return (hud.size.x-GRID-62.)*.5
func box(i:int)->Rect2:return Rect2(GRID+(i%2)*(wide()+6.),TOP+(i/2)*ROW-pushed,wide(),ROW-6.)
func most()->float:return maxf(0.,ceilf(list().size()*.5)*ROW-(floor_()-TOP))
func tab(k:int)->Rect2:return Rect2(LEFT-14.,TOP-6.+k*STEP*.94,186.,STEP-4.)
func back_box()->Rect2:return Rect2(LEFT-14.,hud.size.y-44.,140.,36.)

func touch(_id:int,p:Vector2,down:bool,drag:bool):
	if drag:
		if held.has("p"):
			pushed=clampf(pushed+held.p.y-p.y,0.,most()) if p.x>GRID-20. else pushed
			held.far+=absf(held.p.y-p.y)
			held.p=p
	elif down:held={"p":p,"far":0.}
	elif held.has("p"):
		var still=held.far<9.
		held={}
		if still:
			if back_box().has_point(p):hud.action.emit("feats_back")
			for k in groups().size():if tab(k).has_point(p):
				group=k
				pushed=0.
	hud.queue_redraw()

func draw():
	var t=hud.title
	hud.draw_rect(hud.whole(),Color(.012,.02,.026,1.))
	t.spaced(Vector2(LEFT,48.),Tale.say("menu.feats"),22,PALE)
	var n=feats.count()
	var all=Feats.ALL.size()
	t.quiet(Vector2(GRID+4.,48.),"%d / %d"%[n,all],20,PALE)
	hud.draw_rect(Rect2(GRID+92.,40.,hud.size.x-GRID-92.-56.,3.),Color(1.,1.,1.,.12))
	hud.draw_rect(Rect2(GRID+92.,40.,(hud.size.x-GRID-92.-56.)*n/all,3.),EMBER)
	for k in groups().size():
		var g=groups()[k]
		var r=tab(k)
		var on=k==group
		if on:hud.draw_rect(Rect2(LEFT-14.,r.position.y+7.,2.,18.),EMBER)
		t.spaced(r.position+Vector2(14.,21.),g[1],12,PALE if on else FAINT)
		var c="%d/%d"%[feats.count(g[0]),Feats.of(g[0]).size()]
		t.quiet(Vector2(r.end.x-t.thin.get_string_size(c,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x,r.position.y+21.),c,11,FAINT)
	var rows=list()
	for i in rows.size():
		var r=box(i)
		if r.end.y<TOP or r.position.y>floor_():continue
		one(rows[i],r)
	# What is pushed over the edges goes into the dark.
	hud.draw_rect(Rect2(GRID-6.,58.,hud.size.x,TOP-58.-4.),Color(.012,.02,.026,1.))
	if most()>0.:
		var h=floor_()-TOP
		hud.draw_rect(Rect2(hud.size.x-46.,TOP+h*pushed/(most()+h),2.,h*h/(most()+h)),Color(1.,1.,1.,.28))
	var c=back_box().position+Vector2(18.,18.)
	hud.pen.path(PackedVector2Array([c+Vector2(3.,-5.5),c+Vector2(-3.,0.),c+Vector2(3.,5.5)]),FAINT,1.8,true)
	t.spaced(back_box().position+Vector2(32.,23.),"GERİ",14,FAINT)

func one(k:int,r:Rect2):
	var a=Feats.ALL[k]
	var mine=feats.has(a[0])
	var hidden=a[5] and not mine
	var tone=Feats.TONE[a[4]-1]
	var part=feats.steps(a[0])
	hud.draw_rect(r,Color(1.,1.,1.,.055 if mine else .02))
	if mine:hud.draw_rect(Rect2(r.position,Vector2(2.,r.size.y)),tone)
	var p=Rect2(r.position+Vector2(9.,6.),Vector2(44.,44.))
	hud.draw_rect(p,Color(tone.darkened(.74),1.) if mine else Color(.045,.062,.07,1.))
	hud.draw_rect(p,Color(tone,.7) if mine else Color(1.,1.,1.,.09),false,1.)
	hud.draw_texture_rect_region(Feats.SHEET,Rect2(p.position+Vector2(2.,2.),Vector2(40.,40.)),Feats.icon(Feats.SECRET if hidden else k),Color.WHITE if mine else Color(.36,.42,.45,.75))
	var x=r.position.x+62.
	var room=r.size.x-68.
	hud.draw_string(hud.font,Vector2(x,r.position.y+18.),"Gizli başarım" if hidden else a[2],HORIZONTAL_ALIGNMENT_LEFT,-1,hud.fit(a[2],13,room),PALE if mine else FAINT)
	var y=r.position.y+31.
	for line in rows_of("Yaşayınca öğrenirsin" if hidden else a[3],room):
		hud.draw_string(hud.title.thin,Vector2(x,y),line,HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color("a9b0ac") if mine else Color("6f7879"))
		y+=12.
	if not mine and part>0 and not hidden:
		for q in a[6]:
			var w=minf(18.,(room-20.)/a[6]-3.)
			hud.draw_rect(Rect2(x+q*(w+3.),r.end.y-6.,w,3.),tone if q<part else Color(1.,1.,1.,.14))

func rows_of(text:String,w:float)->Array:
	var out=[]
	var row=""
	for word in text.split(" "):
		var longer=word if row=="" else row+" "+word
		if row!="" and hud.title.thin.get_string_size(longer,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x>w:
			out.append(row)
			row=word
		else:row=longer
	out.append(row)
	return out
