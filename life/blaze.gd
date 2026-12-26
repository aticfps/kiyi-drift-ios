extends Node3D
# Fire that got away: it runs with the wind over dry grass and through woods, stops at
# roads, water, snow and bare rock, burns what is built of wood, and leaves black ground
# that greens again within weeks. Kept in cells of 4 m, so it goes on where nothing is drawn.
const L=preload("res://world/land.gd")
const Builds=preload("res://life/builds.gd")
const Items=preload("res://life/items.gd")
const Fires=preload("res://life/fires.gd")
const CELL:=4.
# Cells of a block of black ground, and blocks remembered.
const BLOCK:=16
const BLOCKS:=400
const MOST:=220
const SHOWN:=64
# Cells across the picture the shaders read.
const WIDE:=80
# Days until green shows again, and until nothing is left to see.
const GREENS:=5.
const GONE:=17.
# Seconds in the fire a sound piece of wood stands.
const BURNS:={"fence":26.,"wattle":34.,"logs":170.,"door":55.,"roof":45.,"planks":70.,"palisade":190.,"tower":120.,"bunk":32.,"bench":40.,"chest":45.,"coop":40.,"feeder":25.,"scarecrow":12.,"wicket":18.,"gate":90.,"spikes":60.,"barricade":70.,"hut":90.,"deck":60.,"shelf":35.,"table":30.,"cot":35.}
const AROUND:=[Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1),Vector2i(1,1),Vector2i(1,-1),Vector2i(-1,1),Vector2i(-1,-1)]

# Whether fires start by themselves; the checks of other things turn it off.
static var share:=1.

var life
var game
# cell -> {"t": seconds it has burnt, "all": how long it will, "fuel"}
var burning={}
# block -> [day, bytes: how black each of its cells is]
var scars={}
# Cells put out by hand or soaked: until when, in days.
var damp={}
# How much this fire may still take, and when the next may start by itself.
var budget:=0
var next:=-1.
var version:=0
# What drive/lights.gd shows: [point, height, power, radius].
var lit=[]
var known={}
var owed:=0.
var slow:=0.
var hurt_in:=0.
var told:=-99.
var flames:MultiMeshInstance3D
var image:Image
var texture:ImageTexture
var drawn:=-1
# The nearest flames first, where each stands, and the black ground without them.
var rows=[]
var ordered:=-1
var ordered_at:=Vector2.INF
var feet={}
var ground:=PackedByteArray()
var ground_day:=-1.
var some_black:=false
var drawn_at:=Vector2i(1<<20,0)
var dice=RandomNumberGenerator.new()

func setup(to):
	life=to
	game=to.game
	dice.seed=77
	flames=MultiMeshInstance3D.new()
	flames.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	flames.multimesh=MultiMesh.new()
	flames.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	flames.multimesh.use_colors=true
	var one=Fires.flame()
	flames.multimesh.mesh=one.mesh
	flames.material_override=one.material_override
	one.free()
	flames.multimesh.instance_count=SHOWN
	flames.multimesh.visible_instance_count=0
	flames.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flames)
	image=Image.create(WIDE,WIDE,false,Image.FORMAT_RG8)
	texture=ImageTexture.create_from_image(image)

func warm(aim:Vector3):
	flames.multimesh.set_instance_transform(0,Transform3D(Basis().scaled(Vector3.ONE*.001),aim))
	flames.multimesh.visible_instance_count=1

func cool():
	flames.multimesh.visible_instance_count=0

func clear():
	burning={}
	scars={}
	damp={}
	known={}
	lit=[]
	budget=0
	next=-1.
	told=-99.
	version+=1
	cool()
	show_ground(true)

func pack()->Dictionary:
	return {"burning":burning,"scars":scars,"budget":budget,"next":next}

func unpack(from:Dictionary):
	clear()
	burning=from.get("burning",{})
	scars=from.get("scars",{})
	budget=from.get("budget",0)
	next=from.get("next",-1.)
	version+=1

# --- What burns -------------------------------------------------------------------------

static func cell_of(p:Vector2)->Vector2i:
	return Vector2i((p/CELL).floor())

static func middle(c:Vector2i)->Vector2:
	return (Vector2(c)+Vector2(.5,.5))*CELL

