extends Node3D
# What a shot is to the eye, the hand and the ear: fire at the muzzle, its light, smoke, cases,
# what flies from where the bullet lands, and how the loading goes. What it does to others is
# in life/fight.gd; the arms and the back answer in life/motion.gd (KICK).
const L=preload("res://world/land.gd")
const Tread=preload("res://drive/tread.gd")
const FLAME:=0.
const SMOKE:=1.
const DUST:=2.
const SPARK:=3.
const SPECKS:=120
const BITS:=72
# flame: metres long and wide, shape: 0 a ball, 1 a cone, 2 a long tongue, 3 a flash hider.
# light: how bright, how far. smoke: how many wisps, how large. push: metres the view gives.
# hum: milliseconds and strength in the hand. gone: how the empty cases leave it.
const GUN:={
	"pistol":{"flame":[.46,.30],"shape":0,"light":[1.5,9.],"smoke":[4,.17],"push":.045,"hum":[16,.45],"gone":"slide","case":Color("c79a45")},
	"revolver":{"flame":[.62,.40],"shape":0,"light":[2.0,10.],"smoke":[6,.22],"push":.07,"hum":[24,.6],"gone":"drum","case":Color("c79a45"),"gap":true},
	"smg":{"flame":[.38,.26],"shape":3,"light":[1.3,8.],"smoke":[2,.14],"push":.035,"hum":[12,.4],"gone":"slide","case":Color("c79a45")},
	"carbine":{"flame":[.62,.38],"shape":3,"light":[1.9,11.],"smoke":[4,.18],"push":.06,"hum":[20,.6],"gone":"slide","case":Color("b98d3f")},
	"rifle":{"flame":[1.15,.36],"shape":2,"light":[2.6,13.],"smoke":[7,.25],"push":.11,"hum":[34,.85],"gone":"bolt","case":Color("b98d3f")},
	"shotgun":{"flame":[1.1,.50],"shape":1,"light":[2.9,13.],"smoke":[11,.30],"push":.12,"hum":[38,.95],"gone":"break","case":Color("a8322a")},
	"sawn":{"flame":[1.2,.72],"shape":1,"light":[3.4,14.],"smoke":[13,.36],"push":.15,"hum":[45,1.],"gone":"break","case":Color("a8322a")}}
# What flies up where it lands: [colour of the dust, how much, colour of the bits, how many,
# how large, sparks, sound, its loudness and pitch].
# Seconds after a shot in which no throat is heard: the bang and the first of its echo.
const HUSH:={"rifle":.6,"shotgun":.55,"sawn":.55,"carbine":.48}
const LAND:={
	"wood":[Color("a98a62"),3,Color("8a6238"),6,.045,0,"land_wood",.55,1.],
	"metal":[Color("8b8f92"),1,Color("b9bec2"),2,.02,6,"land_metal",.5,1.],
	"stone":[Color("b3aca0"),5,Color("8f887c"),5,.035,2,"land_stone",.55,1.],
	"glass":[Color("dfe9ec"),1,Color("cfe6ee"),9,.03,0,"shards",.42,1.2],
	"earth":[Color("7b6248"),5,Color("5a4632"),6,.04,0,"land_soft",.55,1.],
	"grass":[Color("77694a"),4,Color("55602f"),6,.035,0,"land_soft",.5,1.15],
	"snow":[Color("eef3f8"),6,Color("f4f8fc"),6,.045,0,"step_snow1",.7,.9],
	"mud":[Color("4a3c2d"),2,Color("3a2f24"),8,.045,0,"land_soft",.6,.85],
	"water":[Color("cfdde2"),4,Color("dcebf0"),7,.03,0,"splash",.35,1.5],
	"leaf":[Color("6d6a44"),2,Color("59662f"),8,.045,0,"rustle",.35,1.2],
	"flesh":[Color("5a1716"),2,Color("6d1a18"),5,.022,0,"hack",.34,.8]}
