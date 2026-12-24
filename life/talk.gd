extends RefCounted
# Face to face with somebody (life/folk.gd): what he says and what can be done, and the
# table things are traded over. Drawn and touched by life/screen.gd while open is "talk".
const Items=preload("res://life/items.gd")
const Person=preload("res://life/person.gd")
const TOP:=52.
const ROW:=38.
var screen
var hud
var life
var z
var page:="talk"
var words:=""
# What lies on the table: [thing, how many].
var mine=[]
var his=[]
var scroll=[0.,0.]
# [finger, where it began, scroll then, moved, column].
var finger=[]
var crowded:=false

func setup(to):
	screen=to
	hud=to.hud
	life=to.life

func begin(with:Dictionary):
	z=with
	life.folk.partner=z
	page="talk"
	words=life.folk.greeting(z)
	if not z.has("cast"):life.folk.want(z)
	life.folk.memory(z)
	life.mind.bored=maxf(0.,life.mind.bored-.04)
	z.motion.warming=0.
	clear()

func clear():
	mine=[]
	his=[]
	scroll=[0.,0.]
	finger=[]

# He may have been bitten, or run away, while they talked.
func alive()->bool:
	return z!=null and not z.gone and not life.folk.hostile(z) and not z.mood in ["flee","leave"]

# --- Places -----------------------------------------------------------------------------

func box()->Rect2:
	return Rect2(hud.size.x-60-508,12,508,hud.size.y-24)
func close_box()->Rect2:
	var b=box()
	return Rect2(b.end.x-50,b.position.y,50,TOP-4)
func tab_box(i:int)->Rect2:
	var b=box()
	return Rect2(b.end.x-258+i*102,b.position.y+8,98,36)
func option_box(i:int)->Rect2:
	var b=box()
	# Four rows, closer together, when there is that much to do.
	if crowded:return Rect2(b.position.x+14+(i%2)*243,b.position.y+TOP+142+(i/2)*48,237,44)
	return Rect2(b.position.x+14+(i%2)*243,b.position.y+TOP+148+(i/2)*56,237,50)
func side_box(c:int)->Rect2:
	var b=box()
	return Rect2(b.position.x+8+c*248,b.position.y+TOP+22,244,b.size.y-TOP-22-58)
func deal_box()->Rect2:
	var b=box()
	return Rect2(b.end.x-154,b.end.y-50,144,42)
func undo_box()->Rect2:
	var b=box()
	return Rect2(b.end.x-242,b.end.y-50,82,42)

# --- What can be done -------------------------------------------------------------------

# [what, words, second line, whether it can be done].
func options()->Array:
	if z.has("cast"):
		crowded=false
		return life.depths.options(z)
	var f=life.folk
	var m=f.memory(z)
	var out=[["trade","TAKAS","%d çeşit eşyası var"%m.goods.size(),true],["news","NE VAR NE YOK","Yol, tehlike, hava",true]]
	if not m.ask.is_empty():out.append(["help","VER: %s"%Items.label(Items.make(m.ask.id,m.ask.n)).get_slice("  ",0),"Sende %d var"%Items.count(life.bag,m.ask.id),f.can_help(z)])
	var id=f.trade_of(z)
	if id!="":
		var why=f.can_teach(z)
		out.append(["learn","DERS AL: %s"%life.skills.WHAT[id][0],why if why!="" else "Bir saat sürer",why==""])
	if z.has("role"):
		# Two of what anybody has to say, then what only this one does.
		var past=life.havens.past()
		out=out.slice(0,2)+([past] if not past.is_empty() else [])+life.havens.services(z)+out.slice(2)
		if life.havens.unseen_wound(z):out[0]=["trade","TAKAS",life.havens.Tale.say("talk.wound"),false]
	if m.hp<.9:out.append(["tend","YARASINI SAR","1 sargı bezi",life.has("bandage")])
	if life.bag.any(func(i):return f.value(i,life.time)>=3. and gift_ok(i)):out.append(["gift","HEDİYE VER","Güvenini kazandırır",true])
	crowded=out.size()>6
	return out.slice(0,8)

func gift_ok(i:Dictionary)->bool:
	return Items.DEF[i.id].has("kcal") or i.id in ["tea_bag","linden","clean_water","bandage","matches","candle","soap"]

func do_option(o:Array):
	var f=life.folk
	if not o[3]:
		words=o[2]+"."
		return
	match o[0]:
		"ask","give","fate":words=life.depths.choose(o[0],z)
		"trade":page="trade"
		"news":words=f.news(z)
		"past":words=life.havens.tell(z)
		"help":words=f.help(z)
		"tend":words=f.tend(z)
		"treat","supper","repair","guest":words=life.havens.serve(o[0],z)
		"toil":
			var who=z
			screen.close()
			life.start("toil",who,"ÇALIŞ")
		"gift":
			# The cheapest thing that still counts as one.
			var best=null
			for i in life.bag:
				if gift_ok(i) and f.value(i,life.time)>=3. and (best==null or f.value(i)<f.value(best)):best=i
			if best==null:return
			var one=f.cut(life.bag,best,1)
			f.like(z,clampf(.03+f.value(one,life.time)*.006,.03,.12))
			Items.put(f.memory(z).goods,one)
			words="%s mi? Bu zamanda... Sağ ol."%Items.label(one).get_slice("  ",0)
		"learn":
			var who=z
			screen.close()
			life.start("learn",who,"DERS AL")

