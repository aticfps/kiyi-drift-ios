extends Node3D
# A night on which the current comes back to a town for some seconds. Street lamps strike one
# block after another, a few windows are lit, signals blink, signs buzz, somewhere a set says
# half a sentence - and then it goes, unevenly, and the dark is darker than before.
# Three ways it happens, never told: the old grid feeds many blocks one by one and loses them
# again; a forgotten generator carries one or two; and now and then everything comes on in the
# same instant and goes in the same instant, and every set reads out numbers.
const L=preload("res://world/land.gd")
const Glimmer=preload("res://world/glimmer.gd")
const Airtime=preload("res://life/airtime.gd")
const Plans=preload("res://world/plans.gd")
const Arrival=preload("res://life/arrival.gd")
const LOOP=preload("res://art/mains_hum.ogg")
const CIRCUITS:=6
const BLOCK:=52.
# Days until it may happen again anywhere, and in the same town.
const REST:=[4.,8.]
const SAME:=10.
# Chance in an hour of the night, once it is due and he is in a town.
const CHANCE:=.3
const HOURS:=1./24.
const REACH:=72.
# Street lamps still burn sodium, windows a bulb.
const SODIUM:=Color(1.,.60,.24)
const BULB:=Color(1.,.72,.42)
const RED:=Color(1.,.10,.06)
const AMBER:=Color(1.,.55,.08)
# What a television without a programme throws into the room.
const SNOW:=Vector3(.42,.60,1.)
const HALOS:=160
# Farthest a lit lamp draws the dead to it.
const DRAWS:=52.
const SAYS:=["official","gates","routes","list"]

# Whether it happens by itself; the checks of other things turn it off.
static var share:=1.

var life
var game
# The grid as it was: every lamp burns and the signals go round. In extra what else shines:
# [place, size, colour, core], and what it throws on the ground: [place, radius, colour].
var steady:=false
var extra=[]
var extra_pools=[]
var round_:=0.
func phase(across:bool)->int:
	# 0 red, 1 amber, 2 green. Sixteen seconds in all.
	var t=fposmod(round_+(8. if across else 0.),16.)
	return 2 if t<5.6 else (1 if t<7. else 0)
# {"why","p","t","long","runs":[[[from,to],..] for each circuit]} while there is current.
var now={}
var due:=-1.
# Town -> the day it last had some.
var last={}
# How much each circuit has at this moment, 0..1, and how long it has had it.
var level=PackedFloat32Array([0.,0.,0.,0.,0.,0.])
var heat=PackedFloat32Array([0.,0.,0.,0.,0.,0.])
var had=PackedFloat32Array([0.,0.,0.,0.,0.,0.])
# Lamps by themselves: [place, height, circuit, seed, kind, way]; and what the sheet shows.
var lamps=[]
var homes=[]
var shown=PackedInt32Array()
var from:=Vector2(1e9,1e9)
var look:=0.
var call_in:=0.
var told:=false
# Rooms: for drive/lights.gd, [point, (brightness, height)].
var lit=[]
var clock:=0.
var halos:MultiMeshInstance3D
# The glass of the set in the house he is in.
var screen:MeshInstance3D
var motor:AudioStreamPlayer
var voice:AudioStreamPlayer
var hiss:AudioStreamPlayer
# {"id","at","to"} the piece of a broadcast a set gives.
var word={}
var dice=RandomNumberGenerator.new()

func setup(to):
	life=to
	game=to.game
	dice.seed=1313
	halos=MultiMeshInstance3D.new()
	var many=MultiMesh.new()
	many.transform_format=MultiMesh.TRANSFORM_3D
	many.use_colors=true
	many.use_custom_data=true
	var card=QuadMesh.new()
	card.size=Vector2(2.,2.)
	many.mesh=card
	many.instance_count=HALOS
	many.visible_instance_count=0
	many.custom_aabb=AABB(Vector3(-1e5,-1e4,-1e5),Vector3(2e5,2e4,2e5))
	halos.multimesh=many
	halos.material_override=ShaderMaterial.new()
	halos.material_override.shader=preload("res://world/halo.gdshader")
	halos.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halos.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	halos.hide()
	add_child(halos)
	screen=MeshInstance3D.new()
	screen.mesh=QuadMesh.new()
	screen.mesh.size=Vector2(.94,.54)
	screen.material_override=ShaderMaterial.new()
	screen.material_override.shader=preload("res://world/snow_screen.gdshader")
	screen.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	screen.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	screen.hide()
	add_child(screen)
	motor=player(LOOP,true)
	voice=player(null,false)
	hiss=player(Arrival.VOICES.hiss,true)

