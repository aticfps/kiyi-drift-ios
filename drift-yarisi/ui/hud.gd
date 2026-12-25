extends Control
# Ekrandaki her şey: göstergeler, düğmeler, menüler. Renkler, yazı ve düğme biçimi oyundaki
# drive/touch.gd'den gelir. Menü düğmeleri çizilirken kaydedilir: ayrı bir liste yoktur.
const INK:=Color("102631")
const WHITE:=Color("fff7e6")
const GOLD:=Color("ffb33f")
const TEAL:=Color("85ebdc")
const GLASS:=Color(.035,.09,.12,.56)
const RIM:=Color(1.,1.,1.,.17)
const DIM:=Color("9aa8ab")
const RED:=Color("e2482f")
const DEEP:=Color(.02,.055,.075,.8)
const Tracks:=preload("res://race/tracks.gd")
const Skies:=preload("res://race/sky.gd")
const Shop:=preload("res://race/shop.gd")
var game
var font:=FontVariation.new()
var styles:={}
var fingers:={}
# Bölme kaydıran parmaklar.
var drags:={}
var touched:=false
# Bu karede çizilen menü düğmeleri: [yer, ad].
var hot:=[]
var pressed:=""
var clock:=0.
# Sayfa açılalı kaç saniye oldu.
var opened:=0.
# Üzerine çizilen: ekranın kendisi ya da kayan bir bölme.
var pen:Control=self
var toast:=["",0.]

# Parmakla kayan, kenarında kesilen bölme. İçini hud'un bir işlevi ekran ölçüleriyle çizer.
class Pane extends Control:
	var hud
	var paint:=Callable()
	var used:=false
	var across:=false
	var at:=0.
	var speed:=0.
	var most:=0.
	var held:=false
	func _init():
		clip_contents=true
		mouse_filter=Control.MOUSE_FILTER_IGNORE
	func roll(dt:float):
		if held:return
		at+=speed*dt
		speed*=exp(-dt*3.6)
		if absf(speed)<4.:speed=0.
		# Uçta yumuşakça geri gelir.
		var home=clampf(at,0.,most)
		if home!=at:
			speed*=exp(-dt*18.)
			at=lerpf(at,home,1.-exp(-dt*14.))
			if absf(at-home)<.4:at=home
	func pull(by:float):
		if at-by<0. or at-by>most:by*=.4
		at-=by
	func _draw():
		if not used:return
		draw_set_transform(-position)
		hud.pen=self
		paint.call(self)
		hud.pen=hud
var panes:={}
# Karartma bölmelerin de üstünde kalsın.
class Curtain extends Control:
	var hud
	func _draw():hud.draw_curtain(self)
var curtain:=Curtain.new()

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	font.base_font=ThemeDB.fallback_font
	font.variation_embolden=.6
	curtain.hud=self
	curtain.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(curtain)
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _process(dt):
	clock+=dt
	opened+=minf(dt,.05)
	toast[1]=maxf(0.,toast[1]-dt)
	queue_redraw()
	for k in panes:
		panes[k].roll(minf(dt,.05))
		panes[k].queue_redraw()
	curtain.queue_redraw()

func say(text:String):toast=[text,2.4]

# Bölmeyi bu karede kullanır. most: içeriğin görünenden taşan kısmı.
func pane(key:String,rect:Rect2,long:float,across:bool,paint:Callable)->Pane:
	var p=panes.get(key)
	if p==null:
		p=Pane.new()
		p.hud=self
		panes[key]=p
		add_child(p)
		move_child(curtain,-1)
	p.position=rect.position
	p.size=rect.size
	p.across=across
	p.most=maxf(0.,long-(rect.size.x if across else rect.size.y))
	p.paint=paint
	p.used=true
	if not p.visible:p.visible=true
	return p

func draw_curtain(on:Control):
	if game==null or game.circuit==null:return
	if toast[1]>0.:
		pen=on
		var w=wide_of(toast[0],14)+44.
		var a=minf(1.,toast[1]*3.)
		frame(Rect2((size.x-w)*.5,size.y*.5-22.,w,44.),Color(.03,.085,.11,.95*a),Color(GOLD,.8*a),16)
		label(Vector2(size.x*.5,size.y*.5+5.),toast[0],14,Color(WHITE,a),1)
		pen=self
	if game.veil>0.:on.draw_rect(Rect2(Vector2.ZERO,size),Color(.02,.03,.035,game.veil))

# --- Kalem --------------------------------------------------------------------------------
func frame(rect:Rect2,color:Color,rim:=RIM,r:=12,wide:=1):
	var key=[color,rim,r,wide]
	var s=styles.get(key)
	if s==null:
		if styles.size()>200:styles.clear()
		s=StyleBoxFlat.new()
		s.bg_color=color
		s.border_color=rim
		s.set_border_width_all(wide)
		s.set_corner_radius_all(r)
		s.anti_aliasing_size=.6
		s.shadow_color=Color(0.,.02,.04,.2*color.a)
		s.shadow_size=5
		styles[key]=s
	pen.draw_style_box(s,rect)

func wide_of(t:String,px:int)->float:return font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x

