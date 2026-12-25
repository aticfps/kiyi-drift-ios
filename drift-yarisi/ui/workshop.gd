extends RefCounted
# Garajın ekranı, Piksel Kadran biçiminde: araba, PARÇA, AYAR, BOYA, PLAKA, PROFİL ve FARK.
# Emirler "g_" ile başlar ve race/garage.gd'ye gider.
const Shop=preload("res://race/shop.gd")
const Kit=preload("res://cars/kit.gd")
const D=preload("res://ui/dial.gd")
const FILL:=Color(.082,.09,.122,.93)
const HOLE:=Color("363845")
const FOOT:=[["parts","PARÇA"],["tune","AYAR"],["paint","BOYA"],["plate","PLAKA"],["profile","PROFİL"]]
const BRUSH:=[["body","GÖVDE"],["second","İKİNCİ"],["rim","JANT"],["livery","ÇIKARTMA"],["number","NUMARA"]]
const KEYS:=["1234567890","QWERTYUIOP","ASDFGHJKL","ZXCVBNM"]
const LSD:=["Çok açık","Açık","Az açık","Fabrika","Sıkı","Çok sıkı","Kilitli"]
const HAND:=["En kısa","Kısa","Az kısa","Fabrika","Sert","Daha sert","En sert"]
# Arabanın üstünde görünmeyen parçaların simgesi, 12x12.
const ICONS:={
"motor":["............","..########..","....##......",".##########.",".#........##","##.##..##.##","##.##..##.##",".#........##",".##########.","...######...","....####....","............"],
"turbo":["............","...#####.###","..#######.##",".##....#####",".#..##..###.","##.####.##..","##.####.##..",".#..##..##..",".##....##...","..######....","...####.....","............"],
"tank":["....####....","....####....","...######...","..########..","..#......#..","..#.####.#..","..#.####.#..","..#......#..","..########..","..########..","...######...","............"],
"light":["............",".....##.....",".....##.....","..########..",".#...##...#.",".#...##...#.","###..##..###","###..##..###",".#...##...#.",".....##.....","...######...","............"],
"tyre":["...######...","..#.#..#.#..",".#.######.#.","#.##....##.#","###..##..###","#.#.####.#.#","#.#.####.#.#","###..##..###","#.##....##.#",".#.######.#.","..#.#..#.#..","...######..."],
"grip":["............",".##.##.##.#.",".##.##.##.#.","##.##.##.##.","##.##.##.##.",".##.##.##.#.",".##.##.##.#.","##.##.##.##.","##.##.##.##.",".##.##.##.#.",".##.##.##.#.","............"],
"brake":["...#####....","..#######...",".###...###..","###..#..#.##","##..###..###","##.#####.###","##.#####.###","##..###..###","###..#..#.##",".###...###..","..#######...","...#####...."]}
var hud
var game
var g
var q
var W:=896.
var H:=414.
var L:=56.
var R:=840.

func setup(to):hud=to

func draw():
	game=hud.game
	g=game.garage
	q=hud.dial
	q.game=game
	# Garajın levhaları sürüş ekranının saydamlığından etkilenmez.
	q.plates=1.
	W=hud.size.x
	H=hud.size.y
	L=q.edges()+12.
	R=W-L
	match g.page:
		"main":main()
		"parts":parts()
		"tune":tune()
		"paint":paint()
		"plate":plate()
		"profile":profile()
		"diff":diff()

# --- Yapı taşları -------------------------------------------------------------------------
func card(x:float,y:float,w:float,h:float,on:=false,hi:=false):
	q.card(x,y,w,h,q.AMBER if on else FILL,Color("fff0c8") if on else (q.AMBER if hi else q.EDGE))
func btn(x:float,y:float,w:float,h:float,id:String,t:String,px:=20,on:=false,live:=true):
	var down=hud.pressed==id
	q.card(x,y,w,h,(q.AMBER if on else (Color("4a4030") if down else FILL)),Color("fff0c8") if on else q.EDGE)
	while px>12 and q.wide(t,px)>w-8.:px-=1
	q.text(x+w*.5,y+h*.5-px*.5,t,px,q.INK if on else (q.BONE if live else Color(q.FADE,.55)),1)
	if live:hud.touchable(Rect2(x,y,w,h),id)