var game
var life
# Each: at, way, age, whole, size, stretch, kind, colour, random.
var specks:=[]
# Each: at, way, age, turn, spin, size, colour, whether it has rung.
var bits:=[]
var veil:=MultiMesh.new()
var lumps:=MultiMesh.new()
var rng:=RandomNumberGenerator.new()
# The light at the muzzle: [where, how bright, how far, seconds left, whole].
var light:=[]
var push:=Vector2.ZERO
var swing:=Vector2.ZERO
# Cases still in it, told for the drum and the two barrels.
var spent:=0
var was_loading:=0.
var cues:=[]
var shots:=0

func setup(to):
	life=to
	game=to.game
	rng.seed=77
	var quad=QuadMesh.new()
	quad.size=Vector2.ONE
	quad.material=ShaderMaterial.new()
	quad.material.shader=preload("res://life/blast.gdshader")
	quad.material.set_shader_parameter("tex",preload("res://art/plume.png"))
	var box=BoxMesh.new()
	box.size=Vector3.ONE
	box.material=ShaderMaterial.new()
	box.material.shader=preload("res://life/bits.gdshader")
	for m in [[veil,quad,SPECKS],[lumps,box,BITS]]:
		m[0].transform_format=MultiMesh.TRANSFORM_3D
		m[0].use_colors=true
		m[0].use_custom_data=true
		m[0].mesh=m[1]
		m[0].instance_count=m[2]
		m[0].visible_instance_count=0
		var node=MultiMeshInstance3D.new()
		node.multimesh=m[0]
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
		node.custom_aabb=AABB(Vector3(-1e5,-1e4,-1e5),Vector3(2e5,2e4,2e5))
		add_child(node)

# So that the first shot of a game does not have to wait for its shaders.
func warm(aim:Vector3):
	for m in [veil,lumps]:
		m.set_instance_transform(0,Transform3D(Basis().scaled(Vector3.ONE*.001),aim))
		m.set_instance_color(0,Color.WHITE)
		m.set_instance_custom_data(0,Color(0.,0.,0.,0.))
		m.visible_instance_count=1

func cool():
	veil.visible_instance_count=0
	lumps.visible_instance_count=0

func voice(id:String)->String:return "shot_"+id

func lit()->Array:return [veil.mesh.material,lumps.mesh.material]

func clear():
	specks.clear()
	bits.clear()
	cues.clear()
	light=[]
	push=Vector2.ZERO
	swing=Vector2.ZERO
	spent=0
	was_loading=0.
	veil.visible_instance_count=0
	lumps.visible_instance_count=0

# Where the barrel ends just now.
func muzzle(way:Vector2)->Vector3:
	var f=game.walker.figure
	if f.gun!="":
		var p=game.walker.hero.body.global_transform*f.spot("muzzle")
		if Vector2(p.x,p.z).distance_to(game.walker.hero.p)<1.8:return p
	var h=game.walker.hero.p+way*.75
	return Vector3(h.x,L.y(h)+game.walker.lift+1.38,h.y)

func speck(at:Vector3,way:Vector3,whole:float,size:float,kind:float,col:Color,stretch:=1.):
	if specks.size()>=SPECKS:specks.pop_front()
	specks.append([at,way,0.,whole,size,stretch,kind,col,rng.randf()])

func bit(at:Vector3,way:Vector3,size:Vector3,col:Color,rings:=false):
	if bits.size()>=BITS:bits.pop_front()
	bits.append([at,way,0.,rng.randf()*TAU,rng.randf_range(-22.,22.),size,col,not rings,-INF])

func loose(spread:float)->Vector3:
	return Vector3(rng.randfn(0.,spread),rng.randfn(0.,spread),rng.randfn(0.,spread))

# A shot leaves the gun. quiet: through a silencer.
func fire(id:String,way:Vector2,quiet:bool,many:int):
	var g=GUN[id]
	shots+=many
	if not quiet:life.undead.throats.hush=HUSH.get(id,.42)+.085*(many-1)
	for k in many:
		if k==0:one(id,way,quiet)
		else:cues.append([.085*k,func():one(id,way,quiet)])

