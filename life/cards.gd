extends RefCounted
# The two large panels of life/screen.gd: things to make, and the bag. Pages along the top,
# a list on the left, and on the right a card of the chosen row with a picture, all it takes
# against what is there, where the missing is found, and the button.
const Items=preload("res://life/items.gd")
const Works=preload("res://life/works.gd")
const Builds=preload("res://life/builds.gd")
const PIECES=preload("res://art/builds.png")
const PAGES:=["KAMP","MALZEME","ALET","AV","GİYSİ","OCAK","İLAÇ","DEMİR","YAPI","SUR","ÇİFTLİK","ELEKTRİK"]
const PAGE_SIGN:=["matches","cord","stone_axe","bow","sweater","stew","poultice","hammer","#logs","#sandbags","#trough","bulb"]
# The skill each page asks for.
const PAGE_SKILL:=["build","craft","craft","craft","craft","cook","care","craft","build","build","build","electro"]
const Skills=preload("res://life/skills.gd")
const POUCHES:=["HEPSİ","GİYSİ","YİYECEK","SAĞLIK","ALET","MALZEME"]
const POUCH_SIGN:=["bag","sweater","apple","bandage","knife","stick"]
const RED:=Color("f07a62")
const AMBER:=Color("e9a13b")
const FADED:=Color("8b979c")
const LINE:=Color(1.,1.,1.,.09)
const TOP:=52.
const LIST:=198.
const ROW:=42.
# Where things come from, for whoever lacks them.
const FOUND:={"flashlight":"Evlerde, karakolda, atölyede ara","cologne":"Evlerde banyo ve dolaplarda ara","stick":"Yerden topla ya da ağaçtan kır","grass":"Açık çayırdan topla","flint":"Yerde koyu renkli taş","stone":"Yerden topla",
	"cira":"Çamdan kopar, kökten ya da kuru ağaçtan çıkar","log":"Baltayla ağaç devir","bough":"Yapraklı ağaçtan ya da çamdan kır","thatch":"Ağaçtan yapraklı dal kır ya da ot topla",
	"withy":"Ağaçtan dal kır","cement":"Hangar, vagon ve konteynerlerde ara","tyre":"Tamirhanede ve hurda arabada","lamp":"Hurda arabanın önünden sök","binder":"Hangar, vagon ve konteynerde çimento; ya da taş kırıp fırında kireç yak","mesh":"Hangar ve konteynerlerde, ya da demirci ocağında ör","barbed":"Askerî depolarda, ya da demirci ocağında bük","tin":"Hurda araç ve konteyner kes, ya da teneke aç","glass":"Depo, konteyner ve tamirhanelerde","sack":"Depolarda ara ya da kumaştan dik","clay":"Su kıyısında kürekle kaz","hide":"Geyik, domuz ve kurttan yüzülür","pelt":"Tavşandan yüzülür","feather":"Kuş avla","wool":"Koyun kırkılır",
	"wheat":"Tarlada yetişir","bone":"Avdan çıkar","meat":"Avlan ya da balık tut","potato":"Tarladan, evlerden","salt":"Mutfaklarda; deniz suyundan da kaynar","tea_bag":"Mutfaklarda ara","linden":"Mutfaklarda ve bakkalda ara",
	"pot":"Mutfaklarda ara","rag":"Tişört ya da gömlek yırt","dirty_water":"Şişeyi pınardan doldur","generator":"Depo ve garajlarda","bulb":"Evlerde ara","wire":"Garaj ve depolarda",
	"coolbox":"Evlerde ara","heater":"Evlerde ara","fire_drill":"Ateş çubuğu yap ya da evlerde kibrit ara",
	"bark":"Yapraklı ağaçtan bıçakla soy, devrilenden çıkar","willow_bark":"Dere kıyısındaki söğütten soy","resin":"Çamdan bıçakla kazı","reed":"Göl ve dere kıyısında biter","nettle":"Baharda ve yazın dere boyunda",
	"yarrow":"Yazın çayırda, beyaz çiçekli","wort":"Yazın güneşli yamaçta, sarı çiçekli","thyme":"Kıraç yamaçta, mor çiçekli","scrap":"Hurda arabadan, dolaptan sök","can":"Konserve yiyince kalır",
	"tie":"Ot ipi bük ya da sırım kes","kettle":"Mutfakta ara ya da çömlek pişir","bludgeon":"Sopa yont","coal":"Kömür çukurunda yakılır, sönen ateşten çıkar","ash":"Sönen ateşin külünü al","leather":"Sepi teknesinde olur",
	"clay_jar":"Küp biçimle, fırınla","clay_lamp":"Kandil biçimle, fırınla","brick":"Tuğla dök, fırınla","water":"Pınardan ya da dereden doldur","milk":"Koyun sağılır","berries":"Yazın çalılıktan topla","rosehip":"Güz ve kış başı çalıdan",
	"honey":"Evlerde ve bakkalda ara","cabbage":"Tarlada yetişir","egg":"Tavuk besle ya da evlerde ara","fat":"Avdan çıkar","raw_pot":"MALZEME sayfasından biçimle",
	"book":"Kütüphane, okul ve elektronikçide ara","magazine":"Elektronikçi, kütüphane ve evlerde ara","chip":"Bozuk cihaz sök: çanta, ALET","solder":"Elektronikçi ve tamirhanede ara","cell":"Elektronikçi, hangar ve kontrol kulesinde","hose":"Tamirhanede ara, çamaşır makinesi sök",
	"belt":"Arabadan sök, tamirhanede ara","oil":"Tamirhane, hangar ve bagajlarda ara","dead_flashlight":"Çekmecelerde ara","dead_radio":"Karakol, üs ve elektronikçide","dead_heater":"Evlerde ve depolarda","dead_coolbox":"Evlerde ara","dead_generator":"Tamirhane, depo ve hangarda"}