func title(t:String):
	q.text(L,17.,t,30,q.BONE,0,true)
	purse()
func purse():
	var t=hud.cash(game.store.d.money)
	var w=q.wide(t,20)+20.
	card(R-w,18.,w,26.)
	q.text(R-w*.5,21.,t,20,q.AMBER,1)
func foot(on:String):
	var y=H-44.
	btn(L,y,74.,32.,"g_back","GERİ")
	# Dar ekranda beş düğme aradaki yere sığar.
	var step=minf(88.,(R-L-134.-86.-8.)/FOOT.size())
	for i in FOOT.size():btn(L+86.+i*step,y,step-6.,32.,"g_page_"+FOOT[i][0],FOOT[i][1],20,FOOT[i][0]==on)
	if on=="":btn(R-134.,y,134.,32.,"g_use","SÜR",20,true)
	elif on!="parts" and not game.net.on():btn(R-134.,y,134.,32.,"g_try","PİSTTE DENE",20,true)

# Çubuk: açık renk ortak kısım, yeşil kazanılan, kırmızı kaybedilen.
func bar(x:float,y:float,n:int,v:float,was:float):
	for i in n:
		var f=(i+.5)/n
		q.block(x+i*7.,y,5.,7.,q.BONE if f<minf(v,was) else (q.MINT if f<v else (q.RED if f<was else HOLE)))
func rows(x:float,y:float,w:float,now:Array,was:Array,step:=20.):
	for i in now.size():
		q.text(x,y+i*step,now[i][0],17,q.FADE)
		bar(x+w-91.,y+5.+i*step,13,now[i][1],was[i][1])
func badge(x:float,y:float,t:String,v:int,was:int):
	var s=Shop.GRADES[Shop.grade(v)]
	q.text(x,y,t,15,q.FADE)
	card(x,y+15.,24.,24.)
	q.text(x+12.,y+17.,s[0],20,s[1],1)
	q.text(x+28.,y+17.,str(v),20,q.BONE)
	if v!=was:q.text(x,y+41.,"%+d"%(v-was),16,q.MINT if v>was else q.RED)
# "DRİFT  A 731 › A 748  +17"
func score(x:float,y:float,w:float,t:String,v:int,was:int):
	q.text(x,y+2.,t,15,q.FADE)
	var a=Shop.GRADES[Shop.grade(was)]
	var b=Shop.GRADES[Shop.grade(v)]
	if v==was:
		q.text(x+48.,y,b[0],20,b[1])
		q.text(x+62.,y,str(v),20,q.BONE)
		return
	q.text(x+48.,y,a[0]+" "+str(was),18,q.FADE)
	q.text(x+90.,y,"›",18,q.FADE)
	q.text(x+100.,y,b[0],20,b[1])
	q.text(x+113.,y,str(v),20,q.BONE)
	q.text(x+w,y+1.,"%+d"%(v-was),18,q.MINT if v>was else q.RED,2)
func scores(x:float,y:float,w:float,step:=20.):
	var n=g.numbers()
	for i in 3:score(x,y+i*step,w,Shop.SCORES[i][1],n.now[Shop.SCORES[i][0]],n.was[Shop.SCORES[i][0]])
func note(x:float,y:float,w:float,t:String,px:=15,col:=Color("8f8a7d")):
	# Sığmayan yazı alt satıra geçer.
	var line=""
	for word in t.split(" "):
		if line!="" and q.wide(line+" "+word,px)>w:
			q.text(x,y,line,px,col)
			y+=px+1.
			line=word
		else:line=word if line=="" else line+" "+word
	q.text(x,y,line,px,col)
func shot(r:Rect2,id:String,view:String,col:Color):
	var tex=g.picture(id,view,col)
	if tex!=null:hud.pen.draw_texture_rect(tex,r,false)
	else:
		for i in 3:q.block(r.get_center().x-14.+i*12.,r.get_center().y-2.,5.,5.,HOLE if int(hud.clock*4.)%3!=i else q.FADE)
func swatch(x:float,y:float,s:float,col:Color,on:bool,id:String):
	q.block(x,y,s,s,q.AMBER if on else HOLE)
	var in_=3. if on else 2.
	q.block(x+in_,y+in_,s-in_*2.,s-in_*2.,col)
	hud.touchable(Rect2(x,y,s,s),id)

