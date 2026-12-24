extends RefCounted
# What he has understood of the houses he was in: the clues he looked at closely, and what
# their people had put away (world/kin.gd).
const Kin=preload("res://world/kin.gd")
const Items=preload("res://life/items.gd")
const Plans=preload("res://world/plans.gd")
const L=preload("res://world/land.gd")
const Tales=preload("res://world/tales.gd")
var life
# House -> {"seen":[numbers],"opened","name","done","called"}
var known:={}
# Houses he was in before they told of their people: their furniture has other numbers now.
var old:={}
var told_of:=Vector2i(1<<30,0)
var told_list:=[]

func setup(to):life=to

func clear():
	known={}
	old={}
	told_of=Vector2i(1<<30,0)

# Somebody new has understood nothing yet, but what was taken is gone.
func fresh():
	for key in known.keys():
		if known[key].opened:known[key]={"seen":[],"opened":true,"name":known[key].name}
		else:known.erase(key)

func pack()->Dictionary:return {"known":known,"old":old}

func unpack(from:Dictionary,searched:Dictionary):
	clear()
	known=from.get("known",{})
	old=from.get("old",{})
	if from.has("known"):return
	for k in searched:if k is Vector4i:old[Vector2i(k.x,k.y)]=true
	for k in life.saga.sets:if k is Vector4i:old[Vector2i(k.x,k.y)]=true
	for f in life.fires.list:if f.get("stove") is Vector4i:old[Vector2i(f.stove.x,f.stove.y)]=true

# What was searched, emptied or broken up in a house keeps its place: the piece of the same
# kind in the same room that stands nearest is the same one. What is no longer there leaves
# behind what was in it.
func renumber(s:Dictionary,key:Vector2i):
	if not old.has(key):return
	old.erase(key)
	if Kin.of(s)=="":return
	for f in s.floors:
		var was=Plans.plan(s,f,false)
		var now=Plans.plan(s,f)
		var to={}
		for w in range(was.since,was.things.size()):
			var t=was.things[w]
			var best=-1
			for i in range(now.since,now.things.size()):
				var q=now.things[i]
				if q.k==t.k and q.room==t.room and not i in to.values() and (best<0 or q.p.distance_to(t.p)<now.things[best].p.distance_to(t.p)):best=i
			to[w]=best
		var mine=func(k)->bool:return k is Vector4i and k.x==key.x and k.y==key.y and k.z==f and to.has(k.w)
		for list in [life.searched,life.saga.sets]:
			var had={}
			for k in list.keys():
				if not mine.call(k):continue
				had[k.w]=list[k]
				list.erase(k)
			for w in had:
				if to[w]>=0:list[Vector4i(key.x,key.y,f,to[w])]=had[w]
				elif had[w] is Dictionary and not had[w].things.is_empty():
					var p=(s.p+was.things[w].p.rotated(s.yaw)).snappedf(.01)
					life.piles.append({"p":p,"y":snappedf(s.y+Plans.level(s,f)-L.y(p),.01),"things":had[w].things,"day":snappedf(life.time,.01)})
					life.redraw_heaps()
		for q in life.fires.list:
			if q.has("stove") and mine.call(q.stove) and to[q.stove.w]>=0:q.stove=Vector4i(key.x,key.y,f,to[q.stove.w])

func here()->Dictionary:
	var key=life.house.key_of(life.house.s)
	if not known.has(key):known[key]={"seen":[],"opened":false,"name":Kin.names(life.house.s).f}
	return known[key]

# The clues this house can tell, by the furniture that really stands in it. Fewer than two of
# them tell nothing, and nothing is told where the hiding place is missing.
func told()->Array:
	var s=life.house.s
	var key=life.house.key_of(s)
	if key==told_of:return told_list
	var who=Kin.of(s)
	var out=[]
	if who!="":
		var there={}
		for f in s.floors:
			if life.house.storeys.has(f):
				for t in life.house.storeys[f].plan.things:if not t.has("gone"):there[t.k]=true
			else:
				# Drawn beside the game together with the ground floor.
				var names=life.house.storeys[0].above.get(f,[]) if life.house.storeys.has(0) else []
				var gone=life.house.stripped(f)
				for k in names.size():if not k in gone:there[names[k]]=true
		var list=Kin.FOLK[who].clues
		for k in list.size():if there.has(list[k][0]):out.append(k)
		if out.size()<2 or not there.has(Kin.FOLK[who].hide[1]):out=[]
	told_of=key
	told_list=out
	return out