func player(stream,round_:bool)->AudioStreamPlayer:
	var out=AudioStreamPlayer.new()
	if stream!=null:
		out.stream=stream.duplicate()
		out.stream.loop=round_
	out.volume_db=-80.
	add_child(out)
	return out

func clear():
	stop()
	due=-1.
	last={}

func stop():
	now={}
	steady=false
	extra=[]
	extra_pools=[]
	word={}
	lit=[]
	lamps=[]
	homes=[]
	shown=PackedInt32Array()
	from=Vector2(1e9,1e9)
	clock=0.
	level.fill(0.)
	heat.fill(0.)
	had.fill(0.)
	if game==null:return
	for p in [motor,voice,hiss]:p.stop()
	halos.hide()
	screen.hide()
	halos.multimesh.visible_instance_count=0
	game.lights.town.out()
	game.lights.town_lamps=[]
	game.lights.set_mains(level,0.)

func pack()->Dictionary:
	return {"due":due,"last":last}

func unpack(d:Dictionary):
	clear()
	due=d.get("due",-1.)
	last=d.get("last",{})

# --- When -------------------------------------------------------------------------------

# The town around p: {"key","p","r"}, or {} where there is none.
func town(p:Vector2)->Dictionary:
	var c=Vector2i(floori(p.x/L.CELL),floori(p.y/L.CELL))
	var best={}
	for dx in range(-1,2):
		for dy in range(-1,2):
			var n=L.node(c.x+dx,c.y+dy)
			if n.is_empty() or n.size<1:continue
			var d=n.p.distance_to(p)
			if d<n.radius+40. and (best.is_empty() or d<best.d):best={"key":"%d,%d"%[c.x+dx,c.y+dy],"p":n.p,"r":n.radius,"d":d}
	return best

func dark()->bool:return game.climate.sun<.02 and game.lights.dark>.55

func hours(h:float):
	if share<=0. or life.over!="" or not now.is_empty():return
	if due<0.:due=snappedf(life.time+dice.randf_range(2.,REST[1]),.01)
	if life.time<due or not dark() or life.body.asleep:return
	if dice.randf()>1.-pow(1.-CHANCE,h):return
	var here=town(life.here())
	if here.is_empty() or life.time-last.get(here.key,-99.)<SAME:return
	if poles(life.here()).size()<4:return
	begin(here)

# --- How --------------------------------------------------------------------------------

func begin(here:Dictionary,why:=""):
	stop()
	due=snappedf(life.time+dice.randf_range(REST[0],REST[1]),.01)
	last[here.get("key","-")]=snappedf(life.time,.01)
	for k in last.keys():
		if life.time-last[k]>SAME:last.erase(k)
	if why=="":
		var k=dice.randf()
		why="grid" if k<.62 else ("backup" if k<.86 else "strange")
	var long={"grid":dice.randf_range(16.,40.),"backup":dice.randf_range(10.,26.),"strange":dice.randf_range(4.,9.)}[why]
	now={"why":why,"p":life.here(),"t":0.,"long":long,"runs":plan(why,long)}
	look=0.
	told=false
	call_in=1.6
	if dice.randf()<.75 or why=="strange":say_something(why)

# When each block has current. His own is always one of them.
func plan(why:String,long:float)->Array:
	var mine=circuit(life.here())
	var runs=[]
	for c in CIRCUITS:
		runs.append([])
		if why=="strange":
			runs[c].append([.6,long])
			continue
		if why=="backup":
			if c==mine:runs[c].append([.9,long])
			elif c==(mine+2)%CIRCUITS and dice.randf()<.6:runs[c].append([dice.randf_range(1.4,3.),long*dice.randf_range(.5,.9)])
			continue
		if c!=mine and dice.randf()<.12:continue
		# The far blocks first: he sees it come.
		var a=dice.randf_range(2.6,4.2) if c==mine else dice.randf_range(.4,6.5)
		var b=long*dice.randf_range(.55,1.)
		if b-a>7. and dice.randf()<.45:
			# Lost once and caught again.
			var gap=lerpf(a+2.,b-3.,dice.randf())
			runs[c].append([a,gap])
			runs[c].append([gap+dice.randf_range(.5,2.2),b])
		else:runs[c].append([a,maxf(b,a+2.5)])
	return runs

