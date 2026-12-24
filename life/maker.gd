extends RefCounted
# The page before a new life: trade, traits, looks, difficulty. Drawn on drive/touch.gd, to
# the left of the person himself, who stands where the car stood in the menu.
const Person=preload("res://life/person.gd")
const Genesis=preload("res://world/genesis.gd")
const Tale=preload("res://life/tale.gd")
const TABS:=[["world","DÜNYA"],["job","MESLEK"],["trait","ÖZELLİK"],["look","GÖRÜNÜŞ"],["rule","ZORLUK"]]
const LEFT:=62.
const WIDE:=520.
const TOP:=92.

var hud
var tab:="job"
# What was touched last, for the line of words below.
var told:=""
# Whether the first steps are shown (life/lesson.gd).
var teach:=true
# Whether it begins with the night of the broadcast (life/arrival.gd) or in the bare woods.
var tale:=true
var about:=""

# Which world: the one that is there already, with all that was built in it, or a new one.
var pad=preload("res://drive/seedpad.gd").new()
var fresh:=true
var there:=0

func setup(to):
	hud=to
	pad.setup(to)

func person():
	return hud.game.life.person

func open(new_world:=false):
	there=hud.game.life.seed_in(hud.game.life.file)
	fresh=there==0 or new_world
	pad.choose(Genesis.any())
	# Below the choice between the two worlds, if there is one.
	pad.at=Vector2(LEFT,TOP+(38 if there!=0 else 12))
	tab="world" if fresh else "job"
	told=""
	hud.game.show_person()

# --- Places -----------------------------------------------------------------------------

func back_box()->Rect2:
	return Rect2(LEFT,20,46,44)

func tab_box(i:int)->Rect2:
	return Rect2(LEFT+56+i*104,20,99,44)

func go_box()->Rect2:
	return Rect2(hud.size.x-262,hud.size.y-76,200,52)

func dice_box()->Rect2:
	return Rect2(hud.size.x-322,hud.size.y-76,52,52)

func job_box(i:int)->Rect2:
	return Rect2(LEFT+(i%3)*174,TOP+(i/3)*62,168,56)

func trait_box(i:int)->Rect2:
	return Rect2(LEFT+(i%4)*131,TOP+(i/4)*41,126,36)

func swatch(row:int,i:int)->Rect2:
	return Rect2(LEFT+124+i*58,TOP-6+row*37,52,33)

func rule_box(row:int,i:int,n:int)->Rect2:
	return Rect2(LEFT+164+i*(356./n),TOP+52+row*35,356./n-6,32)

func level_box(i:int)->Rect2:
	return Rect2(LEFT+i*174,TOP-2,168,46)

func world_box(i:int)->Rect2:
	return Rect2(LEFT+i*262,TOP-14,256,40)

func strike(e:InputEventKey):
	if tab=="world" and fresh and pad.strike(e):hud.queue_redraw()
	elif e.keycode==KEY_ESCAPE:hud.action.emit("home")
	elif e.keycode in [KEY_ENTER,KEY_KP_ENTER]:touch(go_box().get_center())

func teach_box()->Rect2:
	return Rect2(LEFT,TOP+228,164,32)

func start_box(i:int)->Rect2:
	return Rect2(LEFT+276+i*119,TOP+228,115,32)

# Good ones cost points, bad ones give some: pairs stand side by side.
static func traits()->Array:
	var out=[]
	var good=Person.TRAITS.keys().filter(func(t):return Person.TRAITS[t][1]>0)
	for t in good:
		out.append(t)
		out.append(Person.TRAITS[t][4])
	return out

func rows()->Array:
	return [["TEN",Person.SKINS,"skin"],["SAÇ RENGİ",Person.HAIRS,"hair"],["SAÇ",["KISA","UZUN","KUYRUK","TOPUZ","KIVIR","KEL"],"style"],["SAKAL",["YOK","KİRLİ","GÜR"],"beard"],["ÜST",Person.TOPS,"top"],["BEDEN",["ERKEK","KADIN"],"woman"],["YAPI",["NORMAL","İNCE","GENİŞ"],"build"]]

# --- Touch ------------------------------------------------------------------------------

