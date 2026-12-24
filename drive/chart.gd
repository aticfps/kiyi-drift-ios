extends Control
# The map on the screen: a small round one while playing, and the whole screen when it is
# tapped. What was seen lies open, everything else under fog. drive/atlas.gd keeps what he
# knows and draws the sheets; this shows them behind the rest of the HUD.
const L=preload("res://world/land.gd")
const Atlas=preload("res://drive/atlas.gd")
const S:=Atlas.SHEET
# The small one, and how many metres lie on one point of it, on foot and at the wheel.
# Under the pause button, as large as he likes it (drive/looks.gd).
var RADIUS:float:
	get:return hud.looks.radius()
var AT:Vector2:
	get:return Vector2(64.+RADIUS,74.+RADIUS)
const NEAR:=2.1
const FAR:=3.9
const CLOSEST:=1.
const WIDEST:=14.
# From here on out the sheets are shown a quarter as fine.
const COARSE:=5.
const KEEP:=48
const KEEP_SMALL:=700

var hud
var game
var atlas
var ground:=Control.new()
var fog:=Control.new()
# Middle on the screen, the place there, metres to a point, turn, radius (0: all of it).
var mid:=Vector2.ZERO
var place:=Vector2.ZERO
var spread:=NEAR
var turn:=0.
var disc:=0.
# Sheet -> {"img","tex","done": houses on it,"used"}, and the coarse ones.
var sheets:={}
var small:={}
var masks:={}
var blank:ImageTexture
var job=null
var clock:=0
# The big map: what lies in its middle, and the fingers on it.
var centre:=Vector2.ZERO
var zoom:=4.
var fingers:={}
var moved:=0.
var pinched:=false
var named:={}
# Set while the HUD draws itself, when there is a map in this view.
var wanted:=false

func setup(to):
	hud=to
	game=to.game
	show_behind_parent=true
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_IGNORE
	blank=ImageTexture.create_from_image(full_mask())
	for q in [[ground,0.,TEXTURE_FILTER_LINEAR_WITH_MIPMAPS],[fog,1.,TEXTURE_FILTER_LINEAR]]:
		var c=q[0]
		c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		c.mouse_filter=MOUSE_FILTER_IGNORE
		c.texture_filter=q[2]
		c.material=ShaderMaterial.new()
		c.material.shader=preload("res://drive/chart.gdshader")
		c.material.set_shader_parameter("grains",preload("res://art/grains.png"))
		c.material.set_shader_parameter("mist",q[1])
		add_child(c)
	ground.draw.connect(draw_ground)
	fog.draw.connect(draw_fog)
	hide()

func materials()->Array:
	return [ground.material,fog.material]

static func full_mask()->Image:
	var i=Image.create_empty(4,4,false,Image.FORMAT_L8)
	i.fill(Color.WHITE)
	return i

# The land is about to be another: nothing drawn of this one is right any more.
func leave():
	if job!=null:WorkerThreadPool.wait_for_task_completion(job.task)
	job=null
	sheets={}
	small={}
	masks={}
	named={}

func _exit_tree():
	if job!=null:WorkerThreadPool.wait_for_task_completion(job.task)
	job=null

# The survivor's map or that of the free drive: the land is the same, the houses may differ.
func use(which):
	if is_same(atlas,which):return
	atlas=which
	sheets={}
	small={}
	masks={}
	named={}

# --- Sheets -----------------------------------------------------------------------------

func _process(_dt):
	if job!=null and WorkerThreadPool.is_task_completed(job.task):collect()

func collect():
	WorkerThreadPool.wait_for_task_completion(job.task)
	sheets[job.t]={"img":job.box.img,"tex":null,"done":0,"used":clock}
	job=null
	hud.queue_redraw()
	if visible:redraw()

func order(t:Vector2i):
	if job!=null:return
	var box={}
	job={"t":t,"box":box,"task":WorkerThreadPool.add_task(func():box.img=Atlas.draw(t),false,"map")}

