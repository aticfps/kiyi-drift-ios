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
var maker=preload("res://life/maker.gd").new()
var worlds=preload("res://drive/worlds.gd").new()
var title=preload("res://drive/title.gd").new()
var records=preload("res://drive/records.gd").new()
var feats=preload("res://life/feats.gd").new()
var plaque=preload("res://drive/plaque.gd").new()
var honours=preload("res://drive/honours.gd").new()
var palette=preload("res://life/palette.gd").new()
var chart=preload("res://drive/chart.gd").new()
var looks=preload("res://drive/looks.gd").new()
var pen=preload("res://drive/pen.gd").new()
# When the saved survivor is, for the menu; empty without one.
var waiting:=""
var font=ThemeDB.fallback_font
const INK=Color("102631")
const WHITE=Color("fff7e6")
const GOLD=Color("ffb33f")
const DARK=Color(.04,.11,.15,.85)
const TEAL=Color("85ebdc")
# Everything over the game lies on the same smoked glass with a thin light rim.
const GLASS=Color(.035,.09,.12,.56)
const RIM=Color(1.,1.,1.,.17)
const DIM=Color("9aa8ab")
const RED=Color("e2482f")

func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_IGNORE
	font=FontVariation.new()
	font.base_font=ThemeDB.fallback_font
	font.variation_embolden=.6
	pen.setup(self)
	looks.setup(self)
	life_screen.setup(self,game.life)
	maker.setup(self)
	worlds.setup(self)
	records.setup(self)
	feats.setup(game.life)
	# Checks that run without a screen leave the player's own alone.
	if DisplayServer.get_name()=="headless":feats.file=""
	feats.recall()
	game.life.deeds.feats=feats
	plaque.setup(self,feats)
	honours.setup(self,feats)
	title.setup(self)
	palette.setup(self)
	add_child(chart)
	chart.setup(self)
	air.show_behind_parent=true
	air.mouse_filter=MOUSE_FILTER_IGNORE
	air.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	air.draw.connect(draw_air)
	add_child(air)
	ear.mouse_filter=MOUSE_FILTER_IGNORE
	ear.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	ear.draw.connect(func():game.life.hush.wave(ear))
	ear.hide()
	add_child(ear)

# Rain and snow move with the ground under them, so they are drawn anew every frame. The
# buttons and words take longer to draw and hardly change: every fourth frame is enough, and
# at once when a finger moves, unless something among them hangs over a place in the world
# (tied). The map glides along in between.
const REST:=4
var air:=Control.new()
var tied:=false
var due:=false
var drawn_in:=-9
# How far he is heard moves all the time; it has a sheet of its own, so that nothing else has
# to be drawn anew for it (life/hush.gd).
var ear:=Control.new()
func refresh():
	looks.tick(get_process_delta_time())
	plaque.tick(get_process_delta_time())
	lay_out()
	air.visible=rain_count()+snow_flakes()+hail_count()>0 or (mode in ["drive","foot"] and game.climate.severe>.05 and game.climate.kind==game.climate.GALE)
	due=true

# Physics runs twice in a frame, and what it asks to have drawn is drawn both times. So it
# only leaves word, and the drawing is ordered once, after the camera has its place.
func _process(_dt):
	if ear.visible and Engine.get_process_frames()%2==0:ear.queue_redraw()
	if not due:return
	due=false
	if air.visible:air.queue_redraw()
	if tied or plaque.id!="" or Engine.get_process_frames()>=drawn_in+REST:queue_redraw()
	elif chart.visible:chart.glide()

# Drives or walks, with no page over the view.
func playing()->bool:
	return mode=="tune" or mode=="drive" or mode=="foot" and (not game.life.on or life_screen.open=="" and game.life.over=="" and not game.life.body.asleep)

# The instruments are drawn larger or smaller as a whole; pages keep their size. Everything
# below counts in the units of the drawing, the notch stays as wide as it is.
func lay_out():
	var k=looks.scale() if playing() else 1.
	self_modulate.a=looks.strength() if playing() else 1.
	chart.modulate.a=self_modulate.a if mode!="map" else 1.
	if k==1. and scale.x==1.:return
	var held=to_view(stick_center)
	var whole=get_viewport_rect().size
	scale=Vector2(k,k)
	if k==1.:set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	else:
		set_anchors_preset(PRESET_TOP_LEFT)
		position=Vector2(looks.EDGE*(1.-k),0.)
		size=Vector2(whole.x-position.x*2.,whole.y)/k
	stick_center=from_view(held)
	# Weather falls over the whole view, whatever the size.
	air.set_anchors_preset(PRESET_TOP_LEFT)
	air.scale=Vector2.ONE/k
	air.position=-position/k
	air.size=whole

func to_view(p:Vector2)->Vector2:return position+p*scale.x
func from_view(p:Vector2)->Vector2:return (p-position)/scale.x
# Where a place in the world is on this drawing.
func spot(p:Vector3)->Vector2:return from_view(game.camera.unproject_position(p))
# The whole view in units of the drawing.
func whole()->Rect2:return Rect2(from_view(Vector2.ZERO),view()/scale.x)
func view()->Vector2:return size if scale.x==1. else air.size

func draw_air():
	draw_rain()
	draw_hail()
	draw_dust()
	draw_snow()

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
		"home":return title.lines()
		"pause":return [["play","DEVAM ET"],["home","ANA MENÜ"],["tune","GÖSTERGELER"]]+([["records","KAYITLAR"],["feats","BAŞARIMLAR"]] if not game.life.creative.on else []) if not game.at_large() else [["play","DEVAM ET"],["restart","ARACA DÖN" if game.walker.active else "ARACI TOPARLA"],["home","ANA MENÜ"],["tune","GÖSTERGELER"]]
	return []

func menu_rect(i):
	if mode=="home":return title.rect(i)
	# On the pause screen the frame times stand below the fourth.
	if i==3:return Rect2(354,size.y*.5+15,226,50)
	if i==4:return Rect2(588,size.y*.5+15,259,50)
	return Rect2(62,size.y*.5+15+i*56,284,50)

# The seed of this world on the pause screen, to be copied.
func seed_rect():
	return Rect2(354,size.y*.5+15+56,226,50)
var copied:=0

func positions():
	return {"left":Vector2(100,size.y-67),"right":Vector2(193,size.y-67),"reverse":Vector2(size.x-191,size.y-67),"gas":Vector2(size.x-98,size.y-76),"brake":Vector2(size.x-191,size.y-146)}

# The stalk of the turn signals over the steering, the hazards between.
const STALK:=["turn_left","hazard","turn_right"]
func stalk_at(i:int)->Vector2:
	return Vector2(100.+46.5*i,size.y-127)

# Steps out; shown only while the car has nearly stopped.
func exit_rect():
	return Rect2(size.x-137,22,76,42)

# Sets a car that lies on its side or roof back on its wheels.
func right_rect():
	return Rect2(size.x*.5-76,84,152,46)

# Starts and stops the engine of a car in survival.
func key_rect():
	return Rect2(size.x-221,22,76,42)

# Where, when and how warm.
const PLATE:=Rect2(108,27,112,32)
# The switches beside it, those that matter now (looks.row): "more" opens the others.
const NOWHERE:=Rect2(-500,-500,0,0)
func slot(what:String,on:String=mode)->Rect2:
	var i=looks.row(on if on in ["foot","drive"] else ("foot" if game.walker.active else "drive")).find(what)
	return NOWHERE if i<0 else Rect2(226+46*i,22,42,42)

