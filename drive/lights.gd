extends RefCounted
# Headlights, tail lights and the walker's torch at night. The shaders light the ground
# and objects (world/beams.gdshaderinc); this script says where each lamp is, how healthy
# it is, and what stands in its way. Obstacles are the same discs the car collides with,
# so a house or a trunk throws a shadow without another shadow pass; low ones let the light
# pass over them. Who walks throws a true outline: drive/casts.gd.
const L=preload("res://world/land.gd")
const Flyover=preload("res://world/flyover.gd")
const BINS:=96
# Each lamp looks slightly to its own side, so two pools show near the car.
const SPLAY:=.075
const Makes=preload("res://drive/makes.gd")
# Reach, half width per metre, rise per metre, height lit above the axis.
const LOW=[27.,.46,.0,.25]
const HIGH=[42.,.34,.03,.8]
# Fog lamps: short, very wide and flat, from under the bumper.
const FOG=[15.,1.15,-.012,.12]
const AMBER=Vector3(1.,.74,.3)
const TORCH=[14.,.5,.0,.8]
# Shadows fall as if a lamp hung this much higher than it does. From the height of a lens
# the light passes a person at the belt, and the ground behind only ever shows two legs
# without an end; from here head and shoulders lie on it as well.
const HUNG:=2.6
const HELD:=1.9
const BURNS:=2.3
# Taller than any lamp shines.
const TALL:=99.
const HALOGEN=Vector3(1.,.83,.56)
const HAND=Vector3(.86,.94,1.)
const RED=Vector3(1.,.1,.06)
# A bulb of 21 watts behind amber glass.
const SIGNAL:=1.15
enum {OFF,LOW_BEAM,HIGH_BEAM}
# Slots of the small lamps from here on belong to camp fires (life/fires.gd).
const FIRES:=6
const GLOWS:=8
const ROWS:=5

var state:=LOW_BEAM
var torch:=true
# Turn signals; the front ones have the small lamps 4 and 5, the rear ones share with the tail.
var blinkers=preload("res://drive/blinkers.gd").new()
# The switch of the fog lamps, and how strongly they burn right now.
var fog:=false
var fog_power:=0.
var dark:=0.
var at=PackedVector4Array()
var to=PackedVector4Array()
var lift=PackedVector4Array()
var tint=PackedVector3Array()
var glow_at=PackedVector4Array()
var glow_tint=PackedVector4Array()
var glow_to=PackedVector4Array()
# What each lens shows on the car itself: front left, front right, tail left, tail right.
var lens:=Vector4.ZERO
var stops=PackedFloat32Array()
var strip:Image
var texture:ImageTexture
# Where the light stops: distance and rise of the nearest thing, then of the tallest.
const LAYERS:=4
var casts=preload("res://drive/casts.gd").new()
# Height in the world of the top of a disc, for those that are not tall.
var tops={}
var tops_of:=-1
var clock:=0.
var gathered:=Vector2(1e9,1e9)
var gathered_version:=-1
# Obstacles near the lamps in 8 m squares: [middle, discs]. A square outside a beam is
# passed over whole; a town centre has over a thousand discs in range.
const SQUARE:=8.
var squares:Array=[]

func _init():
	for list in [at,to,lift]:list.resize(3)
	tint=PackedVector3Array([HALOGEN,HALOGEN,HAND])
	for list in [glow_at,glow_tint,glow_to]:list.resize(GLOWS)
	stops.resize(BINS*ROWS*LAYERS)
	stops.fill(TALL)
	strip=Image.create_from_data(BINS,ROWS,false,Image.FORMAT_RGBAF,stops.to_byte_array())
	texture=ImageTexture.create_from_image(strip)

func cycle():
	state={LOW_BEAM:HIGH_BEAM,HIGH_BEAM:OFF,OFF:LOW_BEAM}[state]

# Brightness of a headlight with this much life left. A cracked one is weak and its
# loose bulb cuts out now and then; below a quarter it is gone.
static func output(health:float,time:float,seed:float)->float:
	if health<=.25:return 0.
	if health>=.75:return lerpf(.86,1.,(health-.75)*4.)
	var weak=lerpf(.34,.72,(health-.25)*2.)
	var shiver=sin(time*23.+seed*9.)*sin(time*7.3+seed*4.)+.55*sin(time*1.7+seed)
	return weak*(.08 if shiver>1.02-.35*(1.-health) else 1.)