# What comes out of a place of work.
const MADE:={"leather":"vat","coal":"pit","clay_pot":"kiln","clay_jar":"kiln","clay_lamp":"kiln","brick":"kiln"}
const TOOLS:={"wrench":["wrench","Tamirhane ve araba bagajında ara"],"axe":["stone_axe","Taş balta yap ya da evlerde ara"],"knife":["stone_knife","Taş bıçak yont ya da mutfaklarda ara"],"spade":["stone_hoe","Taş çapa yap ya da kulübelerde ara"],"hammer":["stone_hammer","Taş çekiç yap ya da depolarda ara"],"saw":["flint_saw","Çakmaktaşı testere yap ya da depolarda ara"],
	"needle":["bone_needle","Kemik iğne yont ya da çekmecelerde ara"],"solder":["solder_iron","Havya yap ya da elektronikçide ara"],"pick":["pickaxe","Kazma döv ya da depolarda ara"],"sledge":["sledge","Balyoz döv ya da itfaiyede ara"],"driver":["screwdriver","Tornavida döv ya da tamirhanede ara"],"pliers":["pliers","Pense döv ya da tamirhanede ara"],"rake":["rake","Tırmık yap ya da kulübelerde ara"],"fork":["pitchfork","Yaba döv ya da ahırda ara"]}
# What the button says.
const DO:={"plan":"YER SEÇ","fire":"YAK","kindle":"YAK","camp":"KUR","trap":"KUR","rack":"KUR","strike":"SÖK","raze":"SÖK","rest":"DİNLEN","sleep":"UYU","worms":"ARA","mow":"BİÇ",
	"boil":"KAYNAT","boil_salt":"KAYNAT","tea":"DEMLE","roast":"KÖZLE","stew":"PİŞİR","broth":"KAYNAT","bake":"PİŞİR","salt":"TUZLA","charge":"DOLDUR","dressing":"HAZIRLA"}
var screen
var hud
var life
# Page and chosen row of each panel; kept while it is closed.
var page={"make":2,"bag":0}
var picked={"make":null,"bag":null}
var many:=1
var kept=[]
var kept_for:=""
var stamp:=-1000

func setup(to):
	screen=to
	hud=to.hud
	life=to.life

func on()->bool:
	return screen.open in ["make","bag"]

func box()->Rect2:
	return Rect2(hud.size.x-60-508,12,508,hud.size.y-36)
func list_box()->Rect2:
	var b=box()
	return Rect2(b.position.x+6,b.position.y+TOP,LIST,b.size.y-TOP-30)
func card()->Rect2:
	var b=box()
	return Rect2(b.position.x+LIST+16,b.position.y+TOP,b.size.x-LIST-28,b.size.y-TOP-10)
func pages()->Array:
	return PAGES if screen.open=="make" else POUCHES
func page_box(i:int)->Rect2:
	var b=box()
	var w=(b.size.x-52)/pages().size()
	return Rect2(b.position.x+4+i*w,b.position.y+4,w,TOP-8)
