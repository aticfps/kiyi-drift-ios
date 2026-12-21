extends Control
signal action(what:String)
var mode="home"
var music=true
var fingers={}
var steering=0.
var throttle=0.
var brake=false
var game
var font=ThemeDB.fallback_font
const INK=Color("102631")
const WHITE=Color("fff7e6")
const GOLD=Color("ffb33f")
const DARK=Color(.04,.11,.15,.85)
const TEAL=Color("85ebdc")

func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_IGNORE
	font=FontVariation.new()
	font.base_font=ThemeDB.fallback_font
	font.variation_embolden=.6

func reset_input():
	fingers.clear()
	read()

func read():
	var keys=fingers.values()
	steering=float("right" in keys)-float("left" in keys)
	throttle=float("gas" in keys)-float("reverse" in keys)
	brake="brake" in keys
	queue_redraw()

func options():
	match mode:
		"home":return [["story","HİKÂYEYE DEVAM" if game.chapter>0 and game.chapter<4 else "SON FREKANS"],["free","SERBEST SÜRÜŞ"]]
		"pause":return [["play","DEVAM ET"],["restart","ARACI TOPARLA"],["home","ANA MENÜ"]]
		"note":return [["play",game.objectives[game.stage].to_upper() if game.stage<4 else "KEŞFE DEVAM ET"],["home","ANA MENÜ"]]
	return []

func menu_rect(i):
	return Rect2(66,size.y*.5+18+i*55,256,45)

func positions():
	return {"left":Vector2(100,size.y-67),"right":Vector2(193,size.y-67),"reverse":Vector2(size.x-191,size.y-67),"gas":Vector2(size.x-98,size.y-76),"brake":Vector2(size.x-191,size.y-146)}

func at(p):
	if mode=="drive":
		if p.distance_to(Vector2(83,43))<=27:return "pause"
		for k in positions():
			var d=p-positions()[k]
			if abs(d.x)<45 and abs(d.y)<(55 if k=="gas" else 39):return k
	else:
		if Rect2(size.x-166,16,116,53).has_point(p):return "sound"
		for i in options().size():
			if menu_rect(i).has_point(p):return options()[i][0]
	return ""

func _input(e):
	if e is InputEventKey:
		if e.pressed and not e.echo:
			if e.keycode==KEY_ESCAPE and mode in ["drive","pause"]:action.emit("pause" if mode=="drive" else "play")
			if e.keycode==KEY_ENTER and mode!="drive":action.emit(options()[0][0])
		return
	var id=1000
	var down=true
	var drag=false
	if e is InputEventScreenTouch:
		id=e.index
		down=e.pressed and not e.canceled
	elif e is InputEventScreenDrag:
		id=e.index
		drag=true
	elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:down=e.pressed
	elif e is InputEventMouseMotion:drag=true
	else:return
	if not down:
		fingers.erase(id)
	elif drag:
		if not fingers.has(id):return
		var k=at(e.position)
		fingers[id]=k if k in positions() else ""
	else:
		var k=at(e.position)
		if k in positions():fingers[id]=k
		elif k!="":action.emit(k)
	read()

func box(rect,color,r=12):
	var s=StyleBoxFlat.new()
	s.bg_color=color
	s.set_corner_radius_all(r)
	draw_style_box(s,rect)