func say_something(why:String):
	var id="numbers" if why=="strange" else SAYS[dice.randi_range(0,SAYS.size()-1)]
	var marks=Airtime.LINES[id]
	var k=dice.randi_range(1,marks.size()-3) if marks.size()>4 else 0
	word={"id":id,"line":k,"at":marks[k]-.15,"to":marks[k]+minf(marks[k+1]-marks[k],4.2),"begins":now.runs[circuit(life.here())][0][0]+dice.randf_range(1.2,2.4),"said":false}

static func circuit(p:Vector2)->int:
	return posmod(floori(p.x/BLOCK)*2+floori(p.y/BLOCK)*3,CIRCUITS)

# Noise that jumps, the same for the same moment.
static func jump(a:float,b:float)->float:return fposmod(sin(floorf(a)*12.9898+b*78.233)*43758.5453,1.)

# What reaches circuit c at the moment t of the event.
func current(c:int,t:float)->float:
	for r in now.runs[c]:
		if t<r[0] or t>=r[1]:continue
		if now.why=="strange":return 1.
		var into=t-r[0]
		var left=r[1]-t
		var v=1.
		# It catches with a few stabs, and goes the same way, weaker each time.
		if into<.9:v=step_(jump(into*13.,c+r[0]),.45)*lerpf(.7,1.,into/.9)
		if left<1.5:v=minf(v,step_(jump(left*11.,c+r[1]),.42)*lerpf(.25,.9,left/1.5))
		# Now and then the whole town sags.
		if fposmod(t*.37+c*.03,1.)<.06:v*=.55
		return v
	return 0.

static func step_(v:float,edge:float)->float:return 1. if v>edge else .06

# --- Lamps ------------------------------------------------------------------------------

func poles(p:Vector2)->Array:
	return game.scene.settlement.structures.filter(func(o):return o.kind=="pole" and (o.has("bulb") or o.has("heads")) and o.health>0. and absf(o.base.x-p.x)<REACH and absf(o.base.z-p.y)<REACH)

func survey(p:Vector2):
	lamps=[]
	homes=[]
	for o in poles(p):
		var seed_=fposmod(o.base.x*7.13+o.base.z*3.77,1.)
		if o.has("bulb"):lamps.append([o.node.transform*o.bulb,circuit(Vector2(o.base.x,o.base.z)),seed_,"lamp",Vector3.ZERO])
		else:
			for k in o.heads.size():
				var head=o.node.transform*o.heads[k]
				lamps.append([head.origin,circuit(Vector2(o.base.x,o.base.z)),seed_,"signal%d"%k,head.basis.z])
	for o in game.scene.settlement.structures:
		if o.kind!="house" or o.build==null:continue
		var b=o.build
		if absf(b.p.x-p.x)<REACH and absf(b.p.y-p.y)<REACH and not b.get("under",false):homes.append([b.p,minf(b.w,b.d),circuit(Vector2(o.base.x,o.base.z))])

# How bright one lamp is: a third of them are dead or cannot hold it.
func glow_of(l:Array)->float:
	var v=level[l[1]]
	if l[3]!="lamp":return v
	if steady:return v*lerpf(.42,1.,smoothstep(0.,3.4,heat[l[1]])) if dark() else 0.
	if l[2]<.16:return 0.
	# Sodium has to warm up.
	v*=lerpf(.42,1.,smoothstep(0.,3.4,heat[l[1]]))
	if l[2]<.34:v*=step_(jump(clock*(6.+l[2]*20.),l[2]*90.),.34)
	return v

func step(dt:float):
	if now.is_empty():return
	now.t+=dt
	clock+=dt
	if not steady and (now.t>now.long+2.2 or life.over!="" or life.haste>200. or not dark()):
		stop()
		return
	var here=life.here()
	look-=dt
	if look<=0.:
		look=.8
		survey(here)
	var mine=circuit(here)
	for c in CIRCUITS:
		var was=level[c]
		level[c]=current(c,now.t)
		heat[c]=heat[c]+dt if level[c]>.1 else maxf(0.,heat[c]-dt*2.)
		sound_of(c,was,mine,here)
	round_+=dt
	if steady:return
	draw_the_dead(dt,here)
	if not told and level[mine]>.5:
		told=true
		life.mind.lift(.05)
	speak(here)

