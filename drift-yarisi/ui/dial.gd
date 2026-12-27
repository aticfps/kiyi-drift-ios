extends RefCounted
# Piksel Kadran: sürüş ekranı. Her parça kendi köşesine göre çizilir; yeri, boyu ve gizliliği
# oyuncunundur (ui/layout.gd), ne kadarının görüneceğini ayrıntı düzeyi söyler: 0 sade, 1 standart,
# 2 ayrıntılı. Menüler ui/hud.gd'dedir.
const BONE:=Color("efe3c4")
const INK:=Color("1a1c26")
const FADE:=Color("8f8a7d")
const AMBER:=Color("e8a33a")
const RED:=Color("d4492f")
const MINT:=Color("6fa58d")
const EDGE:=Color("4b4a52")
const OFF:=Color("33353f")
const PLATE:=Color(.102,.11,.149,.88)
const LEVELS:=["Sade","Standart","Ayrıntılı"]
# Ad, köşe (0 sol/üst, .5 orta, 1 sağ/alt), köşeden uzaklık (sol üstüne, güvenli kenar dışında),
# boy, gizlenebilir mi.
const PARTS:={
	"left":["Sol",Vector2(0.,1.),Vector2(9.,-101.),Vector2(70.,68.),false],
	"right":["Sağ",Vector2(0.,1.),Vector2(102.,-101.),Vector2(70.,68.),false],
	"reverse":["Fren",Vector2(1.,1.),Vector2(-182.,-101.),Vector2(70.,68.),false],
	"gas":["Gaz",Vector2(1.,1.),Vector2(-92.,-118.),Vector2(76.,84.),false],
	"brake":["El freni",Vector2(1.,1.),Vector2(-182.,-169.),Vector2(70.,46.),false],
	"turbo":["Turbo",Vector2(1.,1.),Vector2(-89.,-175.),Vector2(70.,46.),true],
	"card":["Yarış kartı",Vector2(0.,0.),Vector2(0.,18.),Vector2(150.,62.),true],
	"list":["Sıralama",Vector2(0.,0.),Vector2(0.,84.),Vector2(150.,26.),true],
	"angle":["Drift göstergesi",Vector2(.5,0.),Vector2(-76.,18.),Vector2(152.,62.),true],
	"map":["Harita",Vector2(1.,0.),Vector2(-160.,18.),Vector2(106.,76.),true],
	"dial":["Kadran",Vector2(.5,1.),Vector2(-74.,-64.),Vector2(148.,54.),true],
	"road":["Zemin",Vector2(.5,1.),Vector2(-164.,-64.),Vector2(86.,54.),true],
	"pause":["Duraklat",Vector2(1.,0.),Vector2(-46.,18.),Vector2(34.,30.),false],
	"view":["Kamera",Vector2(1.,0.),Vector2(-46.,56.),Vector2(34.,30.),true]}
# Zemin göstergesi: race/skin.gd NAMES sırasıyla renkler; WATER'dan sonrası tehlikedir.
const Crust=preload("res://race/skin.gd")
const TINT:=[Color("4b4a52"),Color("5b86a8"),Color("efe9dc"),Color("a9b7c4"),Color("3f7fd6"),Color("bff0ff"),Color("a566d8"),Color("dcb263"),Color("8f5a30")]
const PADS:=["left","right","reverse","gas","brake","turbo"]
var hud
var game
var font:=preload("res://art/font/jersey10.woff2").duplicate() as FontFile
# Çizilen parçanın ölçeği.
var k:=1.
var origin:=Vector2.ZERO
var plates:=1.

func setup(to):
	hud=to
	font.fallbacks=[preload("res://art/font/jersey10_ext.woff2")]

# --- Yer --------------------------------------------------------------------------------------
# Çentik ve ev çizgisi: solda ve sağda ne kadar yer boş kalmalı.
var inset:=Vector2(-1.,0.)
func edges()->float:
	if inset.x>=0.:return inset.x
	var out=44.
	if OS.has_feature("mobile"):
		var all=Vector2(DisplayServer.screen_get_size())
		var safe=Rect2(DisplayServer.get_display_safe_area())
		if all.y>0. and safe.size.x>0.:
			# Telefon iki yana da çevrilebilir: büyük olan pay iki yana da bırakılır.
			out=clampf(maxf(safe.position.x,all.x-safe.end.x)*hud.size.y/all.y,4.,70.)
	inset=Vector2(out,0.)
	return out