func go_box()->Rect2:
	var c=card()
	return Rect2(c.position.x+(118 if counted() else 0),c.end.y-40,c.size.x-(118 if counted() else 0),40)
func less_box()->Rect2:
	var c=card()
	return Rect2(c.position.x,c.end.y-40,36,40)
func more_box()->Rect2:
	var c=card()
	return Rect2(c.position.x+72,c.end.y-40,36,40)
# Buttons of a thing in the bag, two in a row, from the bottom up.
func use_box(i:int,n:int)->Rect2:
	var c=card()
	var rows=(n+1)/2
	var w=(c.size.x-8)*.5
	return Rect2(c.position.x+(i%2)*(w+8),c.end.y-40-(rows-1-i/2)*46,w,40)

# --- Rows -------------------------------------------------------------------------------

# Looked up a few times a second, and after every touch.
func fresh():
	stamp=-1000
func rows()->Array:
	if kept_for!=screen.open or Time.get_ticks_msec()>stamp+500:
		kept=find_rows(screen.open,page[screen.open])
		kept_for=screen.open
		stamp=Time.get_ticks_msec()
	return kept

func find_rows(what:String,k:int)->Array:
	var out=[]
	if what=="make":
		var here=""
		for c in life.crafts():
			if c.has("head"):here=c.head
			elif here==PAGES[k]:out.append(c)
		# What he cannot do yet stands below, the nearest first.
		var steps=[]
		steps.resize(11)
		for i in 11:steps[i]=[]
		for r in out:steps[rank(r)].append(r)
		return steps.reduce(func(a,b):return a+b,[])
	for slot in Items.SLOTS:
		var w=life.body.worn.get(slot)
		if w!=null and k<2:out.append({"item":w,"text":Items.label(w,life.time),"worn":true,"uses":[["ÇIKAR","off",slot]]+life.kit.uses(w)+screen.mending(w)})
	for i in life.bag:
		if k==0 or pouch(i)==POUCHES[k]:out.append({"item":i,"text":Items.label(i,life.time),"uses":screen.uses(i)})
	return out

# The step a row still waits for, 0 when it is open.
static func rank(r:Dictionary)->int:
	for n in r.get("needs",[]):
		if n.size()>2 and n[2].has("rank"):return n[2].rank
	return 0
static func skill_of(r:Dictionary)->String:
	for n in r.get("needs",[]):
		if n.size()>2 and n[2].has("rank"):return n[2].skill
	return ""

func lock_sign(c:Vector2,k:float,col:Color):
	hud.pen.arc(c-Vector2(0,2.5)*k,3.4*k,PI,TAU,12,col,1.7*k,true)
	hud.box(Rect2(c+Vector2(-5,-2.5)*k,Vector2(10,8)*k),col,int(2*k))

static func pouch(i:Dictionary)->String:
	var d=Items.DEF[i.id]
	if d.has("slot") or i.id=="blanket":return "GİYSİ"
	if i.id in ["bandage","rag","cologne","antibiotic","vitamins","painkiller","syrup","charcoal","poultice","wort_oil","splint","soap","medkit","calmer","yarrow","wort","thyme","willow_bark"] or d.has("cure"):return "SAĞLIK"
	if i.id in ["raw_jug","solder"]:return "MALZEME"
	if i.id in ["magazine","dynamo","lure","sensor","solar","filter","batteries","binoculars","field_radio","mil_rounds","grenade"] or i.id.begins_with("dead_"):return "ALET"
	if d.has("kcal") or d.has("litres") or d.has("holds") or d.has("empties") or i.id in ["tea_bag","linden","salt","flour","wheat","drybean"]:return "YİYECEK"
	if d.has("tool") or i.id in ["bow","arrow","fletched","spear","rod","snare","basket","rounds","shells","cartridges","gun_oil","scope","silencer","choke","gunlamp","strap","torch","flashlight","lighter","matches","radio","pot","bucket","book","novel","harmonica","cards","letter","jack","pump","patch","sling","lasso","iron_arrow","alarm","candle","oil_lamp","whetstone","snowshoes","clay_pot"]:return "ALET"
	return "MALZEME"

func same(a,r:Dictionary)->bool:
	if a==null:return false
	if r.has("item"):return is_same(a,r.item)
	return a is Array and a[0]==r.do and a[1]==r.arg

# The chosen row; the first one when it is gone.
func now()->Dictionary:
	var all=rows()
	for r in all:
		if same(picked[screen.open],r):return r
	return {} if all.is_empty() else all[0]