# How dry everything is, 0..1.2.
func dryness()->float:
	var c=game.climate
	var w=game.weather
	return clampf(smoothstep(7.,26.,c.air)*(1.-1.35*w.wetness-2.*w.rain)*(1.+.25*c.parched),0.,1.2)

# What a cell has to burn, 0..1: nothing on roads, in water, on rock or black ground.
func fuel(c:Vector2i)->float:
	if known.has(c):return known[c]
	var p=middle(c)
	var s=L.sample(p)
	var out=0.
	var road={0:-9.,1:2.,2:4.4,3:7.}.get(int(s[8]),4.4)
	if s[1]>2.5 and s[10]>1. and absf(s[7])>road+1.6 and s[2]<350.:
		out=.36+.5*s[3]+.18*s[5]+.14*s[6]-.5*s[4]
		out*=1.-.75*L.urban(p)
		out*=1.-smoothstep(.0,.35,game.climate.snow_over(s[2]))
		if life.house.nearest(p,1.2)!=null:out=0.
		# Around their fires people keep the ground bare.
		for q in life.folk.camps.values():
			if q[2]!=null and q[2].p.distance_to(p)<11.:out=0.
	known[c]=clampf(out,0.,1.)
	return known[c]

func ready_to_burn(c:Vector2i)->float:
	if burning.has(c) or damp.get(c,-1.)>life.time or black(c)>.25:return 0.
	var f=fuel(c)
	# What is built there feeds it too.
	if wooden(c):f=maxf(f,.5)
	return f

func wooden(c:Vector2i)->bool:
	if life.builds.pieces.is_empty():return false
	for q in [Vector2i(c.x*2,c.y*2),Vector2i(c.x*2+1,c.y*2),Vector2i(c.x*2,c.y*2+1),Vector2i(c.x*2+1,c.y*2+1)]:
		for z in 4:
			var k=Vector3i(q.x,q.y,z)
			if life.builds.pieces.has(k) and life.builds.pieces[k].n>0 and BURNS.has(life.builds.pieces[k].kind):return true
	return false

# --- Black ground -----------------------------------------------------------------------

static func block_of(c:Vector2i)->Vector2i:
	return Vector2i((Vector2(c)/BLOCK).floor())

static func at_in(c:Vector2i)->int:
	return posmod(c.y,BLOCK)*BLOCK+posmod(c.x,BLOCK)

func mark(c:Vector2i,much:float):
	var b=block_of(c)
	if not scars.has(b):
		var bytes=PackedByteArray()
		bytes.resize(BLOCK*BLOCK)
		scars[b]=[life.time,bytes]
		if scars.size()>BLOCKS:scars.erase(scars.keys()[0])
	var row=scars[b]
	row[0]=snappedf(life.time,.01)
	row[1][at_in(c)]=maxi(row[1][at_in(c)],roundi(255.*much))
	# Into the picture as well, without making all of it again.
	var at=c-(drawn_at-Vector2i.ONE*(WIDE/2))
	if not ground.is_empty() and at.x>=0 and at.y>=0 and at.x<WIDE and at.y<WIDE:
		ground[(at.y*WIDE+at.x)*2]=row[1][at_in(c)]
		some_black=true
	version+=1

static func faded(age:float)->float:
	return 1.-smoothstep(GREENS,GONE,age)

func black(c:Vector2i)->float:
	var row=scars.get(block_of(c))
	return 0. if row==null else row[1][at_in(c)]/255.*faded(life.time-row[0])

# For plants and trees: how burnt a place is.
func burnt(p:Vector2)->float:
	return 0. if scars.is_empty() else black(cell_of(p))

# --- Starting ---------------------------------------------------------------------------

# Sets a cell alight. free: it burns by itself for so many seconds, whatever lies there.
func ignite(p:Vector2,free:=0.)->bool:
	var c=cell_of(p)
	var f=ready_to_burn(c)
	if free>0.:
		if L.dist(p)<0.:return false
		burning[c]={"t":0.,"all":maxf(free,seconds(f) if f>.1 and dryness()>.1 else 0.),"fuel":maxf(f,.35)}
	else:
		if f<.12 or dryness()<.08:return false
		burning[c]={"t":0.,"all":seconds(f),"fuel":f}
	if budget<=0:budget=dice.randi_range(220,560)
	version+=1
	return true