# --- Araba --------------------------------------------------------------------------------
func main():
	var c=Shop.car(g.car)
	var own=g.mine()
	var n=g.numbers()
	var m=Shop.Makes.kind(g.code())
	card(L,18.,196.,204.)
	q.text(L+12.,25.,hud.big(c.brand),15,q.AMBER)
	if own:q.text(L+184.,25.,"SENİN" if g.car in game.store.d.cars else "DENEME",15,q.MINT,2)
	else:q.text(L+184.,24.,hud.cash(c.price),17,q.AMBER if c.price<=game.store.d.money else q.RED,2)
	var px=30
	while px>18 and q.wide(c.name,px)>172.:px-=2
	q.text(L+12.,39.,c.name,px,q.BONE)
	q.text(L+12.,68.,q.fit(c.note,14,172.),14,q.FADE)
	q.block(L+12.,87.,172.,2.,HOLE)
	rows(L+12.,92.,172.,n.traits,n.traits_stock,19.)
	q.text(L+12.,188.,q.fit(m.get("motor","1.8 dört silindir"),14,172.),14,q.BONE)
	q.text(L+12.,203.,"%s · %d kg"%[{"fr":"Arkadan itiş","rr":"Motor arkada","mr":"Motor ortada","ff":"Önden çekiş","awd":"Dört çeker"}[m.get("drive","fr")],m.kg],14,q.FADE)
	btn(L,230.,38.,36.,"last","‹",28)
	btn(L+44.,230.,38.,36.,"next","›",28)
	btn(L+88.,230.,108.,36.,"all_cars","ARABALAR",20)
	var list=hud.row()
	q.text(L+2.,271.,"%d / %d  ·  %s"%[hud.spot(list)+1,list.size(),"Tüm arabalar" if hud.sifted.cars=="" else hud.sift_name(hud.sifted.cars)],15,q.FADE,0,true)
	purse()
	card(R-196.,54.,196.,78.)
	for i in 3:badge(R-184.+i*61.,59.,Shop.SCORES[i][1],n.now[Shop.SCORES[i][0]],n.stock[Shop.SCORES[i][0]])
	var y=140.
	btn(R-196.,y,95.,32.,"g_light","FARLAR",18,g.lights)
	btn(R-95.,y,95.,32.,"g_rev","GAZ VER",18,g.revving>=0.)
	btn(R-196.,y+38.,95.,32.,"g_fav","★ FAVORİ" if g.car in game.store.d.fav else "☆ FAVORİ",18,g.car in game.store.d.fav)
	if own:btn(R-95.,y+38.,95.,32.,"g_page_diff","FARK",18)
	if hud.opened<5.:q.text(W*.5,H-68.,"Parmağınla döndür, iki parmakla yaklaş",16,Color(q.BONE,minf(1.,5.-hud.opened)),1,true)
	if own:
		foot("")
		return
	btn(L,H-44.,74.,32.,"g_back","GERİ")
	if not game.net.on():btn(R-300.,H-44.,134.,32.,"g_try","PİSTTE DENE",20)
	var short=c.price-game.store.d.money
	btn(R-160.,H-44.,160.,32.,"buy","SATIN AL" if short<=0 else hud.cash(short)+" eksik",20,short<=0,short<=0)