func label(p,t,px=14,col=WHITE,center=false):
	if center:p.x-=font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5
	draw_string(font,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

func arrow(p,angle,col,scale_factor=1.):
	var pts=PackedVector2Array()
	for v in [Vector2(-6,-10),Vector2(5,0),Vector2(-6,10)]:pts.append(p+v.rotated(angle)*scale_factor)
	draw_polyline(pts,col,4.,true)

func _draw():
	if not game:return
	if mode=="drive" and game.sim.p.y>125.:
		var snow=game.L.snow(game.sim.p,game.sim.winter)
		var t=game.sim.elapsed
		for i in int(snow*105.):
			var x0=fposmod(i*149.81+t*24.+11.*sin(i+t)-game.sim.p.x*7.,size.x)
			var y0=fposmod(i*57.17+t*(39.+i%27)-game.sim.p.y*7.,size.y)
			draw_circle(Vector2(x0,y0),.6+.32*(i%4),Color(1.,1.,1.,.76),true,-1.,true)
	var h=size.y*.5
	var x=size.x*.5
	if mode!="drive":
		for i in 90:
			draw_rect(Rect2(i*6,0,6.2,size.y),Color(.026,.088,.123,.93*(1.-smoothstep(28.,89.,float(i)))))
		box(Rect2(size.x-158,22,99,38),DARK,19)
		label(Vector2(size.x-108,46),"SES  AÇIK" if music else "SES  KAPALI",12,WHITE,true)
		for i in 3:draw_colored_polygon(PackedVector2Array([Vector2(68+13*i,h-146),Vector2(77+13*i,h-146),Vector2(84+13*i,h-161),Vector2(75+13*i,h-161)]),GOLD)
		label(Vector2(120,h-148),"SON FREKANS   /   01" if mode=="home" or game.story else "SERBEST SÜRÜŞ",12,GOLD)
		if mode=="home":
			label(Vector2(64,h-80),"KIYI",61)
			label(Vector2(64,h-22),"DRIFT",61,GOLD)
			label(Vector2(68,h+2),"KIYIDAN KARAKAYA’YA",12)
			label(Vector2(68,h+151),"HİKÂYE    •    KEŞİF    •    SERBEST SÜRÜŞ",12,TEAL)
		elif mode=="note":
			label(Vector2(65,h-95),game.titles[game.stage],29)
			for i in 3:label(Vector2(68,h-62+23*i),game.notes[game.stage][i],14,WHITE)
		else:
			label(Vector2(65,h-76),"MOLA",36)
			label(Vector2(68,h-39),game.L.region(game.sim.p),16,GOLD)
			label(Vector2(68,h-10),"HASAR  %d%%     /     DRİFT  %d m" % [game.sim.damage*100,game.total_slide],13)
		for i in options().size():
			var rect=menu_rect(i)
			box(rect,GOLD if i==0 else DARK)
			label(rect.position+Vector2(18,29),options()[i][1],16,INK if i==0 else WHITE)
			arrow(rect.end-Vector2(24,22),0.,INK if i==0 else WHITE,.65)
		return
	draw_circle(Vector2(83,43),23,DARK,true,-1,true)
	for dx in [-5,5]:draw_line(Vector2(83+dx,35),Vector2(83+dx,51),WHITE,4)
	box(Rect2(117,22,138,43),DARK)
	label(Vector2(130,41),"%d km/sa" % (game.sim.v.length()*3.6),14)
	label(Vector2(130,56),"HASAR  %d%%" % roundi(game.sim.damage*100),11,GOLD)
	draw_rect(Rect2(207,49,36,5),Color("55646b"))
	draw_rect(Rect2(207,49,36*(1.-game.sim.damage),5),TEAL)
	box(Rect2(size.x-261,22,200,43),DARK)
	label(Vector2(size.x-161,40),game.L.region(game.sim.p)+"  /  "+game.seasons[game.season],12,WHITE,true)
	var objective=game.objectives[game.stage] if game.story and game.stage<4 else "Serbest sürüş"
	label(Vector2(size.x-161,56),objective,12,GOLD,true)
	if game.story and game.stage<4:
		var v=game.route[game.stage]-game.sim.p
		var p=game.camera.unproject_position(game.L.xyz(game.route[game.stage],2.8))
		p=p.clamp(Vector2(108,92),size-Vector2(108,74))
		if p.y>size.y-196 and (p.x>size.x-278 or p.x<271):p.y=size.y-196
		if abs(p.x-x)<75 and abs(p.y-h)<57:p.y=h-60 if v.y<0 else h+60
		box(Rect2(p-Vector2(44,16),Vector2(88,32)),INK,16)
		arrow(p-Vector2(26,0),v.angle(),GOLD,.55)
		label(p+Vector2(8,5),"%d m"%ceil(v.length()),13,WHITE,true)
	if game.drift_length>1.:
		box(Rect2(x-63,23,126,36),INK,18)
		label(Vector2(x,46),"DRİFT  %d m"%int(game.drift_length),14,GOLD,true)
	for k in positions():
		var pos=positions()[k]
		var extent=Vector2(39,50 if k=="gas" else (29 if k=="brake" else 35))
		var active=k in fingers.values()
		box(Rect2(pos-extent,extent*2.),TEAL if active else (GOLD if k=="gas" else DARK),19)
		var col=INK if active or k=="gas" else WHITE
		if k in ["left","right"]:arrow(pos,PI if k=="left" else 0.,col,1.25)
		elif k=="gas":
			arrow(pos+Vector2(0,-11),-PI*.5,col,.8)
			label(pos+Vector2(0,20),"GAZ",16,col,true)
		elif k=="reverse":
			label(pos+Vector2(0,0),"FREN",14,col,true)
			label(pos+Vector2(0,16),"GERİ",10,col,true)
		else:label(pos+Vector2(0,5),"EL FRENİ",12,col,true)