# Light switch: low beam, high beam, off.
func lights_rect():return slot("lights")
# The creative mode's panel.
func wand_rect():return slot("wand")
# Close or high view of the car.
func view_rect():return slot("view")

func has_fog()->bool:
	return preload("res://drive/makes.gd").KINDS[game.sim.kind].fog
func fog_rect():return slot("fog")
# On foot the flashlight.
func torch_rect():return slot("torch")

# A lamp with its rays, seen from the side; dead rays are left out.
func lamp_icon(p:Vector2,col:Color,rays:int,rise:=0.):
	pen.arc(p,6.5,-PI*.5,PI*.5,12,col,2.2,true)
	pen.line(p+Vector2(0,-6.5),p+Vector2(0,6.5),col,2.2)
	for i in rays:
		var y=(i-(rays-1)*.5)*4.6
		pen.line(p+Vector2(9.5,y),p+Vector2(16,y+rise),col,1.8,true)

func at(p):
	if mode=="drive":
		if p.distance_to(Vector2(83,43))<=27:return "pause"
		for what in looks.row("drive"):
			if slot(what).grow(2).has_point(p):return what
		if not game.life.depths.below and chart.hit(p):return "map"
		if game.can_walk() and exit_rect().has_point(p):return "leave"
		if game.sim.springs.spill.lies and game.at_large() and right_rect().has_point(p):return "right"
		if game.life.on and key_rect().has_point(p):return "key"
		if looks.signals():
			for i in 3:
				if p.distance_to(stalk_at(i))<23:return STALK[i]
		for k in positions():
			var d=p-positions()[k]
			if abs(d.x)<45 and abs(d.y)<(55 if k=="gas" else 39):return k
	elif mode=="home":return title.at(p)
	else:
		if Rect2(size.x-298,16,130,50).has_point(p):return "pixel"
		if Rect2(size.x-164,16,112,50).has_point(p):return "sound"
		if mode=="pause" and seed_rect().has_point(p):
			DisplayServer.clipboard_set(str(game.L.SEED))
			copied=game.L.SEED
			return ""
		if mode=="pause" and game.at_large():
			for i in SKIPS.size():
				if skip_rect(i).has_point(p):return SKIPS[i][0]
		for i in options().size():
			if menu_rect(i).has_point(p):return options()[i][0]
	return ""

func _input(e):
	if game.closing.running:
		if (e is InputEventScreenTouch or e is InputEventMouseButton or e is InputEventKey) and e.pressed and not e.is_echo():game.closing.touch()
		return
	if game.opening.running:
		if (e is InputEventScreenTouch or e is InputEventMouseButton or e is InputEventKey) and e.pressed and not e.is_echo():game.opening.touch()
		return
	if game.moving_to!=0:return
	if e is InputEventKey:
		if e.pressed and not e.echo:
			if mode=="worlds":
				worlds.strike(e)
				return
			if mode=="maker":
				maker.strike(e)
				return
			if mode=="records":
				records.strike(e)
				return
			if mode=="map":
				if e.keycode in [KEY_ESCAPE,KEY_M,KEY_ENTER]:action.emit("play")
				return
			if mode=="wand":
				if e.keycode in [KEY_ESCAPE,KEY_TAB]:action.emit("play")
				return
			if mode=="tune":
				if e.keycode in [KEY_ESCAPE,KEY_ENTER]:action.emit("tuned")
				return
			if e.keycode==KEY_TAB and mode in ["drive","foot"] and game.life.creative.on:action.emit("wand")
			if e.keycode==KEY_M and mode in ["drive","foot"]:action.emit("map")
			if e.keycode==KEY_ESCAPE and mode in ["drive","foot","pause"]:action.emit("play" if mode=="pause" else "pause")
			if mode=="foot" and e.keycode in [KEY_E,KEY_ENTER] and game.walker.can_board():action.emit("board")
			if mode=="drive" and e.keycode==KEY_R and game.life.on:action.emit("key")
			if mode=="drive" and e.keycode==KEY_E and game.can_walk():action.emit("leave")
			if e.keycode==KEY_G and mode=="drive" and has_fog():action.emit("fog")
			if mode=="drive" and e.keycode in [KEY_Z,KEY_X,KEY_H]:action.emit({KEY_Z:"turn_left",KEY_X:"turn_right",KEY_H:"hazard"}[e.keycode])
			if e.keycode==KEY_C and mode=="drive":action.emit("view")
			if e.keycode==KEY_F and mode in ["drive","foot"]:action.emit("lights" if mode=="drive" else "torch")
			if mode=="home":title.strike(e)
		elif e.keycode==KEY_ENTER and mode not in ["drive","foot","home"]:action.emit(options()[0][0])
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
	elif e is InputEventMouseButton and e.pressed and mode=="wand" and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		palette.wheel(40. if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -40.)
		return
	elif e is InputEventMouseButton and e.pressed and mode=="map" and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		chart.zoom_to(chart.zoom*(1.2 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else 1./1.2),e.position)
		queue_redraw()
		return
	else:return
	var p=from_view(e.position)
	if mode=="map":
		chart.touch(id,p,down,drag)
		return
	if mode=="wand":
		palette.touch(id,p,down,drag)
		return
	if mode=="maker":
		if down and not drag:maker.touch(p)
		return
	if mode=="worlds":
		if down and not drag:worlds.touch(p)
		return
	if mode=="feats":
		honours.touch(id,p,down,drag)
		return
	if mode=="records":
		records.touch(id,p,down,drag)
		return
	if mode=="tune":
		if down and not drag:looks.touch(p)
		return
	if mode=="foot":
		if game.life.on and down and not drag:game.life.arrival.touch()
		foot_input(id,p,down,drag)
		return
	if not down:
		fingers.erase(id)
	elif drag:
		if not fingers.has(id):return
		var k=at(p)
		fingers[id]=k if k in positions() else ""
	else:
		var k=at(p)
		if k in positions():fingers[id]=k
		elif k=="more":open_tray()
		elif k!="":
			if looks.tray():looks.stir("tray",6.)
			action.emit(k)
	read()

func open_tray():
	if looks.tray():looks.until.tray=0.
	else:
		looks.stir("tray",8.)
		looks.stir("place",5.)
	queue_redraw()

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

# A box with a thin rim and a soft shadow.
func frame(rect,color,rim,r=12,wide=1):
	pen.pane(rect,color,rim,r,wide,style.bind(color,rim,r,wide))

func style(color,rim,r,wide)->StyleBoxFlat:
	var key=[color,rim,r,wide]
	var s=styles.get(key)
	if s==null:
		s=StyleBoxFlat.new()
		s.bg_color=color
		s.border_color=rim
		s.set_border_width_all(wide)
		s.set_corner_radius_all(r)
		s.anti_aliasing_size=.6
		s.shadow_color=Color(0.,.02,.04,.2*color.a)
		s.shadow_size=5
		styles[key]=s
	return s

func glass(rect,r=12):
	frame(rect,GLASS,RIM,r)

func disc(p:Vector2,r:float,fill:=GLASS,rim:=RIM,wide:=1):
	frame(Rect2(p-Vector2(r,r),Vector2(r,r)*2.),fill,rim,ceili(r),wide)