# --- Parça --------------------------------------------------------------------------------
func parts():
	title("PARÇA")
	var tabs=g.tabs()
	for i in tabs.size():btn(L+94.+i*84.,18.,78.,28.,"g_tab_"+tabs[i][0],tabs[i][1],18,g.tab==tabs[i][0])
	var o=Kit.SLOTS[g.slot].opts[g.fitted(g.slot)]
	card(R-196.,54.,196.,184.)
	q.text(R-184.,60.,q.fit(hud.big(Kit.SLOTS[g.slot].name)+": "+hud.big(o[0]),18,172.),18,q.AMBER)
	var n=g.numbers()
	rows(R-184.,82.,172.,n.traits,n.traits_was,18.)
	q.block(R-184.,174.,172.,2.,HOLE)
	scores(R-184.,179.,172.,18.)
	# Yuvalar.
	var slots=g.slots(g.tab)
	var y=H-168.
	hud.pane("g_slots",Rect2(L,y,R-L-204.,28.),slots.size()*82.-4.,true,func(p):
		for i in slots.size():
			var x=p.position.x+i*82.-p.at
			btn(x,y+1.,78.,26.,"g_slot_"+slots[i],Kit.SLOTS[slots[i]].name,16,g.slot==slots[i]))
	# Seçenekler.
	var list=g.choices(g.slot)
	var top=H-136.
	hud.pane("g_opts",Rect2(L,top,R-L-204.,86.),list.size()*116.-4.,true,func(p):
		for i in list.size():
			var x=p.position.x+i*116.-p.at
			if x>p.position.x+p.size.x or x<p.position.x-116.:continue
			option(x,top,g.slot,list[i]))
	# Satın alma.
	var x=R-196.
	card(x,top,196.,86.)
	var sum=g.price()
	if sum>0:
		var can=game.store.d.money>=sum
		btn(x+8.,top+8.,180.,34.,"g_buy","SATIN AL  "+hud.cash(sum) if can else hud.cash(sum-game.store.d.money)+" eksik",20,can,can)
	elif not g.trial.is_empty():btn(x+8.,top+8.,180.,34.,"g_buy","TAK",20,true)
	else:note(x+12.,top+8.,172.,"Alınan parça senin kalır, istediğin an söküp takarsın.")
	btn(x+8.,top+46.,87.,32.,"g_undo","ESKİSİ",18,false,g.changed())
	if not game.net.on():btn(x+101.,top+46.,87.,32.,"g_try","DENE",18)
	foot("parts")

func option(x:float,y:float,slot:String,v:int):
	var o=Kit.SLOTS[slot].opts[v]
	var on=g.fitted(slot)==v
	var tried=on and g.trial.has(slot)
	card(x,y,112.,86.,false,on)
	if ICONS.has(slot):icon(slot,x+56.,y+30.,v,on)
	else:shot(Rect2(x+4.,y+3.,104.,56.),g.picture_code(slot,v),slot,Shop.colour(g.car,g.colour))
	q.text(x+7.,y+59.,q.fit(o[0],16,98.),16,q.AMBER if on else q.BONE)
	var t="DENENİYOR" if tried else ("TAKILI" if on else ("SENİN" if game.store.owns(g.car,slot,v) else hud.cash(Shop.cost(slot,v,g.car))))
	q.text(x+105.,y+71.,t,13,q.MINT if on or t=="SENİN" else q.FADE,2)
	hud.touchable(Rect2(x,y,112.,86.),"g_opt_%d"%v)

func icon(what:String,x:float,y:float,v:int,on:bool):
	var rows_=ICONS[what]
	for j in 12:for i in 12:
		if rows_[j][i]=="#":q.block(x-24.+i*4.,y-24.+j*4.,4.,4.,q.AMBER if on else Color("a9a08c"))
	if Kit.SLOTS[what].has("step") or what in ["light","brake"]:
		for k in Kit.SLOTS[what].opts.size()-1:q.block(x+32.,y+14.-k*9.,10.,6.,q.MINT if k<v else HOLE)