# --- Trading ----------------------------------------------------------------------------

func goods(c:int)->Array:
	return life.bag.filter(func(i):return not Items.DEF[i.id].has("bulky")) if c==0 else life.folk.memory(z).goods
func laid(c:int)->Array:
	return mine if c==0 else his
func many(c:int,i:Dictionary)->int:
	for q in laid(c):
		if is_same(q[0],i):return q[1]
	return 0
func lay(c:int,i:Dictionary,n:int):
	var table=laid(c)
	for k in table.size():
		if is_same(table[k][0],i):
			table[k][1]=clampi(table[k][1]+n,0,i.n)
			if table[k][1]==0:table.remove_at(k)
			return
	if n>0:table.append([i,mini(n,i.n)])
# Nails and rounds go by the handful.
static func handful(i:Dictionary)->int:
	return 5 if i.n>=10 else 1

func verdict()->Array:
	if mine.is_empty() and his.is_empty():return ["Önce eşyalara dokun",hud.DIM]
	var over=life.folk.fair(z,mine,his)
	if over<0.:return ["Yetmez, biraz daha koy" if not mine.is_empty() else "Karşılığında ne veriyorsun?",hud.RED]
	return ["Bu fazla, borçlu kalırım" if over>25. else ("İyi alışveriş" if over>6. else "Olur, anlaştık"),hud.TEAL]

# --- Touch ------------------------------------------------------------------------------

func touch(id:int,p:Vector2,down:bool,drag:bool)->bool:
	if not finger.is_empty() and finger[0]==id:
		if not down:
			var q=finger
			finger=[]
			if not q[3]:tap(q[1])
		elif drag:
			var by=finger[1].y-p.y
			if absf(by)>9.:finger[3]=true
			if finger[3] and finger[4]>=0:scroll[finger[4]]=clampf(finger[2]+by,0.,maxf(0.,goods(finger[4]).size()*ROW-side_box(finger[4]).size.y))
		return true
	if not down or drag or not box().has_point(p):return false
	var c=-1
	if page=="trade":
		for k in 2:
			if side_box(k).has_point(p):c=k
	finger=[id,p,scroll[c] if c>=0 else 0.,false,c]
	return true

func tap(p:Vector2):
	if close_box().has_point(p) or not alive():
		screen.close()
		return
	for i in 2:
		if tab_box(i).has_point(p):
			if i==1 and z.has("cast"):
				words=life.depths.Tale.say("eden.trade")
				return
			if i==1 and life.havens.unseen_wound(z):
				words=life.havens.Tale.say("talk.wound")+"."
				return
			page=["talk","trade"][i]
			return
	if page=="talk":
		var all=options()
		for i in all.size():
			if option_box(i).has_point(p):
				do_option(all[i])
				return
		return
	if deal_box().has_point(p):
		if life.folk.swap(z,mine,his):
			mine=[]
			his=[]
			words="Hayrını gör."
			life.game.fx.play_sound("rustle",.4,1.2)
		return
	if undo_box().has_point(p):
		mine=[]
		his=[]
		return
	for c in 2:
		var b=side_box(c)
		if not b.has_point(p):continue
		var k=int((p.y-b.position.y+scroll[c])/ROW)
		var all=goods(c)
		if k>=all.size():return
		var i=all[k]
		if p.x>b.end.x-46. and many(c,i)>0:lay(c,i,-handful(i))
		else:lay(c,i,handful(i))

# --- Drawing ----------------------------------------------------------------------------

func draw():
	var b=box()
	hud.frame(b,Color(.03,.085,.115,.96),Color(1.,.75,.35,.3),14)
	var w=z.who
	hud.label(b.position+Vector2(16,24),w.name,17,hud.GOLD)
	var trust=life.folk.memory(z).trust
	hud.label(b.position+Vector2(16,41),"%s, %s"%[(life.havens.TITLE[z.role] if z.has("role") else Person.JOBS[w.job][0]).to_lower(),life.folk.feeling(z).to_lower()] if not z.has("cast") else life.depths.title(z),11,hud.DIM)
	for i in 2:
		var r=tab_box(i)
		var on=page==["talk","trade"][i]
		hud.frame(r,Color(hud.GOLD,.95) if on else hud.GLASS,hud.RIM,11)
		hud.label(r.get_center()+Vector2(0,5),["KONUŞ","TAKAS"][i],12,hud.INK if on else hud.WHITE,true)
	var x=close_box().get_center()
	hud.pen.line(x-Vector2(7,7),x+Vector2(7,7),hud.WHITE,3.,true)
	hud.pen.line(x+Vector2(-7,7),x+Vector2(7,-7),hud.WHITE,3.,true)
	hud.pen.line(b.position+Vector2(10,TOP),Vector2(b.end.x-10,b.position.y+TOP),screen.LINE,1.)
	if page=="talk":draw_talk(b,trust)
	else:draw_trade(b)

