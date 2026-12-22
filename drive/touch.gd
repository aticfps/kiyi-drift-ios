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
# Pushed all the way: running.
var sprint=false
var game
var life_screen=preload("res://life/screen.gd").new()
# When the saved survivor is, for the menu; empty without one.
var waiting:=""
# Asked once whether the living one shall be given up.
var sure:=false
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
	life_screen.setup(self,game.life)

func reset_input():
	fingers.clear()
	stick=Vector2.ZERO
	stick_id=-1
	sprint=false
	read()

func read():
	var keys=fingers.values()
	steering=float("right" in keys)-float("left" in keys)
	throttle=float("gas" in keys)-float("reverse" in keys)
	brake="brake" in keys
	queue_redraw()

func options():
	match mode:
		"home":return [["life","HAYATTA KAL" if waiting=="" else "DEVAM  "+game.L.upper(waiting)],["free","SERBEST SÜRÜŞ"],["snow","KARDA SÜRÜŞ"]]
		"pause":return [["play","DEVAM ET"],["home","ANA MENÜ"]] if game.life.on else [["play","DEVAM ET"],["restart","ARACA DÖN" if game.walker.active else "ARACI TOPARLA"],["home","ANA MENÜ"]]
	return []

func menu_rect(i):
	return Rect2(66,size.y*.5+18+i*55,256,45)

# Beside the first line of the menu: give up the living one and begin again.
func anew_rect():
	return Rect2(332,size.y*.5+18,112,45)

func positions():
	return {"left":Vector2(100,size.y-67),"right":Vector2(193,size.y-67),"reverse":Vector2(size.x-191,size.y-67),"gas":Vector2(size.x-98,size.y-76),"brake":Vector2(size.x-191,size.y-146)}

# Step-out button under the region panel, shown only while the car has nearly stopped.
func exit_rect():
	return Rect2(size.x-131,74,70,40)

# Starts and stops the engine of a car in survival.
func key_rect():
	return Rect2(size.x-131,122,70,40)

# Light switch beside the speed panel: low beam, high beam, off.
func lights_rect():
	return Rect2(263,22,66,43)

func torch_rect():
	return Rect2(325,22,66,42)

# A lamp with its rays, seen from the side; dead rays are left out.
func lamp_icon(p:Vector2,col:Color,rays:int,rise:=0.):
	draw_arc(p,6.5,-PI*.5,PI*.5,12,col,2.2,true)
	draw_line(p+Vector2(0,-6.5),p+Vector2(0,6.5),col,2.2)
	for i in rays:
		var y=(i-(rays-1)*.5)*4.6
		draw_line(p+Vector2(9.5,y),p+Vector2(16,y+rise),col,1.8,true)

func at(p):
	if mode=="drive":
		if p.distance_to(Vector2(83,43))<=27:return "pause"
		if lights_rect().grow(4).has_point(p):return "lights"
		if game.can_walk() and exit_rect().has_point(p):return "leave"
		if game.life.on and key_rect().has_point(p):return "key"
		for k in positions():
			var d=p-positions()[k]
			if abs(d.x)<45 and abs(d.y)<(55 if k=="gas" else 39):return k
	else:
		if Rect2(size.x-301,16,130,53).has_point(p):return "pixel"
		if Rect2(size.x-166,16,116,53).has_point(p):return "sound"
		if mode=="home" and waiting!="" and anew_rect().has_point(p):
			if sure:return "life_new"
			sure=true
			return ""
		sure=false
		if mode=="pause" and not game.life.on:
			for i in SKIPS.size():
				if skip_rect(i).has_point(p):return SKIPS[i][0]
		for i in options().size():
			if menu_rect(i).has_point(p):return options()[i][0]
	return ""