# A relay for the block that comes, a sinking hum for the one that goes: the near ones loud.
func sound_of(c:int,was:float,mine:int,here:Vector2):
	var v=level[c]
	if (v>.1)==(was>.1):return
	had[c]=v
	var near=1e9
	for l in lamps:
		if l[1]==c:near=minf(near,Vector2(l[0].x,l[0].z).distance_to(here))
	var loud=1./(1.+maxf(0.,near-6.)/14.)
	if loud<.06:return
	if life.house.inside:loud*=.45
	var first=heat[c]<.05
	var ends=now.runs[c].any(func(r):return absf(r[1]-now.t)<.05)
	if v>.1:
		if first:
			game.fx.layer("breaker%d"%(c%2),.8*loud,.9+.04*c)
			game.fx.layer("mains_on",.5*loud,.96+.02*c,.05)
	elif ends:
		game.fx.layer("breaker%d"%((c+1)%2),.7*loud,.82)
		game.fx.layer("mains_off",.6*loud,.94+.02*c)

func draw_the_dead(dt:float,here:Vector2):
	call_in-=dt
	if call_in>0. or life.depths.below:return
	call_in=3.2
	var best=null
	for l in lamps:
		if l[3]!="lamp" or glow_of(l)<.4:continue
		var q=Vector2(l[0].x,l[0].z)
		if best==null or q.distance_squared_to(here)<best.distance_squared_to(here):best=q
	if best!=null and best.distance_to(here)<REACH:life.undead.hear(best,DRAWS)

# Under a burning lamp he is seen from as far as by a fire.
func lamp_near(p:Vector2,reach:float)->bool:
	if now.is_empty():return false
	return lamps.any(func(l):return l[3]=="lamp" and Vector2(l[0].x-p.x,l[0].z-p.y).length()<reach and glow_of(l)>.3)

func speak(here:Vector2):
	if word.is_empty() or word.said or now.t<word.begins or level[circuit(here)]<.3:return
	word.said=true
	var text=life.saga.text(word.id)
	if word.line<text.size():
		var line=str(text[word.line])
		var cut=line.substr(0,maxi(12,line.length()*2/3))
		life.say("Bir yerden radyo sesi: “%s…”"%cut.substr(0,maxi(cut.rfind(" "),8)),6.)

# --- To be seen -------------------------------------------------------------------------

func draw(dt:float):
	if now.is_empty():return
	var here=life.here()
	var key=PackedInt32Array()
	var pools=[]
	var spots=[]
	var many=halos.multimesh
	var k=0
	for l in lamps:
		var v=glow_of(l)
		var q=int(v*8.+.5)
		key.append(q)
		if q==0 or k>=HALOS:continue
		if l[3]=="lamp":
			var warm=SODIUM.lerp(Color(1.,.42,.12),.7*(1.-smoothstep(.4,.95,v)))
			var at=Vector2(l[0].x,l[0].z)
			pools.append([at,13.,warm*(.8*v)])
			spots.append([at,12.,1.15*v])
			put(many,k,l[0],1.25,warm*(.95*v),.13)
			k+=1
		else:
			# A controller that has lost its mind: all red, then amber for as long as it lasts.
			var early=heat[l[1]]<2.6
			var on=early or fposmod(clock*1.1,1.)<.55
			key.append(int(on)+2*int(early))
			var col=RED if early else AMBER
			var step_down=0. if early else .3
			if steady:
				var ph=phase(absf(l[4].z)>absf(l[4].x))
				on=v>.3
				col=[RED,AMBER,Color(.12,1.,.42)][ph]
				step_down=[0.,.3,.6][ph]
				key.append(ph)
			if not on:continue
			put(many,k,l[0]+Vector3.DOWN*step_down,.62,col*(1.1*v),.24)
			k+=1
			if not steady or dark():pools.append([Vector2(l[0].x+l[4].x*1.6,l[0].z+l[4].z*1.6),3.6,col*(.3*v)])
	for b in homes:
		var v=level[b[2]]
		key.append(int(v*8.+.5))
		if v>.05 and (not steady or dark()):pools.append([b[0],b[1]*.5+6.,BULB*((.2 if not steady else .3)*v)])
	for e in extra:
		if k>=HALOS:break
		put(many,k,e[0],e[1],e[2],e[3])
		k+=1
	pools.append_array(extra_pools)
	many.visible_instance_count=k
	halos.visible=k>0
	room()
	var sheet=game.lights.town
	var on=level[0]+level[1]+level[2]+level[3]+level[4]+level[5]>.01
	if steady:
		if dark():sheet.lay(here,pools)
		else:sheet.box=Vector4.ZERO
	elif not on:sheet.box=Vector4.ZERO
	elif key!=shown or sheet.box==Vector4.ZERO or from.distance_to(here)>7.:
		from=here
		shown=key
		sheet.lay(here,pools)
	game.lights.town_floor=L.y(here)
	game.lights.town_lamps=spots
	var told_=level.duplicate()
	if steady:for c in CIRCUITS:told_[c]+=2.
	game.lights.set_mains(told_,clock)
	noise(dt,here)