# Feeds one beam. Returns whether it is lit at all.
func aim_beam(i:int,p:Vector2,y:float,dir:Vector2,shape:Array,power:float,slope:float,hung:=HUNG):
	at[i]=Vector4(p.x,y,p.y,power)
	to[i]=Vector4(dir.x,dir.y,shape[0],shape[1])
	lift[i]=Vector4(slope+shape[2],shape[3],y+hung,0.)

func set_glow(i:int,p:Vector3,power:float,col:Vector3,radius:float,dir:=Vector2.ZERO):
	glow_at[i]=Vector4(p.x,p.y,p.z,power)
	glow_tint[i]=Vector4(col.x,col.y,col.z,radius)
	glow_to[i]=Vector4(dir.x,dir.y,0. if dir==Vector2.ZERO else 1.,p.y+BURNS)

func tick(dt:float,game):
	clock+=dt
	var sim=game.sim
	var on_foot=game.walker.active
	var ahead=Vector2.UP.rotated(sim.yaw)
	var slope=tan(game.car.tilt)
	var make=Makes.KINDS[sim.kind]
	var y=game.car.position.y+make.lens
	var shape=HIGH if state==HIGH_BEAM else LOW
	# In survival only as long as the battery of the nearest car lasts.
	var on=0. if state==OFF else 1.
	if game.life.on:on*=game.life.cars.current()
	# In the days before (life/once.gd) he has no car.
	if game.once.on:on=0.
	for i in 2:
		var power=on*output(sim.lamps[i],clock,float(i)*3.1)
		lens[i]=power if sim.lamps[i]>.25 else -1.
		var p=sim.p+Vector2(make.side*(-1. if i==0 else 1.),-make.nose).rotated(sim.yaw)
		# A knocked lamp points off to its own side and at the ground.
		var bent=sim.lamp_bend[i]
		var bent_shape=shape if bent==0. else [shape[0]*(1.-.45*absf(bent)),shape[1],shape[2]-.05*absf(bent),shape[3]]
		aim_beam(i,p,y+slope*make.nose,ahead.rotated(bent+(SPLAY if i==1 else -SPLAY)),bent_shape,power*(1.7 if state==HIGH_BEAM else 1.45),slope)
	# Brake and reverse only light with someone at the wheel.
	var pressed=not on_foot and (game.braking or (game.gas<0. and sim.forward_speed>.5))
	var backing=not on_foot and game.gas<0. and sim.forward_speed<=.5
	var current=game.life.cars.current() if game.life.on else 1.
	blinkers.tick(dt,sim,current,not game.life.on or sim.power>0.,not on_foot)
	var wide=Vector2.RIGHT.rotated(sim.yaw)
	for i in 2:
		var alive=sim.tails[i]>.25
		var power=(1. if pressed else .36*on) if alive else 0.
		lens[i+2]=power if alive else -1.
		var p=sim.p+Vector2((make.side+.02)*(-1. if i==0 else 1.),make.rear+.12).rotated(sim.yaw)
		var out=-1. if i==0 else 1.
		var amber=maxf(blinkers.glow[i+2],0.)
		var share=amber*SIGNAL/(amber*SIGNAL+power*2.6+.001)
		set_glow(i,Vector3(p.x,y-slope*make.rear,p.y),power*2.6+amber*SIGNAL,RED.lerp(blinkers.AMBER,share),lerpf(6.5 if pressed else 5.,6.4,amber),(-ahead+wide*out*.7*share).normalized())
		# A front one is seen from ahead and from the side.
		var f=sim.p+Vector2((make.half.x-.02)*out,-make.nose+.12).rotated(sim.yaw)
		set_glow(4+i,Vector3(f.x,y+slope*make.nose,f.y),maxf(blinkers.glow[i],0.)*SIGNAL,blinkers.AMBER,6.4,(ahead+wide*out*.9).normalized())
	var back=sim.p+Vector2(0,make.rear+.14).rotated(sim.yaw)
	set_glow(2,Vector3(back.x,y,back.y),1.4 if backing and maxf(sim.tails[0],sim.tails[1])>.25 else 0.,Vector3(1.,.95,.84),7.5,-ahead)
	# The walker, or the cabin's own faint light: just enough to find yourself.
	var self_at=game.walker.hero.p if on_foot else sim.p
	var up=game.walker.lift if on_foot else 0.
	# On snow so little is enough, and more would be a bright disc around him.
	var white=L.covered(game.climate.snow_over(game.felt_chill)) if on_foot else 0.
	set_glow(3,(L.xyz(self_at,1.1+up) if on_foot else Vector3(sim.p.x,sim.stand()+1.1,sim.p.y)),0. if game.life.hidden() else lerpf(.62,.2,white) if on_foot else .12,Vector3(.8,.87,1.).lerp(Vector3(.45,.68,1.),white),lerpf(2.9,4.6,white) if on_foot else 3.6)
	var facing=game.walker.hero.aim if on_foot else Vector2.UP
	var hand=self_at+facing*.42
	aim_beam(2,hand,L.y(self_at)+1.15+up,facing,TORCH,1.5 if on_foot and torch and game.sight!=2 and game.has_lamp() and not game.life.hidden() else 0.,0.,HELD)
	near_fires(game,self_at)
	# The walker's place among the beams is free while he drives: both fog lamps as one.
	tint[2]=HAND
	fog_power=0.
	if not on_foot and fog and make.fog:
		fog_power=minf(1.,on if state!=OFF else (game.life.cars.current() if game.life.on else 1.))*clampf(maxf(output(sim.lamps[0],clock,1.),output(sim.lamps[1],clock,2.)),0.,1.)
		tint[2]=AMBER
		aim_beam(2,sim.p+Vector2(0,-make.nose-.05).rotated(sim.yaw),game.car.position.y+.42+slope*make.nose,ahead,FOG,1.25*fog_power,slope)
	burning.clear()
	for i in 3:
		if at[i].w>.001:burning.append(i)
	glowing.clear()
	for i in [0,1,4,5]:
		if maxf(blinkers.glow[(i+2)%4 if i<2 else i-4],0.)>.05:glowing.append(i)
	for i in range(FIRES,GLOWS):
		if glow_at[i].w>.001:glowing.append(i)
	if dark>.001 and (not burning.is_empty() or glow_at[FIRES].w+glow_at[FIRES+1].w>.001):shade(game,on_foot)
	casts.flush(self)