func touch(p:Vector2):
	var who=person()
	if back_box().grow(4).has_point(p):
		hud.action.emit("home")
		return
	if go_box().grow(3).has_point(p):
		if pad.typing:pad.settle()
		var full=fresh and there!=0 and hud.game.life.shelf.full("life")
		if full:
			tab="world"
			told="full"
			return
		hud.game.life.next_seed=pad.code if fresh else 0
		hud.action.emit("life_made")
		return
	if dice_box().grow(3).has_point(p):
		chance()
		return
	for i in TABS.size():
		if tab_box(i).has_point(p):
			tab=TABS[i][0]
			told=""
	match tab:
		"world":
			if there!=0:
				for i in 2:if world_box(i).has_point(p):fresh=i==1
			if fresh:pad.touch(p)
		"job":
			for i in Person.JOBS.size():
				if job_box(i).has_point(p):
					who.choose(Person.JOBS.keys()[i])
					hud.game.show_person()
		"trait":
			var all=traits()
			for i in all.size():
				if trait_box(i).has_point(p):
					told=all[i]
					who.toggle(told)
		"look":
			var all=rows()
			for r in all.size():
				for i in all[r][1].size():
					if not swatch(r,i).grow(3).has_point(p):continue
					var what=all[r][2]
					who.look[what]=i if what!="woman" else i==1
					who.look.long=who.look.style==1
					if who.look.woman:who.look.beard=0
					hud.game.show_person()
		"rule":
			for i in Person.LEVELS.size():
				if level_box(i).has_point(p):who.rules=Person.LEVELS[i][1].duplicate()
			var k=0
			for r in Person.RULES:
				var n=Person.RULES[r][1].size()
				for i in n:
					if rule_box(k,i,n).has_point(p):who.rules[r]=i
				k+=1
			who.add_up()
			about=""
			if teach_box().has_point(p):
				teach=not teach
				about="teach"
			for i in 2:
				if start_box(i).has_point(p):
					tale=i==0
					about="start.house" if tale else "start.woods"
	hud.queue_redraw()

# Somebody or other.
func chance():
	var who=person()
	var r=RandomNumberGenerator.new()
	who.traits=[]
	who.job=Person.JOBS.keys()[r.randi_range(0,Person.JOBS.size()-1)]
	var bad=traits().filter(func(t):return Person.TRAITS[t][1]<0)
	var good=traits().filter(func(t):return Person.TRAITS[t][1]>0)
	for i in r.randi_range(1,2):
		var t=bad[r.randi_range(0,bad.size()-1)]
		if not who.traits.has(t):who.toggle(t)
	for i in 14:
		var t=good[r.randi_range(0,good.size()-1)]
		if not who.traits.has(t):who.toggle(t)
	who.choose(who.job)
	who.look={"skin":r.randi_range(0,3),"hair":r.randi_range(0,Person.HAIRS.size()-1),"long":false,"beard":r.randi_range(0,2),"top":r.randi_range(0,Person.TOPS.size()-1),"woman":r.randf()<.5,"style":0}
	who.look.style=[0,1,1,2,3,4][r.randi_range(0,5)] if who.look.woman else [0,0,0,4,5,1][r.randi_range(0,5)]
	who.look.build=r.randi_range(0,2)
	who.look.long=who.look.style==1
	if who.look.woman:who.look.beard=0
	hud.game.show_person()

# --- Drawing ----------------------------------------------------------------------------

func chosen(r:Rect2,on:bool,dim:=false):
	hud.frame(r,Color(.17,.3,.33,.96) if on else Color(.035,.1,.135,.55 if dim else .85),Color(hud.TEAL,.9) if on else Color(1.,1.,1.,.08 if dim else .14),9,2 if on else 1)

