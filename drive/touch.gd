extends Control
signal action(what:String)
var mode="home"
var music=true
var fingers={}
var steering=0.
var throttle=0.
var brake=false
var stick=Vector2.ZERO
var stick_center=Vector2.ZERO
var stick_id=-1
var shot_id=-1
var firing=false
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
	stick=Vector2.ZERO
	stick_id=-1
	shot_id=-1
	firing=false
	read()

func read():
	var keys=fingers.values()
	steering=float("right" in keys)-float("left" in keys)
	throttle=float("gas" in keys)-float("reverse" in keys)
	brake="brake" in keys
	queue_redraw()

func options():
	match mode:
		# Story is hidden for the sandbox. Its code and save data stay; add the entry
		# back here to bring it back: ["story","HİKÂYEYE DEVAM" if game.chapter>0 and game.chapter<4 else "SON FREKANS"]
		"home":return [["free","SERBEST SÜRÜŞ"],["snow","KARDA SÜRÜŞ"]]
		"down":return [["leave","YENİDEN DENE"],["home","ANA MENÜ"]]
		"pause":return [["play","DEVAM ET"],["restart",("ARACA DÖN" if game.ambush.roam else "TEKRAR DENE") if game.ambush.active else "ARACI TOPARLA"],["home","ANA MENÜ"]]
		"note":return [["play","ARAÇTAN İN" if game.needs_foot() else game.objectives[game.stage].to_upper() if game.stage<4 else "KEŞFE DEVAM ET"],["home","ANA MENÜ"]]
	return []

func menu_rect(i):
	return Rect2(66,size.y*.5+18+i*55,256,45)

func positions():
	return {"left":Vector2(100,size.y-67),"right":Vector2(193,size.y-67),"reverse":Vector2(size.x-191,size.y-67),"gas":Vector2(size.x-98,size.y-76),"brake":Vector2(size.x-191,size.y-146)}

# Step-out button under the region panel, shown only while the car has nearly stopped.
func exit_rect():
	return Rect2(size.x-131,74,70,40)

func at(p):
	if mode=="drive":
		if p.distance_to(Vector2(83,43))<=27:return "pause"
		if game.can_walk() and exit_rect().has_point(p):return "leave"
		for k in positions():
			var d=p-positions()[k]
			if abs(d.x)<45 and abs(d.y)<(55 if k=="gas" else 39):return k
	else:
		if Rect2(size.x-301,16,130,53).has_point(p):return "pixel"
		if Rect2(size.x-166,16,116,53).has_point(p):return "sound"
		for i in options().size():
			if menu_rect(i).has_point(p):return options()[i][0]
	return ""

func _input(e):
	if e is InputEventKey:
		if e.pressed and not e.echo:
			if e.keycode==KEY_ESCAPE and mode in ["drive","foot","pause"]:action.emit("play" if mode=="pause" else "pause")
			if mode=="foot" and e.keycode in [KEY_E,KEY_ENTER] and game.ambush.can_board():action.emit("board")
			if mode=="drive" and e.keycode==KEY_E and game.can_walk():action.emit("leave")
		elif e.keycode==KEY_ENTER and mode not in ["drive","foot"]:action.emit(options()[0][0])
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
	if mode=="foot":
		foot_input(id,e.position,down,drag)
		return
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

# Panels are drawn every frame. Reuse one style per colour and corner radius.
var styles={}
func box(rect,color,r=12):
	var key=Vector4(color.r,color.g,color.b,color.a*100.+r)
	var s=styles.get(key)
	if s==null:
		s=StyleBoxFlat.new()
		s.bg_color=color
		s.set_corner_radius_all(r)
		styles[key]=s
	draw_style_box(s,rect)