# A torch in the hand, and the nearest fires that burn.
func near_fires(game,eye:Vector2):
	for i in range(FIRES,GLOWS):glow_at[i].w=0.
	var fires=game.life.fires
	var from=FIRES
	if game.life.flare>0. and not game.life.hidden():
		var tip=game.life.torch_tip
		set_glow(from,Vector3(tip.x,L.y(eye)+1.25+game.walker.lift,tip.z),game.life.works.LIGHTS[game.life.wick][0]*(.88+.08*sin(clock*13.1)+.05*sin(clock*19.7)),fires.GLOW,game.life.works.LIGHTS[game.life.wick][1])
		from+=1
	var shot=game.life.blast.light
	if not shot.is_empty() and from<GLOWS:
		set_glow(from,shot[0],shot[1]*(1. if shot[3]>shot[4]-.034 else .5*pow(shot[3]/(shot[4]-.034),1.6)),Vector3(1.,.64,.30),shot[2])
		from+=1
	if not game.life.fight.boom.is_empty() and from<GLOWS:
		set_glow(from,game.life.fight.boom[0],9.*game.life.fight.boom[1],fires.GLOW,24.)
		from+=1
	var order=[]
	# Nothing that burns above shines down there.
	if game.life.depths.below:return
	for k in fires.list.size():
		if fires.bright.size()>k and fires.bright[k]>.02:order.append([fires.list[k].p.distance_squared_to(eye),k])
	# Lamps of one's own share the slots with the fires.
	for l in game.life.power.lit+game.life.stations.lit+game.life.blaze.lit+game.life.havens.lit+game.life.arrival.lit+game.life.depths.lit+game.life.surge.lit+game.stage.lit:order.append([l[0].distance_squared_to(eye),l])
	order.sort_custom(func(a,b):return a[0]<b[0])
	for i in mini(order.size(),GLOWS-from):
		if order[i][0]>1600.:break
		if order[i][1] is Array and order[i][1].size()>2 and order[i][1][1] is Vector2:
			# One with a colour of its own (life/surge.gd).
			var c=order[i][1]
			set_glow(from+i,L.xyz(c[0],c[1].y),1.25*c[1].x,c[2],7.)
			continue
		if order[i][1] is Array and order[i][1].size()>2:
			set_glow(from+i,L.xyz(order[i][1][0],order[i][1][1]),order[i][1][2]*2.,fires.GLOW,order[i][1][3] if order[i][1].size()>3 else 6.5)
			continue
		if order[i][1] is Array:
			var l=order[i][1]
			set_glow(from+i,L.xyz(l[0],l[1].y),1.25*l[1].x,game.life.power.LIGHT,13. if l[1].x<1.5 else 24.)
			continue
		var f=fires.list[order[i][1]]
		var power=fires.bright[order[i][1]]
		set_glow(from+i,L.xyz(f.p,.55) if not f.has("y") else Vector3(f.p.x,f.y+.6,f.p.y),power*2.3,fires.GLOW,5.5+5.5*minf(1.,f.heat))