# --- Ayar ---------------------------------------------------------------------------------
func tune():
	title("AYAR")
	var x=R-272.
	card(x,54.,272.,H-54.-52.)
	var h=(H-54.-52.-54.)/6.
	var m=Shop.Makes.kind(g.code())
	for i in Kit.TUNE.size():
		var t=Kit.TUNE[i]
		var y=60.+i*h
		var v=int(g.build.get(t.id,0))
		var low=g.least(t)
		var on=g.knob==t.id
		q.text(x+12.,y,t.name,18,q.AMBER if on else q.BONE)
		q.text(x+260.,y,reading(t.id,v,m),18,q.AMBER,2)
		var n=t.most-low
		var w=248.
		for k in n+1:
			var cx=x+12.+k*(w-10.)/maxf(n,1.)
			var at=low+k
			q.block(cx+3.,y+23.,4.,8.,q.BONE if minf(v,0.)<=at and at<=maxf(v,0.) else HOLE)
		var kx=x+12.+(v-low)*(w-10.)/maxf(n,1.)
		q.block(kx,y+19.,10.,16.,q.AMBER)
		# Fabrika ayarının yeri.
		var zx=x+12.-low*(w-10.)/maxf(n,1.)
		q.block(zx+4.,y+34.,2.,4.,q.FADE)
		hud.track("g_dial_"+t.id,Rect2(x+12.,y,w,h-2.))
	btn(x+12.,H-92.,248.,32.,"g_zero","HEPSİNİ SIFIRLA",18,false,Kit.TUNE.any(func(t):return g.build.has(t.id)))
	card(L,54.,196.,156.)
	scores(L+12.,60.,172.)
	q.block(L+12.,124.,172.,2.,HOLE)
	var s=Kit.sum(g.build)
	var was=Kit.sum(g.before)
	var list=[["Ön tutuş",s.gf*100.,was.gf*100.],["Arka tutuş",s.gr*100.,was.gr*100.],["Toparlama",(s.save-1.)*100.,(was.save-1.)*100.],["Fren",(s.stop-1.)*100.,(was.stop-1.)*100.]]
	for i in list.size():
		q.text(L+12.,130.+i*18.,list[i][0],16,q.FADE)
		var v=snappedf(list[i][1],.1)
		q.text(L+184.,130.+i*18.,("%+.1f%%"%v).replace(".",",") if v!=0. else "fabrika",16,q.MINT if v>.05 else (q.RED if v< -.05 else q.FADE),2)
	var t=Kit.tuning(g.knob)
	if t.low!="":q.text(L,218.,"‹ "+t.low,16,q.BONE,0,true)
	if t.high!="":q.text(L,236.,"› "+t.high,16,q.BONE,0,true)
	foot("tune")

func reading(id:String,v:int,m:Dictionary)->String:
	match id:
		"height":return "Fabrika" if v==0 else "%+d cm"%(v*2)
		"camber":return "%d°"%-v if v>0 else "0°"
		"lock":return "%d°"%roundi(rad_to_deg(m.get("angle",.84)))
		"lsd":return LSD[v+3]
		"hand":return HAND[v+3]
	return "Ön %%%d"%(60+2*v)