# The picture of a sheet, or null while it is still being drawn.
func sheet(t:Vector2i,coarse:bool)->Texture2D:
	var known=atlas.houses.get(t,PackedInt64Array()).size()
	if coarse and small.has(t) and small[t].done==known:return small[t].tex
	var e=sheets.get(t)
	if e==null:return small[t].tex if small.has(t) else null
	e.used=clock
	if e.tex==null or e.done<known:
		for k in range(e.done,known):Atlas.stamp(e.img,Atlas.house_from(atlas.houses[t][k]))
		e.done=known
		if e.tex==null:e.tex=ImageTexture.create_from_image(e.img)
		else:e.tex.update(e.img)
		var little=e.img.duplicate()
		little.resize(Atlas.PX/4,Atlas.PX/4,Image.INTERPOLATE_BILINEAR if known==0 else Image.INTERPOLATE_CUBIC)
		if small.size()>KEEP_SMALL:small.clear()
		small[t]={"tex":ImageTexture.create_from_image(little),"done":known}
	return small[t].tex if coarse else e.tex

func forget():
	while sheets.size()>KEEP:
		var oldest=null
		for t in sheets:
			if oldest==null or sheets[t].used<sheets[oldest].used:oldest=t
		if sheets[oldest].used==clock:return
		sheets.erase(oldest)
	if masks.size()>KEEP_SMALL:masks.clear()

func veil(t:Vector2i)->Texture2D:
	var turned=atlas.turns.get(t,0)
	var m=masks.get(t)
	if m==null:
		m={"tex":ImageTexture.create_from_image(atlas.mask(t)),"turn":turned}
		masks[t]=m
	elif m.turn!=turned:
		m.tex.update(atlas.mask(t))
		m.turn=turned
	return m.tex

# --- View -------------------------------------------------------------------------------

func to_screen(p:Vector2)->Vector2:
	return mid+(p-place).rotated(turn)/spread
func to_land(q:Vector2)->Vector2:
	return place+((q-mid)*spread).rotated(-turn)
# The screen's up is the map's up: the close view is turned a little.
func lie()->float:
	return game.walker.YAW*smoothstep(0.,1.,game.nearness)

func reach()->float:
	return (disc if disc>0. else hud.size.length()*.5)*spread

func redraw():
	# The shader counts in the units of the view.
	var k=hud.scale.x
	var at=hud.to_view(mid)
	drawn_at=place
	ground.position=Vector2.ZERO
	fog.position=Vector2.ZERO
	for c in [ground,fog]:
		c.material.set_shader_parameter("disc",Vector3(at.x,at.y,disc*k))
		c.material.set_shader_parameter("spread",spread/k)
		c.material.set_shader_parameter("origin",Vector2(fposmod(place.x,1e5),fposmod(place.y,1e5))-place+Vector2(corner())*S)
		c.queue_redraw()

# Between two drawings the sheets are only pushed along under him.
var drawn_at:=Vector2.ZERO
func glide():
	if disc<=0.:return
	var way=((drawn_at-game.here()).rotated(turn)/spread).limit_length(24.)
	ground.position=way
	fog.position=way

func corner()->Vector2i:
	return Atlas.sheet_of(place)

func sheets_in_view()->Array:
	var r=reach()
	var from=Atlas.sheet_of(place-Vector2(r,r))
	var to=Atlas.sheet_of(place+Vector2(r,r))
	var out=[]
	for x in range(from.x,to.x+1):
		for y in range(from.y,to.y+1):
			var box=Rect2(Vector2(x,y)*S,Vector2(S,S))
			var gap=place.clamp(box.position,box.end).distance_to(place)
			if gap<r:out.append([gap,Vector2i(x,y)])
	out.sort_custom(func(a,b):return a[0]<b[0])
	return out

# Drawn in metres from the corner of the middle sheet, so that the numbers stay small.
func lay(c:Control):
	c.draw_set_transform_matrix(Transform2D(turn,Vector2.ONE/spread,0.,to_screen(Vector2(corner())*S)))

func draw_ground():
	if atlas==null:return
	clock+=1
	lay(ground)
	for q in sheets_in_view():
		if not atlas.seen.has(q[1]):continue
		var tex=sheet(q[1],spread>COARSE)
		if tex==null:order(q[1])
		else:ground.draw_texture_rect(tex,Rect2(Vector2(q[1]-corner())*S,Vector2(S,S)),false)
	forget()