func _input(e):
	if e is InputEventKey:
		if e.pressed and not e.echo:
			if e.keycode==KEY_ESCAPE and mode in ["drive","foot","pause"]:action.emit("play" if mode=="pause" else "pause")
			if mode=="foot" and e.keycode in [KEY_E,KEY_ENTER] and game.walker.can_board():action.emit("board")
			if mode=="drive" and e.keycode==KEY_R and game.life.on:action.emit("key")
			if mode=="drive" and e.keycode==KEY_E and game.can_walk():action.emit("leave")
			if e.keycode==KEY_F and mode in ["drive","foot"]:action.emit("lights" if mode=="drive" else "torch")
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

# A box with a thin rim.
func frame(rect,color,rim,r=12):
	var key=[color,rim,r]
	var s=styles.get(key)
	if s==null:
		s=StyleBoxFlat.new()
		s.bg_color=color
		s.border_color=rim
		s.set_border_width_all(1)
		s.set_corner_radius_all(r)
		s.anti_aliasing_size=.6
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
# Screen to ground for the orthographic view: origin and the step per pixel in x and y.
func ground_map()->Array:
	var c=game.camera
	var floor_y=game.aim.y+.6
	var spot=func(p:Vector2)->Vector2:
		var from=c.project_ray_origin(p)
		var dir=c.project_ray_normal(p)
		var q=from+dir*((floor_y-from.y)/dir.y)
		return Vector2(q.x,q.z)
	var o=spot.call(Vector2.ZERO)
	return [o,(spot.call(Vector2(100,0))-o)*.01,(spot.call(Vector2(0,100))-o)*.01]

func draw_snow():
	var count=snow_flakes()
	if count==0:return
	var t=game.weather.clock
	var scale_px=size.y/720.
	var eye=game.weather.travel*size.y
	var texel=0.
	if game.pixel.visible:texel=size.y/game.pixel.material.get_shader_parameter("lines")
	var night_blind=game.pitch()
	var glow=(.55+.45*(1.-game.night()))*(1.-.8*night_blind)
	# None falls under one's own roof.
	var roofed=mode=="foot" and game.life.on and game.life.dry>.5
	var ground=ground_map() if night_blind>.02 or roofed else []
	var drift=game.weather.drift*70.*scale_px
	for i in count:
		var layer=FLAKE_LAYERS[i%3]
		var seed=fposmod(i*.6180339,1.)
		var fall=(34.+30.*seed)*layer[3]*scale_px
		var sway=(9.+8.*seed)*scale_px*sin(t*(.7+.6*seed)+i*1.7)
		var x0=fposmod(i*149.81+drift*layer[3]+sway-eye.x*layer[0],size.x+24.)-12.
		var y0=fposmod(i*57.17+t*fall-eye.y*layer[0],size.y+24.)-12.
		var col=Color(1.,1.,1.,layer[2]*(.75+.25*seed))*Color(glow,glow,glow*1.04,1.)
		if not ground.is_empty():
			var q=ground[0]+ground[1]*x0+ground[2]*y0
			if roofed and game.life.builds.cover_at(q)>.5:continue
			var hit=game.lights.lit(q.x,q.y)*night_blind if night_blind>.02 else 0.
			if hit>.02:col=col.lerp(Color(1.,.95,.84,col.a),hit)
		if texel>0.:
			var side=texel*[1.,2.,2. if seed<.6 else 3.][i%3]
			draw_rect(Rect2(Vector2(floorf(x0/texel),floorf(y0/texel))*texel,Vector2(side,side)),col)
		else:
			var r=(1.5+1.6*seed)*layer[1]*scale_px
			draw_circle(Vector2(x0,y0),r*2.,Color(col.r,col.g,col.b,col.a*.16),true,-1.,true)
			draw_circle(Vector2(x0,y0),r,col,true,-1.,true)

# One line batch per depth. Drift integrates wind so changing gusts do not
# teleport the particles. Rain and existing flakes share the same front.
const RAIN_PER_LAYER=104

func rain_count()->int:
	if mode!="drive" and mode!="foot":return 0
	return int(game.weather.rain*RAIN_PER_LAYER*(1.+.7*game.climate.severe))