func seconds(f:float)->float:
	return (16.+44.*f)*dice.randf_range(.75,1.3)

# Hours passing: sparks from a fire left alone, dry lightning, or somebody far off.
func hours(h:float):
	for b in scars.keys():
		if life.time-scars[b][0]>GONE:
			scars.erase(b)
			version+=1
	if life.haste>30. and not burning.is_empty():
		var left=h*life.HOUR
		while left>0. and not burning.is_empty():
			spread(minf(left,1.))
			left-=1.
	if share<=0. or life.over!="" or not burning.is_empty():return
	var days=life.time-life.began
	var dry=dryness()
	if dry<.2:return
	if days>1.5 and life.time>next:
		for f in life.fires.list:
			if not f.lit or f.heat<.5 or f.has("camp") or f.has("stove") or f.get("roof",0.)>.3 or f.get("calm",0.)>.6:continue
			if not life.body.asleep and f.p.distance_to(life.here())<14. or life.builds.hearth_near(f.p).size()>0:continue
			if dice.randf()>h*.09*dry*clampf(game.weather.gust*2.2,.1,1.3):continue
			var way=wind_way()
			if ignite(f.p+way*CELL*.9):
				next=life.time+1.5
				announce("Kıvılcımlar otlara sıçradı! Ateş yayılıyor",f.p)
				return
	if days<4. or life.time<next:return
	var odds=h*(.006+.05*game.climate.omen)*dry*(.4+game.weather.gust)
	if dice.randf()<odds:break_out()

# A fire of its own, upwind of him.
func break_out()->bool:
	var here=life.here()
	var up=-wind_way()
	for i in 30:
		var p=here+up.rotated(dice.randfn(0.,.5))*dice.randf_range(75.,130.)
		if fuel(cell_of(p))<.4 or not ignite(p):continue
		budget=dice.randi_range(350,800)
		for k in AROUND.slice(0,4):ignite(p+Vector2(k)*CELL)
		next=life.time+dice.randf_range(4.,8.)
		announce("%s duman yükseliyor: yangın çıkmış, rüzgâr bu yana"%life.wild.side(p-here),p)
		return true
	return false

func announce(text:String,p:Vector2):
	if life.body.asleep and p.distance_to(life.here())<60.:life.wake("Duman kokusuyla uyandın")
	life.say(text,8.)

func wind_way()->Vector2:
	var w=game.weather
	var v=w.wind+w.shove*2.
	return v.normalized() if v.length()>.05 else Vector2.RIGHT

# --- Going on ---------------------------------------------------------------------------

# So many seconds at once.
func spread(dt:float):
	var dry=dryness()
	var w=game.weather
	var way=wind_way()
	var blow=clampf(absf(w.wind.x)*.5+w.gust,0.,1.6)
	var fresh=[]
	for c in burning.keys():
		var q=burning[c]
		q.t+=dt*(1.+7.*w.rain+2.*w.snowfall)
		if q.t>=q.all:
			burning.erase(c)
			mark(c,1.)
			continue
		if budget<=0 or dry<.1:continue
		var h=heat(q)
		if h<.35:continue
		for n in AROUND:
			var along=Vector2(n).normalized().dot(way)
			var odds=dt*.034*h*q.fuel*dry*exp(along*1.25*blow)*(1. if n.x==0 or n.y==0 else .6)
			if dice.randf()>odds:continue
			var f=ready_to_burn(c+n)
			if f>.12 and dice.randf()<.3+f:fresh.append([c+n,f])
	for q in fresh:
		if burning.size()>=MOST or budget<=0 or burning.has(q[0]):continue
		burning[q[0]]={"t":0.,"all":seconds(q[1]),"fuel":q[1]}
		budget-=1
	if burning.is_empty():
		budget=0
		known.clear()
		feet.clear()
	version+=1

# It catches, stands high, and sinks into embers.
static func heat(q:Dictionary)->float:
	return smoothstep(0.,4.,q.t)*(1.-smoothstep(q.all*.6,q.all,q.t))

func hot(p:Vector2)->float:
	if burning.is_empty():return 0.
	var q=burning.get(cell_of(p))
	return 0. if q==null else heat(q)