func pick(r:Dictionary):
	var k=r.item if r.has("item") else [r.do,r.arg]
	if not same(picked[screen.open],r):many=1
	picked[screen.open]=k

# Opens the page a thing is made on.
func jump(do:String,arg)->bool:
	for k in PAGES.size():
		for r in find_rows("make",k):
			if r.do==do and r.arg==arg:
				page.make=k
				many=1
				picked.make=[do,arg]
				fresh()
				show_row(r)
				return true
	return false

func show_row(r:Dictionary):
	var all=rows()
	for i in all.size():
		if same(picked[screen.open],all[i]):screen.scroll=clampf(screen.scroll,maxf(0.,(i+1)*ROW-list_box().size.y),i*ROW)

func far()->float:
	return maxf(0.,rows().size()*ROW-list_box().size.y)

# Several of the same can be asked for at once.
func counted()->bool:
	if screen.open!="make":return false
	var r=now()
	return not r.is_empty() and r.do=="craft" and r.ok and most(r)>1
func most(r:Dictionary)->int:
	return life.works.most(r.arg) if r.do=="craft" else 1

# The place of work he is not at: a kind of building, or "".
static func place_missing(r:Dictionary)->String:
	for n in r.needs:
		if not n[1] and n.size()>2 and n[2].has("piece"):return n[2].piece
	return ""
# Nothing but the place is missing.
static func only_place(r:Dictionary)->bool:
	return place_missing(r)!="" and r.needs.all(func(n):return n[1] or n.size()>2 and n[2].has("piece"))

# What to make first to get what is missing: [do, arg], or empty.
func way_to(n:Array)->Array:
	if n[1] or n.size()<3:return []
	if n[2].has("piece"):return ["plan",n[2].piece]
	if n[2].has("fire"):return ["fire",null]
	var id=TOOLS[n[2].tool][0] if n[2].has("tool") else n[2].get("id","")
	if Builds.EITHER.has(id):id={"tie":"cord","kettle":"clay_pot","bludgeon":"club"}.get(id,"")
	if MADE.has(id):return ["charge",life.stations.at_hand(MADE[id]).get("at")]
	if id=="water":return []
	var from=Works.Recipes.maker(id)
	return ["craft",from] if from!="" else []

# --- Touch ------------------------------------------------------------------------------

func tap(p:Vector2):
	fresh()
	var b=box()
	if Rect2(b.end.x-50,b.position.y,50,TOP).has_point(p):
		screen.close()
		return
	for i in pages().size():
		if page_box(i).has_point(p):
			page[screen.open]=i
			screen.scroll=0.
			many=1
			return
	if list_box().has_point(p):
		var k=int((p.y-list_box().position.y+screen.scroll)/ROW)
		if k<rows().size():pick(rows()[k])
		return
	var r=now()
	if r.is_empty() or not card().grow(4).has_point(p):return
	if screen.open=="bag":
		for i in r.uses.size():
			if use_box(i,r.uses.size()).grow(2).has_point(p):
				var u=r.uses[i]
				screen.close()
				life.start(u[1],u[2],u[0])
				return
		return
	if counted():
		if less_box().grow(3).has_point(p):
			many=maxi(1,many-1)
			return
		if more_box().grow(3).has_point(p):
			many=mini(most(r),many+1)
			return
	if go_box().has_point(p):
		if r.ok:
			var n=mini(many,most(r))
			many=1
			screen.close()
			life.start(r.do,r.arg,r.text)
			if r.do=="craft" and not life.doing.is_empty():life.works.again=n-1
		elif only_place(r):jump("plan",place_missing(r))
		return
	var y=need_top()
	for n in r.needs:
		var way=way_to(n)
		if not way.is_empty() and p.y>=y and p.y<y+need_tall(r):
			jump(way[0],way[1])
			return
		y+=need_tall(r)

# --- Drawing ----------------------------------------------------------------------------

func need_top()->float:
	return card().position.y+94.
func need_tall(r:Dictionary)->float:
	return minf(34.,(go_box().position.y-need_top()-4.)/maxf(1.,r.needs.size()))

func width(text:String,px:int)->float:
	return hud.font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
func short(text:String,px:int,w:float)->String:
	if width(text,px)<=w:return text
	while text.length()>1 and width(text+"…",px)>w:text=text.left(-1)
	return text.strip_edges()+"…"