func draw_rain():
	var w=game.weather
	var count=rain_count()
	if count>0:streaks(count,Vector2(124.,768.),Vector2(.32*w.wind.x*(1.+w.gust),1.),Color(.76,.87,1.,.28))
	# In a blizzard loose snow races along almost level with the ground.
	count=int(w.snowfall*game.climate.severe*RAIN_PER_LAYER*1.5) if mode=="drive" or mode=="foot" else 0
	if count>0:streaks(count,Vector2(150.,260.),Vector2(1.9*signf(w.wind.x),.42),Color(.93,.96,1.,.3))

# pace: pixels per unit of drift sideways, pixels per second down. lean: one streak.
func streaks(count:int,pace:Vector2,lean:Vector2,tint:Color):
	var w=game.weather
	var scale_px=size.y/720.
	var eye=w.travel*size.y
	var texel=size.y/game.pixel.material.get_shader_parameter("lines") if game.pixel.visible else 1.
	var night_blind=game.pitch()
	var light=(.54+.46*(1.-game.night()))*(1.-.86*night_blind)
	var roofed=mode=="foot" and game.life.on and game.life.dry>.5
	var ground=ground_map() if night_blind>.02 or roofed else []
	var bright=PackedVector2Array()
	for layer in 3:
		var lines=PackedVector2Array()
		lines.resize(count*2)
		var depth=.68+layer*.22
		var offset=Vector2(w.drift*pace.x,w.clock*pace.y)*depth*scale_px-eye*depth
		for i in count:
			var id=i*3+layer
			var x=fposmod(id*293.77+offset.x,size.x+48.)-24.
			var y=fposmod(id*147.41+offset.y+sin(id*7.17)*151.,size.y+48.)-24.
			var a=Vector2(x,y)
			var length_px=(11.+10.*fposmod(id*.618,1.))*depth*scale_px
			var end=a+lean*length_px
			lines[i*2]=(a/texel).floor()*texel
			lines[i*2+1]=(end/texel).floor()*texel
			if not ground.is_empty():
				var q=ground[0]+ground[1]*x+ground[2]*y
				if roofed and game.life.builds.cover_at(q)>.5:
					lines[i*2+1]=lines[i*2]
					continue
				if night_blind>.02 and game.lights.lit(q.x,q.y)*night_blind>.12:bright.append_array([lines[i*2],lines[i*2+1]])
		draw_multiline(lines,Color(tint.r*light,tint.g*light,tint.b*light,tint.a+.095*layer),maxf(1.,scale_px*(.86+layer*.29)))
	if not bright.is_empty():draw_multiline(bright,Color(1.,.93,.78,.5),maxf(1.,scale_px*1.2))

# Date, clock and temperature; a storm warning takes turns with them.
const ALARM=Color("ff7a4d")
func status()->Array:
	var c=game.climate
	if (c.omen>.12 or c.severe>.3) and fposmod(game.weather.clock,5.)<2.6:
		return ["ŞİDDETLİ FIRTINA" if c.severe>.3 else "FIRTINA YAKLAŞIYOR",ALARM]
	return ["%s   %s   %d°"%[c.date(),c.clock(),game.temperature()],GOLD]

# Pause screen: when it is and what the sky does, with ways to skip ahead.
const SKIPS=[["later","+6 SAAT"],["season","MEVSİM"],["storm","FIRTINA"]]
func skip_rect(i:int):
	return Rect2(size.x-158,122+i*42,99,36)

func draw_calendar():
	var c=game.climate
	box(Rect2(size.x-294,70,235,44),DARK)
	label(Vector2(size.x-280,88),"%s   %s"%[c.date(),c.clock()],13)
	label(Vector2(size.x-280,105),game.outlook(),11,ALARM if c.omen>.12 or c.severe>.3 else GOLD)
	if game.life.on:return
	for i in SKIPS.size():
		box(skip_rect(i),DARK)
		label(skip_rect(i).position+Vector2(49,23),SKIPS[i][1],11,TEAL,true)