# --- Boya ---------------------------------------------------------------------------------
func paint():
	title("BOYA")
	for i in BRUSH.size():btn(L+94.+i*84.,18.,78.,28.,"g_brush_"+BRUSH[i][0],BRUSH[i][1],18,g.brush==BRUSH[i][0])
	var y=H-168.
	match g.brush:
		"body":
			card(L,y,440.,118.)
			q.text(L+12.,y+6.,"RENK",17,q.AMBER)
			var first=-1 if Shop.car(g.car).own!="" else 0
			if first<0:q.text(L+428.,y+6.,"ilki fabrika rengi",14,q.FADE,2)
			var s=416./(Shop.PAINTS.size()-first)
			for i in range(first,Shop.PAINTS.size()):swatch(L+12.+(i-first)*s,y+26.,s-4.,Shop.colour(g.car,i),not g.colour is String and int(g.colour)==i,"g_colour_%d"%i)
			var now=Shop.colour(g.car,g.colour)
			strip("hue","Ton",L+12.,y+56.,now.h,func(f):return Color.from_hsv(f,.62,.86))
			strip("shade","Işık",L+12.,y+85.,g.shade_of(now),func(f):return g.shaded(now.h,f))
			card(L+448.,y,R-L-448.,118.)
			q.text(L+460.,y+6.,"YÜZEY",17,q.AMBER)
			var w=(R-L-448.-24.-12.)/3.
			for i in Kit.FINISH.size():btn(L+460.+(i%3)*(w+6.),y+28.+int(i/3.)*42.,w,36.,"g_set_finish_%d"%i,Kit.FINISH[i],18,int(g.build.get("finish",0))==i)
		"second":
			card(L,y+30.,R-L,88.)
			q.text(L+12.,y+36.,"ÇİZGİ VE ÇIKARTMA RENGİ",17,q.AMBER)
			btn(L+12.,y+62.,74.,34.,"g_set_second_0","Fabrika",18,int(g.build.get("second",0))==0)
			var s=minf(42.,(R-L-104.)/Shop.PAINTS.size())
			for i in Shop.PAINTS.size():swatch(L+94.+i*s,y+62.,s-6.,Shop.PAINTS[i],int(g.build.get("second",0))==i+1,"g_set_second_%d"%(i+1))
		"rim":
			card(L,y+30.,R-L,88.)
			q.text(L+12.,y+36.,"JANT RENGİ",17,q.AMBER)
			btn(L+12.,y+62.,74.,34.,"g_set_rimcol_0","Fabrika",18,int(g.build.get("rimcol",0))==0)
			for i in range(1,Kit.INKS.size()):swatch(L+94.+(i-1)*48.,y+62.,40.,g.Smith.INKS.get(Kit.INKS[i],Color.WHITE),int(g.build.get("rimcol",0))==i,"g_set_rimcol_%d"%i)
			q.text(R-12.,y+38.,"Jantın biçimi PARÇA sayfasında",15,q.FADE,2)
		"livery":
			var list=g.liveries()
			hud.pane("g_livery",Rect2(L,H-140.,R-L,86.),list.size()*116.-4.,true,func(p):
				for k in list.size():
					var v=list[k]
					var x=p.position.x+k*116.-p.at
					var on=int(g.build.get("livery",0))==v
					card(x,H-140.,112.,86.,false,on)
					shot(Rect2(x+4.,H-137.,104.,56.),g.picture_code("livery",v),"livery",Shop.colour(g.car,g.colour))
					q.text(x+56.,H-77.,Kit.LIVERY[v],16,q.AMBER if on else q.BONE,1)
					hud.touchable(Rect2(x,H-140.,112.,86.),"g_set_livery_%d"%v))
			q.text(L,H-162.,"Rengi İKİNCİ sayfasından",16,q.BONE,0,true)
		"number":
			card(L,y+20.,R-L,98.)
			q.text(L+12.,y+26.,"KAPI NUMARASI",17,q.AMBER)
			q.block(L+12.,y+50.,96.,54.,Color("0d0e13"))
			q.block(L+15.,y+53.,90.,48.,Color("ece7da"))
			q.text(L+60.,y+55.,g.build.get("number","–"),42,q.INK,1)
			for i in 10:btn(L+124.+i*44.,y+58.,40.,38.,"g_num_%d"%i,str(i),24)
			btn(L+568.,y+58.,56.,38.,"g_num_del","SİL",20)
			btn(L+630.,y+58.,minf(120.,R-L-642.),38.,"g_num_off","NUMARASIZ",18,not g.build.has("number"))
	foot("paint")

# Parmakla sürüklenen renk şeridi.
func strip(id:String,t:String,x:float,y:float,at:float,of:Callable):
	q.text(x,y,t,16,q.FADE)
	var w=380.
	for i in 48:q.block(x+36.+i*w/48.,y+4.,w/48.+.5,11.,of.call((i+.5)/48.))
	q.block(x+36.+at*w-4.,y,8.,19.,q.INK)
	q.block(x+36.+at*w-2.,y+2.,4.,15.,q.BONE)
	hud.track("g_dial_"+id,Rect2(x+36.,y-4.,w,27.))

# --- Plaka --------------------------------------------------------------------------------
func plate():
	title("PLAKA")
	var w=300.
	card(L,54.,w,H-54.-52.)
	var kind=int(g.build.get("plate",0))
	for i in Kit.PLATES.size():btn(L+10.+(i%4)*71.,62.+int(i/4.)*30.,67.,26.,"g_set_plate_%d"%i,Kit.PLATES[i],16,kind==i)
	# Yazının kendisi.
	q.block(L+10.,126.,w-20.,38.,q.AMBER if g.hint=="" else q.RED)
	q.block(L+12.,128.,w-24.,34.,Color("ece7da"))
	var t=g.typed
	if t=="" and not int(hud.clock*2.)%2:t="_"
	q.text(L+w*.5,128.,t,32,q.INK,1)
	var say=g.hint if g.hint!="" else ("Boşsa fabrika plakası takılır" if g.typed=="" else ("Seçili düzenle görünür" if kind!=6 else "Plaka sökük"))
	q.text(L+10.,168.,q.fit(say,15,w-20.),15,q.RED if g.hint!="" else q.FADE)
	for r in KEYS.size():
		var row=KEYS[r]
		var x=L+10.+[0.,0.,14.,28.][r]
		for i in row.length():key(x+i*28.,188.+r*34.,25.,row[i],row[i])
	key(L+10.+28.+7*28.,188.+3*34.,53.,"del","SİL")
	key(L+10.,188.+4*34.,86.,"space","BOŞLUK")
	q.text(L+106.,328.,"ÇERÇEVE",15,q.FADE)
	for i in 4:swatch(L+160.+i*32.,324.,26.,[Color("16171d"),Color("c9c4bb"),Color("b8322a"),Color("c9973f")][i],int(g.build.get("frame",0))==i,"g_set_frame_%d"%i)
	foot("plate")