func offers(out:Array):
	var all=told()
	if all.is_empty():return
	var f=Kin.FOLK[Kin.of(life.house.s)]
	var h=known.get(life.house.key_of(life.house.s),{"seen":[],"opened":false})
	var left=all.filter(func(k):return not k in h.seen)
	if not left.is_empty():
		var t=life.house.thing_at(life.here(),func(q):return left.any(func(k):return f.clues[k][0]==q.k))
		if t>=0:
			for k in left:if f.clues[k][0]==life.house.things()[t].k:out.push_front(life.offer("clue","İNCELE",f.clues[k][2],k))
	elif not h.opened and life.house.thing_at(life.here(),func(q):return q.k==f.hide[1])>=0:out.push_front(life.offer("hidden","KALDIR","Saklı yer"))

# All that is still there to be seen.
func solved(h:Dictionary)->bool:
	return not told().is_empty() and told().all(func(k):return k in h.seen)

func look(k:int):
	var h=here()
	if not k in h.seen:h.seen.append(k)
	if solved(h) and not h.get("done",false):
		h.done=true
		life.mind.bored=maxf(0.,life.mind.bored-.2)
	life.unsaved=life.SAVE_EVERY
	life.stop()
	life.game.fx.play_sound("rustle",.2,.8)
	show()

func open():
	var h=here()
	if h.opened or not solved(h):return
	h.opened=true
	h.done=true
	for i in Kin.FOLK[Kin.of(life.house.s)].hide[2]:life.leave_or_gain(Items.make(i[0],i[1]))
	life.game.fx.play_sound("wood",.3,.8)
	life.unsaved=life.SAVE_EVERY
	life.stop()
	show()

# Families he knows by name and has not called out yet (life/onair.gd).
func names()->Array:
	return known.values().filter(func(h):return h.get("done",false) and not h.get("called",false))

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
	var s=life.house.s
	if not life.house.inside or told().is_empty():return
	var h=here()
	var who=Kin.of(s)
	var f=Kin.FOLK[who]
	var all=told()
	var r=box(hud)
	hud.frame(r,Color(.03,.05,.06,.96),Color(1.,.85,.6,.2),12)
	var x=r.position.x+18.
	hud.label(Vector2(x,r.position.y+24.),"BU EVİN SON GÜNÜ",10,FAINT)
	hud.label(Vector2(x,r.position.y+46.),("%s ailesi"%h.name if who in ["young","old"] else "%s %s"%[Kin.names(s).a,h.name]) if h.seen.size()>0 else "Burada kim yaşadı?",18,PALE)
	hud.label(Vector2(x,r.position.y+63.),f.who if h.seen.size()>1 else "…",11,FAINT)
	var c=Rect2(r.end.x-44.,r.position.y+4.,40.,40.).get_center()
	hud.pen.line(c-Vector2(6,6),c+Vector2(6,6),PALE,2.,true)
	hud.pen.line(c+Vector2(-6,6),c+Vector2(6,-6),PALE,2.,true)
	var y=r.position.y+78.
	for n in all.size():
		var k=all[n]
		var seen=k in h.seen
		var b=Rect2(x,y,r.size.x-36.,56.)
		hud.frame(b,Color(.07,.1,.115,.9) if seen else Color(.04,.06,.07,.7),Color(AMBER,.35) if seen else Color(1.,1.,1.,.07),7)
		hud.label(b.position+Vector2(12,17),f.clues[k][2] if seen else "Eksik ipucu",12,AMBER if seen else Color(FAINT,.7))
		if seen:
			var rows=split(hud,Kin.text(s,f.clues[k][1]),b.size.x-24.)
			for i in rows.size():hud.label(b.position+Vector2(12,33.+i*15.),rows[i],11,PALE)
		else:hud.label(b.position+Vector2(12,35),"Evde henüz bakmadığın bir şey var",11,Color(FAINT,.6))
		y+=61.
	hud.draw_rect(Rect2(x,y+3.,r.size.x-36.,1.),Color(1.,1.,1.,.1))
	if not solved(h):
		hud.label(Vector2(x,y+24.),"%d / %d"%[h.seen.size(),all.size()],13,FAINT)
		return
	y+=20.
	for row in split(hud,Kin.ended(s),r.size.x-36.):
		hud.label(Vector2(x,y),row,11,PALE)
		y+=15.
	y+=6.
	hud.label(Vector2(x,y),"Saklı yerde bulundu" if h.opened else "Bir şey saklamış olmalılar",11,AMBER)
	var what=", ".join(f.hide[2].map(func(i):return Items.DEF[i[0]].name+(" ×%d"%i[1] if i[1]>1 else ""))) if h.opened else f.hide[0]
	hud.label(Vector2(x,y+16.),what,hud.fit(what,12,r.size.x-36.),PALE)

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