# Marks, for every direction of every lit beam, how far the light gets.
func shade(game,on_foot:bool):
	var eye=game.walker.hero.p if on_foot else game.sim.p
	# In a house its own walls stand in for the discs along its edge.
	var walls=game.life.house.discs() if on_foot and game.life.on else []
	var housed=game.life.house.item if not walls.is_empty() else null
	if gathered.distance_squared_to(eye)>100. or gathered_version!=game.scene.version or not is_same(housed,in_house):
		gathered=eye
		gathered_version=game.scene.version
		in_house=housed
		tops.clear()
		var near=game.scene.solids_near(eye,54.) if game.sim.streamed() else []
		sort_out(near if housed==null else near.filter(func(o):return not game.life.house.replaces(o)))
	if tops_of!=game.life.builds.version or tops.size()>2000:
		tops_of=game.life.builds.version
		tops.clear()
	stops.fill(TALL)
	var extra=[]
	if on_foot and not game.life.hidden():
		var axis=Vector2.UP.rotated(game.sim.yaw)
		for k in ([] if game.life.on else [-1.4,0.,1.4]):
			var q=game.sim.p+axis*k
			extra.append([Vector3(q.x,q.y,.9),2,2])
			tops[extra.back()[0]]=game.car.position.y+Makes.KINDS[game.sim.kind].high[0 if k>0. else 1]
	# What stands about that is not part of the world: fences and walls, cars, crates.
	var about=game.walker.extra if on_foot else game.sim.extra
	var heights=[game.scene.tops,game.life.builds.tops,game.life.cars.tops,game.life.lows]
	for i in 3:
		if at[i].w<=.001:continue
		for disc in about:block(i,disc,top_of(disc,heights))
	for i in 3:
		if at[i].w<=.001:continue
		var dir=to[i]
		for square in squares:
			var dx=square[0].x-at[i].x
			var dz=square[0].y-at[i].z
			var ahead=dx*dir.x+dz*dir.y
			if ahead<-6.7 or ahead>dir.z+6.7:continue
			if absf(-dx*dir.y+dz*dir.x)>maxf(ahead,0.)*dir.w+8.:continue
			for disc in square[1]:block(i,disc,top_of(disc,heights))
		if i==2 and on_foot:
			for disc in walls:block(i,disc,TALL)
		for e in extra:
			if i>=e[1] and i<=e[2]:block(i,e[0],tops[e[0]])
	for i in range(FIRES,GLOWS):
		if glow_at[i].w<=.001:continue
		var reach=glow_tint[i].w
		var c=Vector2(glow_at[i].x,glow_at[i].z)
		for square in squares:
			if square[0].distance_to(c)>reach+6.:continue
			for disc in square[1]:block_ring(i,disc,reach,top_of(disc,heights))
		for disc in game.walker.extra:block_ring(i,disc,reach,top_of(disc,heights))
		for disc in walls:block_ring(i,disc,reach,TALL)
	strip.set_data(BINS,ROWS,false,Image.FORMAT_RGBAF,stops.to_byte_array())
	texture.update(strip)

var in_house=null
func sort_out(discs:Array):
	var cells={}
	for disc in discs:
		var cell=Vector2i(floori(disc.x/SQUARE),floori(disc.y/SQUARE))
		var list=cells.get(cell)
		if list==null:
			list=[]
			cells[cell]=list
		list.append(disc)
	squares.clear()
	for cell in cells:squares.append([(Vector2(cell)+Vector2(.5,.5))*SQUARE,cells[cell]])

# Where the top of an obstacle is, TALL for a trunk or a house.
func top_of(disc:Vector3,heights:Array)->float:
	var known=tops.get(disc)
	if known!=null:return known
	for h in heights:
		var high=h.get(disc)
		if high!=null:
			known=L.y(Vector2(disc.x,disc.y))+high
			tops[disc]=known
			return known
	return TALL

func block(i:int,disc:Vector3,top:=TALL):
	var dx=disc.x-at[i].x
	var dz=disc.y-at[i].z
	var dir=to[i]
	var ahead=dx*dir.x+dz*dir.y
	if ahead<=.1 or ahead>dir.z:return
	var across=-dx*dir.y+dz*dir.x
	var width=ahead*dir.w+.12
	if absf(across)-disc.z>width:return
	var a=clampi(roundi((((across-disc.z)/width)*.5+.5)*BINS),0,BINS)
	var b=clampi(roundi((((across+disc.z)/width)*.5+.5)*BINS),0,BINS)
	if a==b:
		if disc.z<.1:return
		b=mini(a+1,BINS)
	mark(i*BINS,a,b,ahead,TALL if top==TALL else (top-lift[i].z)/width)