func draw_talk(b:Rect2,trust:float):
	var r=Rect2(b.position.x+14,b.position.y+TOP+8,b.size.x-28,94)
	hud.box(r,Color(1.,1.,1.,.055),12)
	var m=life.folk.memory(z)
	var text=broken(words,r.size.x-28,13)
	for i in mini(3,text.size()):hud.label(r.position+Vector2(14,24+i*18),text[i],13)
	if not m.ask.is_empty():hud.label(r.position+Vector2(14,82),"İsteği: %s"%m.ask.text,hud.fit("İsteği: "+m.ask.text,12,r.size.x-28),hud.GOLD)
	# How far he trusts him.
	var y=b.position.y+TOP+124
	hud.label(Vector2(b.position.x+16,y+5),"GÜVEN",10,hud.DIM)
	hud.bar(Rect2(b.position.x+66,y-4,b.size.x-84,8),(trust+1.)*.5,hud.RED if trust<-.2 else (hud.TEAL if trust>.3 else hud.GOLD))
	var all=options()
	for i in all.size():
		var o=all[i]
		var q=option_box(i)
		hud.frame(q,Color(.1,.2,.24,.95) if o[3] else Color(.05,.1,.125,.8),Color(hud.TEAL,.55) if o[3] else Color(1.,1.,1.,.08),11)
		hud.label(q.position+Vector2(14,18 if crowded else 22),o[1],hud.fit(o[1],13,q.size.x-24),hud.WHITE if o[3] else hud.DIM)
		hud.label(q.position+Vector2(14,34 if crowded else 39),o[2],hud.fit(o[2],11,q.size.x-24),hud.DIM)

func draw_trade(b:Rect2):
	for c in 2:
		var r=side_box(c)
		hud.label(r.position+Vector2(6,-7),["SENDE  %.1f / %.0f kg"%[Items.stowed(life.bag),life.room()],"ONDA"][c],10,hud.GOLD)
		var all=goods(c)
		if all.is_empty():hud.label(r.position+Vector2(8,24),"Boş",12,hud.DIM)
		for k in all.size():
			var y=r.position.y+k*ROW-scroll[c]
			if y<r.position.y-1. or y+ROW>r.end.y+1.:continue
			var i=all[k]
			var n=many(c,i)
			if n>0:hud.box(Rect2(r.position.x,y+1,r.size.x,ROW-2),Color(hud.TEAL,.16),8)
			screen.thing(i,Vector2(r.position.x+17,y+ROW*.5))
			var name=Items.label(i,life.time)
			hud.label(Vector2(r.position.x+36,y+16),name,hud.fit(name,12,r.size.x-88),hud.WHITE)
			var v=life.folk.value(i,life.time)*(1. if c==0 else life.folk.markup(life.folk.memory(z).trust))
			hud.label(Vector2(r.position.x+36,y+30),"tanesi %s"%("%.1f"%v if v<10. else "%d"%roundi(v)),10,hud.DIM)
			if n>0:
				var q=Vector2(r.end.x-24,y+ROW*.5)
				hud.disc(q,14,Color(hud.TEAL,.9),hud.RIM)
				hud.label(q+Vector2(0,4),"%d"%n,12,hud.INK,true)
		var tall=all.size()*ROW
		if tall>r.size.y:hud.draw_rect(Rect2(r.end.x-2,r.position.y+r.size.y*scroll[c]/tall,3,r.size.y*r.size.y/tall),Color(1.,1.,1.,.3))
	var y=b.end.y-54
	hud.pen.line(Vector2(b.position.x+10,y),Vector2(b.end.x-10,y),screen.LINE,1.)
	var f=life.folk
	var give=0.
	for q in mine:give+=f.value(q[0],life.time)*q[1]
	var get_=0.
	for q in his:get_+=f.value(q[0],life.time)*q[1]*f.markup(f.memory(z).trust)
	var say=verdict()
	hud.label(Vector2(b.position.x+16,y+22),"Verdiğin %d  ·  aldığın %d"%[roundi(give),roundi(get_)],12,hud.DIM)
	hud.label(Vector2(b.position.x+16,y+41),say[0],13,say[1])
	var ok=not (mine.is_empty() and his.is_empty()) and f.fair(z,mine,his)>=-.01
	hud.frame(undo_box(),hud.GLASS,hud.RIM,12)
	hud.label(undo_box().get_center()+Vector2(0,5),"GERİ AL",11,hud.WHITE,true)
	hud.frame(deal_box(),Color(hud.TEAL,.95) if ok else Color(.1,.16,.19,.9),hud.RIM,12)
	hud.label(deal_box().get_center()+Vector2(0,5),"ANLAŞ",14,hud.INK if ok else hud.DIM,true)

func broken(t:String,w:float,px:int)->Array:
	var out=[]
	var line=""
	for word in t.split(" "):
		var longer=word if line=="" else line+" "+word
		if hud.font.get_string_size(longer,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:
			out.append(line)
			line=word
		else:line=longer
	out.append(line)
	return out