func right(x:float,y:float,text:String,px:int,col:Color):
	hud.label(Vector2(x-width(text,px),y),text,px,col)
# Lines of text; gives back where the next one goes.
func write(at:Vector2,text:String,px:int,w:float,col:Color,most_:=3)->float:
	var line=""
	var n=0
	for word in text.split(" "):
		var longer=word if line=="" else line+" "+word
		if width(longer,px)>w and line!="":
			if n==most_-1:
				hud.label(at,short(line+" "+word,px,w),px,col)
				return at.y+px+3
			hud.label(at,line,px,col)
			at.y+=px+3
			n+=1
			line=word
		else:line=longer
	hud.label(at,line,px,col)
	return at.y+px+3

# A picture: "#id" a piece that is built, "@id" a sign of the body, otherwise a thing.
func picture(id:String,c:Vector2,wide:float,dim:=1.,item=null):
	if id=="bag" and item==null:item={"id":"bag","n":1,"tint":"a5743f"}
	if id.begins_with("#"):
		var k=Builds.KIND.keys().find(id.substr(1))
		if k>=0:hud.draw_texture_rect_region(PIECES,Rect2(c-Vector2.ONE*wide*.5,Vector2.ONE*wide),Rect2((k%6)*128,(k/6)*128,128,128),Color(1.,1.,1.,dim))
		return
	hud.pen.move(c,0.,Vector2.ONE*wide/27.)
	if id.begins_with("@"):screen.icon(id.substr(1),Vector2.ZERO,hud.GOLD)
	elif item!=null:screen.thing(item,Vector2.ZERO)
	else:
		id={"thatch":"bough","withy":"bough","tie":"cord","kettle":"pot","bludgeon":"club","binder":"cement","water":"dirty_water","raw":"raw_pot"}.get(id,id)
		if Works.RECIPES.has(id):id=Works.Recipes.gives(id)
		var one={"id":id,"n":1,"about":"farm"}
		if Items.DEF.get(id,{}).has("empties"):one.full=.8
		screen.thing(one,Vector2.ZERO)
	hud.pen.move(Vector2.ZERO)
	if dim<1.:hud.pen.circle(c,wide*.5,Color(.05,.12,.16,1.-dim),true)

func sign_of(r:Dictionary)->String:
	return ("#" if r.do in ["plan","raze"] else "")+r.icon

func draw():
	var b=box()
	hud.frame(b,Color(.03,.085,.115,.96),Color(1.,.75,.35,.3),14)
	var names=pages()
	var signs=PAGE_SIGN if screen.open=="make" else POUCH_SIGN
	for i in names.size():
		var r=page_box(i)
		var here=i==page[screen.open]
		if here:hud.box(r.grow(-1),Color(1.,.7,.25,.16),9)
		picture(signs[i],r.get_center()-Vector2(0,7),23.,1. if here else .55)
		hud.label(Vector2(r.get_center().x,r.end.y-4),names[i],8,hud.GOLD if here else FADED,true)
		if here:hud.draw_rect(Rect2(r.position.x+10,r.end.y+1,r.size.x-20,2),hud.GOLD)
	var x=Vector2(b.end.x-25,b.position.y+25)
	hud.box(Rect2(x-Vector2(15,15),Vector2(30,30)),Color(1.,1.,1.,.08),9)
	for s in [-1.,1.]:hud.pen.line(x+Vector2(-6*s,-6),x+Vector2(6*s,6),hud.WHITE,2.6,true)
	hud.pen.line(Vector2(b.position.x+8,b.position.y+TOP-1),Vector2(b.end.x-8,b.position.y+TOP-1),LINE,1.)
	draw_list()
	var c=card()
	hud.pen.line(Vector2(c.position.x-8,c.position.y+6),Vector2(c.position.x-8,c.end.y),LINE,1.)
	var r=now()
	if r.is_empty():
		hud.label(c.get_center(),"Burada bir şey yok",13,FADED,true)
		return
	if screen.open=="make":draw_make(r,c)
	else:draw_thing(r,c)