# The nearest burning cell: [cell, metres], or empty.
func nearest(p:Vector2,reach:float)->Array:
	var out=[]
	for c in burning:
		var d=maxf(0.,middle(c).distance_to(p)-CELL*.45)
		if d<reach:
			reach=d
			out=[c,d]
	return out

# Degrees he feels from it.
func warmth(p:Vector2)->float:
	if burning.is_empty():return 0.
	var sum=0.
	for c in burning:
		var d=middle(c).distance_to(p)
		if d<16.:sum+=heat(burning[c])*46./(1.+pow(d/3.,2.))
	return minf(sum,70.)

# For the sound of it, 0..1.
func loud(p:Vector2)->float:
	var q=nearest(p,34.)
	return 0. if q.is_empty() else (1.-smoothstep(2.,34.,q[1]))*minf(1.,.45+burning.size()*.03)

func step(dt:float):
	if life.haste>30.:return
	owed+=dt
	hurt_in=maxf(0.,hurt_in-dt)
	if burning.is_empty():
		lit=[]
		return
	harm(dt)
	if owed<.5:return
	var by=owed
	owed=0.
	spread(by)
	slow+=by
	if slow>=1.:
		life.forage.seen=Vector2(1e9,1e9)
		consume(slow)
		slow=0.
	var here=life.here()
	var far=nearest(here,500.)
	if far.is_empty():
		# Nobody is there to see the rest of it.
		for c in burning:mark(c,1.)
		burning.clear()
		budget=0
	elif life.time-told>.05 and far[1]<30.:
		told=life.time
		announce("Yangın yaklaşıyor, %s! Yola, suya ya da yanmış yere çekil"%life.wild.side(middle(far[0])-here).to_lower(),middle(far[0]))

# Whoever stands in it.
func harm(dt:float):
	var p=life.here()
	if life.over=="" and not life.house.inside:
		var h=hot(p)
		if h>.3 and hurt_in<=0. and not life.body.whole and not (life.driving() and game.sim.v.length()>4.):
			hurt_in=1.5
			life.stop()
			if life.body.asleep:life.wake("Alevlerin içinde uyandın!")
			life.body.hurt(["leg_l","leg_r","arm_l","arm_r"][dice.randi()%4],"burn",.15)
			life.body.health=maxf(.0,life.body.health-.05*h)
			life.mind.fright(.5)
			life.say("Yanıyorsun! Çık oradan",3.)
			if life.body.health<=0.:
				life.die("Yangında öldün")
				return
	for z in life.undead.list.duplicate():
		if z.floor>=0:continue
		if hot(z.p)>.3:z.fire=7.
		if z.get("fire",0.)<=0.:continue
		z.fire-=dt
		z.hp-=dt*.13
		z.gore=minf(.98,z.gore+dt*.15)
		if z.hp<=0.:life.undead.fell(z,Vector2.UP.rotated(z.yaw))

# Things that burn with the ground they stand on, and those that run.
func consume(secs:float):
	var b=life.builds
	for k in b.pieces.keys():
		if not b.pieces.has(k):continue
		var q=b.pieces[k]
		if q.n<1:continue
		var h=hot(Builds.middle(k))
		if h<.25:continue
		if q.kind=="bed" and q.crop!="":
			q.health=0.
			b.touch(k)
		if not BURNS.has(q.kind):continue
		var before=q.hp
		q.hp-=secs*h/(BURNS[q.kind]*(1.+1.4*q.daub))
		if q.hp<=0.:
			life.say("%s yandı"%Builds.KIND[q.kind].name,5.)
			b.raze(k,0.)
			game.fx.play_sound("crush",.5,.8)
		elif int(q.hp*8.)!=int(before*8.):b.touch(k)
	for i in range(life.shelters.list.size()-1,-1,-1):
		if hot(life.shelters.list[i].p)>.3:
			if life.home.get("kind","")=="lean":life.step_out()
			life.shelters.remove(i)
			life.say("Barınak yandı",5.)
	for h in life.wild.herds.values():
		for a in h.list:
			if a.mood!="flee" and not nearest(a.p,18.).is_empty():
				life.wild.alarm(h,a,a.p)
				break
	for z in life.folk.list:
		if not z.mood in ["flee","leave"] and not nearest(z.p,7.).is_empty():
			z.mood="flee"
			z.stay=12.
			life.folk.say(z,"Yangın! Kaç!",3.)