# Nearest and tallest are kept, whatever order they come in.
func mark(row:int,a:int,b:int,far:float,rise:float):
	for j in range(a,b):
		var k=(row+posmod(j,BINS))*LAYERS
		if far<stops[k] or far==stops[k] and rise>stops[k+1]:
			stops[k]=far
			stops[k+1]=rise
		if stops[k+2]==TALL or rise>stops[k+3] or rise==stops[k+3] and far<stops[k+2]:
			stops[k+2]=far
			stops[k+3]=rise

# The same all round a fire.
func block_ring(i:int,disc:Vector3,reach:float,top:=TALL):
	var dx=disc.x-glow_at[i].x
	var dz=disc.y-glow_at[i].z
	var d=sqrt(dx*dx+dz*dz)
	if d>reach or d<disc.z+.3:return
	var middle=(atan2(dz,dx)/TAU+.5)*BINS
	var half=asin(minf(1.,disc.z/d))/TAU*BINS
	mark((3+i-FIRES)*BINS,roundi(middle-half),maxi(roundi(middle-half)+1,roundi(middle+half)),d,TALL if top==TALL else (top-glow_to[i].w)/d)

# Whether a point is in a lit beam, for rain and snow drawn over the view. 0..1.
var burning:=[]
var glowing:=[]
func lit(x:float,z:float)->float:
	var best=0.
	for i in burning:
		var power=at[i].w
		if power<=.001:continue
		var dir=to[i]
		var dx=x-at[i].x
		var dz=z-at[i].z
		var ahead=dx*dir.x+dz*dir.y
		if ahead<.2 or ahead>dir.z:continue
		var t=absf(-dx*dir.y+dz*dir.x)/(ahead*dir.w+.12)
		if t<1.:best=maxf(best,power*(1.-t)*(1.-ahead/dir.z)*1.6)
	for i in glowing:
		if glow_at[i].w>.001:best=maxf(best,glow_at[i].w*.6*(1.-Vector2(x-glow_at[i].x,z-glow_at[i].z).length()/glow_tint[i].w))
	for l in town_lamps:
		var d=Vector2(x-l[0].x,z-l[0].y).length()/l[1]
		if d<1.:best=maxf(best,l[2]*(1.-d))
	return minf(best,1.)

# The lamps of the town (world/glimmer.gd), and where they stand: [place, reach, brightness].
var town=preload("res://world/glimmer.gd").new()
var town_floor:=0.
var town_lamps=[]
# Current in the blocks of it, for lit windows (world/house.gdshader), and who has been told.
var mains=PackedFloat32Array([0.,0.,0.,0.,0.,0.])
var mains_clock:=0.
var mains_count:=0
var mains_known={}
var by_day:={}
func set_mains(level:PackedFloat32Array,at_:float):
	if at_==0. and mains_count==0:return
	mains=level.duplicate()
	mains_clock=at_
	mains_count+=1
	if mains_known.size()>600:mains_known.clear()

func feed(material:ShaderMaterial):
	var id=material.get_instance_id()
	if dark<=.001:
		# By day once is enough.
		if by_day.has(id):return
		if by_day.size()>600:by_day.clear()
		by_day[id]=true
		material.set_shader_parameter("dark",0.)
		return
	by_day.erase(id)
	material.set_shader_parameter("dark",dark)
	material.set_shader_parameter("beam_at",at)
	material.set_shader_parameter("beam_to",to)
	material.set_shader_parameter("beam_lift",lift)
	material.set_shader_parameter("beam_tint",tint)
	material.set_shader_parameter("beam_stop",texture)
	material.set_shader_parameter("glow_at",glow_at)
	material.set_shader_parameter("glow_tint",glow_tint)
	material.set_shader_parameter("glow_to",glow_to)
	material.set_shader_parameter("cast_map",casts.get_texture())
	material.set_shader_parameter("cast_box",casts.box)
	material.set_shader_parameter("town_box",town.box)
	if mains_known.get(id,0)!=mains_count:
		mains_known[id]=mains_count
		material.set_shader_parameter("mains",mains)
		material.set_shader_parameter("mains_clock",mains_clock)
	if town.box.w>0.:
		material.set_shader_parameter("town_light",town.get_texture())
		material.set_shader_parameter("town_floor",town_floor)