func draw_list():
	var l=list_box()
	var all=rows()
	var chosen=now()
	screen.scroll=clampf(screen.scroll,0.,far())
	for i in all.size():
		var r=all[i]
		var at=Rect2(l.position.x,l.position.y+3+i*ROW-screen.scroll,l.size.x,ROW-3)
		if at.end.y<l.position.y+4 or at.position.y>l.end.y-4:continue
		# Rows cut by the edge fade out instead of spilling over.
		var whole=at.position.y>=l.position.y and at.end.y<=l.end.y+1.
		if not whole:
			var mid=at.get_center().y+4.
			if mid>l.position.y+12. and mid<l.end.y-2.:hud.label(Vector2(at.position.x+38,mid),short(r.text,12,at.size.x-46),12,Color(1.,1.,1.,.25))
			continue
		var here=is_same(r,chosen)
		hud.box(at,Color(.52,.92,.86,.17) if here else Color(1.,1.,1.,.045),9)
		if here:hud.draw_rect(Rect2(at.position.x,at.position.y+9,3,at.size.y-18),hud.TEAL)
		var state=standing(r)
		var id=r.item.id if r.has("item") else sign_of(r)
		picture(id,Vector2(at.position.x+21,at.get_center().y),31. if id.begins_with("#") else 25.,1. if state[2] else .5,r.get("item"))
		hud.label(at.position+Vector2(40,17),short(r.text,12,at.size.x-46),12,hud.WHITE if state[2] else Color("a9b3b5"))
		hud.label(at.position+Vector2(40,31),short(state[0],9,at.size.x-46),9,state[1])
		if rank(r)>0:lock_sign(Vector2(at.position.x+32,at.end.y-9),.95,AMBER)
	if far()>0.:
		var k=l.size.y/(all.size()*ROW)
		hud.draw_rect(Rect2(l.end.x+2,l.position.y+(l.size.y-l.size.y*k)*screen.scroll/far(),2,l.size.y*k),Color(1.,1.,1.,.3))
	if screen.open=="make":draw_step(Rect2(l.position.x+4,l.end.y+4,l.size.x-6,20),PAGE_SKILL[page.make])
	if screen.open=="bag":
		var kg=Items.stowed(life.bag)
		var share=clampf(kg/life.room(),0.,1.)
		var y=l.end.y+8
		hud.draw_rect(Rect2(l.position.x+4,y+8,l.size.x-84,5),Color(1.,1.,1.,.14))
		hud.draw_rect(Rect2(l.position.x+4,y+8,(l.size.x-84)*share,5),RED if share>.95 else hud.TEAL)
		right(l.end.x-2,y+15,"%.1f / %d kg"%[kg,life.room()],11,RED if kg>life.room() else hud.WHITE)

# How far he has come in the skill of this page.
func draw_step(at:Rect2,id:String):
	var n=life.skills.level(id)
	var word="%s %d"%[Skills.WHAT[id][0],n]
	hud.label(at.position+Vector2(0,14),word,11,hud.GOLD)
	var from=at.position.x+width(word,11)+8
	var ask=Skills.Gadgets.next(life.skills) if id=="electro" else ""
	if ask!="":
		hud.label(Vector2(from,at.position.y+14),short(ask,9,at.end.x-from),9,AMBER)
		return
	hud.draw_rect(Rect2(from,at.position.y+8,at.end.x-from,5),Color(1.,1.,1.,.14))
	hud.draw_rect(Rect2(from,at.position.y+8,(at.end.x-from)*life.skills.along(id),5),hud.GOLD)

# How a row stands: [words, colour, bright].
func standing(r:Dictionary)->Array:
	if r.has("item"):
		if r.get("worn",false):return ["Üzerinde",hud.TEAL,true]
		return ["%.2f kg"%Items.weight([r.item]),FADED,true]
	if rank(r)>0:return ["%s %d. seviyede açılır"%[Skills.WHAT[skill_of(r)][0],rank(r)],AMBER.lerp(FADED,.35),false]
	var miss=r.needs.filter(func(n):return not n[1])
	if miss.is_empty():return ["Malzeme tamam" if r.do=="plan" else "Hazır",hud.TEAL,true]
	if only_place(r):return ["Masa başında yapılır" if place_missing(r)=="bench" else "Yeri: %s"%Builds.KIND[place_missing(r)].name.to_lower(),AMBER,true]
	var n=miss[0]
	return ["Eksik: %s"%(("%d "%(n[2].want-n[2].have) if n.size()>2 and n[2].has("want") else "")+n[0].to_lower())+(" +%d"%(miss.size()-1) if miss.size()>1 else ""),RED.lerp(FADED,.35),false]