func one(id:String,way:Vector2,quiet:bool):
	var g=GUN[id]
	var at=muzzle(way)
	var on=Vector3(way.x,0.,way.y)
	var share=.22 if quiet else 1.
	if not quiet:
		var long=g.flame[0]*rng.randf_range(.8,1.15)
		speck(at,on,.05+.012*g.flame[0],long,FLAME+.1*g.shape,Color(1.,1.,1.),g.flame[1]/g.flame[0])
		specks[-1][8]+=2.
		if g.has("gap"):
			# Between drum and barrel it escapes to both sides.
			speck(at-on*.2,Vector3(-way.y,0.,way.x),.04,.15,FLAME,Color.WHITE,.6)
			speck(at-on*.2,Vector3(way.y,0.,-way.x),.04,.15,FLAME,Color.WHITE,.6)
		for k in (3 if g.shape in [1,2] else 1):speck(at+on*long*.6,(on+loose(.18))*rng.randf_range(5.,11.),.12,.035,SPARK,Color(1.,.72,.34))
		light=[at+on*.35,g.light[0],g.light[1],.15,.15]
	# It is thrown out in a cone, slows at once and hangs there in rags.
	for k in maxi(1,int(g.smoke[0]*share)):
		var u=(k+.5)/g.smoke[0]
		var side=loose(.22+.10*g.smoke[1]/.2)*(.4+u)
		speck(at+on*(.08+.5*u*g.flame[0]),(on*(.5+3.4*u)+side*2.4)*rng.randf_range(.7,1.2),rng.randf_range(.8,2.3),g.smoke[1]*rng.randf_range(.45,1.15),SMOKE,Color(.70,.70,.71,rng.randf_range(.38,.72)*lerpf(1.,share,.6)))
		specks[-1][2]=-.035
	# A thread still curls out of it afterwards.
	for k in 3:cues.append([.16+.17*k,func():
		if life.hunt.arm==id:speck(muzzle(way),Vector3(0.,.22,0.)+loose(.04),1.3,g.smoke[1]*.5,SMOKE,Color(.72,.72,.74,.6))])
	swing-=way*g.push*28.*(.5 if quiet else 1.)
	game.walker.motion.recoil(id,share*.4+.6)
	if g.gone=="slide":eject(id,way)
	elif g.gone!="bolt":spent=mini(6 if g.gone=="drum" else 2,spent+1)
	hum(g.hum[0]*(.6 if quiet else 1.),g.hum[1]*(.6 if quiet else 1.))

func hum(ms:float,strength:float):
	if game.get("buzz")==false or not OS.has_feature("mobile"):return
	Input.vibrate_handheld(int(ms),strength)

# The empty case, out to the right and a little back.
func eject(id:String,way:Vector2,many:=1,drop:=false):
	var f=game.walker.figure
	var hand=game.walker.hero.body.global_transform*f.spot("eject")
	var side=Vector3(-way.y,0.,way.x)
	var red=GUN[id].gone=="break"
	for k in many:
		var fly=side*rng.randf_range(1.3,2.1)+Vector3(0,rng.randf_range(1.6,2.4),0)-Vector3(way.x,0.,way.y)*rng.randf_range(.1,.7)
		if drop:fly=side*rng.randf_range(-.25,.35)+Vector3(0,rng.randf_range(-.2,.5),0)-Vector3(way.x,0.,way.y)*rng.randf_range(.1,.9)
		bit(hand+loose(.02),fly,Vector3(.028,.028,.06) if red else (Vector3(.018,.018,.05) if id in ["rifle","carbine"] else Vector3(.018,.018,.032)),GUN[id].case,true)

# What it hits and how that flies. on: a name of LAND, way: where the bullet came from.
func hit(on:String,at:Vector3,aim:Vector2,force:=1.):
	var w=LAND[on]
	var back=Vector3(-aim.x,0.,-aim.y)
	for k in ceili(w[1]*force):
		speck(at,(back*.9+Vector3(0,.7,0)+loose(.45))*rng.randf_range(.4,1.1),rng.randf_range(.35,.8),.13*rng.randf_range(.7,1.3),DUST,Color(w[0],.85))
	for k in ceili(w[3]*force):
		var s=w[4]*rng.randf_range(.5,1.2)
		bit(at,back*rng.randf_range(.4,2.2)+Vector3(0,rng.randf_range(.8,2.8),0)+loose(.7),Vector3(s*.6,s*.35,s*(1.9 if on=="wood" else 1.)),w[2].darkened(rng.randf()*.25))
	for k in ceili(w[5]*force):speck(at,(back+Vector3(0,.6,0)+loose(.7))*rng.randf_range(2.5,6.),rng.randf_range(.08,.2),.03,SPARK,Color(1.,.8,.45))
	# What it strikes is heard behind the bang and softer, not as a part of it.
	var hush:float=life.undead.throats.hush
	if force>=1. or rng.randf()<.35:game.fx.layer(w[6],w[7]*(.4 if hush>0. else 1.),w[8]*rng.randf_range(.9,1.1),.2 if hush>0. else .012)