func _draw():
	if not game:return
	draw_rain()
	draw_snow()
	if mode=="foot":
		foot_draw()
		return
	var h=size.y*.5
	var x=size.x*.5
	if mode!="drive":
		# Strips share their edges and blend between them: overlapping bars showed as lines.
		for i in 18:
			var from=Color(.026,.088,.123,.93*(1.-smoothstep(168.,534.,i*30.)))
			var to=Color(from,.93*(1.-smoothstep(168.,534.,i*30.+30.)))
			draw_polygon(PackedVector2Array([Vector2(i*30,0),Vector2(i*30+30,0),Vector2(i*30+30,size.y),Vector2(i*30,size.y)]),PackedColorArray([from,to,to,from]))
		box(Rect2(size.x-294,22,127,38),DARK,19)
		label(Vector2(size.x-230,46),"PİKSEL  AÇIK" if game.pixel_style else "PİKSEL  KAPALI",12,TEAL,true)
		box(Rect2(size.x-158,22,99,38),DARK,19)
		label(Vector2(size.x-108,46),"SES  AÇIK" if music else "SES  KAPALI",12,WHITE,true)
		for i in 3:draw_colored_polygon(PackedVector2Array([Vector2(68+13*i,h-146),Vector2(77+13*i,h-146),Vector2(84+13*i,h-161),Vector2(75+13*i,h-161)]),GOLD)
		label(Vector2(120,h-148),"SINIRSIZ DÜNYA",12,GOLD)
		if mode=="home":
			label(Vector2(64,h-80),"KIYI",61)
			label(Vector2(64,h-22),"DRIFT",61,GOLD)
			label(Vector2(68,h+2),"KIYIDAN DAĞLARA, UCU YOK",12)
		else:
			label(Vector2(65,h-76),"MOLA",36)
			label(Vector2(68,h-39),game.L.region(game.here()),16,GOLD)
			label(Vector2(68,h-10),game.life.lasted()+" hayattasın" if game.life.on else "Yürüyorsun" if game.walker.active else "HASAR  %d%%     /     DRİFT  %d m" % [game.sim.damage*100,game.total_slide],13)
		for i in options().size():
			var rect=menu_rect(i)
			box(rect,GOLD if i==0 else DARK)
			label(rect.position+Vector2(18,29),options()[i][1],16,INK if i==0 else (TEAL if options()[i][0]=="snow" else WHITE))
			arrow(rect.end-Vector2(24,22),0.,INK if i==0 else WHITE,.65)
		if mode=="home" and waiting!="":
			box(anew_rect(),Color("8d3324") if sure else DARK)
			label(anew_rect().get_center()+Vector2(0,5),"EMİN MİSİN?" if sure else "YENİ",13,WHITE,true)
		if mode=="pause":
			draw_calendar()
			var rows=game.meter.lines()
			box(Rect2(size.x-388,size.y-34-rows.size()*17,329,14+rows.size()*17),DARK)
			for i in rows.size():label(Vector2(size.x-376,size.y-26-(rows.size()-1-i)*17),rows[i],11,WHITE if i==rows.size()-1 else GOLD)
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
	var lamps=lights_rect()
	var state=game.lights.state
	box(lamps,DARK)
	lamp_icon(lamps.position+Vector2(20,16),WHITE if state==1 else (TEAL if state==2 else Color("55646b")),0 if state==0 else 3,2.4 if state==1 else 0.)
	label(lamps.position+Vector2(27,37),["KAPALI","KISA","UZUN"][state],10,GOLD if state>0 else Color("8b979c"),true)
	# One dot per headlight: whole, cracked, gone.
	for i in 2:
		var life=game.sim.lamps[i]
		draw_circle(lamps.position+Vector2(56,14+i*13),3.6,TEAL if life>=.75 else (GOLD if life>.25 else Color("e2482f")),true,-1,true)
	box(Rect2(size.x-261,22,200,43),DARK)
	label(Vector2(size.x-161,40),game.L.region(game.sim.p),12,WHITE,true)
	var now=status()
	label(Vector2(size.x-161,56),now[0],12,now[1],true)
	if game.can_walk():
		var door=exit_rect()
		box(door,GOLD,19)
		label(door.position+Vector2(35,26),"İN",16,INK,true)
	if game.life.on:
		var on=game.life.cars.driving!=null and game.life.cars.driving.on
		box(key_rect(),DARK if on else TEAL,19)
		label(key_rect().position+Vector2(35,26),"KAPAT" if on else "MARŞ",14,WHITE if on else INK,true)
		life_screen.draw_ride()
	elif game.drift_length>1.:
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