func draw_fog():
	if atlas==null:return
	lay(fog)
	for q in sheets_in_view():
		var t=q[1]
		var box=Rect2(Vector2(t-corner())*S,Vector2(S,S))
		if (atlas.seen.has(t) or atlas.turns.has(t)) and (sheets.has(t) or small.has(t)):
			fog.draw_texture_rect_region(veil(t),box,Rect2(Atlas.RIM,Atlas.RIM,Atlas.N,Atlas.N),Color.WHITE,false,false)
		else:fog.draw_texture_rect(blank,box,false)

# --- Marks ------------------------------------------------------------------------------

# What of his own is worth finding again: [kind, place, word].
func marks()->Array:
	var out=[]
	var life=game.life
	if life.on:
		for q in life.shelters.list:out.append(["camp",q.p,"Barınak"])
		var beds=[]
		for k in life.builds.pieces:
			var q=life.builds.pieces[k]
			if not q.kind in life.builds.BEDS or q.n<life.builds.steps(q.kind):continue
			var p=life.builds.middle(k)
			if beds.all(func(b):return b.distance_to(p)>25.):beds.append(p)
		for p in beds:out.append(["home",p,"Ev"])
		for c in life.cars.list:
			if c.get("mine",false) and not is_same(c,life.cars.driving):out.append(["car",c.p,{"pickup":"Kamyonetin","van":"Minibüsün"}.get(c.get("kind",""),"Araban")])
		for q in life.hunt.traps:out.append(["trap",q.p,""])
		for q in life.fires.list:
			if q.lit and not q.has("camp"):out.append(["fire",q.p,""])
		out.append_array(life.events.marks())
		var hot=life.blaze.nearest(life.here(),400.)
		if not hot.is_empty():out.append(["blaze",life.blaze.middle(hot[0]),"Yangın"])
		for q in life.folk.known:out.append([q[0],q[1],q[2]])
		if life.fell!=Vector2.INF:out.append(["bag",life.fell,"Çantan"])
	elif game.walker.active:out.append(["car",game.walker.car_pos,"Araban"])
	for k in game.atlas().found:out.append(["sight",Vector2(k),game.atlas().found[k]])
	if atlas.pin!=Vector2.INF:out.append(["pin",atlas.pin,""])
	return out