# What flies off one that is struck, on the way the blow was going. k: how much, 0..1.
func spatter(at:Vector3,way:Vector2,k:float):
	if game.gore<=0:return
	if game.gore==1:k*=.5
	var on=Vector3(way.x,.25,way.y)
	for i in ceili(7.*k):
		var s=rng.randf_range(.012,.030)
		bit(at+loose(.04),on*rng.randf_range(.8,3.2)+loose(.55)+Vector3(0.,rng.randf_range(.1,1.3),0.),Vector3(s,s*.7,s*1.3),Color("5d1614").darkened(rng.randf()*.35))
	for i in ceili(2.*k):speck(at,on*rng.randf_range(.4,1.1)+loose(.25),rng.randf_range(.18,.38),.09*rng.randf_range(.8,1.3),DUST,Color(.34,.09,.08,.75))

# What the ground there is, for LAND.
func ground(p:Vector2)->String:
	if L.dist(p)<-.1:return "water"
	return {"hard":"stone","gravel":"stone","sand":"earth","leaf":"leaf"}.get(Tread.ground(p,game,life.house if life.house.inside else null),Tread.ground(p,game,life.house if life.house.inside else null))

# What answers a shot there: walls close by, streets, trees or the open land.
func echo(p:Vector2)->String:
	if life.house.inside:return "tail_room"
	if Tread.in_town(p):return "tail_town"
	return "tail_wood" if L.sample(p)[3]>.4 else "tail_open"

# What a disc in the way is made of.
func made_of(o:Vector3)->String:
	var b=game.scene.breakage
	var row=b.frail.get(o)
	if row!=null:
		if row[2] in ["tree","pole","pile"]:return "wood"
		var sort=b.sort_of(o)
		if not sort.is_empty():return {"wood":"wood","iron":"metal","stone":"stone","leaves":"leaf"}.get(b.STUFF[sort[0]].sound,"wood")
	return "stone"

# --- Loading ----------------------------------------------------------------------------
# When what is heard and falls, in shares of the whole time.
const LOAD:={
	"slide":[[.12,"mag_out",.55,1.],[.16,"","mag",0.],[.56,"mag_in",.7,1.],[.82,"slide",.65,1.]],
	"drum":[[.10,"drum",.6,.9],[.20,"","cases",0.],[.38,"drum",.35,1.3],[.47,"drum",.35,1.4],[.56,"drum",.35,1.25],[.65,"drum",.35,1.35],[.74,"drum",.35,1.3],[.90,"breech",.5,1.4]],
	"break":[[.12,"breech",.6,1.15],[.20,"","cases",0.],[.48,"case_hull",.5,.8],[.64,"case_hull",.5,.85],[.88,"breech",.85,.9]],
	"bolt":[[.10,"bolt",.40,.95],[.42,"mag_in",.45,1.25],[.84,"bolt",.45,1.05]]}
func loading(id:String,share:float):
	if share<was_loading or was_loading<=0.:was_loading=0.
	for c in LOAD[GUN[id].gone]:
		if c[0]<=was_loading or c[0]>share:continue
		if c[1]!="":
			game.fx.play_sound(c[1],c[2],c[3])
		elif c[2]=="mag":
			var f=game.walker.figure
			bit(game.walker.hero.body.global_transform*f.spot("mag"),Vector3(0,-.4,0)+loose(.12),Vector3(.03,.05,.13),Color("2b3033"),true)
		else:
			eject(id,game.walker.hero.aim,spent,true)
			spent=0
	was_loading=share if share<1. else 0.