func key(x:float,y:float,w:float,id:String,t:String):
	btn(x,y,w,30.,"g_key_"+id,t,20 if t.length()<2 else 16)

# --- Profiller ----------------------------------------------------------------------------
const ABOUT:=["Yan gitmek için","En kısa tur için","Islak yolda","Karda ve buzda","Arenada ayakta kalmak için"]
func profile():
	title("PROFİL")
	var d=game.store.rows(g.car)
	var w=(R-L-32.)/5.
	for i in 5:
		var x=L+i*(w+8.)
		var on=int(d.on)==i
		var blank=d.rows[i].is_empty()
		card(x,54.,w,H-54.-52.,false,on)
		q.text(x+w*.5,60.,game.store.PROFILES[i],20,q.AMBER if on else q.BONE,1)
		if blank:
			note(x+10.,120.,w-20.,"Boş. İlk seçişte şimdiki kurulumun kopyasıyla başlar.",15)
			btn(x+8.,H-90.,w-16.,30.,"g_profile_%d"%i,"BAŞLAT",18)
			continue
		var id=g.car if d.rows[i].b=="" else g.car+"#"+d.rows[i].b
		shot(Rect2(x+3.,84.,w-6.,(w-6.)*.54),g.look_code(id),"main",Shop.colour(g.car,d.rows[i].p))
		var y=88.+(w-6.)*.54
		q.text(x+w*.5,y,q.fit(ABOUT[i],15,w-12.),15,q.FADE,1)
		var p=hud.marks(id)
		for k in 3:
			var v=p[Shop.SCORES[k][0]]
			var s=Shop.GRADES[Shop.grade(v)]
			q.text(x+12.,y+20.+k*18.,Shop.SCORES[k][1],15,q.FADE)
			q.text(x+w-46.,y+18.+k*18.,s[0],18,s[1],2)
			q.text(x+w-12.,y+18.+k*18.,str(v),18,q.BONE,2)
		var tyre=Kit.SLOTS.tyre.opts[int(Kit.read(id).get("tyre",0))][0]
		q.text(x+12.,y+76.,q.fit("Lastik: "+tyre,15,w-24.),15,q.BONE)
		if on:q.text(x+w*.5,H-84.,"SEÇİLİ",18,q.MINT,1)
		else:
			btn(x+8.,H-90.,(w-22.)*.5,30.,"g_profile_%d"%i,"SEÇ",18,true)
			btn(x+14.+(w-22.)*.5,H-90.,(w-22.)*.5,30.,"g_copy_%d"%i,"BURAYA",16)
	foot("profile")

# --- Fark ---------------------------------------------------------------------------------
func diff():
	var x=g.cut*W
	q.block(x-1.,0.,3.,H,q.AMBER)
	q.card(x-18.,H*.5-18.,36.,36.,q.AMBER,Color("fff0c8"))
	q.text(x,H*.5-13.,"‹›",24,q.INK,1)
	var n=g.numbers()
	for i in 2:
		var from=L if i==0 else R-150.
		card(from,18.,150.,84.)
		q.text(from+12.,23.,["FABRİKA","SENİN"][i],20,q.FADE if i==0 else q.AMBER)
		for k in 3:
			var v=(n.stock if i==0 else n.now)[Shop.SCORES[k][0]]
			var s=Shop.GRADES[Shop.grade(v)]
			q.text(from+12.,45.+k*17.,Shop.SCORES[k][1],15,q.FADE)
			q.text(from+100.,43.+k*17.,s[0],18,s[1],2)
			q.text(from+138.,43.+k*17.,str(v),18,q.BONE,2)
	q.text(W*.5,H-66.,"Çizgiyi sürükle",16,q.BONE,1,true)
	btn(L,H-44.,74.,32.,"g_back","GERİ")