func put(many:MultiMesh,k:int,p:Vector3,size:float,col:Color,core:float):
	many.set_instance_transform(k,Transform3D(Basis.from_scale(Vector3.ONE*size),p))
	many.set_instance_color(k,Color(col.r,col.g,col.b))
	many.set_instance_custom_data(k,Color(core,0.,0.,0.))

# The bulb over his head, or a set that shows snow, if this house is one that has any.
func room():
	lit=[]
	screen.hide()
	if not life.house.inside:return
	var s=life.house.s
	var v=level[circuit(s.p)]
	if v<.05:return
	if not life.house.storeys.has(life.house.floor_):return
	var plan_=life.house.storeys[life.house.floor_].plan
	var rooms=plan_.rooms
	var up=life.house.s.y+Plans.level(life.house.s,life.house.floor_)-L.y(s.p)
	# A set that was never switched off: snow, blue and restless.
	for k in plan_.things.size():
		var t_=plan_.things[k]
		if t_.k!="tv" or t_.has("gone") or jump(k*5.+s.p.y,s.p.x)>.7:continue
		lit.append([life.house.to_world(t_.p),Vector2(v*(.45+.3*jump(clock*14.,k+.5)),up+.95),SNOW])
		# world/rooms.gd: the glass is at the middle of the furniture.
		var turn=Basis(Vector3.UP,t_.t*PI*.5)
		screen.global_transform=life.house.storeys[life.house.floor_].node.global_transform*Transform3D(turn,Vector3(t_.p.x,.9,t_.p.y)+turn*Vector3(0.,0.,.012))
		screen.material_override.set_shader_parameter("tick",floorf(clock*14.))
		screen.material_override.set_shader_parameter("power",v)
		screen.show()
		break
	for i in rooms.size():
		if jump(i*7.+s.p.x,s.p.y)>.55:continue
		var mid=life.house.to_world(rooms[i].r.get_center())
		lit.append([mid,Vector2(.62*v*step_(jump(clock*9.,i*3.1),.12),up+2.1)])

func noise(dt:float,here:Vector2):
	if DisplayServer.get_name()=="headless":return
	var near=0.
	for l in lamps:
		if l[3]!="lamp":continue
		var d=Vector2(l[0].x,l[0].z).distance_to(here)
		near=maxf(near,glow_of(l)/(1.+d/7.))
	near=maxf(near,level[circuit(here)]*.22)
	if life.house.inside:near*=.6
	if near>.02 and not motor.playing:motor.play()
	motor.volume_db=linear_to_db(maxf(.0001,move_toward(db_to_linear(motor.volume_db),near*.5,dt*2.4)))
	var talks=not word.is_empty() and word.said and level[circuit(here)]>.2
	if talks and not voice.playing and not word.has("over"):
		voice.stream=Airtime.tape(word.id)
		voice.play(word.at)
		hiss.play()
	if voice.playing and (not talks or voice.get_playback_position()>word.to):
		voice.stop()
		hiss.stop()
		word.over=true
	# Through a wall and across a street.
	voice.volume_db=-15.
	hiss.volume_db=-27.