func sign_of(kind:String,c:Vector2,k:=1.):
	var gold=hud.GOLD
	match kind:
		"car":hud.car_icon(c,hud.TEAL,.62*k)
		"home":
			hud.pen.face(PackedVector2Array([c+Vector2(-7,0)*k,c+Vector2(0,-7)*k,c+Vector2(7,0)*k]),gold)
			hud.draw_rect(Rect2(c+Vector2(-4.6,0)*k,Vector2(9.2,6)*k),gold)
		"camp":hud.pen.face(PackedVector2Array([c+Vector2(-7,6)*k,c+Vector2(0,-7)*k,c+Vector2(7,6)*k]),Color("c9d48a"))
		"fire":hud.pen.face(PackedVector2Array([c+Vector2(-4.5,2)*k,c+Vector2(-2,-3)*k,c+Vector2(0,-8)*k,c+Vector2(3,-3)*k,c+Vector2(4.5,2)*k,c+Vector2(0,6)*k]),Color("ff7a4d"))
		"trap":
			hud.pen.arc(c,3.4*k,0.,TAU,16,hud.INK,3.4*k,true)
			hud.pen.arc(c,3.4*k,0.,TAU,16,hud.WHITE,1.6*k,true)
		"bag":
			hud.draw_style_box(hud.plain(Color("e2482f"),3),Rect2(c-Vector2(5.5,5)*k,Vector2(11,11)*k))
			hud.pen.arc(c+Vector2(0,-5)*k,3.*k,PI,TAU,10,Color("e2482f"),2.*k,true)
		"blaze":
			for q in [[8.5,Color("e2482f")],[5.2,Color("ffb347")]]:
				hud.pen.face(PackedVector2Array([c+Vector2(-q[0]*.62,q[0]*.35)*k,c+Vector2(-q[0]*.3,-q[0]*.35)*k,c+Vector2(q[0]*.05,-q[0])*k,c+Vector2(q[0]*.45,-q[0]*.2)*k,c+Vector2(q[0]*.62,q[0]*.35)*k,c+Vector2(0,q[0]*.8)*k]),q[1])
		"crate":
			hud.draw_rect(Rect2(c-Vector2(6,5)*k,Vector2(12,10)*k),Color("d8752c"))
			hud.draw_rect(Rect2(c-Vector2(4,1)*k,Vector2(8,2)*k),hud.WHITE)
			hud.draw_rect(Rect2(c-Vector2(1,4)*k,Vector2(2,8)*k),hud.WHITE)
		"danger":
			hud.pen.face(PackedVector2Array([c+Vector2(-7,6)*k,c+Vector2(0,-7)*k,c+Vector2(7,6)*k]),Color("e2482f"))
			hud.pen.line(c+Vector2(0,-3)*k,c+Vector2(0,1.4)*k,hud.WHITE,1.8*k,true)
			hud.pen.circle(c+Vector2(0,4)*k,1.1*k,hud.WHITE,true,-1,true)
		"haven":
			# A wall with a gate in it.
			var col=Color("9fe08a")
			for x in [-7.,2.4]:hud.draw_rect(Rect2(c+Vector2(x,-3)*k,Vector2(4.6,8.5)*k),col)
			for x in [-7.,-4.1,2.4,5.3]:hud.draw_rect(Rect2(c+Vector2(x,-5.6)*k,Vector2(1.7,3)*k),col)
			hud.draw_rect(Rect2(c+Vector2(-2.6,-3)*k,Vector2(5.2,1.8)*k),col)
		"folk","trader":
			var col=Color("8fc7ff") if kind=="folk" else gold
			hud.pen.circle(c+Vector2(0,-3)*k,3.2*k,col,true,-1,true)
			hud.pen.face(PackedVector2Array([c+Vector2(-5.5,6)*k,c+Vector2(-3.4,1.2)*k,c+Vector2(3.4,1.2)*k,c+Vector2(5.5,6)*k]),col)
		"town":
			for q in [Rect2(-6,-2,5,8),Rect2(0,-6,6,12)]:hud.draw_rect(Rect2(c+q.position*k,q.size*k),Color("fff1cf"))
		"sight":
			hud.pen.circle(c,5.*k,hud.INK,true,-1,true)
			hud.pen.face(PackedVector2Array([c+Vector2(0,-4)*k,c+Vector2(3.4,0)*k,c+Vector2(0,4)*k,c+Vector2(-3.4,0)*k]),Color("ffd98a"))
		"pin":
			var tip=c
			c-=Vector2(0,11)*k
			hud.pen.face(PackedVector2Array([tip,c+Vector2(-4.6,2.6)*k,c+Vector2(4.6,2.6)*k]),gold)
			hud.pen.circle(c,5.4*k,gold,true,-1,true)
			hud.pen.circle(c,2.1*k,hud.INK,true,-1,true)

func me(c:Vector2,k:=1.):
	var way=(game.walker.hero.aim if game.walker.active else Vector2.UP.rotated(game.sim.yaw)).rotated(turn).angle()
	var pts=PackedVector2Array()
	for v in [Vector2(9,0),Vector2(-6,-6),Vector2(-3,0),Vector2(-6,6)]:pts.append(c+v.rotated(way)*k)
	hud.pen.face(pts,hud.WHITE)
	pts.append(pts[0])
	hud.pen.path(pts,hud.INK,1.6,true)

func north(c:Vector2):
	var up=Vector2.UP.rotated(turn)
	hud.pen.circle(c,6.5,hud.INK,true,-1,true)
	hud.pen.face(PackedVector2Array([c+up*10.5,c+up.rotated(.5)*6.2,c+up.rotated(-.5)*6.2]),hud.RED)
	hud.label(c+Vector2(0,3.6),"K",9,hud.WHITE,true)

# --- Small ------------------------------------------------------------------------------

func hit(p:Vector2)->bool:
	return RADIUS>0. and p.distance_to(AT)<maxf(RADIUS+5.,44.)

func mini():
	use(game.atlas())
	wanted=true
	mid=AT
	disc=RADIUS
	turn=lie()
	place=game.here()
	spread=NEAR if game.walker.active else FAR
	redraw()
	for m in marks():
		if m[0] in ["trap","fire"] and to_screen(m[1]).distance_to(AT)>RADIUS-7.:continue
		# What lies farther off waits at the rim, in its direction.
		var q=to_screen(m[1])
		var off=q-AT
		sign_of(m[0],AT+off.limit_length(RADIUS-5.)+(Vector2(0,5) if m[0]=="pin" and off.length()>RADIUS-5. else Vector2.ZERO),.8)
	me(AT,.8)
	hud.pen.arc(AT,RADIUS,0.,TAU,64,Color(.035,.09,.12,.85),4.,true)
	hud.pen.arc(AT,RADIUS+1.6,0.,TAU,64,Color(1.,1.,1.,.32),1.,true)
	north(AT+Vector2.UP.rotated(turn)*RADIUS)