func draw_head(c:Rect2,id:String,name:String,note:String,item=null):
	var slot=Rect2(c.position.x,c.position.y+8,62,62)
	hud.frame(slot,Color(1.,1.,1.,.06),Color(1.,.75,.35,.35),11)
	picture(id,slot.get_center(),56. if id.begins_with("#") else 44.,1.,item)
	hud.label(c.position+Vector2(72,24),short(name,15,c.size.x-74),15,hud.WHITE)
	write(c.position+Vector2(72,40),note,11,c.size.x-74,Color(1.,1.,1.,.7))

func span(h:float)->String:
	if h<.99:return "yaklaşık %d dk"%maxi(1,roundi(h*12.)*5)
	return "yaklaşık %s saat"%(str(roundi(h)) if absf(h-roundf(h))<.15 else "%.1f"%h)

func draw_make(r:Dictionary,c:Rect2):
	draw_head(c,sign_of(r),r.text,r.note)
	var y=need_top()
	if not r.needs.is_empty():hud.label(Vector2(c.position.x,y-6),"GEREKENLER",9,hud.GOLD)
	var hours=0.
	if r.do=="craft":hours=life.works.hours_of("craft",r.arg)/life.body.grip()*life.skills.ease(Skills.skill_of("craft",r.arg))
	elif r.do=="plan":hours=Builds.KIND[r.arg].hours*Builds.steps(r.arg)*life.skills.ease("build")
	if hours>0.:right(c.end.x,y-6,span(hours),10,FADED)
	var tall=need_tall(r)
	for n in r.needs:
		draw_need(n,Rect2(c.position.x,y,c.size.x,tall))
		y+=tall
	var go=go_box()
	if counted():
		var top=most(r)
		many=clampi(many,1,top)
		for q in [[less_box(),"−",many>1],[more_box(),"+",many<top]]:
			hud.box(q[0],Color(1.,1.,1.,.1),10)
			hud.label(q[0].get_center()+Vector2(0,7),q[1],20,hud.WHITE if q[2] else Color(1.,1.,1.,.25),true)
		hud.label(Vector2(less_box().end.x+18,go.get_center().y+6),str(many*Works.RECIPES[r.arg].get("n",1)),16,hud.WHITE,true)
	var word=DO.get(r.do,"YAP")
	var table=place_missing(r) if only_place(r) else ""
	if r.ok:
		hud.box(go,hud.TEAL,13)
		hud.label(go.get_center()+Vector2(0,6),word,15,hud.INK,true)
	elif table!="":
		hud.box(go,AMBER,13)
		hud.label(go.get_center()+Vector2(0,5),("ÇALIŞMA MASASI KUR" if not has_piece("bench") else "MASANIN BAŞINA GEÇ") if table=="bench" else (life.L.upper(Builds.KIND[table].name)+(" KUR" if not has_piece(table) else ": YANINA GEÇ")),13,hud.INK,true)
	elif rank(r)>0:
		hud.box(go,Color(AMBER,.16),13)
		var word_="%s %d. SEVİYE GEREK"%[life.L.upper(Skills.WHAT[skill_of(r)][0]),rank(r)]
		lock_sign(go.get_center()-Vector2(width(word_,13)*.5+4,0),1.3,AMBER)
		hud.label(go.get_center()+Vector2(9,5),word_,13,AMBER,true)
	else:
		hud.box(go,Color(1.,1.,1.,.07),13)
		hud.label(go.get_center()+Vector2(0,5),"MALZEME EKSİK",13,FADED,true)

func has_piece(kind:String)->bool:
	return life.builds.pieces.values().any(func(q):return q.kind==kind and q.n>=Builds.steps(kind))