func label(p,t,px=14,col=WHITE,center=false):
	if center:p.x-=font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5
	draw_string(font,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

func arrow(p,angle,col,scale_factor=1.):
	var pts=PackedVector2Array()
	for v in [Vector2(-6,-10),Vector2(5,0),Vector2(-6,10)]:pts.append(p+v.rotated(angle)*scale_factor)
	draw_polyline(pts,col,4.,true)

const MAX_FLAKES:=330
# Three depths of flakes: parallax against the ground, size, opacity, fall speed.
const FLAKE_LAYERS:=[[.78,.55,.45,.55],[.9,.85,.68,.8],[1.05,1.35,.9,1.15]]

func snow_flakes()->int:
	if mode!="drive" and mode!="foot":return 0
	return int(game.snowfall()*MAX_FLAKES)

# Falling snow is drawn flat over the view. Flakes stay put in the world as the camera
# moves, sway in the wind and fall at three depths. In pixel view they snap to the grid.
func draw_snow():
	var count=snow_flakes()
	if count==0:return
	var t=game.weather.clock
	var scale_px=size.y/720.
	var ppm=size.y/game.camera.size
	var eye=Vector2(game.aim.x,game.aim.z*.8)
	var texel=0.
	if game.pixel.visible:texel=size.y/game.pixel.material.get_shader_parameter("lines")
	var glow=.55+.45*(1.-game.night())
	var drift=game.weather.wind.x*70.*scale_px
	for i in count:
		var layer=FLAKE_LAYERS[i%3]
		var seed=fposmod(i*.6180339,1.)
		var fall=(34.+30.*seed)*layer[3]*scale_px
		var sway=(9.+8.*seed)*scale_px*sin(t*(.7+.6*seed)+i*1.7)
		var x0=fposmod(i*149.81+t*drift*layer[3]+sway-eye.x*ppm*layer[0],size.x+24.)-12.
		var y0=fposmod(i*57.17+t*fall-eye.y*ppm*layer[0],size.y+24.)-12.
		var col=Color(1.,1.,1.,layer[2]*(.75+.25*seed))*Color(glow,glow,glow*1.04,1.)
		if texel>0.:
			var side=texel*[1.,2.,2. if seed<.6 else 3.][i%3]
			draw_rect(Rect2(Vector2(floorf(x0/texel),floorf(y0/texel))*texel,Vector2(side,side)),col)
		else:
			var r=(1.5+1.6*seed)*layer[1]*scale_px
			draw_circle(Vector2(x0,y0),r*2.,Color(col.r,col.g,col.b,col.a*.16),true,-1.,true)
			draw_circle(Vector2(x0,y0),r,col,true,-1.,true)

func _draw():
	if not game:return
	draw_snow()
	if mode=="foot":
		foot_draw()
		return
	var h=size.y*.5
	var x=size.x*.5
	if mode!="drive":
		for i in 90:
			draw_rect(Rect2(i*6,0,6.2,size.y),Color(.026,.088,.123,.93*(1.-smoothstep(28.,89.,float(i)))))
		box(Rect2(size.x-294,22,127,38),DARK,19)
		label(Vector2(size.x-230,46),"PİKSEL  AÇIK" if game.pixel_style else "PİKSEL  KAPALI",12,TEAL,true)
		box(Rect2(size.x-158,22,99,38),DARK,19)
		label(Vector2(size.x-108,46),"SES  AÇIK" if music else "SES  KAPALI",12,WHITE,true)
		for i in 3:draw_colored_polygon(PackedVector2Array([Vector2(68+13*i,h-146),Vector2(77+13*i,h-146),Vector2(84+13*i,h-161),Vector2(75+13*i,h-161)]),GOLD)
		label(Vector2(120,h-148),"SON FREKANS   /   01" if game.story and mode!="home" else "SERBEST SÜRÜŞ",12,GOLD)
		if mode=="home":
			label(Vector2(64,h-80),"KIYI",61)
			label(Vector2(64,h-22),"DRIFT",61,GOLD)
			label(Vector2(68,h+2),"KIYIDAN KARAKAYA’YA",12)
		elif mode=="down":
			label(Vector2(65,h-76),"YARALANDIN",31)
			label(Vector2(65,h-34),"Arabayı siper olarak kullan.",15,WHITE)
		elif mode=="note":
			label(Vector2(65,h-95),game.titles[game.stage],29)
			for i in 3:label(Vector2(68,h-62+23*i),game.notes[game.stage][i],14,WHITE)
		else:
			label(Vector2(65,h-76),"MOLA",36)
			label(Vector2(68,h-39),game.L.region(game.sim.p),16,GOLD)
			label(Vector2(68,h-10),("Yürüyorsun" if game.ambush.roam else "Telsizi al ve arabaya dön") if game.ambush.active else "HASAR  %d%%     /     DRİFT  %d m" % [game.sim.damage*100,game.total_slide],13)
		for i in options().size():
			var rect=menu_rect(i)
			box(rect,GOLD if i==0 else DARK)
			label(rect.position+Vector2(18,29),options()[i][1],16,INK if i==0 else (TEAL if options()[i][0]=="snow" else WHITE))
			arrow(rect.end-Vector2(24,22),0.,INK if i==0 else WHITE,.65)
		return
	draw_circle(Vector2(83,43),23,DARK,true,-1,true)
	for dx in [-5,5]:draw_line(Vector2(83+dx,35),Vector2(83+dx,51),WHITE,4)
	box(Rect2(117,22,138,43),DARK)
	label(Vector2(130,41),"%d km/sa" % (game.sim.v.length()*3.6),14)
	label(Vector2(130,56),"HASAR  %d%%" % roundi(game.sim.damage*100),11,GOLD)
	draw_rect(Rect2(207,49,36,5),Color("55646b"))
	draw_rect(Rect2(207,49,36*(1.-game.sim.damage),5),TEAL)
	# Gear and a thin rev strip that turns gold near the limiter.
	var sim=game.sim
	var reverse=sim.forward_speed< -.5
	label(Vector2(225,41),"R" if reverse else str(sim.gear+1),15,GOLD if not reverse else WHITE,true)
	var rev=clampf((sim.rpm-sim.IDLE)/(sim.REDLINE-sim.IDLE),0.,1.)
	draw_rect(Rect2(130,60,113,2),Color("55646b"))
	draw_rect(Rect2(130,60,113*rev,2),GOLD if rev>.86 else WHITE)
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
	if game.can_walk():
		var door=exit_rect()
		box(door,GOLD,19)
		label(door.position+Vector2(35,26),"İN",16,INK,true)
	if game.radio_hint>0.:
		box(Rect2(x-161,75,322,32),INK)
		label(Vector2(x,96),"ECE   /   “Pili ormancı evine bıraktım.”",14,TEAL,true)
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

func foot_input(id,p,down,dragged):
	if not down:
		if id==stick_id:
			stick=Vector2.ZERO
			stick_id=-1
		if id==shot_id:
			firing=false
			shot_id=-1
		return
	if not dragged:
		if p.distance_to(Vector2(83,43))<30:
			action.emit("pause")
			return
		if p.x<size.x*.48 and stick_id<0:
			stick_id=id
			stick_center=p if p.distance_to(Vector2(136,size.y-91))>75 else Vector2(136,size.y-91)
		elif p.distance_to(Vector2(size.x-119,size.y-89))<67:
			if game.ambush.can_board():
				action.emit("board")
				return
			if game.ambush.roam:return
			shot_id=id
			firing=true
	if id==stick_id:stick=((p-stick_center)/44.).limit_length(1.)
	queue_redraw()

func foot_draw():
	var a=game.ambush
	var c=game.camera
	draw_circle(Vector2(83,43),23,DARK,true,-1,true)
	for dx in [-5,5]:draw_line(Vector2(83+dx,35),Vector2(83+dx,51),WHITE,4)
	if a.roam:
		box(Rect2(117,22,144,42),DARK)
		label(Vector2(129,40),game.L.region(a.hero.p),12)
		label(Vector2(129,56),"YAYA",11,GOLD)
	else:
		box(Rect2(117,22,144,42),DARK)
		label(Vector2(129,40),"DEREKÖY",12)
		for i in 6:box(Rect2(129+i*20,47,17,6),TEAL if i<a.hero.hp else Color("604341"),1)
		var mission="Telsizi al" if not a.taken else "Arabaya dön"
		if a.remaining()>0:mission="Yağmacılar   "+str(a.remaining())+" / 2"
		box(Rect2(size.x-236,22,178,42),DARK)
		label(Vector2(size.x-147,48),mission,15,GOLD,true)
	for actor in [a.hero]+a.foes:
		if actor.hp<=0:continue
		var p=c.unproject_position(game.L.xyz(actor.p,2.07))
		if actor.body==a.hero.body:
			draw_colored_polygon(PackedVector2Array([p+Vector2(-5,-6),p+Vector2(5,-6),p+Vector2(0,0)]),TEAL)
		else:
			box(Rect2(p-Vector2(13,3),Vector2(26,5)),DARK,1)
			box(Rect2(p-Vector2(12,2),Vector2(8*actor.hp,3)),Color("ff7557"),1)
			if a.marked!=null and actor.body==a.marked.body:
				var chest=c.unproject_position(game.L.xyz(actor.p,1.))
				for k in 4:draw_arc(chest,19,k*PI*.5+.3,k*PI*.5+1.18,7,GOLD,1.6,true)
		if actor.pulse>.025:
			var flash=c.unproject_position(game.L.xyz(actor.p+actor.aim*.99,1.2))
			draw_circle(flash,14.*actor.pulse*9.,Color(1.,.56,.18,.34))
			draw_circle(flash,5.,Color("ffebad"))
	var goal=a.car_pos if a.roam else a.waypoint()
	var point=c.unproject_position(game.L.xyz(goal,1.4))
	var clamped=point.clamp(Vector2(74,98),size-Vector2(74,69))
	if (point!=clamped or (a.remaining()==0 and not a.roam)) and not a.can_board():
		if a.remaining()==0 and point==clamped:
			draw_arc(point,9,0.,TAU,4,GOLD,3.,true)
		else:
			draw_circle(clamped,17,DARK)
			arrow(clamped,(point-size*.5).angle(),GOLD,.76)
	var pad=stick_center if stick_id>=0 else Vector2(136,size.y-91)
	draw_circle(pad,56,Color(.031,.075,.11,.49),true,-1,true)
	draw_arc(pad,55,0,TAU,64,Color(1,1,1,.4),1.5,true)
	draw_circle(pad+stick*39,23,Color(.89,.97,.95,.84),true,-1,true)
	var shoot=Vector2(size.x-119,size.y-89)
	if a.roam and not a.can_board():return
	draw_circle(shoot,50,TEAL if firing or a.can_board() else GOLD,true,-1,true)
	if a.can_board():label(shoot+Vector2(0,6),"BİN",18,INK,true)
	else:
		draw_arc(shoot-Vector2(0,9),12,0,TAU,20,INK,2.,true)
		for i in 4:
			var d=Vector2.RIGHT.rotated(i*PI*.5)
			draw_line(shoot-Vector2(0,9)+d*7,shoot-Vector2(0,9)+d*17,INK,2.)
		label(shoot+Vector2(0,23),"ATEŞ",14,INK,true)