# --- Whole screen -----------------------------------------------------------------------

func open():
	fingers={}
	pinched=false
	centre=game.here()
	named={}

func close_box()->Rect2:
	return Rect2(hud.size.x-107,20,46,46)
func find_box()->Rect2:
	return Rect2(hud.size.x-107,82,46,46)
func in_box()->Rect2:
	return Rect2(hud.size.x-107,136,46,46)
func out_box()->Rect2:
	return Rect2(hud.size.x-107,190,46,46)
func drop_box()->Rect2:
	return Rect2(62,hud.size.y-62,226,42)

# The creative mode goes to the pin at once.
func jump_box()->Rect2:
	return Rect2(298,hud.size.y-62,126,42)
func can_jump()->bool:
	return game.life.creative.on and game.atlas().pin!=Vector2.INF

func aim_full():
	use(game.atlas())
	mid=hud.size*.5
	disc=0.
	turn=lie()
	place=centre
	spread=zoom

func full():
	aim_full()
	wanted=true
	redraw()
	names()
	for m in marks():
		var q=to_screen(m[1])
		if not Rect2(Vector2.ZERO,hud.size).grow(20).has_point(q):continue
		sign_of(m[0],q,1.15)
		if m[2]!="" and spread<9.:hud.word(q+Vector2(0,21),m[2],10,hud.WHITE,true)
	me(to_screen(game.here()),1.25)
	var top=Rect2(62,20,250,46)
	hud.glass(top,14)
	hud.label(top.position+Vector2(14,20),"HARİTA",14,hud.GOLD)
	var land=L.region(game.here())
	hud.label(top.position+Vector2(14,36),land,hud.fit(land,11,150))
	var size_=atlas.count*Atlas.CELL*Atlas.CELL/1e6
	var wide=("%.2f km²" if size_<10. else "%.0f km²")%size_
	hud.label(Vector2(top.end.x-14-text_width(wide,12),top.position.y+20),wide,12)
	hud.label(Vector2(top.end.x-14-text_width("gezildi",10),top.position.y+36),"gezildi",10,hud.DIM)
	north(Vector2(top.end.x+24,43))
	for b in [[close_box(),"x"],[find_box(),"me"],[in_box(),"+"],[out_box(),"-"]]:
		var c=b[0].get_center()
		hud.disc(c,22)
		match b[1]:
			"x":
				for s in [-1.,1.]:hud.pen.line(c+Vector2(-7,-7*s),c+Vector2(7,7*s),hud.WHITE,3.,true)
			"me":
				hud.pen.arc(c,7.,0.,TAU,24,hud.TEAL,2.,true)
				hud.pen.circle(c,2.4,hud.TEAL,true,-1,true)
				for k in 4:hud.pen.line(c+Vector2.from_angle(k*PI*.5)*7.,c+Vector2.from_angle(k*PI*.5)*12.,hud.TEAL,2.,true)
			_:
				var able=zoom>CLOSEST+.01 if b[1]=="+" else zoom<WIDEST-.01
				hud.pen.line(c-Vector2(7,0),c+Vector2(7,0),hud.WHITE if able else hud.DIM,3.,true)
				if b[1]=="+":hud.pen.line(c-Vector2(0,7),c+Vector2(0,7),hud.WHITE if able else hud.DIM,3.,true)
	ruler()
	var low=drop_box()
	hud.glass(low,14)
	if atlas.pin==Vector2.INF:
		hud.label(low.position+Vector2(14,26),"Dokun: işaret koy. Sürükle: gez",hud.fit("Dokun: işaret koy. Sürükle: gez",12,200))
	else:
		sign_of("pin",low.position+Vector2(20,31),1.)
		hud.label(low.position+Vector2(36,26),span(atlas.pin.distance_to(game.here())),14)
		hud.label(low.position+Vector2(low.size.x-14-text_width("İŞARETİ SİL",12),26),"İŞARETİ SİL",12,hud.TEAL)
	if can_jump():
		hud.frame(jump_box(),Color(hud.GOLD,.94),Color(1.,1.,1.,.35),14)
		hud.label(jump_box().get_center()+Vector2(0,5),"IŞINLAN",14,hud.INK,true)