func mine(id:String)->Array:
	var m=game.store.d.hud.move.get(id) if game.store.d.hud.move is Dictionary else null
	return m if m is Array and m.size()==4 else [0.,0.,1.,0.]

func level()->int:return clampi(int(game.store.d.hud.level),0,2)
func hidden(id:String)->bool:return PARTS[id][4] and int(mine(id)[3])==1
func shown(id:String)->bool:
	if hidden(id):return false
	# Kuru ve temiz yolda zemini söylemeye gerek yok.
	if id=="road" and not hud.arranging() and (game.skin.calm or game.mode in ["pause","end"]):return false
	return level()>0 or not id in ["map","list","road"]

func size_of(id:String)->Vector2:
	var s=PARTS[id][3]
	if id=="card":
		if game.play!="race":s=Vector2(150.,(82. if level()<2 else 104.) if game.play=="drift" else 46.)
		elif level()==2:s=Vector2(150.,82.)
	elif id=="list" and level()==2:s=Vector2(150.,6.+21.*maxi(2,game.racers.size()))
	elif id=="angle" and game.play!="drift":s=Vector2(152.,44.)
	return s

func scale_of(id:String)->float:return clampf(float(mine(id)[2]),.7,1.5)*clampf(float(game.store.d.hud.scale),.8,1.3)

func rect(id:String)->Rect2:
	var r=loose(id)
	r.position.x=clampf(r.position.x,4.,maxf(4.,hud.size.x-r.size.x-4.))
	r.position.y=clampf(r.position.y,4.,maxf(4.,hud.size.y-r.size.y-4.))
	return r

# Ekrana sığdırılmamış yeri.
func loose(id:String)->Rect2:
	var p=PARTS[id]
	var m=mine(id)
	var q=scale_of(id)
	var s=size_of(id)
	var side=edges()+12.
	var full=hud.size
	var at=Vector2(lerpf(side,full.x-side,p[1].x),full.y*p[1].y)+p[2]
	# Ayrıntılı kart uzayınca altındaki liste aşağı kayar.
	if id=="list":at.y=rect("card").end.y+4.-float(mine("card")[1])
	# Dar ekranda sağ düğmenin üstüne gelirse kadranın üstüne çıkar.
	if id=="road" and lerpf(side,full.x-side,.5)-164.<rect("right").end.x+2.:at=Vector2(full.x*.5-74.,full.y-(142. if level()==2 else 122.))
	# Ölçek köşesine doğru büyür.
	var base=PARTS[id][3]
	at+=Vector2(base.x*(1.-q)*p[1].x,base.y*(1.-q)*p[1].y)+Vector2(m[0],m[1])
	s*=q
	return Rect2(at,s)

func positions()->Dictionary:
	var out={}
	for id in PADS:
		if not hidden(id):out[id]=rect(id).get_center()
	return out
func extent(id:String)->Vector2:return rect(id).size*.5

func begin(id:String):
	var r=rect(id)
	k=scale_of(id)
	origin=r.position
	hud.pen.draw_set_transform(origin,0.,Vector2(k,k))
func done():
	k=1.
	origin=Vector2.ZERO
	hud.pen.draw_set_transform(Vector2.ZERO)

# --- Kalem --------------------------------------------------------------------------------------
func block(x:float,y:float,w:float,h:float,col:Color):hud.pen.draw_rect(Rect2(x,y,w,h),col)

# Köşeleri kırık levha.
func card(x:float,y:float,w:float,h:float,fill:=PLATE,edge:=EDGE):
	fill.a*=plates
	edge.a*=lerpf(.35,1.,plates)
	block(x+2.,y,w-4.,2.,edge)
	block(x+2.,y+h-2.,w-4.,2.,edge)
	block(x,y+2.,2.,h-4.,edge)
	block(x+w-2.,y+2.,2.,h-4.,edge)
	block(x+2.,y+2.,w-4.,h-4.,fill)

# n parçalı çubuk. tint: parça sırasının payına göre rengi.
func cells(x:float,y:float,n:int,v:float,w:float,h:float,tint:Callable):
	var full=roundi(n*clampf(v,0.,1.))
	for i in n:block(x+i*(w+2.),y,w,h,tint.call(float(i)/n) if i<full else Color(OFF,lerpf(.6,1.,plates)))
static func plain(col:Color)->Callable:return func(_i):return col

func wide(t:String,px:int)->float:return font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x