# The bolt is worked by hand: only now the case comes out.
func rack(id:String):
	eject(id,game.walker.hero.aim)

# --- Every drawn frame ------------------------------------------------------------------

func _process(dt:float):
	if game==null or game.paused:return
	for i in range(cues.size()-1,-1,-1):
		cues[i][0]-=dt
		if cues[i][0]<=0.:
			var c=cues[i][1]
			cues.remove_at(i)
			c.call()
	if not light.is_empty():
		light[3]-=dt
		if light[3]<=0.:light=[]
	# The view gives way and comes back, once, without swinging on.
	var n=maxi(1,ceili(dt*240.))
	for k in n:
		swing+=(-push*620.-swing*44.)*dt/n
		push+=swing*dt/n
	if specks.is_empty() and bits.is_empty():
		if veil.visible_instance_count>0:veil.visible_instance_count=0
		if lumps.visible_instance_count>0:lumps.visible_instance_count=0
		return
	var wind=game.weather.wind*(.5+game.weather.gust) if not life.house.inside else Vector2.ZERO
	var m=0
	for i in range(specks.size()-1,-1,-1):
		var s=specks[i]
		s[2]+=dt
		if s[2]>=s[3]:specks.remove_at(i)
	for s in specks:
		if s[2]<0.:continue
		var u=s[2]/s[3]
		# The fire stays on the barrel, wherever that has jumped to.
		if s[6]<1.:
			if s[8]>=2.:s[0]=muzzle(Vector2(s[1].x,s[1].z).normalized())-s[1]*.10*s[4]
		elif s[6]==SPARK:
			s[1].y-=5.*dt
			s[0]+=s[1]*dt
		else:
			s[1]*=exp(-dt*(3.4 if s[6]==SMOKE else 4.6))
			s[1].y+=(.16 if s[6]==SMOKE else -.35)*dt
			s[0]+=(s[1]+Vector3(wind.x,0.,wind.y)*.7*u)*dt
		var size=s[4]
		if s[6]==SMOKE:size*=1.+2.6*sqrt(u)
		elif s[6]==DUST:size*=1.+2.2*sqrt(u)
		veil.set_instance_transform(m,Transform3D(Basis(Vector3(s[1].x,s[1].y,s[1].z),Vector3(size,s[5],0.),Vector3(0,0,1)),s[0]))
		veil.set_instance_color(m,s[7])
		veil.set_instance_custom_data(m,Color(s[6],u,fmod(s[8],2.),size))
		m+=1
	veil.visible_instance_count=m
	m=0
	for i in range(bits.size()-1,-1,-1):
		bits[i][2]+=dt
		if bits[i][2]>3.2:bits.remove_at(i)
	for b in bits:
		if b[8]==-INF:b[8]=life.house.y if life.house.inside and "y" in life.house else L.y(Vector2(b[0].x,b[0].z))+game.walker.lift
		var floor_=b[8]+b[5].y*.5+.01
		if b[0].y>floor_ or b[1].y>0.:
			b[1].y-=9.8*dt
			b[0]+=b[1]*dt
			b[3]+=b[4]*dt
			if b[0].y<=floor_ and b[1].y<0.:
				b[0].y=floor_
				if not b[7]:
					b[7]=true
					if b[5].z>.055 and b[5].x>.025:game.fx.play_sound("case_hull",.22,1.)
					elif b[5].z<.1:game.fx.play_sound("case%d"%rng.randi_range(0,2),.16*(.4 if ground(Vector2(b[0].x,b[0].z)) in ["grass","snow","mud","leaf","earth"] else 1.),1.)
				if b[1].y<-1.2:b[1]=Vector3(b[1].x*.45,-b[1].y*.3,b[1].z*.45)
				else:b[1]=Vector3.ZERO
				b[4]*=.4
		var k=1.-smoothstep(2.6,3.2,b[2])
		lumps.set_instance_transform(m,Transform3D(Basis.from_euler(Vector3(b[3],b[3]*.7,0.)).scaled_local(b[5]*k),b[0]))
		lumps.set_instance_color(m,b[6])
		lumps.set_instance_custom_data(m,Color(0,0,0,0))
		m+=1
	lumps.visible_instance_count=m