# Words straight on the view, without a box behind them.
func word(p,t,px=11,col=WHITE,center=false):
	if center:p.x-=font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5
	draw_string_outline(font,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,4,Color(.01,.05,.08,.62*col.a))
	draw_string(font,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

# The size at which a name fits.
func fit(t:String,px:int,w:float)->int:
	while px>8 and font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:px-=1
	return px

func bar(rect:Rect2,share:float,col:Color):
	draw_rect(rect,Color(1.,1.,1.,.16))
	draw_rect(Rect2(rect.position,Vector2(rect.size.x*clampf(share,0.,1.),rect.size.y)),col)

func label(p,t,px=14,col=WHITE,center=false):
	if center:p.x-=font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5
	draw_string(font,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

func arrow(p,angle,col,scale_factor=1.):
	var pts=PackedVector2Array()
	for v in [Vector2(-6,-10),Vector2(5,0),Vector2(-6,10)]:pts.append(p+v.rotated(angle)*scale_factor)
	pen.path(pts,col,4.,true)

const MAX_FLAKES:=330
# A round flake with a faint edge, twice as wide as the flake itself.
const FLAKE:=preload("res://art/flake.tres")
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
	var scale_px=view().y/720.
	var eye=game.weather.travel*view().y
	var texel=0.
	if game.pixel.visible:texel=view().y/game.pixel.material.get_shader_parameter("lines")
	var night_blind=game.pitch()
	var glow=(.55+.45*(1.-game.night()))*(1.-.8*night_blind)
	# None falls under one's own roof.
	var roofed=mode=="foot" and game.life.on and game.life.dry>.5
	var ground=ground_map() if night_blind>.02 or roofed else []
	var drift=game.weather.drift*70.*scale_px
	var dots=[PackedVector2Array(),PackedVector2Array(),PackedVector2Array()]
	var tints=[PackedColorArray(),PackedColorArray(),PackedColorArray()]
	for i in count:
		var layer=FLAKE_LAYERS[i%3]
		var seed=fposmod(i*.6180339,1.)
		var fall=(34.+30.*seed)*layer[3]*scale_px
		var sway=(9.+8.*seed)*scale_px*sin(t*(.7+.6*seed)+i*1.7)
		var x0=fposmod(i*149.81+drift*layer[3]+sway-eye.x*layer[0],view().x+24.)-12.
		var y0=fposmod(i*57.17+t*fall-eye.y*layer[0],view().y+24.)-12.
		var col=Color(1.,1.,1.,layer[2]*(.75+.25*seed))*Color(glow,glow,glow*1.04,1.)
		if not ground.is_empty():
			var q=ground[0]+ground[1]*x0+ground[2]*y0
			if roofed and game.life.keeps_off(q):continue
			var hit=game.lights.lit(q.x,q.y)*night_blind if night_blind>.02 else 0.
			if hit>.02:col=col.lerp(Color(1.,.95,.84,col.a),hit)
		if texel>0.:
			# Squares, as short thick lines: one call for each of the three sizes.
			var big=[1,2,2 if seed<.6 else 3][i%3]
			var side=texel*big
			var at=Vector2(floorf(x0/texel),floorf(y0/texel)+big*.5)*texel
			dots[big-1].append(at)
			dots[big-1].append(at+Vector2(side,0.))
			tints[big-1].append(col)
		else:
			var r=(1.5+1.6*seed)*layer[1]*scale_px
			air.draw_texture_rect(FLAKE,Rect2(x0-r*2.,y0-r*2.,r*4.,r*4.),false,col)
	for k in 3:
		if not tints[k].is_empty():air.draw_multiline_colors(dots[k],tints[k],texel*(k+1))

# One line batch per depth. Drift integrates wind so changing gusts do not
# teleport the particles. Rain and existing flakes share the same front.
const RAIN_PER_LAYER=104

func rain_count()->int:
	if not mode in ["drive","foot","home"]:return 0
	return int(game.weather.rain*RAIN_PER_LAYER*(1.+(1.15 if game.climate.kind==game.climate.FLOOD else .7)*game.climate.severe))

func draw_rain():
	var w=game.weather
	var count=rain_count()
	if count>0:streaks(count,Vector2(124.,768.),Vector2(.32*w.wind.x*(1.+w.gust),1.),Color(.76,.87,1.,.28))
	# In a blizzard loose snow races along almost level with the ground.
	count=int(w.snowfall*game.climate.severe*RAIN_PER_LAYER*1.5) if mode=="drive" or mode=="foot" else 0
	if count>0:streaks(count,Vector2(150.,260.),Vector2(1.9*signf(w.wind.x),.42),Color(.93,.96,1.,.3))

# Hail: stones that come down almost straight and hop once where they land. Where one lands
# stays put on the ground, so they move with it.
const STONES:=230
func hail_count()->int:
	if mode!="drive" and mode!="foot":return 0
	return int(game.weather.hail*STONES)

func draw_hail():
	var count=hail_count()
	if count==0:return
	var w=game.weather
	streaks(ceili(count*.3),Vector2(60.,1500.),Vector2(.12*w.wind.x,.62),Color(.93,.96,1.,.42))
	var scale_px=view().y/720.
	var texel=view().y/game.pixel.material.get_shader_parameter("lines") if game.pixel.visible else maxf(1.5,2.4*scale_px)
	var eye=w.travel*view().y
	var night_blind=game.pitch()
	var glow=(.6+.4*(1.-game.night()))*(1.-.85*night_blind)
	var roofed=mode=="foot" and game.life.on and game.life.dry>.5
	var ground=ground_map() if night_blind>.02 or roofed else []
	var wide=view()+Vector2(24.,24.)
	var small=PackedVector2Array()
	var big=PackedVector2Array()
	for i in count:
		var seed=fposmod(i*.6180339,1.)
		# Each has its own beat; with every one it lands somewhere else.
		var beat=w.clock*(1.5+.7*seed)+i*.377
		var n=floorf(beat)
		var t=beat-n
		var at=Vector2(fposmod(i*149.81+n*271.3-eye.x,wide.x),fposmod(i*57.17+n*183.7-eye.y,wide.y))-Vector2(12.,12.)
		if t<.72:
			# Up, over and down, and once more, lower.
			var a=t/.45 if t<.45 else (t-.45)/.27
			var high=(15.+15.*seed)*(1. if t<.45 else .3)*4.*a*(1.-a)
			at+=Vector2((fposmod(i*.37+n*.71,1.)-.5)*30.*t,-high)*scale_px
		if not ground.is_empty():
			var q=ground[0]+ground[1]*at.x+ground[2]*at.y
			if roofed and game.life.keeps_off(q):continue
			if night_blind>.6 and game.lights.lit(q.x,q.y)<.08:continue
		at=(at/texel).floor()*texel
		var to=big if i%4==0 else small
		to.append(at)
		to.append(at+Vector2(texel*(2. if i%4==0 else 1.),0.))
	var col=Color(.95,.98,1.,.95)*Color(glow,glow,glow,1.)
	if not small.is_empty():air.draw_multiline(small,col,texel)
	if not big.is_empty():air.draw_multiline(big,col,texel*2.)

# A dry gale: dust in long streaks, and leaves and straw that tumble past.
func draw_dust():
	if mode!="drive" and mode!="foot":return
	var w=game.weather
	var c=game.climate
	var gale=c.severe*float(c.kind==c.GALE)
	if gale<.05:return
	var way=signf(w.wind.x) if w.wind.x!=0. else 1.
	if w.dust>.05:streaks(int(w.dust*RAIN_PER_LAYER*.75),Vector2(330.,46.),Vector2(2.3*way,.16),Color(.86,.74,.54,.26))
	var scale_px=view().y/720.
	var texel=view().y/game.pixel.material.get_shader_parameter("lines") if game.pixel.visible else maxf(1.5,2.4*scale_px)
	var eye=w.travel*view().y
	var light=(.5+.5*(1.-game.night()))*(1.-.9*game.pitch())
	var wide=view()+Vector2(60.,60.)
	var dots=PackedVector2Array()
	var tints=PackedColorArray()
	var kinds=[Color("b98a3e"),Color("8f5a2a"),Color("a7a04e"),Color("6e5a3a")] if c.season()!=3 and c.season()!=0 else [Color("8c9a4c"),Color("b3a35c"),Color("6e7f3c"),Color("9a7a48")]
	for i in int(gale*46.*(1.-.5*c.bare)):
		var seed=fposmod(i*.6180339,1.)
		var run=w.drift*(230.+150.*seed)*scale_px
		var hop=absf(sin(w.clock*(1.7+1.6*seed)+i*2.1))
		var at=Vector2(fposmod(i*211.7+run-eye.x,wide.x),fposmod(i*97.3+w.clock*(12.+22.*seed)*scale_px-eye.y,wide.y))-Vector2(30.,30.)-Vector2(0.,hop*30.*scale_px)
		at=(at/texel).floor()*texel
		var turn=int(w.clock*(7.+4.*seed)+i)%3
		var tint=kinds[i%4]*Color(light,light,light,1.)
		dots.append(at)
		dots.append(at+(Vector2(texel*2.,0.) if turn==0 else (Vector2(texel,texel) if turn==1 else Vector2(texel,0.))))
		tints.append(tint)
	if not dots.is_empty():air.draw_multiline_colors(dots,tints,texel)

# One layer's streaks move all together, so each layer is laid out once as a sheet a
# little larger than the view and only pushed along, repeated over its edges.
var sheets_of_rain:={}
var rain_for:=[]
func rain_sheet(layer:int,count:int,lean:Vector2,texel:float,scale_px:float)->PackedVector2Array:
	var now=[view(),texel]
	if rain_for!=now or sheets_of_rain.size()>40:
		rain_for=now
		sheets_of_rain.clear()
	var key=[layer,count,lean]
	if sheets_of_rain.has(key):return sheets_of_rain[key]
	var depth=.68+layer*.22
	var lines=PackedVector2Array()
	lines.resize(count*2)
	for i in count:
		var id=i*3+layer
		var a=Vector2(fposmod(id*293.77,view().x+48.),fposmod(id*147.41+sin(id*7.17)*151.,view().y+48.))
		lines[i*2]=(a/texel).floor()*texel
		lines[i*2+1]=((a+lean*(11.+10.*fposmod(id*.618,1.))*depth*scale_px)/texel).floor()*texel
	sheets_of_rain[key]=lines
	return lines

# Which parts of the view lie in the light, in squares; two rows are looked at anew each time.
const SQUARES:=Vector2i(24,12)
var in_light:=PackedByteArray()
var light_row:=0
func look_for_light(ground:Array,much:float):
	var all=in_light.is_empty()
	if all:in_light.resize(SQUARES.x*SQUARES.y)
	var cell=view()/Vector2(SQUARES)
	for k in SQUARES.y if all else 2:
		light_row=(light_row+1)%SQUARES.y
		for x in SQUARES.x:
			var q=ground[0]+ground[1]*((x+.5)*cell.x)+ground[2]*((light_row+.5)*cell.y)
			in_light[light_row*SQUARES.x+x]=int(game.lights.lit(q.x,q.y)*much>.12)

# pace: pixels per unit of drift sideways, pixels per second down. lean: one streak.
func streaks(count:int,pace:Vector2,lean:Vector2,tint:Color):
	var w=game.weather
	var scale_px=view().y/720.
	var eye=w.travel*view().y
	var texel=view().y/game.pixel.material.get_shader_parameter("lines") if game.pixel.visible else 1.
	var night_blind=game.pitch()
	var light=(.54+.46*(1.-game.night()))*(1.-.86*night_blind)
	var roofed=mode=="foot" and game.life.on and game.life.dry>.5
	var ground=ground_map() if night_blind>.02 or roofed else []
	if night_blind>.02:look_for_light(ground,night_blind)
	else:in_light.clear()
	var bright=PackedVector2Array()
	var wide=view()+Vector2(48.,48.)
	# In steps too small to see, so that a sheet lasts.
	count=ceili(count/8.)*8
	lean.x=snappedf(lean.x,.06)
	for layer in 3:
		var depth=.68+layer*.22
		var offset=Vector2(w.drift*pace.x,w.clock*pace.y)*depth*scale_px-eye*depth
		offset=(Vector2(fposmod(offset.x,wide.x),fposmod(offset.y,wide.y))/texel).floor()*texel
		var lines=rain_sheet(layer,count,lean,texel,scale_px)
		var col=Color(tint.r*light,tint.g*light,tint.b*light,tint.a+.095*layer)
		var thick=maxf(1.,scale_px*(.86+layer*.29))
		if not roofed:
			for k in 4:
				air.draw_set_transform(offset-Vector2(24.,24.)-Vector2(wide.x*(k%2),wide.y*(k/2)))
				air.draw_multiline(lines,col,thick)
			air.draw_set_transform(Vector2.ZERO)
			if ground.is_empty():continue
		var seen=PackedVector2Array()
		var per=Vector2(SQUARES)/view()
		for i in range(0,count*2,2):
			var a=lines[i]+offset
			if a.x>=wide.x:a.x-=wide.x
			if a.y>=wide.y:a.y-=wide.y
			a-=Vector2(24.,24.)
			if roofed:
				var q=ground[0]+ground[1]*a.x+ground[2]*a.y
				if game.life.keeps_off(q):continue
				seen.append(a)
				seen.append(a+lines[i+1]-lines[i])
			if in_light.is_empty() or a.x<0. or a.y<0. or a.x>=view().x or a.y>=view().y:continue
			if in_light[int(a.y*per.y)*SQUARES.x+int(a.x*per.x)]:
				bright.append(a)
				bright.append(a+lines[i+1]-lines[i])
		if not seen.is_empty():air.draw_multiline(seen,col,thick)
	if not bright.is_empty():air.draw_multiline(bright,Color(1.,.93,.78,.5),maxf(1.,scale_px*1.2))

# Date, clock and temperature; a storm warning takes turns with them.
const ALARM=Color("ff7a4d")
func status()->Array:
	var c=game.climate
	if (c.omen>.12 or c.severe>.3) and fposmod(game.weather.clock,5.)<2.6:
		return ["FIRTINA YAKLAŞIYOR" if c.severe<=.3 else game.L.upper(c.title(game.weather.snowfall>game.weather.rain)),ALARM]
	return ["%s   %s   %d°"%[c.date(),c.clock(),game.temperature()],GOLD]

# Pause screen: when it is and what the sky does, with ways to skip ahead.
const SKIPS=[["later","+6 SAAT"],["season","MEVSİM"],["storm","FIRTINA"]]
func skip_rect(i:int):
	return Rect2(size.x-294+i*80,138,75,36)

func draw_calendar():
	var c=game.climate
	var free=game.at_large()
	glass(Rect2(size.x-304,72,255,112 if free else 60))
	dial(Vector2(size.x-279,98))
	label(Vector2(size.x-258,95),"%s   %s"%[c.date(),c.clock()],13)
	label(Vector2(size.x-258,112),game.outlook(),11,ALARM if c.omen>.12 or c.severe>.3 else GOLD)
	label(Vector2(size.x-258,126),"Nem %%%d   Rüzgâr %d km/s"%[roundi(game.weather.moist*20.)*5,roundi(game.weather.speed)],10,Color(WHITE,.72))
	if not free:return
	for i in SKIPS.size():
		frame(skip_rect(i),Color(1.,1.,1.,.07),RIM,10)
		label(skip_rect(i).position+Vector2(37,23),SKIPS[i][1],11,TEAL,true)

# --- Signs shared by the views ---------------------------------------------------------

# A clock without figures: noon above, midnight below, the sun or the moon within.
func dial(at:Vector2,k_:=1.):
	pen.move(at,0.,Vector2(k_,k_))
	var p=Vector2.ZERO
	pen.arc(p,13.,0.,TAU,40,Color(1.,1.,1.,.2),1.5,true)
	# In steps of ten minutes, so that it is the same shape for a while.
	var day=snappedf(fposmod(game.climate.time,1.),1./144.)
	pen.arc(p,13.,PI*.5,PI*.5+TAU*day,40,Color(GOLD,.75),1.5,true)
	pen.circle(p+Vector2.from_angle(PI*.5+TAU*day)*13.,2.6,WHITE,true,-1,true)
	if game.night()<.5:
		pen.circle(p,4.2,GOLD,true,-1,true)
		for k in 8:
			var d=Vector2.from_angle(k*PI/4.)
			pen.line(p+d*5.8,p+d*7.8,GOLD,1.4,true)
	else:
		var moon=PackedVector2Array()
		for k in 13:moon.append(p+Vector2(1.5,0.)+Vector2.from_angle(PI*.5+PI*k/12.)*6.5)
		for k in range(1,12):moon.append(p+Vector2(1.5,0.)+Vector2.from_angle(PI*1.5-PI*k/12.)*Vector2(2.6,6.5))
		pen.face(moon,Color("dfe8f2"))
	pen.move(Vector2.ZERO)

func draw_plate():
	disc(Vector2(83,43),18)
	for dx in [-4.,4.]:pen.line(Vector2(83+dx,37),Vector2(83+dx,49),WHITE,3.2,true)
	if looks.time():
		var bad=looks.storm()
		frame(PLATE,GLASS,Color(ALARM,.8) if bad else RIM,16)
		dial(PLATE.position+Vector2(17,16),.76)
		var y=PLATE.position.y+20.5
		label(Vector2(PLATE.position.x+34,y),game.climate.clock(),13)
		label(Vector2(PLATE.position.x+75,y),"%d°"%game.temperature(),13,ALARM if bad else GOLD)
	draw_row()
	# The name of the place, once on the way in; a storm is announced there as well.
	var c=Vector2(size.x*.5,40.)
	if game.sim.springs.spill.lies and mode=="drive" or game.life.on and game.life.lesson.shown():return
	if looks.stirred("warning"):
		word(c+Vector2(0,28),game.L.upper(game.climate.title(game.weather.snowfall>game.weather.rain)) if game.climate.severe>.3 else "FIRTINA YAKLAŞIYOR",16,ALARM,true)
	elif looks.stirred("place"):
		var a=clampf(looks.until.place-looks.clock,0.,1.)
		word(c+Vector2(0,28),looks.place,17,Color(WHITE,a),true)
		word(c+Vector2(0,44),game.climate.date(),11,Color(GOLD,a),true)

func draw_row():
	for what in looks.row("foot" if mode=="foot" or mode=="tune" and game.walker.active else "drive"):
		var c=slot(what).get_center()
		match what:
			"lights":
				var state=game.lights.state
				draw_lamp(slot(what),state>0,2.4 if state==1 else 0.,GOLD if state!=2 else Color("8fc4ff"))
				# One dot per headlight once one of them is cracked or gone.
				if game.sim.lamps[0]<.75 or game.sim.lamps[1]<.75:
					for i in 2:
						var lens=game.sim.lamps[i]
						pen.circle(c+Vector2(-4+i*8,13),2.6,TEAL if lens>=.75 else (GOLD if lens>.25 else RED),true,-1,true)
			"fog":draw_fog()
			"view":draw_view()
			"torch":draw_lamp(slot(what),game.lights.torch)
			"flame":life_screen.draw_flame(c)
			"goggles","glass":
				var kit=game.life.kit
				var on=kit.gazing if what=="glass" else kit.lit
				var col=GOLD if what=="glass" else (Color("7fe08f") if kit.worn().get("id","")=="nvg" else Color("e8743a"))
				disc(c,18,Color(col.r*.3,col.g*.3,col.b*.3,.85) if on else GLASS,Color(col,.9) if on else RIM,2 if on else 1)
				if what=="goggles":
					pen.arc(c,18.,-PI*.5,-PI*.5+TAU*clampf(kit.worn().get("charge",0.),.01,1.),28,col,2.4,true)
				var ink=col if on else DIM
				for s in [-1.,1.]:
					pen.line(c+Vector2((3. if what=="glass" else 4.6)*s,-7),c+Vector2(5.*s,4),ink,5.,true)
					pen.circle(c+Vector2(5.2*s,5),3.6,ink,true,-1,true)
				pen.line(c+Vector2(-5,-3),c+Vector2(5,-3),ink,2.,true)
			"wand":draw_wand()
			"map":
				disc(c,18)
				for k in 3:
					var x=-8.+k*5.4
					pen.face(PackedVector2Array([c+Vector2(x,-6. if k%2==0 else -3.),c+Vector2(x+5.,-3. if k%2==0 else -6.),c+Vector2(x+5.,8. if k%2==0 else 5.),c+Vector2(x,5. if k%2==0 else 8.)]),Color(WHITE,.95 if k%2==0 else .7))
			"more":
				var open=looks.tray()
				if open:disc(c,18,Color(TEAL,.85),RIM)
				else:disc(c,18,Color(GLASS,.4),Color(1.,1.,1.,.1))
				for k in 3:pen.circle(c+Vector2(-6.5+6.5*k,0),2.2,INK if open else Color(WHITE,.85),true,-1,true)

# A round switch with a lamp in it.
func draw_lamp(at:Rect2,on:bool,rise:=0.,col:=GOLD):
	var c=at.get_center()
	disc(c,18,Color(.3,.21,.06,.8) if on else GLASS,Color(col,.9) if on else RIM,2 if on else 1)
	lamp_icon(c+Vector2(-6,0),col if on else DIM,3 if on else 0,rise)

# A car from above.
func car_icon(p:Vector2,col:Color,k:=1.):
	draw_style_box(plain(col,3),Rect2(p-Vector2(5.5,10)*k,Vector2(11,20)*k))
	draw_rect(Rect2(p+Vector2(-3.8,-4.6)*k,Vector2(7.6,3.4)*k),INK)
	draw_rect(Rect2(p+Vector2(-3.8,4.)*k,Vector2(7.6,2.6)*k),INK)
	for s in [-1.,1.]:
		for y in [-6.,5.]:draw_rect(Rect2(p+Vector2(5.9*s-1.1,y-2.4)*k,Vector2(2.2,4.8)*k),col)

func plain(col:Color,r:int)->StyleBoxFlat:
	var key=[col,r]
	if not styles.has(key):
		var s=StyleBoxFlat.new()
		s.bg_color=col
		s.set_corner_radius_all(r)
		styles[key]=s
	return styles[key]

# The big button: what is done here, and with what. icon is called with its middle.
func act(at:Vector2,text:String,sub:="",icon=null,col:=TEAL,down:=false):
	disc(at,46,Color(col,.9) if down else Color(.03,.085,.115,.78),Color(col,.95),3)
	var ink=INK if down else col
	var y=2. if sub!="" else 6.
	if icon!=null:
		icon.call(at+Vector2(0,-17))
		y+=9.
	label(at+Vector2(0,y),text,fit(text,17 if icon==null else 15,78),ink,true)
	if sub.length()>17:sub=sub.substr(0,16).strip_edges()+"…"
	if sub!="":label(at+Vector2(0,y+15),sub,fit(sub,11,64),INK if down else WHITE,true)

# A small round button with its name under it.
func small(c:Vector2,text:String,icon:Callable,rim:=RIM):
	disc(c,21,GLASS,rim)
	icon.call(c)
	if looks.names():word(c+Vector2(0,32),text,fit(text,9,66),WHITE,true)

# A stick with a star.
func wand_icon(c:Vector2,col:Color):
	pen.line(c+Vector2(-9,9),c+Vector2(1,-1),col,3.,true)
	var star=PackedVector2Array()
	for k in 8:star.append(c+Vector2(4,-4)+Vector2.from_angle(k*PI/4.-PI*.5)*(8. if k%2==0 else 2.9))
	pen.face(star,col)

# A lamp whose rays bend down through a wavy line.
func draw_fog():
	var on=game.lights.fog
	var col=Color("f2c14e") if on else DIM
	var c=fog_rect().get_center()
	disc(c,18,Color(.3,.21,.06,.8) if on else GLASS,Color(col,.9) if on else RIM,2 if on else 1)
	c.x-=6.
	pen.arc(c,6.5,-PI*.5,PI*.5,12,col,2.2,true)
	pen.line(c+Vector2(0,-6.5),c+Vector2(0,6.5),col,2.2)
	for i in 3:pen.line(c+Vector2(9.5,-5.+i*4.6),c+Vector2(17.,-2.6+i*4.6),col,1.8,true)
	var wave=PackedVector2Array()
	for k in 9:wave.append(c+Vector2(13.+1.6*sin(k*1.6),-8.+k*2.2))
	pen.path(wave,col,1.6,true)

# A frame around the car: wide for the high view, tight for the close one.
func draw_view():
	var c=view_rect().get_center()
	disc(c,18)
	var far=10.5 if game.close_view else 7.
	var col=GOLD if game.close_view else WHITE
	for x in [-1.,1.]:
		for y in [-1.,1.]:
			var q=c+Vector2(x*far,y*far*.8)
			pen.path(PackedVector2Array([q-Vector2(x*4.5,0),q,q-Vector2(0,y*4.5)]),WHITE,1.8,true)
	var s=1. if game.close_view else .55
	draw_rect(Rect2(c-Vector2(4.,6.)*s,Vector2(8.,12.)*s),col)
	draw_rect(Rect2(c-Vector2(2.6,2.4)*s,Vector2(5.2,2.4)*s),INK)

func draw_wand():
	var r=wand_rect()
	disc(r.get_center(),18,GLASS,Color(GOLD,.7))
	wand_icon(r.get_center(),GOLD)

func draw_mark(what:String,c:Vector2,col:Color):
	match what:
		"feats":
			pen.circle(c+Vector2(0,-2),8.,col,false,2.2,true)
			pen.path(PackedVector2Array([c+Vector2(-5,5),c+Vector2(-6,12),c+Vector2(0,8),c+Vector2(6,12),c+Vector2(5,5)]),col,2.2,true)
			pen.circle(c+Vector2(0,-2),2.4,col,true,-1,true)
		"records":
			for k in 4:pen.line(c+Vector2(-9,-7.5+k*5.),c+Vector2([9,5,8,2][k],-7.5+k*5.),col,2.,true)
		"life":
			pen.face(PackedVector2Array([c+Vector2(-6,3),c+Vector2(-3.5,-4),c+Vector2(0,-10),c+Vector2(2.5,-4.5),c+Vector2(4.5,-6),c+Vector2(6.5,3),c+Vector2(3.5,7),c+Vector2(-3.5,7)]),col)
			for s in [-1.,1.]:pen.line(c+Vector2(-9,12.+s*1.2),c+Vector2(9,12.-s*1.2),col,2.4,true)
		"creative":wand_icon(c,col)
		"free","restart":car_icon(c,col)
		"snow":
			for k in 3:
				var d=Vector2.from_angle(k*PI/3.+PI*.5)*10.
				pen.line(c-d,c+d,col,2.,true)
				for s in [-1.,1.]:
					for a in [.8,-.8]:pen.line(c+d*s*.62,c+d*s*.62+(d*s).rotated(a)*.36,col,1.6,true)
		"worlds":
			pen.arc(c,10.,0.,TAU,28,col,2.,true)
			pen.line(c+Vector2(-10,0),c+Vector2(10,0),col,1.5,true)
			for s in [-1.,1.]:pen.path(PackedVector2Array([c+Vector2(0,-10),c+Vector2(4.4*s,-5.5),c+Vector2(5.6*s,0),c+Vector2(4.4*s,5.5),c+Vector2(0,10)]),col,1.5,true)
		"tune":
			for k in 3:
				var y=-6.+k*6.
				pen.line(c+Vector2(-10,y),c+Vector2(10,y),Color(col,.6),1.8,true)
				pen.circle(c+Vector2([-4.,5.,-1.][k],y),3.,col,true,-1,true)
		"play":pen.face(PackedVector2Array([c+Vector2(-6,-9),c+Vector2(9,0),c+Vector2(-6,9)]),col)
		"home":
			pen.path(PackedVector2Array([c+Vector2(-10,0),c+Vector2(0,-9),c+Vector2(10,0)]),col,2.4,true)
			pen.path(PackedVector2Array([c+Vector2(-7,0),c+Vector2(-7,9),c+Vector2(7,9),c+Vector2(7,0)]),col,2.4,true)

func _draw():
	if not game:return
	chart.wanted=false
	tied=false
	drawn_in=Engine.get_process_frames()
	pen.begin()
	if rain_count()+snow_flakes()==0:air.hide()
	var heard=game.life.hush.asked
	face()
	plaque.draw()
	# Whoever draws the gauge asks for its voice as well.
	var voice=game.life.hush.asked!=heard
	if ear.visible!=voice:ear.visible=voice
	ear.modulate.a=self_modulate.a
	if chart.visible!=chart.wanted:chart.visible=chart.wanted

# Dark behind the words on the left, clear on the right. Strips share their edges and blend
# between them: overlapping bars showed as lines.
const WIDTH:=470.
func backdrop(full:float):
	for i in ceili((full+366.)/30.):
		var from=Color(.026,.088,.123,.93*(1.-smoothstep(full,full+(366. if full<300. else 170.),i*30.)))
		var to=Color(from,.93*(1.-smoothstep(full,full+(366. if full<300. else 170.),i*30.+30.)))
		draw_polygon(PackedVector2Array([Vector2(i*30,0),Vector2(i*30+30,0),Vector2(i*30+30,size.y),Vector2(i*30,size.y)]),PackedColorArray([from,to,to,from]))

func face():
	if mode=="map":
		chart.full()
		return
	if game.moving_to!=0:
		backdrop(WIDTH)
		label(Vector2(64,size.y*.5-14),"DÜNYA KURULUYOR",28,GOLD)
		label(Vector2(66,size.y*.5+14),"Tohum "+game.Genesis.show(game.moving_to),16,WHITE)
		label(Vector2(66,size.y*.5+36),"Kıyılar, dağlar, yollar ve şehirler çiziliyor",12,DIM)
		return
	if mode=="maker":
		backdrop(WIDTH)
		maker.draw()
		return
	if mode=="worlds":
		draw_rect(whole(),Color(.026,.088,.123,.9))
		worlds.draw()
		return
	if mode=="feats":
		honours.draw()
		return
	if mode=="records":
		records.draw()
		return
	if mode=="wand":
		palette.draw()
		return
	if mode=="home":
		title.draw()
		return
	if mode=="foot" or mode=="tune":
		if game.walker.active or mode=="foot":foot_draw()
		else:drive_draw()
		if mode=="tune":
			draw_rect(whole(),Color(.02,.05,.07,.35))
			looks.draw()
		return
	if mode=="drive":
		drive_draw()
		return
	var h=size.y*.5
	if mode!="drive":
		backdrop(168.)
		for q in [[Rect2(size.x-294,22,125,38),"PİKSEL",game.pixel_style],[Rect2(size.x-161,22,112,38),"SES",music]]:
			var r:Rect2=q[0]
			glass(r,19)
			label(r.position+Vector2(17,24),q[1],12,WHITE if q[2] else DIM)
			var knob=Rect2(r.end.x-48,r.position.y+10,34,18)
			frame(knob,Color(TEAL,.85) if q[2] else Color(1.,1.,1.,.12),Color(1.,1.,1.,.2),9)
			pen.circle(knob.position+Vector2(25 if q[2] else 9,9),6.4,INK if q[2] else DIM,true,-1,true)
		if mode=="pause":
			label(Vector2(65,h-76),"MOLA",36)
			label(Vector2(68,h-39),game.L.region(game.here()),16,GOLD)
			label(Vector2(68,h-10),"Serbest sürüş" if game.life.creative.ride!="" else "Yaratıcı mod" if game.life.creative.on else game.life.lasted()+" hayattasın" if game.life.on else "Yürüyorsun" if game.walker.active else "HASAR  %d%%     /     DRİFT  %d m" % [game.sim.damage*100,game.total_slide],13)
		for i in options().size():
			var rect=menu_rect(i)
			var what=options()[i][0]
			var ink=INK if i==0 else WHITE
			frame(rect,Color(GOLD,.96) if i==0 else GLASS,Color(1.,1.,1.,.35) if i==0 else RIM,13)
			draw_mark(what,rect.position+Vector2(29,25),INK if i==0 else (TEAL if what=="snow" else GOLD))
			label(rect.position+Vector2(56,31),options()[i][1],16,ink)
			if what=="records" and game.life.saga.fresh>0:pen.circle(rect.position+Vector2(162,25),4.,Color("d9483b"),true,-1,true)
			arrow(Vector2(rect.end.x-24,rect.get_center().y),0.,ink,.6)
		if mode=="pause":
			var r=seed_rect()
			frame(r,GLASS,RIM,13)
			draw_mark("worlds",r.position+Vector2(29,25),GOLD)
			label(r.position+Vector2(56,23),game.Genesis.show(game.L.SEED),16,WHITE)
			label(r.position+Vector2(56,39),"Tohum kopyalandı" if copied==game.L.SEED else "Dünyanın tohumu: kopyala",11,TEAL if copied==game.L.SEED else DIM)
			draw_calendar()
			var rows=game.meter.lines()
			glass(Rect2(size.x-388,size.y-34-rows.size()*17,339,14+rows.size()*17))
			for i in rows.size():label(Vector2(size.x-376,size.y-26-(rows.size()-1-i)*17),rows[i],11,WHITE if i==rows.size()-1 else GOLD)

# Arrows and the red triangle, each lit while its lamps are.
func draw_stalk():
	if not looks.signals():return
	var b=game.lights.blinkers
	for i in 3:
		var c=stalk_at(i)
		var chosen=b.hazard if i==1 else b.turn==i-1
		var lit=b.closed and (b.hazard or chosen)
		var col=(Color("ff5a3c") if i==1 else Color("63e08a")) if lit else (WHITE if chosen else Color(WHITE,.62))
		disc(c,18,Color(col.darkened(.72),.85) if lit else Color(GLASS,GLASS.a*.8),Color(col,.9) if chosen else RIM,2 if chosen else 1)
		if i==1:
			var tri=PackedVector2Array()
			for k in 4:tri.append(c+Vector2(0,1.5)+Vector2.from_angle(-PI*.5+TAU*k/3.)*9.5)
			pen.path(tri,col,2.2,true)
		else:
			var s=float(i-1)
			pen.face(PackedVector2Array([c+Vector2(9.5*s,0),c+Vector2(0,-8.5),c+Vector2(0,-3.6),c+Vector2(-8.*s,-3.6),c+Vector2(-8.*s,3.6),c+Vector2(0,3.6),c+Vector2(0,8.5)]),col)

func drive_draw():
	draw_plate()
	draw_stalk()
	if looks.radius()>0.:chart.mini()
	draw_gauge()
	if game.sim.springs.spill.lies:
		var r=right_rect()
		if not game.at_large():word(r.get_center()+Vector2(0,4),"Araba devrildi. İn ve dışarıdan doğrult",13,GOLD,true)
		else:
			frame(r,Color(GOLD,.94),Color(1.,1.,1.,.35),23)
			label(r.get_center()+Vector2(0,6),"DOĞRULT",17,INK,true)
	if game.can_walk():
		var door=exit_rect()
		frame(door,Color(GOLD,.94),Color(1.,1.,1.,.35),21)
		man_icon(door.position+Vector2(22,21),INK)
		label(door.position+Vector2(47,27),"İN",16,INK,true)
	if game.life.on:
		var on=game.life.cars.driving!=null and game.life.cars.driving.on
		# Nobody turns the engine off at speed.
		if has_key():frame(key_rect(),GLASS if on else Color(TEAL,.92),RIM if on else Color(1.,1.,1.,.35),21)
		if has_key():label(key_rect().get_center()+Vector2(0,5),"KAPAT" if on else "MARŞ",14,WHITE if on else INK,true)
		life_screen.draw_ride()
	elif game.drift_length>1.:
		var x=size.x-250.
		word(Vector2(x,34),"DRİFT",10,WHITE,true)
		word(Vector2(x,54),"%d m"%int(game.drift_length),20,GOLD,true)
	for k in positions():
		var pos=positions()[k]
		var active=k in fingers.values()
		var gas=k=="gas"
		# Drawn smaller than what the finger hits.
		var extent=Vector2(34,44 if gas else (25 if k=="brake" else 33))
		var fill=Color(GOLD,.92) if active else (Color(.23,.17,.07,.5) if gas else Color(GLASS,.42))
		frame(Rect2(pos-extent,extent*2.),fill,Color(GOLD,.9 if active else .6) if gas or active else RIM,33 if k in ["left","right"] else 17)
		var col=INK if active else (GOLD if gas else WHITE)
		if k in ["left","right"]:arrow(pos+Vector2(-2 if k=="left" else 2,0),PI if k=="left" else 0.,col,1.25)
		elif gas:
			arrow(pos+Vector2(0,-14),-PI*.5,col,.8)
			label(pos+Vector2(0,16),"GAZ",17,col,true)
		elif k=="reverse":
			label(pos+Vector2(0,1),"FREN",14,col,true)
			label(pos+Vector2(0,16),"GERİ",10,Color(col,.75),true)
		else:
			pen.arc(pos+Vector2(0,-7),8.5,0.,TAU,28,Color("ff7a4d") if not active else INK,1.8,true)
			label(pos+Vector2(0,-3),"P",11,Color("ff7a4d") if not active else INK,true)
			label(pos+Vector2(0,17),"EL FRENİ",10,col,true)

# The engine can be started or stopped here: always while it is off, else at a standstill.
func has_key()->bool:
	return game.life.on and (game.life.cars.driving==null or not game.life.cars.driving.on or game.sim.v.length()<2. or looks.tray())

# Speed and gear in the middle, a thin line of revs below; over them what the car needs.
func gauge_at()->Vector2:
	return Vector2(size.x*.5,size.y-38)

func draw_gauge():
	var sim=game.sim
	var c=gauge_at()
	var back=sim.forward_speed< -.5
	if looks.speed():
		var text=str(roundi(sim.v.length()*3.6))
		var wide=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,30).x
		word(c+Vector2(0,10),text,30,WHITE,true)
		word(c+Vector2(wide*.5+6,10),"km/sa",10,Color(WHITE,.8))
		word(c+Vector2(-wide*.5-19,10),"R" if back else str(sim.gear+1),16,WHITE if back else GOLD)
		var rev=clampf((sim.rpm-sim.IDLE)/(sim.REDLINE-sim.IDLE),0.,1.)
		draw_rect(Rect2(c+Vector2(-52,17),Vector2(104,4)),Color(.03,.09,.12,.55))
		draw_rect(Rect2(c+Vector2(-51,18),Vector2(102.*rev,2)),Color("ff7a4d") if rev>.86 else GOLD)
	var all=looks.vitals()
	for i in all.size():
		var q=all[i]
		var y=c.y-26.-i*14.
		word(Vector2(c.x-50,y),q[0],10,RED if q[3] and fposmod(game.weather.clock,.9)<.45 else WHITE)
		draw_rect(Rect2(c.x-5,y-7,56,6),Color(.03,.09,.12,.6))
		bar(Rect2(c.x-4,y-6,54,4),q[1],RED if q[3] else q[2])
	if not game.life.on:draw_tyres(Vector2(c.x+64,c.y-30))

# Free drive: the four wheels from above, shown once a tyre has gone or an arm is bent.
func draw_tyres(at:Vector2):
	var sim=game.sim
	var bad=false
	for i in 4:bad=bad or sim.flats[i]>.3 or sim.corners[[0,2,1,3][i]]>.3
	if not bad:return
	var r=Rect2(at,Vector2(92 if sim.flats.max()>.3 else 44,38))
	glass(r)
	var c=at+Vector2(22,19)
	draw_rect(Rect2(c-Vector2(5,12),Vector2(10,24)),DIM,false,1.4)
	for i in 4:
		var q=c+Vector2(-9 if i<2 else 9,-8 if i%2==0 else 8)
		var hurt=sim.corners[[0,2,1,3][i]]
		draw_rect(Rect2(q-Vector2(2.4,4.4),Vector2(4.8,8.8)),RED if sim.flats[i]>.3 else (GOLD if hurt>.3 else TEAL))
	if sim.flats.max()>.3:
		label(at+Vector2(40,17),"LASTİK",10,DIM)
		label(at+Vector2(40,30),"PATLAK",11,RED)

func man_icon(p:Vector2,col:Color):
	pen.circle(p+Vector2(1,-8),3.2,col,true,-1,true)
	pen.line(p+Vector2(0,-4),p+Vector2(-1,3),col,3.6,true)
	pen.path(PackedVector2Array([p+Vector2(-1,3),p+Vector2(4,6),p+Vector2(4,11)]),col,2.4,true)
	pen.path(PackedVector2Array([p+Vector2(-1,3),p+Vector2(-4,7),p+Vector2(-7,10)]),col,2.4,true)
	pen.path(PackedVector2Array([p+Vector2(0,-3),p+Vector2(5,0),p+Vector2(8,-2)]),col,2.,true)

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
		if chart.hit(p):
			action.emit("map")
			return
		for what in looks.row("foot"):
			if what=="flame" or not slot(what).grow(2).has_point(p):continue
			if what=="more":open_tray()
			else:action.emit(what)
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
		# A finger resting on the border does not flicker between a run and a walk.
		sprint=push.length()>(RUN_OUTSIDE if game.life.on else RUN_AT)-(.17 if sprint else 0.)
	queue_redraw()

func foot_draw():
	var a=game.walker
	if game.life.on and game.life.arrival.quiet():
		game.life.arrival.draw(self)
		return
	draw_plate()
	draw_stick()
	if looks.radius()>0. and not game.life.depths.below and (not game.life.on or game.life.over=="" and not game.life.body.asleep):chart.mini()
	if game.life.on:
		if game.life.depths.dim>0.:draw_rect(Rect2(Vector2.ZERO,size),Color(.02,.03,.035,smoothstep(0.,.7,game.life.depths.dim)))
		if life_screen.open=="" and game.life.over=="":game.life.hush.draw(self)
		life_screen.draw()
		game.life.arrival.draw(self)
		return
	# Where the car waits, once it is out of sight.
	var point=spot(Vector3(a.car_pos.x,a.car_high+1.4,a.car_pos.y))
	var clamped=point.clamp(Vector2(80,104),size-Vector2(80,80))
	# Keep clear of the map.
	if clamped.x<190. and clamped.y<240.:clamped.x=190.
	if point!=clamped and not a.can_board():
		var way=(point-size*.5).normalized()
		disc(clamped,20)
		var tip=PackedVector2Array()
		for v in [Vector2(30,0),Vector2(22.5,-6),Vector2(22.5,6)]:tip.append(clamped+v.rotated(way.angle()))
		pen.face(tip,GOLD)
		car_icon(clamped,GOLD,.85)
		word(clamped+Vector2(0,33),"%d m"%roundi(a.car_pos.distance_to(a.hero.p)),11,WHITE,true)
	if a.can_board():act(Vector2(size.x-119,size.y-89),"DOĞRULT" if game.sim.springs.spill.over() else "BİN","",func(p):car_icon(p,TEAL))

func draw_stick():
	var held=stick_id>=0
	var pad=stick_center if held else Vector2(136,size.y-91)
	disc(pad,56,Color(.03,.08,.11,.34 if held else .16),Color(GOLD,.85) if sprint else Color(1.,1.,1.,.4 if held else .2),2)
	if held or looks.names():
		for k in 4:arrow(pad+Vector2.from_angle(k*PI*.5)*46.,k*PI*.5,Color(1.,1.,1.,.4 if held else .28),.36)
	var thumb=pad+stick*36.
	disc(thumb,23,Color(GOLD,.92) if sprint else Color(.89,.97,.95,.8 if held else .45),Color(1.,1.,1.,.5))
	if not game.life.on:return
	# What is left of his breath, once he has used some.
	var body=game.life.body
	if body.breath>=.97:return
	var full=clampf(body.breath/maxf(.2,body.lung_room()),0.,1.)
	pen.arc(pad,63,PI*.75,PI*2.25,48,Color(.03,.08,.11,.45),5.,true)
	pen.arc(pad,63,PI*.75,PI*.75+PI*1.5*full,48,RED if body.winded else TEAL,3.,true)

func _exit_tree():
	for page in [maker,worlds]:page.pad.finish()