# y: satırın üstü. side: 0 soldan, 1 ortadan, 2 sağdan.
func text(x:float,y:float,t:String,px:int,col:Color,side:=0,rim:=false):
	x-=wide(t,px)*side*.5
	var p=Vector2(x,y+px*.5+(font.get_ascent(px)-font.get_descent(px))*.5)
	if rim or plates<.5:hud.pen.draw_string_outline(font,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,maxi(4,px/6),Color(INK,.85*col.a))
	hud.pen.draw_string(font,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

func fit(t:String,px:int,room:float)->String:
	if wide(t,px)<=room:return t
	while t.length()>1 and wide(t+".",px)>room:t=t.left(-1)
	return t.strip_edges()+"."

# --- Çizim ----------------------------------------------------------------------------------------
func draw():
	game=hud.game
	plates=clampf(float(game.store.d.hud.alpha),0.,1.)
	var me=game.me
	var race=game.play=="race"
	var drift=game.play=="drift"
	var net=game.net.racing
	if shown("dial"):draw_dial(me)
	if shown("road"):draw_road(me)
	if shown("map"):draw_map()
	if game.mode in ["drive","pause"] or hud.arranging():
		draw_pause()
		if shown("view"):draw_view()
	if net:
		hud.draw_tags(me)
		if not race:hud.draw_table(me)
	if race and shown("card"):draw_place(me)
	if race and shown("list"):draw_list(me)
	if not net and shown("card"):
		if drift:draw_score(me)
		elif not race:draw_free(me)
	var s=game.score
	if shown("angle") and (s.chain>0. if drift else s.chain*s.times>40.):draw_angle(me,drift)
	if not s.news.is_empty() and (not race or s.news[1]!=2):
		var a=minf(1.,s.news[2]*2.5)
		text(hud.size.x*.5,118.-(1.5-s.news[2])*10.,s.news[0],28,Color([AMBER,MINT,RED][s.news[1]],a),1,true)
	if game.mode=="grid":draw_count()
	elif game.go>0.:text(hud.size.x*.5,hud.size.y*.5-70.,"BAŞLA!",76,Color(AMBER,minf(1.,game.go*2.)),1,true)
	if game.astray:hud.btn(Rect2(hud.size.x*.5-76.,hud.size.y-136.,152.,42.),"back","YOLA DÖN",15,true)
	if game.wrong>1.:text(hud.size.x*.5,130.,"TERS YÖN",36,RED,1,true)
	for id in PADS:
		if shown(id):draw_pad(id,me)

func draw_pad(id:String,me):
	begin(id)
	var s=PARTS[id][3]
	var on=hud.held(id)
	var dry=id=="turbo" and me.tank<=.05
	if on and not dry:card(0.,0.,s.x,s.y,Color(AMBER,.95/maxf(plates,.5)),Color("fff0c8"))
	else:card(0.,0.,s.x,s.y,Color(PLATE,.55 if level()>0 else .3),Color(BONE,.45))
	var c=INK if on and not dry else BONE
	var mid=s*.5
	match id:
		"left","right":
			var d=-1. if id=="left" else 1.
			for i in 6:block(mid.x+d*(10.-i*4.)-2.,mid.y-2.-i*4.,4.,4.+i*8.,c)
		"gas":text(mid.x,mid.y-12.,"GAZ",26,c,1)
		"reverse":text(mid.x,mid.y-10.,"FREN",20,c,1)
		"brake":text(mid.x,mid.y-10.,"EL FRENİ",19,c,1)
		"turbo":
			text(mid.x,mid.y-17.,"TURBO",20,FADE if dry else c,1)
			cells(8.,mid.y+7.,9,me.tank,4.,6.,plain(INK if on and not dry else MINT))
	done()

func draw_pause():
	begin("pause")
	card(0.,0.,34.,30.)
	block(10.,8.,4.,14.,BONE)
	block(20.,8.,4.,14.,BONE)
	done()
	if game.mode!="grid":hud.hot.append([rect("pause").grow(5.),"pause"])

# Küçük bir film kamerası; dokununca bakış değişir.
func draw_view():
	begin("view")
	card(0.,0.,34.,30.)
	block(7.,11.,14.,10.,BONE)
	block(23.,13.,2.,6.,BONE)
	block(25.,11.,2.,10.,BONE)
	block(9.,7.,4.,4.,AMBER)
	block(15.,7.,4.,4.,AMBER)
	done()
	if game.mode!="grid":hud.hot.append([rect("view").grow(5.),"view"])

func draw_dial(me):
	var sim=me.sim
	var rev=clampf((sim.rpm-sim.IDLE)/(sim.REDLINE-sim.IDLE),0.,1.)
	var reverse=sim.forward_speed< -.5
	var gear="R" if reverse else ("D" if sim.GEAR_TOP.size()==1 else str(sim.gear+1))
	var speed=str(roundi(sim.v.length()*3.6))
	var heat=func(i):return RED if i>.8 else (AMBER if i>.6 else BONE)
	begin("dial")
	if level()==0:
		text(38.,14.,gear,28,AMBER,2,true)
		text(74.,8.,speed,40,BONE,1,true)
		text(100.,24.,"km/sa",16,FADE.lightened(.3),0,true)
		cells(34.,46.,10,rev,6.,4.,heat)
	else:
		card(0.,0.,148.,54.)
		cells(10.,8.,16,rev,6.,8.,heat)
		text(10.,19.,gear,32,BONE if reverse else AMBER)
		text(88.,19.,speed,32,BONE,2)
		text(94.,30.,"km/sa",16,FADE)
	if sim.damage>.12 or level()==2:
		card(0.,-20.,148.,18.)
		text(8.,-18.,"KAPORTA",15,RED if sim.damage>.7 else FADE)
		cells(62.,-15.,13,1.-sim.damage,4.,8.,plain(RED if sim.damage>.7 else MINT))
	done()

# Önündeki yol: on iki kare yetmiş metre; altında ilk tehlike ve uzaklığı, yoksa buranın zemini.
var road_row:=[]
var road_in:=0
func draw_road(me):
	road_in-=1
	if road_in<=0 or road_row.is_empty():
		road_in=4
		road_row=look_ahead(me)
	begin("road")
	card(0.,0.,86.,54.)
	var first=0
	for i in 12:
		block(7.+i*6.,8.,5.,10.,TINT[road_row[i+1]])
		if first==0 and road_row[i+1]>=Crust.WATER:first=i+1
	var here=road_row[0]
	if here>=Crust.WATER:text(7.,25.,Crust.NAMES[here],22,TINT[here].lightened(.25))
	elif first>0:
		text(7.,21.,Crust.NAMES[road_row[first]],20,TINT[road_row[first]].lightened(.25))
		text(7.,36.,"%d m"%(first*6),16,BONE)
	else:text(7.,25.,Crust.NAMES[road_row[1]],18,FADE.lightened(.2))
	done()

# İlki arabanın altı, sonrakiler altışar metre ileride, arabanın çizgisinden yolun ortasına doğru.
func look_ahead(me)->Array:
	var out=[]
	var t=game.circuit.track
	var road=game.L.road_at(me.sim.p)
	var o=clampf(road[7]/road[10],-1.,1.) if road[9]<90. else 0.
	var back=me.sim.v.dot(t.heading(me.along))< -2.
	for i in 13:
		var at=t.norm(me.along+(-6. if back else 6.)*i)
		var to=clampf(t.bend_at(at)*9.,-.4,.4)
		out.append(game.skin.touch(game.skin.read(at,lerpf(o,to,i/12.)),22.,me.sim.rain,me.sim.winter,me.sim.loose)[4])
	return out

# Pistin çizgisi iki piksellik karelerden; pist değişince bir kez dizilir.
var line:=PackedVector2Array()
var line_of:=-1
var fold:=[1.,Vector2.ZERO]
func trace():
	var shape=game.shape(game.store.d.track)
	if line_of==game.store.d.track:return
	line_of=game.store.d.track
	var box:Rect2=shape[1]
	var q=minf(86./box.size.x,56./box.size.y)
	fold=[q,Vector2(53.,38.)-box.get_center()*q]
	var seen={}
	line=PackedVector2Array()
	var pts:PackedVector2Array=shape[0]
	for i in pts.size()-1:
		var a=pts[i]*q+fold[1]
		var b=pts[i+1]*q+fold[1]
		var n=maxi(1,ceili(a.distance_to(b)))
		for j in n:
			var c=Vector2i((a.lerp(b,float(j)/n)*.5).round())
			if seen.has(c):continue
			seen[c]=true
			line.append(Vector2(c)*2.+Vector2(-1.,0.))
			line.append(Vector2(c)*2.+Vector2(1.,0.))

func draw_map():
	trace()
	begin("map")
	card(0.,0.,106.,76.)
	if not line.is_empty():hud.pen.draw_multiline(line,BONE,2.)
	for i in range(game.racers.size()-1,-1,-1):
		var o=game.racers[i]
		var me=o==game.me
		if not me and not game.rivals_on:continue
		var p=((o.sim.p*fold[0]+fold[1])*.5).round()*2.
		var s=10. if me else 8.
		block(p.x-s*.5,p.y-s*.5,s,s,INK)
		block(p.x-s*.5+1.,p.y-s*.5+1.,s-2.,s-2.,AMBER if me else o.paint.lightened(.2))
	done()

func clock(me)->String:return hud.time(me.clock) if me.clock>0. else "0:00.00"

func draw_place(me):
	begin("card")
	var bare=level()==0
	if not bare:card(0.,0.,150.,size_of("card").y)
	var n=str(me.place)
	text(12.,1.,n,60,AMBER if me.place==1 else BONE,0,bare)
	text(14.+wide(n,60),27.,"/%d"%game.racers.size(),26,BONE,0,bare)
	text(140.,9.,hud.leg(me),20,BONE,2,bare)
	text(140.,31.,clock(me),24,BONE,2,bare)
	if level()==2:
		var best=me.laps.min() if not me.laps.is_empty() else 0.
		text(12.,60.,"EN İYİ TUR",16,FADE)
		text(140.,59.,hud.time(best) if best>0. else "-",18,MINT,2)
	done()

# İki araba arasındaki süre, saniye.
func gap(o,me)->String:
	if o.done:return "BİTTİ"
	return ("%+.1f"%(-(o.travel-me.travel)/maxf(9.,me.sim.v.length()))).replace(".",",")

# Standart: önündeki rakip (birinciysen arkandaki). Ayrıntılı: herkes.
func draw_list(me):
	if game.order.size()<2:return
	begin("list")
	if level()==2:
		card(0.,0.,150.,6.+21.*game.order.size())
		for i in game.order.size():
			var o=game.order[i]
			var y=3.+21.*i
			if o==me:block(2.,y,146.,21.,Color(AMBER,.22))
			block(8.,y+5.,4.,12.,o.paint.lightened(.1))
			text(18.,y+2.,fit(o.name,18,84.),18,AMBER if o==me else BONE)
			if o!=me:text(142.,y+2.,gap(o,me),18,FADE,2)
	else:
		var i=game.order.find(me)
		var o=game.order[i-1] if i>0 else game.order[1]
		card(0.,0.,150.,26.)
		block(8.,8.,4.,12.,o.paint.lightened(.1))
		text(18.,4.,fit(o.name,18,80.),18,BONE)
		text(142.,4.,"BİTTİ" if o.done else gap(o,me)+" sn",18,FADE,2)
	done()

func draw_score(me):
	var s=game.score
	var goals=game.track_data().stars
	var next=0
	while next<2 and s.total>=goals[next]:next+=1
	var from=0 if next==0 else int(goals[next-1])
	begin("card")
	var bare=level()==0
	if not bare:card(0.,0.,150.,size_of("card").y)
	text(10.,6.,"PUAN",18,FADE.lightened(.3 if bare else 0.),0,bare)
	text(140.,6.,hud.leg(me),18,BONE,2,bare)
	text(10.,21.,hud.num(s.total),38,BONE,0,bare)
	text(140.,31.,clock(me),18,FADE.lightened(.3 if bare else 0.),2,bare)
	if not bare:
		cells(10.,64.,16,float(s.total-from)/maxf(1.,goals[next]-from),6.,8.,plain(AMBER))
		if level()==2:
			text(10.,78.,hud.num(goals[next]),18,FADE)
			for i in 3:star(100.+i*16.,83.,s.total>=goals[i])
	done()

# Artı biçimli piksel yıldız.
func star(x:float,y:float,on:bool):
	var c=AMBER if on else OFF.lightened(.15)
	block(x+4.,y,4.,12.,c)
	block(x,y+4.,12.,4.,c)
	block(x+2.,y+2.,8.,8.,c)

func draw_free(me):
	begin("card")
	var bare=level()==0
	if not bare:card(0.,0.,150.,46.)
	text(10.,5.,"SERBEST" if game.trying=="" else "DENEME",18,FADE.lightened(.3 if bare else 0.),0,bare)
	text(140.,5.,clock(me),18,BONE,2,bare)
	text(10.,20.,"%d m"%int(me.drifted),24,AMBER,0,bare)
	text(140.,24.,"drift",16,FADE.lightened(.3 if bare else 0.),2,bare)
	done()

# Drift açısı ve zincir. Hedef aralık kehribardır; sadede arabanın çevresinde bir yay.
const SPAN:=60.
const GOOD:=[27.,48.]
func draw_angle(me,full:bool):
	var s=game.score
	var angle=absf(rad_to_deg(me.sim.angle)) if s.on else 0.
	var live=1. if s.on else clampf(1.-s.since/s.LINK,0.,1.)
	var good=angle>=GOOD[0] and angle<=GOOD[1]
	var points=hud.num(int(s.chain/10.)*10)
	if level()==0:
		draw_arc(me,s,angle,live,points)
		return
	begin("angle")
	card(0.,0.,152.,62. if full else 44.)
	text(12.,5.,"%d°"%int(angle) if s.on else "-",34,AMBER if good else BONE)
	text(142.,5.,points,34,BONE if s.on else AMBER,2)
	if full:
		text(142.,37.,("x%.1f"%s.times).replace(".",","),20,MINT,2)
		# Drift bitince aynı çubuk zincirin kalan süresini gösterir.
		if s.on:cells(12.,41.,11,angle/SPAN,6.,8.,func(i):return AMBER if i*SPAN>=GOOD[0]-4. and i*SPAN<=GOOD[1] else BONE)
		else:cells(12.,41.,11,live,6.,8.,plain(MINT))
	else:cells(12.,36.,17,angle/SPAN if s.on else live,6.,4.,plain(AMBER if s.on else MINT))
	done()

func draw_arc(me,s,angle:float,live:float,points:String):
	var mid=game.camera.unproject_position(Vector3(me.sim.p.x,me.sim.springs.y+.6,me.sim.p.y))
	var r=74.*hud.size.y/414.
	if s.on:
		for i in range(-12,13):
			var d=absf(i*5.)
			var way=Vector2.UP.rotated(deg_to_rad(i*5.)*1.15)
			var p=((mid+way*r)*.5).round()*2.
			var hot=d>=GOOD[0]-2. and d<=GOOD[1]+2.
			hud.pen.draw_rect(Rect2(p-Vector2(2.,2.),Vector2(4.,4.)),Color(AMBER if hot else BONE,.9 if hot else .5))
		var side=signf(me.sim.angle)
		var tip=((mid+Vector2.UP.rotated(side*deg_to_rad(minf(angle,SPAN))*1.15)*r)*.5).round()*2.
		hud.pen.draw_rect(Rect2(tip-Vector2(6.,6.),Vector2(12.,12.)),INK)
		hud.pen.draw_rect(Rect2(tip-Vector2(4.,4.),Vector2(8.,8.)),BONE)
		text(tip.x+side*14.,tip.y-20.,"%d°"%int(angle),24,BONE,0 if side>0. else 2,true)
	text(hud.size.x*.5,20.,points,40,Color(BONE if s.on else AMBER,.5+.5*live),1,true)
	text(hud.size.x*.5,56.,("x%.1f"%s.times).replace(".",","),24,Color(MINT,.5+.5*live),1,true)

func draw_count():
	var x=hud.size.x*.5
	var net=game.net
	if net.racing and net.go_at<0.:
		var late=net.runners.size()-net.loaded.size()
		card(x-140.,34.,280.,46.)
		text(x,46.,"%d oyuncu yükleniyor"%late if net.role=="host" and late>0 else "Ötekiler bekleniyor",22,BONE,1)
		text(x,86.,game.track_data().name,24,BONE,1,true)
		return
	# Işıklar birer birer yanar.
	card(x-88.,28.,176.,56.)
	for i in 3:
		var on=game.count>=float(i)
		var c=x+(i-1)*52.
		for q in [[-12.,-16.,24.,32.],[-16.,-12.,32.,24.]]:block(c+q[0],56.+q[1],q[2],q[3],RED if on else Color("2c1719"))
		if on:block(c-10.,46.,6.,6.,Color("ffc9b0"))
	text(x,90.,game.track_data().name,26,BONE,1,true)
	var tip={"drift":"Yan git, puan topla. El freni arkayı koparır.","race":"Yan gitmek turboyu doldurur."}.get(game.play,"")
	if tip!="":text(x,118.,tip,20,BONE,1,true)
	text(x,140. if tip!="" else 118.,hud.outlook(),20,AMBER,1,true)