# side: 0 soldan, 1 ortadan, 2 sağdan.
func word(p:Vector2,t:String,px:=11,col:=WHITE,side:=0):
	p.x-=wide_of(t,px)*side*.5
	pen.draw_string_outline(font,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,4,Color(.01,.05,.08,.62*col.a))
	pen.draw_string(font,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

func label(p:Vector2,t:String,px:=14,col:=WHITE,side:=0):
	p.x-=wide_of(t,px)*side*.5
	pen.draw_string(font,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

func arrow(p:Vector2,angle:float,col:Color,k:=1.):
	var pts=PackedVector2Array()
	for v in [Vector2(-6,-10),Vector2(5,0),Vector2(-6,10)]:pts.append(p+v.rotated(angle)*k)
	pen.draw_polyline(pts,col,4.,true)

func star(p:Vector2,r:float,col:Color):
	var pts=PackedVector2Array()
	for i in 10:pts.append(p+Vector2.UP.rotated(i*TAU/10.)*(r if i%2==0 else r*.45))
	pen.draw_colored_polygon(pts,col)

func bar(rect:Rect2,share:float,col:Color):
	pen.draw_rect(rect,Color(1.,1.,1.,.16))
	pen.draw_rect(Rect2(rect.position,Vector2(rect.size.x*clampf(share,0.,1.),rect.size.y)),col)

func btn(rect:Rect2,id:String,text:String,px:=15,strong:=false,on:=true):
	var down=pressed==id
	var fill=Color(GOLD,.94) if strong else (Color(GOLD,.3) if down else Color(GLASS,.72))
	if not on:fill=Color(GLASS,.45)
	if strong and down:fill=GOLD.lightened(.25)
	frame(rect,fill,Color(1.,1.,1.,.35) if strong else RIM,mini(17,int(rect.size.y*.4)))
	label(rect.get_center()+Vector2(0.,px*.36),text,px,INK if strong else (WHITE if on else Color(DIM,.6)),1)
	if on:touchable(rect,id)

static func time(t:float)->String:
	if t<=0.:return "–"
	return "%d:%05.2f"%[int(t/60.),fmod(t,60.)]

static func cash(n:int)->String:return "$"+num(n)

static func num(n:int)->String:
	var s=str(absi(n))
	var out=""
	while s.length()>3:
		out="."+s.right(3)+out
		s=s.left(-3)
	return ("-" if n<0 else "")+s+out

# --- Girdi --------------------------------------------------------------------------------
func positions()->Dictionary:
	return {"left":Vector2(100,size.y-67),"right":Vector2(193,size.y-67),"reverse":Vector2(size.x-191,size.y-67),"gas":Vector2(size.x-98,size.y-76),"brake":Vector2(size.x-191,size.y-146),"turbo":Vector2(size.x-98,size.y-152)}

func extent(k:String)->Vector2:return Vector2(34.,44. if k=="gas" else (25. if k in ["brake","turbo"] else 33.))

func which(p:Vector2)->String:
	var best=""
	var near=1e9
	for k in positions():
		var d=(p-positions()[k]).abs()-extent(k)
		var far=maxf(d.x,d.y)
		if far<13. and far<near:
			near=far
			best=k
	return best

func held(k:String)->bool:return k in fingers.values()

# Bölmenin içindeki düğmeye yalnız görünen yerinden basılır.
func touchable(r:Rect2,id:String):
	if pen is Pane:
		r=r.intersection(Rect2(pen.position,pen.size))
		if r.size.x<6. or r.size.y<6.:return
	hot.append([r,id])

func pane_at(p:Vector2):
	for k in panes:
		if panes[k].used and Rect2(panes[k].position,panes[k].size).has_point(p):return panes[k]
	return null

func hit(p:Vector2)->String:
	for i in range(hot.size()-1,-1,-1):
		if hot[i][0].grow(5.).has_point(p):return hot[i][1]
	return ""

func _input(e):
	if e is InputEventScreenTouch:
		touched=true
		press(e.index,e.position,e.pressed)
	elif e is InputEventScreenDrag:slide(e.index,e.position)
	elif not touched and e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:press(0,e.position,e.pressed)
	elif not touched and e is InputEventMouseMotion and fingers.has(0):slide(0,e.position)

func press(i:int,p:Vector2,down:bool):
	if down:
		var over=pane_at(p)
		if over!=null and not over.held:
			over.held=true
			over.speed=0.
			drags[i]={"pane":over,"from":p,"last":p,"moved":false,"t":clock}
		var id=hit(p)
		if id!="":
			pressed=id
			fingers[i]="#"+id
			return
		fingers[i]=which(p) if game.driving() else ""
	else:
		var had=fingers.get(i,"")
		fingers.erase(i)
		if drags.has(i):
			var d=drags[i]
			drags.erase(i)
			d.pane.held=false
			# Parmak durup kalktıysa savrulmaz.
			if clock-d.t>.08:d.pane.speed=0.
			if d.moved:return
		if had.begins_with("#"):
			pressed=""
			if hit(p)==had.substr(1):game.act(had.substr(1))

func slide(i:int,p:Vector2):
	if drags.has(i):
		var d=drags[i]
		var k=0 if d.pane.across else 1
		if not d.moved and absf(p[k]-d.from[k])>9.:
			# Artık basmıyor, kaydırıyor.
			d.moved=true
			d.last=p
			pressed=""
			fingers[i]=""
		if d.moved:
			var by=p[k]-d.last[k]
			var gone=maxf(clock-d.t,.004)
			d.pane.pull(by)
			d.pane.speed=clampf(lerpf(d.pane.speed,-by/gone,.5),-3200.,3200.)
			d.last=p
			d.t=clock
		return
	var had=fingers.get(i,"")
	if had.begins_with("#"):return
	# Parmak düğmeden düğmeye kayabilir.
	if game.driving():fingers[i]=which(p)

func let_go():
	fingers.clear()
	for i in drags:drags[i].pane.held=false
	drags.clear()
	pressed=""

# --- Çizim --------------------------------------------------------------------------------
func _draw():
	hot.clear()
	pen=self
	for k in panes:panes[k].used=false
	if game==null or game.circuit==null:
		draw_rect(Rect2(Vector2.ZERO,size),Color("05080a"))
		logo(Vector2(size.x*.5-150.,size.y*.5-10.),1.)
		word(Vector2(size.x*.5,size.y*.5+78.),"HAZIRLANIYOR",13,DIM,1)
		return
	match game.mode:
		"menu":
			if game.page=="home":draw_home()
			elif game.page=="sky":draw_sky()
			elif game.page=="net":draw_net()
			elif game.page=="room":draw_room()
			else:draw_menu()
		"garage":
			if game.page=="cars":draw_cars()
			else:draw_garage()
		"settings":draw_settings()
		"grid","drive":
			draw_drive()
			if game.leaf:
				hot.clear()
				draw_pause()
		"pause":
			draw_drive()
			hot.clear()
			draw_pause()
		"end":draw_end()
	for k in panes:
		if not panes[k].used and panes[k].visible:panes[k].visible=false
	if field!=null and field.visible!=(game.mode=="menu" and game.page=="net"):
		field.visible=not field.visible
		if field.visible:field.text=game.net.my_name()
		else:field.release_focus()

# Yana yatmış yazı ve altında bordür. p: üst satırın tabanı; in_: 0..1 yerine kayar.
func logo(p:Vector2,in_:float):
	var a=smoothstep(0.,.7,in_)
	p.x-=60.*(1.-a)*(1.-a)
	draw_set_transform_matrix(Transform2D(Vector2(1.,0.),Vector2(-.22,1.),p))
	word(Vector2.ZERO,"APEX:",76,Color(WHITE,a))
	word(Vector2(0.,46.),"SIDEWAYS",49,Color(GOLD,a))
	var w=wide_of("SIDEWAYS",49)
	for i in 14:
		if i/14.<in_*1.2:draw_rect(Rect2(i*w/14.,58.,w/14.+.5,8.),RED if i%2==0 else WHITE)
	draw_set_transform_matrix(Transform2D.IDENTITY)

# Ana menü: solda logo ve düğmeler, sağda süren yarış.
func draw_home():
	var dark=Color(.012,.035,.05,.9)
	var none=Color(dark,0.)
	draw_polygon([Vector2.ZERO,Vector2(560.,0.),Vector2(440.,size.y),Vector2(0.,size.y)],[dark,none,none,dark])
	logo(Vector2(76.,100.),opened*1.6)
	purse(Vector2(size.x-70.,34.))
	var rows=[[Rect2(70.,186.,308.,52.),"play_race","YARIŞ",21],[Rect2(70.,246.,149.,42.),"play_drift","DRİFT PUANI",15],[Rect2(229.,246.,149.,42.),"play_free","SERBEST",15],[Rect2(70.,296.,308.,42.),"net_open","BİRLİKTE OYNA",15],[Rect2(70.,346.,149.,42.),"garage","GARAJ",15],[Rect2(229.,346.,149.,42.),"settings","AYARLAR",15]]
	for i in rows.size():
		var r=rows[i]
		# Satırlar sırayla girer; aynı satırdakiler birlikte, yoksa üst üste binerler.
		var late=1.-smoothstep(0.,.3,opened-.08-[0,1,1,2,3,3][i]*.07)
		btn(Rect2(r[0].position-Vector2(late*late*420.,0.),r[0].size),r[1],r[2],r[3],i==0)
	var won=0
	var stars=0
	for t in Tracks.LIST:won+=int(int(game.store.d.places.get(t.id,9))==1)
	stars=gate().stars
	var x=size.x-70.
	frame(Rect2(x-172.,size.y-86.,172.,46.),Color(GLASS,.72),RIM,14)
	for k in 2:
		var c=x-129.+k*86.
		label(Vector2(c,size.y-66.),["BİRİNCİLİK","YILDIZ"][k],10,DIM,1)
		label(Vector2(c,size.y-48.),["%d/%d"%[won,Tracks.LIST.size()],"%d/%d"%[stars,Tracks.LIST.size()*6]][k],15,GOLD if [won,stars][k]>0 else WHITE,1)

func purse(p:Vector2):
	var t=cash(game.store.d.money)
	var w=wide_of(t,16)+26.
	frame(Rect2(p.x-w,p.y,w,30.),GLASS,RIM,13)
	label(p+Vector2(-13.,20.),t,16,GOLD,2)

const MODES:=[["race","YARIŞ","3 rakip"],["drift","DRİFT","tek başına"],["free","SERBEST","süre yok"]]

# --- Birlikte oynamak (race/net.gd) -----------------------------------------------------------
# Oyuncunun adı yazılan kutu; telefonun klavyesini kendisi açar.
var field:LineEdit=null
func name_field():
	field=LineEdit.new()
	field.max_length=12
	field.position=Vector2(134.,72.)
	field.size=Vector2(190.,34.)
	field.add_theme_font_override("font",font)
	field.add_theme_font_size_override("font_size",15)
	field.add_theme_color_override("font_color",WHITE)
	var s=StyleBoxFlat.new()
	s.bg_color=Color(GLASS,.8)
	s.border_color=RIM
	s.set_border_width_all(1)
	s.set_corner_radius_all(12)
	s.content_margin_left=12.
	for k in ["normal","focus"]:field.add_theme_stylebox_override(k,s)
	field.visible=false
	add_child(field)
	move_child(curtain,-1)
	field.text_changed.connect(func(t):
		game.store.d.name=game.net.clean(t) if t.strip_edges()!="" else "")
	field.text_submitted.connect(func(_t):field.release_focus())
	field.focus_exited.connect(func():
		field.text=game.net.my_name()
		game.store.keep())

func draw_net():
	draw_rect(Rect2(Vector2.ZERO,size),Color(.01,.03,.045,.55))
	if field==null:name_field()
	var x=70.
	word(Vector2(x,56.),"BİRLİKTE OYNA",27,WHITE)
	label(Vector2(x,94.),"ADIN",12,DIM)
	var net=game.net
	var wide=size.x-2.*x
	var box=Rect2(x,118.,wide,size.y-118.-82.)
	frame(box,Color(GLASS,.5),RIM,16)
	var ips=net.rooms.keys()
	if ips.is_empty():
		var c=box.get_center()
		var busy=net.role=="knock"
		label(c+Vector2(0.,-18.),"Odaya bağlanıyor" if busy else "Aynı Wi-Fi'daki odalar aranıyor"+".".repeat(int(clock*2.)%4),15,WHITE,1)
		if not busy:
			label(c+Vector2(0.,6.),"Biri oda kursun, ötekiler burada görüp katılsın. En çok 4 kişi.",12,DIM,1)
			if net.quiet>8.:label(c+Vector2(0.,28.),"Görünmüyorsa: iki telefon aynı Wi-Fi'da mı? Ayarlar > Gizlilik > Yerel Ağ'da oyun açık mı?",11,GOLD,1)
	for i in mini(4,ips.size()):
		var o=net.rooms[ips[i]]
		var r=Rect2(box.position.x+10.,box.position.y+10.+i*48.,wide-20.,42.)
		frame(r,GLASS,RIM,12)
		label(r.position+Vector2(16.,18.),o.name+" odası",14,WHITE)
		label(r.position+Vector2(16.,34.),"%s · %s"%[Tracks.LIST[o.track].name,mode_name(o.mode)],11,DIM)
		label(Vector2(r.end.x-150.,r.position.y+27.),"%d/%d kişi"%[o.n,net.SEATS],12,WHITE,2)
		var why="" if o.same else "SÜRÜM FARKLI"
		if why=="" and o.busy:why="YARIŞTA"
		if why=="" and o.n>=net.SEATS:why="DOLU"
		btn(Rect2(r.end.x-134.,r.position.y+5.,126.,32.),"net_join_"+ips[i],why if why!="" else ("..." if net.role=="knock" else "KATIL"),13,why=="",why=="" and net.role=="seek")
	btn(Rect2(x,size.y-68.,120.,48.),"net_close","GERİ",15)
	btn(Rect2(size.x-x-212.,size.y-68.,212.,48.),"net_make","ODA KUR",18,true,net.role!="knock")

static func mode_name(id:String)->String:
	for m in MODES:
		if m[0]==id:return m[1]
	return ""

func draw_room():
	draw_rect(Rect2(Vector2.ZERO,size),Color(.01,.03,.045,.55))
	var net=game.net
	var x=70.
	var host=net.role=="host"
	var boss=net.person(0)
	word(Vector2(x,56.),"ODA" if boss==null else big(boss.name)+" ODASI",25,WHITE)
	# Solda oyuncular.
	var wide=(size.x-2.*x-16.)*.56
	for i in net.SEATS:
		var r=Rect2(x,74.+i*64.,wide,57.)
		if i>=net.people.size():
			frame(r,Color(.02,.05,.065,.45),RIM,13)
			var bot=net.bots and game.store.d.mode=="race"
			label(r.get_center()+Vector2(0.,5.),"BOT RAKİP" if bot else "BOŞ",13,DIM,1)
			continue
		var p=net.people[i]
		var mine=p.id==net.my_id
		frame(r,Color(.05,.13,.17,.92) if mine else GLASS,GOLD if mine else RIM,13)
		var tex=face(p.car)
		if tex!=null:draw_texture_rect(tex,Rect2(r.position+Vector2(8.,2.),Vector2(106.,53.)),false)
		draw_rect(Rect2(r.position+Vector2(120.,14.),Vector2(5.,30.)),Shop.colour(p.car,p.paint))
		label(r.position+Vector2(134.,25.),p.name,15,GOLD if mine else WHITE)
		label(r.position+Vector2(134.,43.),Shop.car(p.car).name,11,DIM)
		var state="YARIŞTA" if p.away else ("KURAN" if p.id==0 else ("HAZIR" if p.ready else "BEKLİYOR"))
		label(Vector2(r.end.x-14.,r.position.y+34.),state,12,TEAL if p.ready and not p.away else DIM,2)
	# Sağda odanın seçimi; kuran basınca değiştirir.
	var rx=x+wide+16.
	var rw=size.x-x-rx
	var i=int(game.store.d.track)
	var t=Tracks.LIST[i]
	var r=Rect2(rx,74.,rw,121.)
	frame(r,GLASS,RIM,13)
	draw_outline(game.shape(i),Rect2(r.position+Vector2(rw-134.,16.),Vector2(118.,72.)),GOLD,2.2)
	label(r.position+Vector2(14.,20.),"PİST",10,DIM)
	label(r.position+Vector2(14.,42.),t.name,fit(t.name,16,rw-160.),WHITE)
	label(r.position+Vector2(14.,62.),mode_name(game.store.d.mode)+("" if game.store.d.mode=="free" else (" · %d tur"%t.laps if not t.get("sprint",false) else " · Tek yön")),12,GOLD)
	var now=outlook()
	label(r.position+Vector2(14.,82.),now,fit(now,11,rw-160.),DIM)
	if host:
		label(r.position+Vector2(14.,108.),"Değiştirmek için dokun",10,GOLD)
		hot.append([r,"net_tracks"])
	elif not game.store.open(i):label(r.position+Vector2(14.,108.),"Sende kilitli, odada sürebilirsin",10,TEAL)
	r=Rect2(rx,202.,rw,44.)
	btn(r,"garage","ARABANI SEÇ",14)
	r=Rect2(rx,253.,rw,44.)
	if game.store.d.mode=="race":
		frame(r,GLASS,RIM,13)
		label(r.position+Vector2(14.,27.),"Boş yerlere bot",13,WHITE)
		label(Vector2(r.end.x-14.,r.position.y+27.),"AÇIK" if net.bots else "KAPALI",13,TEAL if net.bots else DIM,2)
		if host:hot.append([r,"net_bots"])
	label(Vector2(rx,316.),"Odada para kazanılır; yıldız yalnız tek başına.",fit("Odada para kazanılır; yıldız yalnız tek başına.",11,rw),DIM)
	btn(Rect2(x,size.y-68.,150.,48.),"net_leave","ODADAN ÇIK",14)
	var go=Rect2(size.x-x-212.,size.y-68.,212.,48.)
	var me=net.mine()
	if host:
		var ready_=net.all_ready()
		if not ready_:label(Vector2(go.position.x-14.,go.get_center().y+5.),"Herkes hazır olunca başlar",12,DIM,2)
		btn(go,"net_begin","BAŞLAT",19,ready_,ready_)
	elif me!=null:btn(go,"net_ready","VAZGEÇ" if me.ready else "HAZIRIM",19,not me.ready)

# Ötekilerin adı arabasının üstünde.
func draw_tags(me):
	for o in game.racers:
		if o==me or o.far==null:continue
		var p=game.camera.unproject_position(o.car.global_position+Vector3(0.,2.1,0.))
		if p.x<40. or p.x>size.x-40. or p.y<16. or p.y>size.y-20.:continue
		word(p,o.name,11,Color(WHITE,.9),1)

# Drift ve serbestte odadakiler; driftte ortak toplam da.
func draw_table(me):
	var x=70.
	var drift=game.play=="drift"
	var rows=game.order
	plate(Rect2(x-12.,18.,206.,(62. if drift else 34.)+17.*rows.size()))
	var y=38.
	if drift:
		var all=0
		for o in rows:all+=o.points
		word(Vector2(x,y),"ORTAK PUAN",11,DIM)
		word(Vector2(x+178.,y),leg(me),11,WHITE,2)
		word(Vector2(x,y+26.),num(all),25,GOLD)
		y+=50.
	else:
		word(Vector2(x,y),"SERBEST",12,DIM)
		y+=20.
	for o in rows:
		draw_rect(Rect2(x,y-9.,4.,11.),o.paint)
		word(Vector2(x+10.,y),o.name,11,GOLD if o==me else Color(WHITE,.85))
		word(Vector2(x+178.,y),num(o.points) if drift else "%d km/sa"%int(o.sim.v.length()*3.6),11,Color(WHITE,.85),2)
		y+=17.

func draw_net_end(e):
	var net=game.net
	var r=panel(560.,330.)
	var p=r.position
	var race=e.play=="race"
	var over=net.everyone_done()
	var place=game.me.place
	word(p+Vector2(280.,44.),["BİRİNCİ!","İKİNCİ","ÜÇÜNCÜ","DÖRDÜNCÜ"][place-1] if game.order.size()>1 else "TAMAMLANDI",24,GOLD,1)
	var all=0
	for i in game.order.size():
		var o=game.order[i]
		var y=p.y+74.+i*32.
		all+=o.points
		frame(Rect2(p.x+32.,y,330.,27.),Color(GOLD,.2) if o==game.me else Color(1.,1.,1.,.05),RIM,9)
		label(Vector2(p.x+44.,y+19.),str(i+1),14,GOLD)
		draw_rect(Rect2(p.x+66.,y+8.,5.,11.),o.paint)
		label(Vector2(p.x+80.,y+19.),o.name,13,WHITE)
		var what=(time(o.finish) if o.done else "yolda") if race else num(o.points)+("" if o.done else " …")
		label(Vector2(p.x+350.,y+19.),what,13,Color(WHITE,.85),2)
	if not race:
		label(p+Vector2(32.,224.),"Ortak puan",12,DIM)
		label(p+Vector2(362.,226.),num(all),20,GOLD,2)
	var x=p.x+384.
	var facts=[["Kazanç","+"+cash(e.pay),GOLD],["En iyi tur",time(e.best),TEAL if e.record else WHITE],["Drift","%d m"%int(e.drift),WHITE]]
	for i in 3:
		label(Vector2(x,p.y+88.+i*46.),facts[i][0],11,DIM)
		label(Vector2(x,p.y+108.+i*46.),facts[i][1],17,facts[i][2])
	if e.record:label(Vector2(x,p.y+222.),"YENİ REKOR",12,TEAL)
	if not over:label(p+Vector2(32.,290.),"Yolda olanlar var, bekleniyor",12,DIM)
	var end=net.role=="host" and not over
	btn(Rect2(p+Vector2(316.,262.),Vector2(212.,46.)),"menu","HERKES İÇİN BİTİR" if end else "ODAYA DÖN",15,not end)

# --- Raflar: pist ve araba galerileri. Üstte süzgeç, altında parmakla kayan kartlar. ---------
var sifted:={"tracks":"","cars":""}
# Süzgeç değişince liste baştan başlar.
func sift(what:String,by:String):
	sifted[what]=by
	if panes.has(what):
		panes[what].at=0.
		panes[what].speed=0.
	if what=="cars":kept={}

# Sayfa açılınca seçili kart görünsün.
func settle(what:String):
	if not what in ["tracks","cars"]:return
	var list=track_row() if what=="tracks" else row().map(func(c):return c.id)
	var at=list.find(game.store.d.track if what=="tracks" else game.show)
	if at<0:
		sift(what,"")
		list=track_row() if what=="tracks" else row().map(func(c):return c.id)
		at=list.find(game.store.d.track if what=="tracks" else game.show)
	var p=pane(what,shelf_box(),shelf_long(list.size()),false,Callable())
	p.used=false
	p.visible=false
	p.speed=0.
	p.at=clampf((int(at/4.)-1)*(CARD+10.),0.,p.most)

const CARD:=102.
func shelf_box()->Rect2:return Rect2(66.,112.,size.x-132.,size.y-112.-78.)
func shelf_long(n:int)->float:return ceili(n/4.)*(CARD+10.)-4.
# Kaçıncı kart nerede; görünmüyorsa boş.
func card_at(p:Pane,k:int)->Rect2:
	var w=(p.size.x-8.-30.)/4.
	var r=Rect2(p.position.x+4.+(k%4)*(w+10.),p.position.y+3.+int(k/4.)*(CARD+10.)-p.at,w,CARD)
	return r if r.intersects(Rect2(p.position,p.size)) else Rect2()

# Nerede olduğunu gösteren ince çubuk.
func slider(p:Pane):
	if p.most<=0.:return
	var tall=p.size.y*p.size.y/(p.size.y+p.most)
	var y=p.position.y+(p.size.y-tall)*clampf(p.at/p.most,0.,1.)
	draw_rect(Rect2(p.position.x+p.size.x+5.,p.position.y,3.,p.size.y),Color(1.,1.,1.,.1))
	draw_rect(Rect2(p.position.x+p.size.x+5.,y,3.,tall),Color(GOLD,.8))

# chips: [değer, yazı, sayı].
func draw_sieve(what:String,id:String,chips:Array):
	var wide=[]
	var long=0.
	for c in chips:
		wide.append(wide_of(c[1],11)+wide_of(str(c[2]),10)+29.)
		long+=wide[-1]+6.
	pane(what+"_sieve",Rect2(66.,72.,size.x-132.,34.),long+2.,true,func(p):
		var x=p.position.x+4.-p.at
		for i in chips.size():
			var c=chips[i]
			var r=Rect2(x,p.position.y+3.,wide[i],28.)
			x+=wide[i]+6.
			if not r.intersects(Rect2(p.position,p.size)):continue
			var on=sifted[what]==c[0]
			frame(r,Color(GOLD,.94) if on else (Color(GOLD,.3) if pressed==id+c[0] else Color(GLASS,.72)),RIM,12)
			label(Vector2(r.position.x+11.,r.position.y+18.5),c[1],11,INK if on else WHITE)
			label(Vector2(r.end.x-11.,r.position.y+18.5),str(c[2]),10,Color(INK,.65) if on else DIM,2)
			touchable(r,id+c[0]))

# Hangi pistler açık, kaç yıldız var: sayfa açılırken bir kez sayılır, her karede değil.
var gates:={}
func gate()->Dictionary:
	if gates.is_empty():gates={"open":game.store.open_all(),"stars":game.store.stars(),"by":null,"row":[]}
	return gates
func track_row()->Array:
	var by=sifted.tracks
	if gate().by!=by:
		gates.row=track_sort(by)
		gates.by=by
	return gates.row
func track_sort(by:String)->Array:
	var out=range(Tracks.LIST.size())
	if by=="open":out=out.filter(func(i):return i in gate().open)
	elif by!="":out=out.filter(func(i):return Tracks.LIST[i].place==by)
	# Açılış sırasıyla.
	out.sort_custom(func(a,b):return Tracks.LIST[a].need<Tracks.LIST[b].need if Tracks.LIST[a].need!=Tracks.LIST[b].need else a<b)
	return out

func badge(p:Vector2)->float:
	var t="%d"%gate().stars
	var w=wide_of(t,16)+44.
	frame(Rect2(p.x-w,p.y,w,30.),GLASS,RIM,13)
	star(Vector2(p.x-w+17.,p.y+15.5),7.5,GOLD)
	label(p+Vector2(-13.,20.),t,16,WHITE,2)
	return w

func purse_wide()->float:return wide_of(cash(game.store.d.money),16)+26.

func padlock(c:Vector2,k:float,col:Color):
	pen.draw_arc(c+Vector2(0.,-4.)*k,5.*k,PI,TAU,14,col,2.4*k,true)
	pen.draw_rect(Rect2(c+Vector2(-7.5,-4.)*k,Vector2(15.,11.)*k),col)

func draw_menu():
	draw_rect(Rect2(0.,0.,size.x,size.y),Color(.01,.03,.045,.5))
	var x=70.
	word(Vector2(x,56.),"PİSTLER",27,WHITE)
	purse(Vector2(size.x-70.,30.))
	badge(Vector2(size.x-78.-purse_wide(),30.))
	# Kipler.
	for i in 3:
		var m=MODES[i]
		var r=Rect2(x+142.+i*110.,27.,104.,38.)
		var on=game.store.d.mode==m[0]
		frame(r,Color(.05,.13,.17,.9) if on else GLASS,GOLD if on else RIM,13,2 if on else 1)
		label(Vector2(r.get_center().x,r.position.y+18.),m[1],12,GOLD if on else WHITE,1)
		label(Vector2(r.get_center().x,r.position.y+30.),(("%d tur · "%game.track_data().laps if not game.track_data().get("sprint",false) else "Tek yön · ") if m[0]!="free" else "")+(m[2] if not game.net.on() else ["hep birlikte","puan yarışı","süre yok"][i]),9,DIM,1)
		hot.append([r,"mode_"+m[0]])
	if not gate().has("chips"):
		gates.chips=[["","TÜMÜ",Tracks.LIST.size()],["open","AÇIK",gates.open.size()]]
		for e in Tracks.PLACES:
			var n=Tracks.LIST.filter(func(t):return t.place==e[0]).size()
			if n>0:gates.chips.append([e[0],e[1],n])
	draw_sieve("tracks","env_",gates.chips)
	var list=track_row()
	slider(pane("tracks",shelf_box(),shelf_long(list.size()),false,func(p):
		for k in list.size():
			var r=card_at(p,k)
			if r.size.x>0.:track_card(r,list[k])))
	btn(Rect2(x,size.y-68.,112.,48.),"home","GERİ",15)
	btn(Rect2(x+122.,size.y-68.,112.,48.),"garage","GARAJ",15)
	# Hava: menüde görünen, yarışta da olacak.
	var r=Rect2(x+244.,size.y-68.,size.x-2.*x-244.-222.,48.)
	frame(r,Color(GLASS,.72),RIM,17)
	var how=HOWS[maxi(0,HOWS.map(func(h):return h[0]).find(game.store.d.sky.how))][1]
	label(r.position+Vector2(16.,20.),"HAVA: "+how,fit("HAVA: "+how,13,r.size.x-44.),GOLD)
	var now=outlook()
	label(r.position+Vector2(16.,37.),now,fit(now,11,r.size.x-44.),WHITE)
	arrow(Vector2(r.end.x-18.,r.get_center().y),0.,DIM,.6)
	hot.append([r,"skies"])
	btn(Rect2(size.x-x-212.,size.y-68.,212.,48.),"go","ODAYA DÖN" if game.net.on() else "BAŞLA",20,true)

func track_card(r:Rect2,i:int):
	var t=Tracks.LIST[i]
	var store=game.store
	var on=store.d.track==i
	var free=i in gate().open
	var form=game.shape(i)
	frame(r,Color(.05,.13,.17,.92) if on else (GLASS if free else Color(.02,.05,.065,.66)),GOLD if on else RIM,14,2 if on else 1)
	draw_outline(form,Rect2(r.position+Vector2(14.,8.),Vector2(r.size.x-46.,40.)),GOLD if on else Color(WHITE,.6 if free else .16),2.6 if on else 1.8)
	# Zorluk: sağ üstte beş basamak.
	for k in 5:
		var h=4.+k*2.
		pen.draw_rect(Rect2(r.end.x-34.+k*5.,r.position.y+22.-h,3.5,h),Color(GOLD if k<form[2] else Color(1.,1.,1.,.4),(1. if k<form[2] else .4)*(1. if free else .45)))
	var x=r.position.x+12.
	label(Vector2(x,r.position.y+66.),t.name,fit(t.name,13,r.size.x-24.),Color(WHITE,1. if free else .6))
	label(Vector2(x,r.position.y+78.),t.about,fit(t.about,9,r.size.x-24.),DIM)
	if not free:
		padlock(r.position+Vector2((r.size.x-18.)*.5,30.),1.15,Color(WHITE,.8))
		star(Vector2(x+6.,r.position.y+90.),6.,GOLD)
		label(Vector2(x+16.,r.position.y+94.),"%d yıldızda açılır"%t.need,11,GOLD)
		touchable(r,"track%d"%i)
		return
	if not store.driven(t.id) and t.need>0:
		frame(Rect2(r.end.x-50.,r.position.y+29.,40.,16.),Color(TEAL,.92),Color(0.,0.,0.,0.),7)
		label(Vector2(r.end.x-30.,r.position.y+41.),"YENİ",10,INK,1)
	# Yarışın ve drift puanının yıldızları.
	for g in 2:
		var got=[store.race_stars(t.id),store.drift_stars(t.id)][g]
		var at=x+g*78.
		label(Vector2(at,r.position.y+93.),["Yarış","Drift"][g],9,DIM)
		for j in 3:star(Vector2(at+32.+j*12.,r.position.y+90.),5.2,GOLD if j<got else Color(1.,1.,1.,.16))
	# Seçili pistte bu havanın yolu, ötekilerde her zamanki yol.
	var best=store.d.laps.get(Skies.record(t,game.sky.recipe) if on else t.id,0.)
	if best>0.:label(Vector2(r.end.x-11.,r.position.y+38.),time(best),10,TEAL,2)
	touchable(r,"track%d"%i)

const HOWS:=[["track","PİSTE ÖZEL","Pistin kendi iklimi"],["random","RASTGELE","Her yarış başka"],["manual","ELLE","Ben seçerim"]]

# "Yağmur · 14° · Islak yol"
func outlook()->String:return "%s · %d° · %s"%[game.sky.name(),game.sky.degrees(),Skies.ROADS[game.sky.recipe["class"]]]

func pick(r:Rect2,id:String,text:String,px:int,on:bool,bright:=true):
	frame(r,Color(.05,.13,.17,.9) if on else GLASS,GOLD if on else RIM,mini(12,int(r.size.y*.4)),2 if on else 1)
	label(r.get_center()+Vector2(0.,px*.36),text,fit(text,px,r.size.x-12.),GOLD if on else Color(WHITE,1. if bright else .55),1)
	touchable(r,id)

# Hava seçimi. Sağda seçilen havanın kendisi görünür.
func draw_sky():
	var dark=Color(.012,.035,.05,.9)
	draw_polygon([Vector2.ZERO,Vector2(700.,0.),Vector2(600.,size.y),Vector2(0.,size.y)],[dark,Color(dark,0.),Color(dark,0.),dark])
	var x=70.
	var w=470.
	word(Vector2(x,46.),"HAVA",26,WHITE)
	word(Vector2(x+w,44.),outlook(),14,GOLD,2)
	var set=game.store.d.sky
	var of=game.sky.recipe
	var mine=set.how=="manual"
	for i in 3:
		var r=Rect2(x+i*(w+8.)/3.,60.,(w-16.)/3.,46.)
		var on=set.how==HOWS[i][0]
		frame(r,Color(.05,.13,.17,.9) if on else GLASS,GOLD if on else RIM,14,2 if on else 1)
		label(r.position+Vector2(14.,21.),HOWS[i][1],13,GOLD if on else WHITE)
		label(r.position+Vector2(14.,36.),HOWS[i][2],10,DIM)
		hot.append([r,"how_"+HOWS[i][0]])
	for i in Skies.SKIES.size():
		var s=Skies.SKIES[i]
		pick(Rect2(x+(i%4)*(w+8.)/4.,116.+int(i/4.)*36.,(w-24.)/4.,30.),"sky_"+s.id,s.name,12,of.sky==s.id,mine)
	for i in 5:pick(Rect2(x+i*(w+8.)/5.,268.,(w-32.)/5.,30.),"hour_%d"%i,Skies.HOURS[i][0],12,mine and int(set.hour)==i,mine)
	var season=int(of.season)
	# Kar ve ayaz kışı, sıcak yazı kendisi seçer.
	var fixed=Skies.SKIES[Skies.index(of.sky)].has("season")
	for i in 4:pick(Rect2(x+i*(w+8.)/4.,304.,(w-24.)/4.,30.),"season_%d"%i,Skies.SEASONS[i],12,season==i,mine and not fixed)
	btn(Rect2(x,size.y-66.,128.,46.),"to_tracks","GERİ",16)
	btn(Rect2(x+w-200.,size.y-66.,200.,46.),"go","ODAYA DÖN" if game.net.on() else "BAŞLA",18,true)

func fit(t:String,px:int,w:float)->int:
	while px>8 and wide_of(t,px)>w:px-=1
	return px

func draw_outline(shape:Array,r:Rect2,col:Color,wide:float):
	var pts:PackedVector2Array=shape[0]
	var box:Rect2=shape[1]
	var k=minf(r.size.x/box.size.x,r.size.y/box.size.y)
	var at=r.get_center()-box.get_center()*k
	var line=Transform2D(0.,Vector2(k,k),0.,at)*pts
	pen.draw_polyline(line,Color(0.,.02,.03,.5*col.a),wide+3.,true)
	pen.draw_polyline(line,col,wide,true)
	if shape.size()>3 and shape[3]:
		# Başı yeşil, sonu kırmızı.
		pen.draw_circle(line[0],wide*1.2,Color(TEAL,col.a))
		pen.draw_circle(line[-1],wide*1.2,Color(RED,col.a))
	else:pen.draw_circle(line[0],wide*1.2,RED)

func draw_garage():
	var d=game.store.d
	var car=game.show
	word(Vector2(70.,52.),"GARAJ",28,WHITE)
	purse(Vector2(size.x-70.,28.))
	var owned=game.store.has(car)
	var c=Shop.car(car)
	# Solda arabanın kendisi.
	var box=Rect2(70.,74.,250.,178.)
	frame(box,GLASS,RIM,13)
	label(box.position+Vector2(14.,21.),c.brand.to_upper(),10,GOLD)
	label(box.position+Vector2(14.,43.),c.name,19,WHITE)
	label(Vector2(box.end.x-13.,box.position.y+21.),("SENİN" if car in d.cars else "DENEME") if owned else cash(c.price),12,TEAL if owned else GOLD,2)
	grade_mark(Vector2(box.end.x-23.,box.position.y+40.),car,12)
	label(box.position+Vector2(14.,60.),c.note,10,DIM)
	var m=Shop.Makes.kind(car)
	var traits=Shop.traits(car)
	for i in traits.size():
		var y=box.position.y+76.+i*17.
		label(Vector2(box.position.x+14.,y+8.),traits[i][0],10,DIM)
		draw_rect(Rect2(box.position.x+62.,y+1.,box.size.x-76.,6.),Color(1.,1.,1.,.13))
		draw_rect(Rect2(box.position.x+62.,y+1.,(box.size.x-76.)*traits[i][1],6.),GOLD)
	var engine=m.get("motor","1.8 dört silindir")
	label(Vector2(box.position.x+14.,box.end.y-27.),engine,10,WHITE)
	label(Vector2(box.position.x+14.,box.end.y-12.),"%s · %d kg"%[{"fr":"Arkadan itiş","rr":"Motoru arkada, arkadan itiş","mr":"Motoru ortada, arkadan itiş","ff":"Önden çekiş","awd":"Dört çeker"}[m.get("drive","fr")],m.kg],10,DIM)
	# Renkler; ilki fabrikanınki.
	label(Vector2(70.,273.),"RENK",11,DIM)
	var paints=range(0 if c.own=="" else -1,Shop.PAINTS.size())
	for k in paints.size():
		var at=Vector2(81.+(k%9)*25.,291.+int(k/9.)*25.)
		draw_circle(at,9.,Shop.colour(car,paints[k]),true,-1.,true)
		if game.store.paint(car)==paints[k]:draw_arc(at,11.5,0.,TAU,28,GOLD,2.,true)
		hot.append([Rect2(at-Vector2(11.,11.),Vector2(22.,22.)),"paint%d"%paints[k]])
	# Altta öncekine ve sonrakine geçiş.
	var mid=(320.+size.x-280.)*.5
	var row_=row()
	btn(Rect2(mid-34.,size.y-68.,52.,46.),"last","‹",22)
	btn(Rect2(mid+82.,size.y-68.,52.,46.),"next","›",22)
	label(Vector2(mid+50.,size.y-45.),"%d / %d"%[spot(row_)+1,row_.size()],13,WHITE,1)
	label(Vector2(mid+50.,size.y-31.),"" if sifted.cars=="" else ("SENİN" if sifted.cars=="own" else Shop.Cars.CLASSES[sifted.cars]),fit(Shop.Cars.CLASSES.get(sifted.cars,"SENİN"),9,60.),DIM,1)
	btn(Rect2(200.,size.y-68.,164.,46.),"all_cars","TÜM ARABALAR",14)
	# Sağda yükseltmeler.
	var x=size.x-280.
	for i in Shop.UPS.size():
		var u=Shop.UPS[i]
		var level=game.store.ups(car)[i]
		var r=Rect2(x,74.+i*62.,210.,54.)
		frame(r,GLASS,RIM,13)
		label(r.position+Vector2(14.,22.),u[0],14,WHITE)
		for k in 3:draw_rect(Rect2(r.position+Vector2(14.+k*22.,33.),Vector2(18.,6.)),GOLD if k<level else Color(1.,1.,1.,.16))
		if level<3:btn(Rect2(r.end.x-92.,r.position.y+11.,82.,32.),"up%d"%i,cash(Shop.cost(i,level,car)),12,false,owned and d.money>=Shop.cost(i,level,car))
		else:label(Vector2(r.end.x-51.,r.position.y+32.),"TAM",13,TEAL,1)
	btn(Rect2(70.,size.y-68.,120.,46.),"menu","GERİ",15)
	if owned:btn(Rect2(size.x-280.,size.y-68.,210.,46.),"use","BUNU SÜR" if d.car!=car else "SÜRDÜĞÜN ARABA",15,d.car!=car,d.car!=car)
	else:
		btn(Rect2(size.x-280.,size.y-68.,76.,46.),"try","DENE",14)
		var short=c.price-d.money
		btn(Rect2(size.x-196.,size.y-68.,126.,46.),"buy","SATIN AL" if short<=0 else cash(short)+" eksik",14 if short<=0 else 12,short<=0,short<=0)

func grade_mark(p:Vector2,id:String,px:int):
	var g=Shop.GRADES[Shop.grade(id)]
	var r=Rect2(p-Vector2(px*.72,px*.72),Vector2(px,px)*1.44)
	frame(r,Color(.02,.05,.065,.85),Color(g[1],.9),int(px*.45),1)
	label(p+Vector2(0.,px*.36),g[0],px,g[1],1)

# Galerideki sıra; ‹ › aynı sırayla gezer.
var kept:={}
func row()->Array:
	var key=[sifted.cars,game.store.d.order,game.store.d.cars.size()]
	if kept.get("key")!=key:
		var list=Shop.shelf(sifted.cars,game.store.d.order,game.store.d.cars)
		kept={"key":key,"list":list}
	return kept.list if not kept.list.is_empty() else Shop.CARS
func spot(list:Array)->int:
	for i in list.size():
		if list[i].id==game.show:return i
	return 0

var faces:={}
# Küçük resim; ilk görünüşünde okunur, çok birikirse eskisi bırakılır.
func face(id:String)->Texture2D:
	if not faces.has(id):
		if faces.size()>40:faces.erase(faces.keys()[0])
		var path="res://art/cars/%s.png"%id
		var tex=null
		if ResourceLoader.exists(path):
			# Pikselleri büyütünce bulanmasın.
			var img=load(path).get_image()
			img.resize(img.get_width()*3,img.get_height()*3,Image.INTERPOLATE_NEAREST)
			tex=ImageTexture.create_from_image(img)
		faces[id]=tex
	return faces[id]

func draw_cars():
	draw_rect(Rect2(0.,0.,size.x,size.y),Color(.01,.03,.045,.62))
	var x=70.
	word(Vector2(x,56.),"ARABALAR",27,WHITE)
	purse(Vector2(size.x-70.,30.))
	label(Vector2(x+176.,53.),"SIRALA",10,DIM)
	for i in 3:
		var o=Shop.ORDERS[i]
		pick(Rect2(x+220.+i*78.,31.,72.,30.),"order_"+o[0],o[1],12,game.store.d.order==o[0])
	var mine=game.store.d.cars
	var list=row()
	if not kept.has("chips"):
		kept.chips=[["","TÜMÜ",Shop.CARS.size()],["own","SENİN",mine.size()]]
		for k in Shop.Cars.CLASSES:
			var n=Shop.CARS.filter(func(c):return c["class"]==k).size()
			if n>0:kept.chips.append([k,big(Shop.Cars.CLASSES[k]),n])
	draw_sieve("cars","class_",kept.chips)
	slider(pane("cars",shelf_box(),shelf_long(list.size()),false,func(p):
		for k in list.size():
			var r=card_at(p,k)
			if r.size.x>0.:car_card(r,list[k])))
	btn(Rect2(x,size.y-68.,120.,48.),"one_car","GERİ",15)
	label(Vector2(size.x-70.,size.y-38.),"Arabaların: %d / %d"%[mine.size(),Shop.CARS.size()],13,WHITE,2)

static func big(t:String)->String:return t.replace("i","İ").replace("ı","I").to_upper()

func car_card(r:Rect2,c:Dictionary):
	var own=game.store.has(c.id)
	var on=c.id==game.show
	frame(r,Color(.05,.13,.17,.92) if on else GLASS,GOLD if on else RIM,14,2 if on else 1)
	var tex=face(c.id)
	if tex!=null:pen.draw_texture_rect(tex,Rect2(r.position.x+(r.size.x-128.)*.5,r.position.y+1.,128.,64.),false)
	grade_mark(Vector2(r.end.x-18.,r.position.y+18.),c.id,11)
	var x=r.position.x+12.
	label(Vector2(x,r.position.y+76.),c.brand.to_upper(),9,GOLD)
	var tail="SÜRDÜĞÜN" if c.id==game.store.d.car else ("SENİN" if c.id in game.store.d.cars else cash(c.price))
	label(Vector2(r.end.x-12.,r.position.y+92.),tail,11,TEAL if own else (WHITE if c.price<=game.store.d.money else DIM),2)
	label(Vector2(x,r.position.y+92.),c.name,fit(c.name,14,r.size.x-34.-wide_of(tail,11)),WHITE)
	touchable(r,"car_"+c.id)

func draw_settings():
	draw_rect(Rect2(Vector2.ZERO,size),Color(.01,.03,.045,.5))
	word(Vector2(70.,66.),"AYARLAR",28,WHITE)
	var d=game.store.d
	var rows=[["pixel","Piksel görünüm","Oyundaki 80 renkli piksel resim"],["sound","Ses","Motor, lastik, çarpma"],["music","Müzik","Menüde ve yarışta"]]
	if game.store.tester:rows.append(["all","Her şey açık","Yalnız deneme sürümünde: bütün pistler ve arabalar"])
	for i in rows.size():
		var r=Rect2(70.,82.+i*60.,420.,54.)
		frame(r,GLASS,RIM,13)
		label(r.position+Vector2(16.,24.),rows[i][1],15,WHITE)
		label(r.position+Vector2(16.,42.),rows[i][2],11,DIM)
		var on=d[rows[i][0]]
		var s=Rect2(r.end.x-72.,r.position.y+14.,56.,28.)
		frame(s,Color(GOLD,.92) if on else Color(1.,1.,1.,.12),RIM,14)
		draw_circle(Vector2(s.end.x-14. if on else s.position.x+14.,s.position.y+14.),10.,INK if on else DIM,true,-1.,true)
		hot.append([r,"set_"+rows[i][0]])
	btn(Rect2(70.,size.y-76.,140.,50.),"menu","GERİ",16)

# --- Sürüş --------------------------------------------------------------------------------
func draw_drive():
	var me=game.me
	draw_gauge(me)
	draw_map()
	if game.mode=="drive" or game.mode=="pause":
		var r=Rect2(size.x-106.,20.,48.,40.)
		frame(r,GLASS,RIM,14)
		for s in [-5.,2.]:draw_rect(Rect2(r.get_center()+Vector2(s,-8.),Vector2(4.,16.)),WHITE)
		hot.append([r.grow(6.),"pause"])
	if game.net.racing:
		draw_tags(me)
		if game.play!="race":draw_table(me)
	if game.play=="race":draw_race(me)
	elif game.net.racing:pass
	elif game.play=="drift":draw_score()
	else:
		word(Vector2(70.,40.),"SERBEST" if game.trying=="" else "DENEME: "+big(Shop.car(game.trying).name),12,DIM)
		word(Vector2(70.,62.),"%d m"%int(me.drifted),20,GOLD)
	if game.play!="drift" and game.score.chain*game.score.times>40.:draw_chain(Vector2(size.x*.5,92.),false)
	if game.play!="race" and not game.score.news.is_empty() or game.play=="race" and not game.score.news.is_empty() and game.score.news[1]!=2:draw_news()
	if game.mode=="grid":draw_count()
	elif game.go>0.:word(Vector2(size.x*.5,size.y*.42),"BAŞLA!",54,Color(GOLD,minf(1.,game.go*2.)),1)
	if game.astray:btn(Rect2(size.x*.5-76.,size.y-136.,152.,42.),"back","YOLA DÖN",15,true)
	if game.wrong>1.:word(Vector2(size.x*.5,130.),"TERS YÖN",24,RED,1)
	draw_pads(me)

func draw_pads(me):
	for k in positions():
		var pos=positions()[k]
		var active=held(k)
		var gas=k=="gas"
		var turbo=k=="turbo"
		var e=extent(k)
		var ready_=me.tank>.05
		var fill=Color(GOLD,.92) if active else (Color(.23,.17,.07,.5) if gas else Color(GLASS,.42))
		if turbo:fill=Color(TEAL,.92) if active and ready_ else Color(.04,.2,.21,.5)
		var edge=Color(GOLD,.9 if active else .6) if gas or active else RIM
		if turbo:edge=Color(TEAL,.75 if ready_ else .25)
		frame(Rect2(pos-e,e*2.),fill,edge,33 if k in ["left","right"] else 17)
		var col=INK if active else (GOLD if gas else WHITE)
		match k:
			"left":arrow(pos+Vector2(-2.,0.),PI,col,1.25)
			"right":arrow(pos+Vector2(2.,0.),0.,col,1.25)
			"gas":
				arrow(pos+Vector2(0.,-14.),-PI*.5,col,.8)
				label(pos+Vector2(0.,16.),"GAZ",17,col,1)
			"reverse":
				label(pos+Vector2(0.,1.),"FREN",14,col,1)
				label(pos+Vector2(0.,16.),"GERİ",10,Color(col,.75),1)
			"brake":
				var ring=INK if active else Color("ff7a4d")
				draw_arc(pos+Vector2(0.,-7.),8.5,0.,TAU,28,ring,1.8,true)
				label(pos+Vector2(0.,-3.),"P",11,ring,1)
				label(pos+Vector2(0.,17.),"EL FRENİ",10,col,1)
			"turbo":
				var c=INK if active and ready_ else (TEAL if ready_ else DIM)
				label(pos+Vector2(0.,3.),"TURBO",13,c,1)
				bar(Rect2(pos+Vector2(-24.,10.),Vector2(48.,5.)),me.tank,c)

func draw_gauge(me):
	var sim=me.sim
	var c=Vector2(size.x*.5,size.y-38.)
	var reverse=sim.forward_speed< -.5
	var text=str(roundi(sim.v.length()*3.6))
	var w=wide_of(text,30)
	word(c+Vector2(0.,10.),text,30,WHITE,1)
	word(c+Vector2(w*.5+6.,10.),"km/sa",10,Color(WHITE,.8))
	word(c+Vector2(-w*.5-19.,10.),"R" if reverse else ("D" if sim.GEAR_TOP.size()==1 else str(sim.gear+1)),16,WHITE if reverse else GOLD)
	var rev=clampf((sim.rpm-sim.IDLE)/(sim.REDLINE-sim.IDLE),0.,1.)
	draw_rect(Rect2(c+Vector2(-52.,17.),Vector2(104.,4.)),Color(.03,.09,.12,.55))
	draw_rect(Rect2(c+Vector2(-51.,18.),Vector2(102.*rev,2.)),Color("ff7a4d") if rev>.86 else GOLD)
	if sim.damage>.12:
		word(Vector2(c.x-50.,c.y-24.),"Kaporta",10,RED if sim.damage>.7 else WHITE)
		bar(Rect2(c.x-2.,c.y-30.,54.,4.),1.-sim.damage,RED if sim.damage>.7 else TEAL)

func draw_map():
	var shape=game.shape(game.store.d.track)
	var r=Rect2(size.x-250.,18.,128.,86.)
	var box:Rect2=shape[1]
	var k=minf(r.size.x/box.size.x,r.size.y/box.size.y)
	var at=Vector2(r.end.x-box.size.x*k*.5,r.position.y+box.size.y*k*.5)-box.get_center()*k
	var line=Transform2D(0.,Vector2(k,k),0.,at)*(shape[0] as PackedVector2Array)
	draw_polyline(line,Color(.02,.07,.09,.55),6.5,true)
	draw_polyline(line,Color(WHITE,.8),2.2,true)
	for i in range(game.racers.size()-1,-1,-1):
		var o=game.racers[i]
		if o!=game.me and not game.rivals_on:continue
		var p=o.sim.p*k+at
		draw_circle(p,5. if o==game.me else 4.,INK,true,-1.,true)
		draw_circle(p,3.8 if o==game.me else 2.8,GOLD if o==game.me else o.paint.lightened(.15),true,-1.,true)

# Karda ve sahilde yazılar okunsun diye.
func plate(r:Rect2):draw_style_box(plated,r)
var plated:=soft_plate()
static func soft_plate()->StyleBoxFlat:
	var s=StyleBoxFlat.new()
	s.bg_color=Color(.03,.08,.11,.3)
	s.set_corner_radius_all(14)
	return s

# Kaçıncı tur; başlangıcı ve bitişi ayrı yolda kalan metre.
func leg(me)->String:
	var d=game.track_data()
	if not d.get("sprint",false):return "TUR %d/%d"%[mini(me.lap+1,d.laps),d.laps]
	return "%d m"%(ceili(maxf(0.,game.circuit.track.lap-me.travel)/10.)*10)

func draw_race(me):
	var x=70.
	plate(Rect2(x-12.,18.,206.,54.+15.*game.order.size()))
	word(Vector2(x,58.),"%d"%me.place,42,GOLD if me.place==1 else WHITE)
	word(Vector2(x+wide_of(str(me.place),42)+4.,58.),"/%d"%game.racers.size(),18,Color(WHITE,.8))
	word(Vector2(x+74.,38.),leg(me),14,WHITE)
	word(Vector2(x+74.,57.),time(me.clock) if me.clock>0. else "0:00.00",14,Color(WHITE,.85))
	# Sıralama.
	var y=80.
	for o in game.order:
		var mine=o==me
		draw_rect(Rect2(x,y-9.,4.,11.),o.paint)
		word(Vector2(x+10.,y),o.name,11,GOLD if mine else Color(WHITE,.85))
		if not mine:
			var gap=(o.travel-me.travel)/maxf(9.,me.sim.v.length()) if not o.done else 0.
			word(Vector2(x+118.,y),"BİTTİ" if o.done else "%+.1f"%-gap,11,Color(WHITE,.6),2)
		y+=15.

func draw_score():
	var s=game.score
	var x=70.
	plate(Rect2(x-12.,18.,160.,128.))
	word(Vector2(x,34.),"PUAN",11,DIM)
	word(Vector2(x,62.),num(s.total),30,GOLD)
	word(Vector2(x,82.),leg(game.me),13,WHITE)
	word(Vector2(x+74.,82.),time(game.me.clock) if game.me.clock>0. else "0:00.00",13,Color(WHITE,.8))
	var goals=game.track_data().stars
	for i in 3:
		star(Vector2(x+8.,100.+i*17.),6.5,GOLD if s.total>=goals[i] else Color(1.,1.,1.,.25))
		word(Vector2(x+21.,104.+i*17.),num(goals[i]),11,Color(WHITE,.9 if s.total<goals[i] else .5))
	if s.chain>0.:draw_chain(Vector2(size.x*.5,84.),true)

func draw_chain(c:Vector2,full:bool):
	var s=game.score
	var live=1. if s.on else clampf(1.-s.since/s.LINK,0.,1.)
	var pump=1.+.05*sin(clock*22.)*float(s.on)
	word(c,num(int(s.chain/10.)*10),int((34. if full else 22.)*pump),Color(WHITE if s.on else GOLD,.55+.45*live),1)
	if full:
		word(c+Vector2(0.,24.),"%.1fx"%s.times,18,TEAL,1)
		if not s.on:bar(Rect2(c.x-40.,c.y+32.,80.,4.),live,GOLD)
	if s.on:word(c+Vector2(0.,-34. if full else -22.),"%d°"%int(rad_to_deg(absf(game.me.sim.angle))),12,Color(WHITE,.75),1)

func draw_news():
	var n=game.score.news
	var a=minf(1.,n[2]*2.5)
	word(Vector2(size.x*.5,150.-(1.5-n[2])*10.),n[0],20,Color([GOLD,TEAL,RED][n[1]],a),1)

func draw_count():
	var c=Vector2(size.x*.5,58.)
	if game.net.racing and game.net.go_at<0.:
		var late=game.net.runners.size()-game.net.loaded.size()
		frame(Rect2(c-Vector2(130.,30.),Vector2(260.,60.)),DEEP,RIM,16)
		word(c+Vector2(0.,5.),"%d oyuncu yükleniyor"%late if game.net.role=="host" and late>0 else "Ötekiler bekleniyor",14,WHITE,1)
		word(c+Vector2(0.,56.),game.track_data().name,16,WHITE,1)
		return
	# Işıklar birer birer yanar.
	var left=game.count
	frame(Rect2(c-Vector2(86.,30.),Vector2(172.,60.)),DEEP,RIM,16)
	for i in 3:
		var on=left<3.-i
		draw_circle(c+Vector2((i-1)*52.,0.),18.,RED if on else Color(.16,.05,.045),true,-1.,true)
		if on:draw_circle(c+Vector2((i-1)*52.-5.,-5.),5.,Color(1.,.75,.65,.7),true,-1.,true)
	word(c+Vector2(0.,56.),game.track_data().name,16,WHITE,1)
	if game.play=="drift":word(c+Vector2(0.,76.),"Yan git, puan topla. El freni arkayı koparır.",12,Color(WHITE,.85),1)
	elif game.play=="race":word(c+Vector2(0.,76.),"Yan gitmek turboyu doldurur.",12,Color(WHITE,.85),1)
	word(c+Vector2(0.,96. if game.play!="free" else 76.),outlook(),13,GOLD,1)

func panel(w:float,h:float)->Rect2:
	draw_rect(Rect2(Vector2.ZERO,size),Color(.01,.03,.045,.55))
	var r=Rect2((size.x-w)*.5,(size.y-h)*.5,w,h)
	frame(r,Color(.03,.085,.11,.93),RIM,20)
	return r

func draw_pause():
	var r=panel(300.,318.)
	word(r.position+Vector2(150.,42.),"DURAKLADI" if not game.net.racing else "YARIŞ SÜRÜYOR",20,WHITE,1)
	label(r.position+Vector2(150.,288.),outlook(),11,GOLD,1)
	# Karelerin süresi: telefonda ne kadar akıcı olduğu buradan okunur.
	var lines=game.meter.lines()
	for i in lines.size():label(r.position+Vector2(150.,(304. if lines.size()<2 else 300.)+i*11.),lines[i],fit(lines[i],9,280.),DIM,1)
	var rows=[["resume","DEVAM",true],["again","YENİDEN BAŞLA",false],["set_pixel","PİKSEL: "+("AÇIK" if game.store.d.pixel else "KAPALI"),false],["menu","MENÜ",false]]
	if game.trying!="":rows[3]=["garage","GARAJA DÖN",false]
	if game.net.racing:
		rows.remove_at(1)
		rows[2]=["menu","HERKES İÇİN BİTİR" if game.net.role=="host" else "YARIŞTAN ÇIK",false]
	for i in rows.size():btn(Rect2(r.position+Vector2(40.,62.+i*52.),Vector2(220.,44.)),rows[i][0],rows[i][1],15,rows[i][2])

func draw_end():
	var e=game.result
	if e.has("net"):
		draw_net_end(e)
		return
	var r=panel(560.,330.)
	var p=r.position
	word(p+Vector2(280.,44.),e.title,24,GOLD,1)
	if e.play=="race":
		for i in e.rows.size():
			var o=e.rows[i]
			var y=p.y+74.+i*32.
			frame(Rect2(p.x+32.,y,330.,27.),Color(GOLD,.2) if o.me else Color(1.,1.,1.,.05),RIM,9)
			label(Vector2(p.x+44.,y+19.),str(i+1),14,GOLD)
			draw_rect(Rect2(p.x+66.,y+8.,5.,11.),o.paint)
			label(Vector2(p.x+80.,y+19.),o.name,13,WHITE)
			label(Vector2(p.x+350.,y+19.),time(o.time) if o.time>0. else "yolda",13,Color(WHITE,.85),2)
	else:
		label(p+Vector2(40.,100.),"Toplam puan",13,DIM)
		label(p+Vector2(40.,138.),num(e.points),38,WHITE)
		label(p+Vector2(40.,170.),"En iyi zincir: "+num(e.chain),13,WHITE)
		for k in 3:star(p+Vector2(62.+k*48.,202.),18.,GOLD if k<e.stars else Color(1.,1.,1.,.14))
	if e.play=="race":
		for k in 3:star(p+Vector2(48.+k*24.,220.),9.,GOLD if k<e.stars else Color(1.,1.,1.,.14))
	if e.fresh>0:label(p+Vector2(126. if e.play=="race" else 206.,225. if e.play=="race" else 208.),"%d yeni yıldız  +%s"%[e.fresh,cash(e.gift)],13,GOLD)
	if not e.opened.is_empty():
		var news="YENİ PİST AÇILDI: "+", ".join(e.opened)
		label(p+Vector2(32.,249.),news,fit(news,13,496.),TEAL)
	var x=p.x+384.
	var facts=[["Kazanç","+"+cash(e.pay),GOLD],["En iyi tur",time(e.best),TEAL if e.record else WHITE],["Drift","%d m"%int(e.drift),WHITE]]
	for i in 3:
		label(Vector2(x,p.y+88.+i*46.),facts[i][0],11,DIM)
		label(Vector2(x,p.y+108.+i*46.),facts[i][1],17,facts[i][2])
	if e.record:label(Vector2(x,p.y+222.),"YENİ REKOR",12,TEAL)
	btn(Rect2(p+Vector2(32.,262.),Vector2(150.,46.)),"menu","MENÜ",15)
	btn(Rect2(p+Vector2(194.,262.),Vector2(150.,46.)),"garage","GARAJ",15)
	btn(Rect2(p+Vector2(356.,262.),Vector2(172.,46.)),"again","TEKRAR",16,true)