# --- By hand ----------------------------------------------------------------------------

func offers(p:Vector2)->Array:
	var out=[]
	if not burning.is_empty() and not life.house.inside:
		var q=nearest(p,2.6)
		if not q.is_empty():
			if not life.farm.bucket(1.).is_empty():out.append(life.offer("quench","SU DÖK","Kova",q[0]))
			elif life.works.power("spade")>0.:out.append(life.offer("smother","TOPRAK AT","Kürekle",q[0]))
			else:out.append(life.offer("stamp","SÖNDÜR","Ayakla ez",q[0]))
	return out

# With a torch in hand he can set the grass alight himself.
func late_offers(p:Vector2)->Array:
	if life.flare<=0. or life.wick!="torch" or not burning.is_empty() or life.house.inside or dryness()<.2:return []
	var at=p+game.walker.hero.aim*3.
	if ready_to_burn(cell_of(at))<.3 or life.builds.cover_at(p)>0.:return []
	return [life.offer("alight","OTU TUTUŞTUR","Rüzgâr nereye götürürse",at)]

func finish(what:String,arg):
	if what=="alight":
		if ignite(arg):
			life.say("Otlar tutuştu, geri çekil",5.)
			game.fx.play_sound("match",.5,.8)
		return
	if not burning.has(arg):return
	var cells=[arg]
	match what:
		"quench":
			var b=life.farm.bucket(1.)
			if b.is_empty():return
			b.water=maxf(0.,b.water-2.)
			for n in AROUND.slice(0,4):cells.append(arg+n)
			game.fx.play_sound("splash",.5)
		"smother":
			life.works.wear_out("spade",1)
			game.fx.play_sound("rustle",.5,.8)
		"stamp":
			# High flames are not trodden out.
			if dice.randf()<heat(burning[arg])*burning[arg].fuel*.9:
				life.say("Alev büyük, sönmedi")
				if dice.randf()<.25:life.body.hurt("leg_l" if dice.randf()<.5 else "leg_r","burn",.2)
				return
			game.fx.play_sound("rustle",.5,.7)
	for c in cells:put_out(c)
	if burning.is_empty():life.say("Yangını söndürdün",5.)

func put_out(c:Vector2i):
	damp[c]=snappedf(life.time+.06,.001)
	if not burning.has(c):return
	mark(c,.35+.65*clampf(burning[c].t/burning[c].all,0.,1.))
	burning.erase(c)

# A bottle bursts: whoever stands there burns.
func splash(p:Vector2):
	ignite(p,11.)
	if burning.has(cell_of(p)):burning[cell_of(p)].t=3.
	game.fx.play_sound("shards",.6,1.1)
	life.sound(p,45.)
	for z in life.undead.list:
		if z.floor<0 and z.p.distance_to(p)<2.7:
			z.fire=8.
			z.hp-=.25
	for z in life.folk.list.duplicate():
		if z.p.distance_to(p)<2.7:life.folk.wound(z,.8,(z.p-p).normalized(),.5)
	for h in life.wild.herds.values():
		for a in h.list.duplicate():
			if a.p.distance_to(p)<2.7:life.wild.wound(h,a,.9,.2,a.p-p)

# --- Shown ------------------------------------------------------------------------------

