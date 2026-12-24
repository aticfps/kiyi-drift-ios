extends RefCounted
# What he has understood of the houses he was in: the clues he looked at closely, and what
# their people had put away (world/kin.gd).
const Kin=preload("res://world/kin.gd")
const Items=preload("res://life/items.gd")
var life
# House -> {"who","seen":[numbers],"opened"}
var known:={}

func setup(to):life=to

func here()->Dictionary:
	var key=life.house.key_of(life.house.s)
	if not known.has(key):known[key]={"who":Kin.of(life.house.s),"seen":[],"opened":false}
	return known[key]

# The clues this house can tell, by the furniture that really stands in it.
func told()->Array:
	var who=Kin.of(life.house.s)
	if who=="":return []
	var out=[]
	var list=Kin.FOLK[who].clues
	for k in list.size():
		for f in life.house.storeys:
			if life.house.storeys[f].plan.things.any(func(t):return t.k==list[k][0]):
				out.append(k)
				break
	return out

func offers(out:Array):
	var who=Kin.of(life.house.s)
	if who=="":return
	var h=here()
	var f=Kin.FOLK[who]
	var all=told()
	var t=life.house.thing_at(life.here(),func(q):return all.any(func(k):return f.clues[k][0]==q.k and not k in h.seen))
	if t>=0:
		for k in all:if f.clues[k][0]==life.house.things()[t].k:out.push_front(life.offer("clue","İNCELE",f.clues[k][2],k))
	elif h.seen.size()>=all.size() and not h.opened:
		if life.house.thing_at(life.here(),func(q):return q.k==f.hide[1])>=0:out.push_front(life.offer("hidden","KALDIR","Saklı yer"))

func look(k:int):
	var h=here()
	if not k in h.seen:h.seen.append(k)
	life.stop()
	life.game.fx.play_sound("rustle",.2,.8)
	show()

func open():
	var h=here()
	h.opened=true
	for i in Kin.FOLK[h.who].hide[2]:life.leave_or_gain({"id":i[0],"n":i[1]})
	life.game.fx.play_sound("wood",.3,.8)
	life.stop()
	show()

func show():
	var s=life.game.hud.life_screen
	s.open="lastday"
	s.reset()

# --- The page ---------------------------------------------------------------------------
const PALE:=Color("dcd6c6")
const FAINT:=Color("8b9794")
const AMBER:=Color("f2b45c")

func box(hud)->Rect2:return Rect2(hud.size.x-452.,50.,394.,hud.size.y-62.)

func draw(hud):
	var h=here()
	var f=Kin.FOLK[h.who]
	var all=told()
	var r=box(hud)
	hud.frame(r,Color(.03,.05,.06,.96),Color(1.,.85,.6,.2),12)
	var x=r.position.x+18.
	hud.label(Vector2(x,r.position.y+24.),"BU EVİN SON GÜNÜ",10,FAINT)
	hud.label(Vector2(x,r.position.y+46.),f.name if h.seen.size()>0 else "Burada kim yaşadı?",18,PALE)
	hud.label(Vector2(x,r.position.y+63.),f.who if h.seen.size()>1 else "…",11,FAINT)
	var c=Rect2(r.end.x-44.,r.position.y+4.,40.,40.).get_center()
	hud.pen.line(c-Vector2(6,6),c+Vector2(6,6),PALE,2.,true)
	hud.pen.line(c+Vector2(-6,6),c+Vector2(6,-6),PALE,2.,true)
	var y=r.position.y+78.
	for n in all.size():
		var k=all[n]
		var seen=k in h.seen
		var b=Rect2(x,y,r.size.x-36.,62.)
		hud.frame(b,Color(.07,.1,.115,.9) if seen else Color(.04,.06,.07,.7),Color(AMBER,.35) if seen else Color(1.,1.,1.,.07),7)
		hud.label(b.position+Vector2(12,17),f.clues[k][2] if seen else "Eksik ipucu",12,AMBER if seen else Color(FAINT,.7))
		if seen:
			var rows=split(hud,f.clues[k][1],b.size.x-24.)
			for i in rows.size():hud.label(b.position+Vector2(12,33.+i*15.),rows[i],11,PALE)
		else:hud.label(b.position+Vector2(12,35),"Evde henüz bakmadığın bir şey var",11,Color(FAINT,.6))
		y+=68.
	var done=h.seen.size()>=all.size()
	hud.draw_rect(Rect2(x,y+3.,r.size.x-36.,1.),Color(1.,1.,1.,.1))
	if h.opened:
		hud.label(Vector2(x,y+22.),"Saklı yerde bulundu",12,AMBER)
		hud.label(Vector2(x,y+39.),", ".join(f.hide[2].map(func(i):return Items.DEF[i[0]].name+(" ×%d"%i[1] if i[1]>1 else ""))),12,PALE)
	elif done:
		hud.label(Vector2(x,y+22.),"Bir şey saklamış olmalılar",12,AMBER)
		hud.label(Vector2(x,y+39.),f.hide[0],13,PALE)
	else:hud.label(Vector2(x,y+24.),"%d / %d"%[h.seen.size(),all.size()],13,FAINT)

func split(hud,text:String,wide:float)->Array:
	var out=[]
	var row=""
	for w in text.split(" "):
		var longer=w if row=="" else row+" "+w
		if row!="" and hud.font.get_string_size(longer,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x>wide:
			out.append(row);row=w
		else:row=longer
	out.append(row)
	return out