const RUN_AT:=.97
# A survivor's breath is short: there the finger has to leave the ring.
const RUN_OUTSIDE:=1.42
func foot_input(id,p,down,dragged):
	if game.life.on and id!=stick_id and life_screen.touch(id,p,down,dragged):
		queue_redraw()
		return
	if not down:
		if id==stick_id:
			stick=Vector2.ZERO
			stick_id=-1
			sprint=false
		return
	if not dragged:
		if p.distance_to(Vector2(83,43))<30:
			action.emit("pause")
			return
		if game.has_lamp() and torch_rect().grow(4).has_point(p):
			action.emit("torch")
			return
		if p.x<size.x*.48 and stick_id<0:
			stick_id=id
			stick_center=p if p.distance_to(Vector2(136,size.y-91))>75 else Vector2(136,size.y-91)
		elif p.distance_to(Vector2(size.x-119,size.y-89))<67 and game.walker.can_board():
			action.emit("board")
			return
	if id==stick_id:
		var push=(p-stick_center)/44.
		stick=push.limit_length(1.)
		sprint=push.length()>(RUN_OUTSIDE if game.life.on else RUN_AT)
	queue_redraw()

func foot_draw():
	var a=game.walker
	var c=game.camera
	draw_circle(Vector2(83,43),23,DARK,true,-1,true)
	for dx in [-5,5]:draw_line(Vector2(83+dx,35),Vector2(83+dx,51),WHITE,4)
	box(Rect2(117,22,200,42),DARK)
	label(Vector2(129,40),game.L.region(a.hero.p),12)
	var now=status()
	label(Vector2(129,56),now[0],11,now[1])
	if game.has_lamp():
		var hand=torch_rect()
		box(hand,DARK)
		lamp_icon(hand.position+Vector2(25,15),WHITE if game.lights.torch else Color("55646b"),3 if game.lights.torch else 0)
		label(hand.position+Vector2(33,37),"FENER",10,GOLD if game.lights.torch else Color("8b979c"),true)
	if game.life.on:
		draw_stick()
		var body=game.life.body
		if body.breath<.97:
			var pad=stick_center if stick_id>=0 else Vector2(136,size.y-91)
			var full=body.breath/maxf(.2,body.lung_room())
			draw_arc(pad,66,PI*.75,PI*.75+PI*1.5*full,48,Color("e2482f") if body.winded else Color(TEAL,.8),3.5,true)
		life_screen.draw()
		return
	var head=c.unproject_position(game.L.xyz(a.hero.p,2.07))
	draw_colored_polygon(PackedVector2Array([head+Vector2(-5,-6),head+Vector2(5,-6),head]),TEAL)
	var point=c.unproject_position(game.L.xyz(a.car_pos,1.4))
	var clamped=point.clamp(Vector2(74,98),size-Vector2(74,69))
	if point!=clamped and not a.can_board():
		draw_circle(clamped,17,DARK)
		arrow(clamped,(point-size*.5).angle(),GOLD,.76)
	draw_stick()
	if not a.can_board():return
	var door=Vector2(size.x-119,size.y-89)
	draw_circle(door,50,TEAL,true,-1,true)
	label(door+Vector2(0,6),"BİN",18,INK,true)

func draw_stick():
	var pad=stick_center if stick_id>=0 else Vector2(136,size.y-91)
	draw_circle(pad,56,Color(.031,.075,.11,.49),true,-1,true)
	draw_arc(pad,55,0,TAU,64,Color(GOLD,.75) if sprint else Color(1,1,1,.4),2.5 if sprint else 1.5,true)
	draw_circle(pad+stick*39,23,Color(GOLD,.9) if sprint else Color(.89,.97,.95,.84),true,-1,true)