func draw_need(n:Array,at:Rect2):
	var more=n[2] if n.size()>2 else {}
	var mid=at.get_center().y
	hud.pen.line(at.position,Vector2(at.end.x,at.position.y),LINE,1.)
	var id="#"+more.piece if more.has("piece") else ("matches" if more.has("fire") else (TOOLS[more.tool][0] if more.has("tool") else more.get("id","")))
	if more.has("rank"):
		draw_lock(n,at)
		return
	if id!="":picture(id,Vector2(at.position.x+13,mid),24. if id.begins_with("#") else 21.,1. if n[1] else .75)
	var hint=""
	if not n[1]:
		if more.has("piece"):hint="Önce kur, YAPI sayfasında" if not has_piece(more.piece) else "Senin olan %s"%near_piece(more.piece)
		elif more.has("tool"):hint=TOOLS[more.tool][1]
		elif more.has("fire"):hint="Önce ateş yak"
		else:hint=FOUND.get(more.get("id",""),"")
		var how=Works.Recipes.maker(more.get("id",""))
		if hint=="" and how!="":hint=", ".join(Works.RECIPES[how].from.slice(0,2).map(func(f):return "%d %s"%[f[1],Works.life_names(f[0]).to_lower()]))+" ister"
	var x=at.position.x+(30 if id!="" else 4)
	var room=at.size.x-(x-at.position.x)-56
	# Many needs, low rows: the hint goes behind the name instead of under it.
	var low=at.size.y<26.
	hud.label(Vector2(x,mid+(4 if hint=="" or low else -1)),short(n[0],12,room),12,hud.WHITE if n[1] else Color("f3c3b6"))
	if low and hint!="":
		var from=width(n[0],12)+7.
		if room-from>40.:hud.label(Vector2(x+from,mid+4),short(hint,9,room-from),9,FADED)
	elif hint!="":hud.label(Vector2(x,mid+11),short(hint,9,at.size.x-(x-at.position.x)-24),9,FADED)
	var end=at.end.x-4
	if not way_to(n).is_empty():
		hud.pen.path(PackedVector2Array([Vector2(end-5,mid-5),Vector2(end,mid),Vector2(end-5,mid+5)]),hud.GOLD,2.,true)
		end-=14
	if more.has("want") and not more.has("kept"):right(end,mid+5,"%d / %d"%[more.have,more.want],13,hud.TEAL if n[1] else RED)
	elif n[1]:hud.pen.path(PackedVector2Array([Vector2(end-12,mid),Vector2(end-8,mid+4),Vector2(end,mid-5)]),hud.TEAL,2.4,true)
	else:
		for s in [-1.,1.]:hud.pen.line(Vector2(end-9,mid-4*s),Vector2(end-1,mid+4*s),RED,2.2,true)

# What has to be learned first, how far he is, and how it is learned.
func draw_lock(n:Array,at:Rect2):
	var more=n[2]
	var mid=at.get_center().y
	lock_sign(Vector2(at.position.x+13,mid),1.25,AMBER)
	var low=at.size.y<26.
	hud.label(Vector2(at.position.x+30,mid+(4 if low else -1)),n[0],12,AMBER)
	if not low:hud.label(Vector2(at.position.x+30,mid+11),short(Skills.HOW[more.skill],9,at.size.x-108),9,FADED)
	var share=life.skills.towards(more.skill,more.rank)
	var bar=Rect2(at.end.x-72,mid-2 if low else mid+3,68,5)
	right(bar.position.x-7 if low else at.end.x-4,mid+4 if low else mid-2,"%%%d"%int(share*100.),11,AMBER)
	hud.draw_rect(bar,Color(1.,1.,1.,.14))
	hud.draw_rect(Rect2(bar.position,Vector2(bar.size.x*share,5)),AMBER)

func near_piece(kind:String)->String:
	var best=1e9
	for q in life.builds.pieces.values():
		if q.kind==kind:best=minf(best,Builds.seat(q).distance_to(life.here()))
	return "%d m ötede"%maxi(2,roundi(best))

func draw_thing(r:Dictionary,c:Rect2):
	var i=r.item
	var parts=screen.worth(i).split("   ",false)
	draw_head(c,i.id,r.text,"Üzerinde" if r.get("worn",false) else pouch(i).capitalize(),i)
	var y=c.position.y+88
	var facts=[["Ağırlık","%.2f kg"%Items.weight([i])]]
	if i.has("left") and Items.DEF[i.id].has("uses"):facts.append(["Kalan ömür","%%%d"%clampi(roundi(100.*i.left/Items.DEF[i.id].uses),1,100)])
	for f in facts:
		hud.label(Vector2(c.position.x,y),f[0],11,FADED)
		right(c.end.x,y,f[1],12,hud.WHITE)
		y+=20
	for p in parts:
		if y>use_box(0,r.uses.size()).position.y-8:break
		hud.pen.circle(Vector2(c.position.x+3,y-4),2.,hud.TEAL,true,-1,true)
		y=write(Vector2(c.position.x+11,y),p.left(1).to_upper()+p.substr(1),11,c.size.x-12,Color(1.,1.,1.,.8),2)+4
	for k in r.uses.size():
		var b=use_box(k,r.uses.size())
		hud.box(b,hud.TEAL if k==0 else Color(1.,1.,1.,.1),13)
		hud.label(b.get_center()+Vector2(0,5),r.uses[k][0],13,hud.INK if k==0 else hud.WHITE,true)