func text_width(t:String,px:int)->float:
	return hud.font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x

static func span(m:float)->String:
	return "%d m"%(roundi(m/10.)*10) if m<995. else ("%.1f km"%(m/1000.)).replace(".0 "," ")

# How long a hundred metres, or a kilometre, are at this size.
func ruler():
	var m=50.
	for k in [100.,200.,500.,1000.]:
		if k/spread<=110.:m=k
	var end=Vector2(hud.size.x-62,hud.size.y-30)
	var from=end-Vector2(m/spread,0)
	for c in [[Color(hud.INK,.8),5.],[hud.WHITE,2.]]:
		hud.pen.path(PackedVector2Array([from-Vector2(0,5),from,end,end-Vector2(0,5)]),c[0],c[1])
	hud.word((from+end)*.5-Vector2(0,9),span(m),11,hud.WHITE,true)

# Places he has been to are named.
func names():
	var r=reach()
	var from=((place-Vector2(r,r))/L.CELL).floor()
	var to=((place+Vector2(r,r))/L.CELL).floor()
	for i in range(int(from.x),int(to.x)+1):
		for j in range(int(from.y),int(to.y)+1):
			var key=Vector2i(i,j)
			if not named.has(key):
				var n=L.node(i,j)
				named[key]=n if not n.is_empty() and n.size>0 and (atlas.knows(n.p) or range(12).any(func(k):return atlas.knows(n.p+Vector2.from_angle(k*TAU/12.)*n.radius*(.35+.45*(k%2))))) else {}
			var n=named[key]
			if n.is_empty() or n.size==1 and spread>8.:continue
			hud.word(to_screen(n.p)+Vector2(0,-6),n.name.to_upper(),[11,11,12,14,17][n.size],Color("fff1cf"),true)

func zoom_to(value:float,at:Vector2):
	aim_full()
	var held=to_land(at)
	zoom=clampf(value,CLOSEST,WIDEST)
	aim_full()
	centre+=held-to_land(at)

func touch(id:int,p:Vector2,down:bool,drag:bool):
	if drag:
		if not fingers.has(id):return
		aim_full()
		var was=fingers[id]
		moved+=p.distance_to(was)
		if fingers.size()==1:
			if moved>8.:centre-=((p-was)*spread).rotated(-turn)
		elif fingers.size()==2:
			var other=fingers[fingers.keys().filter(func(k):return k!=id)[0]]
			var before=maxf(20.,was.distance_to(other))
			centre-=((p-was)*.5*spread).rotated(-turn)
			zoom_to(zoom*before/maxf(20.,p.distance_to(other)),(p+other)*.5)
		fingers[id]=p
	elif down:
		if fingers.is_empty():
			moved=0.
			pinched=false
		fingers[id]=p
		if fingers.size()>1:pinched=true
	elif fingers.has(id):
		fingers.erase(id)
		if fingers.is_empty() and not pinched and moved<=8.:tap(p)
	hud.queue_redraw()

func tap(p:Vector2):
	if close_box().grow(5).has_point(p):hud.action.emit("play")
	elif find_box().grow(3).has_point(p):centre=game.here()
	elif in_box().grow(3).has_point(p):zoom_to(zoom/1.5,hud.size*.5)
	elif out_box().grow(3).has_point(p):zoom_to(zoom*1.5,hud.size*.5)
	elif can_jump() and jump_box().grow(3).has_point(p):hud.action.emit("jump")
	elif drop_box().has_point(p):
		if atlas.pin!=Vector2.INF:atlas.pin=Vector2.INF
	elif Rect2(62,20,250,46).has_point(p):pass
	else:
		aim_full()
		var there=to_land(p)
		# The pin itself, tapped again, comes off.
		if atlas.pin!=Vector2.INF and (to_screen(atlas.pin)-Vector2(0,8)).distance_to(p)<18.:atlas.pin=Vector2.INF
		else:atlas.pin=there.snappedf(.1)