func draw():
	var who=person()
	hud.frame(back_box(),hud.GLASS,hud.RIM,12)
	hud.arrow(back_box().get_center(),PI,hud.WHITE,.7)
	for i in TABS.size():
		var r=tab_box(i)
		var on=tab==TABS[i][0]
		hud.frame(r,Color(hud.GOLD,.95) if on else hud.GLASS,hud.RIM,12)
		hud.label(r.get_center()+Vector2(0,5),TABS[i][1],13,hud.INK if on else hud.WHITE,true)
	var words=""
	match tab:
		"world":
			if there!=0:
				for i in 2:
					chosen(world_box(i),fresh==(i==1))
					hud.label(world_box(i).get_center()+Vector2(0,5),["BU DÜNYADA KAL","YENİ DÜNYA"][i],14,hud.WHITE,true)
			if fresh:
				pad.draw()
				words="Yeni dünya kurulur, eskisi rafta kalır" if there!=0 else "Yeni bir dünya: numarasını paylaşabilirsin"
				if told=="full":words="Raf dolu: DÜNYALAR sayfasından birini sil"
			else:
				pad.draw_map(Rect2(LEFT+316,TOP+38,204,204),there)
				hud.label(Vector2(LEFT+2,TOP+60),"TOHUM",11,hud.DIM)
				hud.label(Vector2(LEFT+2,TOP+88),Genesis.show(there),24,hud.WHITE)
				for i in 3:hud.label(Vector2(LEFT+2,TOP+118+i*19),["Öncekinin üssü, eşyaları ve","haritadaki izleri yerinde durur.","Yeni kişi başka bir sabah uyanır."][i],13,hud.DIM)
				words="Aynı dünyada yeni bir hayat"
		"job":
			for i in Person.JOBS.size():
				var id=Person.JOBS.keys()[i]
				var j=Person.JOBS[id]
				var r=job_box(i)
				chosen(r,who.job==id)
				hud.label(r.position+Vector2(12,23),j[0],15,hud.WHITE)
				var does=[]
				for s in j[1]:does.append("%s %d"%[hud.game.life.skills.WHAT[s][0],j[1][s]])
				var line="%+d puan"%j[2] if does.is_empty() else (", ".join(does) if does.size()<3 else "Dört beceri 1")
				hud.label(r.position+Vector2(12,42),line,hud.fit(line,11,146.),hud.DIM)
			words=Person.JOBS[who.job][4]
		"trait":
			var all=traits()
			for i in all.size():
				var t=Person.TRAITS[all[i]]
				var r=trait_box(i)
				var on=who.traits.has(all[i])
				var dim=not on and not who.can_take(all[i])
				chosen(r,on,dim)
				var ink=hud.WHITE if on else Color(hud.WHITE,.4 if dim else .9)
				hud.label(r.position+Vector2(9,23),t[0],hud.fit(t[0],12,88.),ink)
				hud.label(r.position+Vector2(112,23),"%+d"%-t[1],12,Color("e8743a" if t[1]>0 else "7fd6a4",.45 if dim else 1.),true)
			words="Özelliğe dokun: iyiler puan ister, kötüler puan verir" if told=="" else "%s: %s"%[Person.TRAITS[told][0],Person.TRAITS[told][3]]
		"look":
			var all=rows()
			for r in all.size():
				hud.label(Vector2(LEFT,swatch(r,0).get_center().y+5),all[r][0],13,hud.DIM)
				for i in all[r][1].size():
					var b=swatch(r,i)
					var on=int(who.look[all[r][2]])==i
					var what=all[r][1][i]
					if what is String and not what.is_valid_html_color():
						chosen(b,on)
						hud.label(b.get_center()+Vector2(0,4),what,hud.fit(what,11,44.),hud.WHITE,true)
					else:hud.frame(b,Color(what),Color(hud.TEAL,1.) if on else Color(1.,1.,1.,.18),9,3 if on else 1)
			if Person.JOBS[who.job][3].has("top"):words="%s kendi iş giysisini giyer"%Person.JOBS[who.job][0]
		"rule":
			var l=who.level()
			for i in Person.LEVELS.size():
				var r=level_box(i)
				chosen(r,l==i)
				hud.label(r.get_center()+Vector2(0,5),Person.LEVELS[i][0],15,hud.WHITE,true)
			var k=0
			for id in Person.RULES:
				var q=Person.RULES[id]
				var n=q[1].size()
				hud.label(Vector2(LEFT,rule_box(k,0,n).get_center().y+5),q[0],12,hud.DIM)
				for i in n:
					var b=rule_box(k,i,n)
					chosen(b,who.rules[id]==i)
					hud.label(b.get_center()+Vector2(0,5),q[1][i][0],12,hud.WHITE,true)
				k+=1
			var t=teach_box()
			hud.label(Vector2(LEFT,t.get_center().y+5),"ÖĞRETİCİ",12,hud.DIM)
			hud.label(Vector2(LEFT+190,t.get_center().y+5),"BAŞLANGIÇ",12,hud.DIM)
			for i in 2:
				chosen(start_box(i),tale==(i==0))
				hud.label(start_box(i).get_center()+Vector2(0,5),["SON YAYIN","ORMANDA"][i],12,hud.WHITE,true)
			var knob=Rect2(t.end.x-54,t.get_center().y-10,40,20)
			hud.frame(knob,Color(hud.TEAL,.85) if teach else Color(1.,1.,1.,.12),Color(1.,1.,1.,.2),10)
			hud.pen.circle(knob.position+Vector2(30 if teach else 10,10),7.4,hud.INK if teach else hud.DIM,true,-1,true)
			words=Person.LEVELS[l][2] if l>=0 else "Kendi ayarın"
			if about=="teach":words="İlk adımları gösterir"
			elif about!="":words=Tale.say(about)
	hud.label(Vector2(LEFT,hud.size.y-34),words,hud.fit(words,13,WIDE),hud.WHITE)
	# Who it will be, over the button.
	var x=hud.size.x-162.
	hud.word(Vector2(x,44),Person.JOBS[who.job][0],20,hud.WHITE,true)
	var left=who.points()
	hud.word(Vector2(x,64),"%d puan kaldı"%left if left>0 else "Puan kalmadı",12,hud.GOLD if left>0 else hud.DIM,true)
	hud.frame(go_box(),Color(hud.GOLD,.96),Color(1.,1.,1.,.35),14)
	hud.label(go_box().get_center()+Vector2(0,6),"BAŞLA",18,hud.INK,true)
	hud.frame(dice_box(),hud.GLASS,hud.RIM,14)
	var c=dice_box().get_center()
	hud.frame(Rect2(c-Vector2(12,12),Vector2(24,24)),Color(hud.WHITE,.92),Color(1.,1.,1.,.3),5)
	for q in [Vector2(-6,-6),Vector2(6,6),Vector2(0,0),Vector2(6,-6),Vector2(-6,6)]:hud.pen.circle(c+q,2.4,hud.INK,true,-1,true)