func draw(_dt:float):
	var here=life.here()
	var n=0
	lit=[]
	if not burning.is_empty() or life.undead.list.any(func(z):return z.get("fire",0.)>0.):
		if ordered!=version or here.distance_squared_to(ordered_at)>16.:
			ordered=version
			ordered_at=here
			rows=[]
			for c in burning:
				var d=middle(c).distance_squared_to(here)
				if d<1800.:rows.append([d,c])
			rows.sort_custom(func(a,b):return a[0]<b[0])
		var mesh=flames.multimesh
		for z in life.undead.list:
			if z.get("fire",0.)<=0. or n>=12:continue
			mesh.set_instance_transform(n,Transform3D(Basis().scaled(Vector3(.75,1.15,.75)),Vector3(z.p.x,z.y+.35,z.p.y)))
			mesh.set_instance_color(n,Color(1.,fposmod(z.who*.37,1.),1.))
			n+=1
		for r in rows:
			var c=r[1]
			if n>=SHOWN and lit.size()>=4:break
			var q=burning.get(c)
			if q==null:continue
			var h=heat(q)
			if h<.05:continue
			# Two tongues in thick growth, one in grass.
			for i in (2 if q.fuel>.55 and rows.size()<28 else 1):
				if n>=SHOWN:break
				var a=L.hash2(c.x,c.y,31+i)
				var spot=Vector3i(c.x,c.y,i)
				if not feet.has(spot):feet[spot]=L.xyz(middle(c)+Vector2(a-.5,L.hash2(c.x,c.y,41+i)-.5)*2.6,-.05)
				var s=(1.1+1.7*q.fuel)*(.45+.55*h)
				mesh.set_instance_transform(n,Transform3D(Basis().scaled(Vector3(s*1.25,s,s)),feet[spot]))
				mesh.set_instance_color(n,Color(1.,a,1.))
				n+=1
			if lit.size()<4 and h>.2 and lit.all(func(l):return l[0].distance_to(middle(c))>6.):lit.append([middle(c),1.4,1.5*h*(.85+.15*sin(life.fires.clock*9.+c.x)),13.])
		var sun=Vector3.ONE*(1.-game.lights.dark)
		life.fires.show_flame(flames,1.,.75,sun,game)
	flames.multimesh.visible_instance_count=n
	if n>0:
		var low=L.xyz(here)-Vector3(50,20,50)
		flames.custom_aabb=AABB(low,Vector3(100,60,100))
	show_ground()

# The picture of the black ground around him, for the shaders.
func show_ground(force:=false):
	if scars.is_empty() and burning.is_empty() and drawn<0 and not force:return
	var c=cell_of(life.here())
	if not force and drawn==version and maxi(absi(c.x-drawn_at.x),absi(c.y-drawn_at.y))<8:return
	drawn=version
	if force or ground.is_empty() or c!=drawn_at and maxi(absi(c.x-drawn_at.x),absi(c.y-drawn_at.y))>=8 or life.time-ground_day>.25:
		drawn_at=c
		paint_ground()
	var from=drawn_at-Vector2i.ONE*(WIDE/2)
	var bytes=ground.duplicate()
	var some=some_black
	for q in burning:
		var at=q-from
		if at.x<0 or at.y<0 or at.x>=WIDE or at.y>=WIDE:continue
		var i=(at.y*WIDE+at.x)*2
		bytes[i]=maxi(bytes[i],int(255.*clampf(burning[q].t/burning[q].all*1.6,0.,1.)))
		bytes[i+1]=int(255.*minf(1.,heat(burning[q])+.4*smoothstep(3.,8.,burning[q].t)))
		some=true
	if not some:drawn=-1
	image.set_data(WIDE,WIDE,false,Image.FORMAT_RG8,bytes)
	texture.update(image)
	for m in [game.scene.mat,game.scene.sward,game.scene.coast,game.scene.shade,life.builds.mat]:
		m.set_shader_parameter("scorch",texture)
		m.set_shader_parameter("scorch_at",Vector3(from.x*CELL,from.y*CELL,WIDE*CELL) if some else Vector3.ZERO)

func paint_ground():
	var from=drawn_at-Vector2i.ONE*(WIDE/2)
	ground_day=life.time
	some_black=false
	ground=PackedByteArray()
	ground.resize(WIDE*WIDE*2)
	for b in scars:
		var corner=b*BLOCK-from
		if corner.x<=-BLOCK or corner.y<=-BLOCK or corner.x>=WIDE or corner.y>=WIDE:continue
		var k=faded(life.time-scars[b][0])
		if k<=0.:continue
		var row=scars[b][1]
		for i in BLOCK*BLOCK:
			if row[i]==0:continue
			var x=corner.x+i%BLOCK
			var y=corner.y+i/BLOCK
			if x<0 or y<0 or x>=WIDE or y>=WIDE:continue
			ground[(y*WIDE+x)*2]=int(row[i]*k)
			some_black=true
