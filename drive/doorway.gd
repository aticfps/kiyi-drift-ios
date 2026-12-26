extends RefCounted
# Getting in and out of a car. He walks to the door, pulls it open, gets one leg in and then the
# other, or sits down first and turns in, and pulls it shut behind him; out again the same way
# round. In a hurry he throws himself in, hurt he lets himself down slowly. The door follows his
# hand and he the car, also where it stands aslope.
#
# The game itself changes over at once (game.change_seat); until he sits he has no foot on the
# pedal, and until he stands he does not walk off. It ends early when the car moves by itself.
const L=preload("res://world/land.gd")
const Flyover=preload("res://world/flyover.gd")
const Makes=preload("res://drive/makes.gd")
const Staged=preload("res://life/staged.gd")
const F=preload("res://life/figure.gd")
# The door is wide open at this (car.gdshader turns it by 1.15 of it).
const WIDE:=.8
const ARC:=1.15
const FLOOR:=.46
# He walks no longer than this to the door.
const WALK_MOST:=1.2
var t:=-1.
var entering:=false
# The door, -1 left and 1 right of the car.
var side:=-1.
var from:=Vector2.ZERO
# On his way to the door: the points still before him, and seconds of it.
var way:=[]
var walked:=0.
var going:=0.
# Where he is meanwhile; the walker himself counts as being in the car already.
var spot:=Vector2.ZERO
var play:={}
var open_:=0.
var last:=""
var luck:=RandomNumberGenerator.new()
var chosen:=""
# Seconds he takes to let go of it all at the end, and to begin.
const FADE:=.16

func start(game,enter:bool,at:Vector2):
	stop(game)
	t=0.
	entering=enter
	from=at
	spot=at
	walked=0.
	going=0.
	open_=0.
	side=1. if own(game,at).x>0. else -1.
	var m=Makes.KINDS[game.car.kind]
	chosen=manner(game)
	play=(getting_in(m,chosen) if entering else getting_out(m,chosen))
	if side>0.:play=mirror(play)
	way.clear()
	if entering:
		game.walker.show()
		game.walker.passing=true
		game.walker.motion.act("",0.)
		game.walker.motion.stance=""
		way=path(own(game,at),flat(play.hip[0][1]),m)
	game.walker.motion.stage={"play":play,"t":0.,"w":0. if entering else 1.,"frame":frame(game),"spots":spots(game),"begins":entering}
	tick(0.,game)

func mirror(p:Dictionary)->Dictionary:return Staged.mirrored(p)

# Quick when they are after him, slow when it hurts; otherwise not always the same.
func manner(game)->String:
	var life=game.life
	var hurt=0.
	if life.on:
		if life.undead.after>0 or life.wild.has_method("hunted") and life.wild.hunted():return "haste"
		hurt=maxf(life.body.pain(),life.body.leg())
	if hurt>.4:return "hurt"
	var could=["leg","seat"]
	could.erase(last)
	last=could[luck.randi()%could.size()] if luck.randf()<.75 or last=="" else last
	return last

static func flat(p:Vector3)->Vector2:return Vector2(p.x,p.z)
func own(game,p:Vector2)->Vector2:return (p-game.sim.p).rotated(-game.sim.yaw)
func world(game,q:Vector2)->Vector2:return game.sim.p+q.rotated(game.sim.yaw)
func frame(game)->Transform3D:return game.car.body.get_global_transform_interpolated()

# Round the corner of the car if he stands before or behind it.
func path(at:Vector2,to:Vector2,m:Dictionary)->Array:
	var out=[]
	if absf(at.x)<m.half.x+.25 and absf(at.y)>m.half.y-.2:out.append(Vector2(side*(m.half.x+.45),signf(at.y)*(m.half.y+.25)))
	out.append(to)
	return out

func stop(game):
	if t<0.:return
	t=-1.
	var walker=game.walker
	walker.position=Vector3.ZERO
	walker.motion.stage={}
	if entering:
		walker.passing=false
		if not walker.active:walker.hide()
	else:walker.show()
	swing(game,0.)

func swing(game,open:float):
	open_=open
	game.car.panels.swing(open if side<0. else 0.,open if side>0. else 0.)

# Sits at the wheel: from here on the pedals answer.
func seated()->bool:return t<0. or not entering or way.is_empty() and t>=play.seated
# On his own feet again and free to go.
func free_()->bool:return t<0. or entering or t>=play.stands

# --- The handle, outside and inside, and the edge of the door, in the car's own frame ----

func on_door(m:Dictionary,along:float,high:float,out:float)->Vector3:
	var a=open_*ARC
	var d=Vector2(-out,along)
	return Vector3(side*(.97+cos(a)*(out)+sin(a)*along),high,m.door[0]+cos(a)*along-sin(a)*(out))

func spots(game)->Dictionary:
	var m=Makes.KINDS[game.car.kind]
	var long=m.door[1]-m.door[0]
	return {"grip":on_door(m,long-.12,.88,.05),"pull":on_door(m,long*.56,.84,-.07),"edge":on_door(m,long+.02,1.,.02),"face":on_door(m,long*.8,1.02,.05)}

# --- How he does it, as from the left ------------------------------------------------------

# Both soles under a hip that faces so.
static func soles(p:Vector2,yaw:float,wide:=.11)->Array:
	var r=Vector2(cos(yaw),-sin(yaw))*wide
	return [Vector3(p.x-r.x,0.,p.y-r.y),Vector3(p.x+r.x,0.,p.y+r.y)]

static func getting_in(m:Dictionary,how:String)->Dictionary:
	var h:float=m.door[0]
	var l:float=m.door[1]
	var x:float=-m.half.x
	var sz=l-.38
	var sy=m.seat+.13
	var fz=maxf(h-.02,sz-.56)
	var high=m.seat>.6
	var stand=Vector2(x-.38,l+.14)
	var yaw0=-1.05
	var a=soles(stand,yaw0)
	var wheel=[Vector3(-.52,1.08,h+.3),Vector3(-.28,1.08,h+.3)]
	if m.door[1]-m.door[0]<1.:wheel=[Vector3(-.52,1.12,h+.06),Vector3(-.28,1.12,h+.06)]
	var pillar=Vector3(x+.2,m.door[3]-.02,l-.06)
	if how=="haste":
		return {"seated":.62,"stands":0.,"secs":.92,"how":how,
			"door":[[.1,0.],[.26,WIDE],[.6,WIDE],[.78,0.]],
			"tilt":[[.3,0.],[.6,1.]],
			"hip":[[0.,Vector3(stand.x,.88,stand.y)],[.12,Vector3(stand.x+.02,.86,stand.y-.02)],[.3,Vector3(x-.26,.86,l-.24)],[.46,Vector3(x+.18,.8,sz+.06)],[.62,Vector3(-.4,sy,sz)]],
			"yaw":[[0.,yaw0],[.14,yaw0],[.32,-.5],[.5,-.22],[.64,0.]],
			"turns":{F.BEND:[[0.,-.25],[.14,-.4],[.3,-.45],[.44,-1.],[.58,-.6],[.74,-.1],[.9,.1]],F.NOD:[[0.,.1],[.3,.1],[.44,.35],[.64,.1],[.9,-.05]],
				F.LOOK:[[0.,0.],[.12,.75],[.24,.2],[.6,0.],[.72,.6],[.9,.2]],F.LEAN:[[.5,0.],[.66,.22],[.8,0.]]},
			"feet":[[[0.,a[0]],[.2,a[0]],[.33,Vector3(x-.3,0.,l-.42)],[.48,Vector3(x-.3,0.,l-.42)],[.64,Vector3(-.62,FLOOR,fz+.04),.14]],
				[[0.,a[1]],[.07,a[1]],[.2,Vector3(x-.2,0.,l-.12)],[.33,Vector3(x-.2,0.,l-.12)],[.48,Vector3(-.42,FLOOR,fz),.16]]],
			"hands":[[[0.,"grip",.0],[.09,"grip",1.],[.24,"grip",1.],[.32,"grip",0.],[.52,"pull",0.],[.62,"pull",1.],[.78,"pull",1.],[.86,wheel[0],1.]],
				[[.24,pillar,0.],[.34,pillar,1.],[.46,pillar,.9],[.6,wheel[1],1.]]]}
	if how=="leg":
		var up=.06 if high else 0.
		var duck=.22 if m.seat>.7 else 0.
		return {"seated":1.34,"stands":0.,"secs":1.8,"how":how,
			"door":[[.26,0.],[.62,WIDE],[1.36,WIDE],[1.62,0.]],
			"tilt":[[.7,0.],[1.25,1.]],
			"hip":[[0.,Vector3(stand.x,.93,stand.y)],[.3,Vector3(stand.x,.92,stand.y)],[.64,Vector3(x-.33,.93,l-.06)],[.88,Vector3(x-.17,.9+up,l-.32)],[1.1,Vector3(x+.2,.82+up,sz+.06)],[1.3,Vector3(-.4,sy+.02,sz+.02)],[1.42,Vector3(-.4,sy,sz)]],
			"yaw":[[0.,yaw0],[.32,yaw0],[.62,-.8],[.86,-.5],[1.1,-.32],[1.32,0.]],
			"turns":{F.BEND:[[0.,-.04],[.22,-.24],[.44,-.12],[.7,-.1],[.88,-.32-1.3*duck],[1.06,-.92-duck],[1.22,-.55-duck],[1.42,.06],[1.8,.12]],
				F.NOD:[[0.,-.12],[.3,-.2],[.7,-.1],[1.06,.3],[1.3,.1],[1.7,-.08]],F.LOOK:[[.7,0.],[.95,-.2],[1.2,0.],[1.36,.55],[1.56,.4],[1.75,0.]],F.LEAN:[[1.28,0.],[1.42,.2],[1.62,0.]]},
			"feet":[[[0.,a[0]],[.54,a[0]],[.74,Vector3(x-.38,0.,l-.3)],[1.1,Vector3(x-.38,0.,l-.3)],[1.38,Vector3(-.64,FLOOR,fz+.05),.12]],
				[[0.,a[1]],[.34,a[1]],[.54,Vector3(x-.26,0.,l-.02)],[.76,Vector3(x-.26,0.,l-.02)],[1.02,Vector3(-.42,FLOOR,fz),.15]]],
			"hands":[[[0.,"grip",0.],[.2,"grip",1.],[.5,"grip",1.],[.66,"grip",0.],[1.2,"pull",0.],[1.36,"pull",1.],[1.62,"pull",1.],[1.76,wheel[0],1.]],
				[[.7,pillar,0.],[.88,pillar,1.],[1.08,pillar,1.],[1.28,wheel[1],1.]]]}
	# Down on the seat first, then both legs after him.
	var by=1.3 if how=="hurt" else 1.
	var out={"seated":1.62,"stands":0.,"secs":2.05,"how":how,
		"door":[[.26,0.],[.62,WIDE],[1.62,WIDE],[1.88,0.]],
		"tilt":[[.9,0.],[1.25,1.]],
		"hip":[[0.,Vector3(stand.x,.93,stand.y)],[.3,Vector3(stand.x,.92,stand.y)],[.64,Vector3(x-.33,.93,l-.12)],[.86,Vector3(x-.2,.9,sz+.1)],[1.08,Vector3(x+.32,sy+.03,sz+.03)],[1.24,Vector3(x+.38,sy,sz)],[1.6,Vector3(-.4,sy,sz)]],
		"yaw":[[0.,yaw0],[.34,yaw0],[.62,-.35],[.88,1.1],[1.08,1.42],[1.2,1.4],[1.42,.7],[1.64,0.]],
		"turns":{F.BEND:[[0.,-.04],[.22,-.24],[.5,-.1],[.76,-.3],[.96,-.86],[1.14,-.4],[1.4,.02],[2.,.12]],
			F.NOD:[[0.,-.12],[.5,-.1],[.96,.3],[1.2,0.],[2.,-.06]],F.LOOK:[[.4,0.],[.7,.35],[1.,0.],[1.6,.5],[1.84,.35],[2.,0.]],F.LEAN:[[1.54,0.],[1.66,.2],[1.88,0.]]},
		"feet":[[[0.,a[0]],[.46,a[0]],[.64,Vector3(x-.42,0.,sz+.0)],[.8,Vector3(x-.42,0.,sz+.0)],[.96,Vector3(x-.24,0.,sz+.12)],[1.36,Vector3(x-.24,0.,sz+.12)],[1.62,Vector3(-.62,FLOOR,fz+.05),.13]],
			[[0.,a[1]],[.28,a[1]],[.46,Vector3(x-.28,0.,l-.1)],[.64,Vector3(x-.28,0.,l-.1)],[.8,Vector3(x-.24,0.,sz-.1)],[1.16,Vector3(x-.24,0.,sz-.1)],[1.42,Vector3(-.42,FLOOR,fz),.13]]],
		"hands":[[[0.,"grip",0.],[.2,"grip",1.],[.5,"grip",1.],[.64,"grip",0.],[1.44,"pull",0.],[1.62,"pull",1.],[1.88,"pull",1.],[2.02,wheel[0],1.]],
			[[.78,pillar,0.],[.92,pillar,1.],[1.12,pillar,1.],[1.32,pillar,.5],[1.5,wheel[1],1.]]]}
	if how=="hurt":
		# One hand on the belly; the good one does the work.
		out.turns[F.BEND]=[[0.,-.16],[.22,-.34],[.5,-.24],[.76,-.4],[.96,-.9],[1.14,-.5],[1.4,-.12],[2.,.04]]
		return Staged.paced(out,by)
	return out

static func getting_out(m:Dictionary,how:String)->Dictionary:
	var h:float=m.door[0]
	var l:float=m.door[1]
	var x:float=-m.half.x
	var sz=l-.38
	var sy=m.seat+.13
	var fz=maxf(h-.02,sz-.56)
	var end=place(m)
	var wheel=[Vector3(-.52,1.08,h+.3),Vector3(-.28,1.08,h+.3)]
	var pillar=Vector3(x+.18,m.door[3]-.02,l-.06)
	var yaw1=-.5
	var z=soles(end,yaw1)
	if how=="haste":
		return {"seated":0.,"stands":.56,"secs":.84,"how":how,
			"door":[[.02,0.],[.16,WIDE],[.56,WIDE],[.76,0.]],
			"tilt":[[.1,1.],[.4,0.]],
			"hip":[[0.,Vector3(-.4,sy,sz)],[.12,Vector3(-.5,sy+.02,sz)],[.28,Vector3(x+.1,.8,sz-.02)],[.42,Vector3(x-.24,.86,sz+.14)],[.58,Vector3(end.x+.08,.9,end.y-.12)],[.84,Vector3(end.x,.93,end.y)]],
			"yaw":[[0.,0.],[.14,.35],[.3,.6],[.44,.5],[.6,.1],[.84,yaw1]],
			"turns":{F.BEND:[[0.,0.],[.14,-.3],[.28,-1.],[.42,-.55],[.6,-.3],[.84,-.06]],F.NOD:[[0.,0.],[.28,.35],[.5,.1],[.84,0.]],F.LOOK:[[.3,0.],[.5,.6],[.7,-.5],[.84,0.]]},
			"feet":[[[0.,Vector3(-.62,FLOOR,fz+.05)],[.06,Vector3(-.62,FLOOR,fz+.05)],[.24,Vector3(x-.3,0.,sz-.12),.08],[.42,Vector3(x-.3,0.,sz-.12)],[.57,z[0]]],
				[[0.,Vector3(-.42,FLOOR,fz)],[.2,Vector3(-.42,FLOOR,fz)],[.42,Vector3(x-.22,0.,sz+.24),.1],[.57,Vector3(x-.22,0.,sz+.24)],[.72,z[1]]]],
			"hands":[[[0.,"pull",1.],[.14,"pull",1.],[.24,"pull",0.],[.44,"edge",0.],[.54,"edge",1.],[.62,"edge",1.],[.7,"edge",0.]],
				[[0.,wheel[1],1.],[.12,wheel[1],1.],[.24,pillar,1.],[.36,pillar,.8],[.46,pillar,0.]]]}
	if how=="leg":
		return {"seated":0.,"stands":1.02,"secs":1.66,"how":how,
			"door":[[.08,0.],[.36,WIDE],[1.18,WIDE],[1.5,0.]],
			"tilt":[[.25,1.],[.75,0.]],
			"hip":[[0.,Vector3(-.4,sy,sz)],[.24,Vector3(-.43,sy,sz)],[.44,Vector3(-.6,sy+.02,sz)],[.62,Vector3(x+.12,.79,sz-.01)],[.82,Vector3(x-.2,.9,sz+.08)],[1.02,Vector3(end.x+.14,.93,end.y-.2)],[1.2,Vector3(end.x,.92,end.y)],[1.66,Vector3(end.x,.94,end.y)]],
			"yaw":[[0.,0.],[.2,.2],[.44,.62],[.7,.7],[.9,.3],[1.1,-.35],[1.3,yaw1],[1.66,yaw1]],
			"turns":{F.BEND:[[0.,.08],[.2,-.1],[.42,-.4],[.6,-.98],[.78,-.42],[1.,-.08],[1.2,-.26],[1.4,-.16],[1.66,-.03]],
				F.NOD:[[0.,-.05],[.4,.15],[.6,.35],[.85,0.],[1.2,-.1],[1.66,0.]],F.LOOK:[[0.,0.],[.14,.4],[.4,.1],[.8,0.],[1.05,-.3],[1.4,0.]],F.LEAN:[[0.,0.],[.16,.14],[.4,0.]]},
			"feet":[[[0.,Vector3(-.62,FLOOR,fz+.05)],[.2,Vector3(-.62,FLOOR,fz+.05)],[.48,Vector3(x-.26,0.,sz-.1),.1],[.86,Vector3(x-.26,0.,sz-.1)],[1.06,z[0]]],
				[[0.,Vector3(-.42,FLOOR,fz)],[.5,Vector3(-.42,FLOOR,fz)],[.8,Vector3(x-.22,0.,sz+.26),.12],[1.06,Vector3(x-.22,0.,sz+.26)],[1.26,z[1]]]],
			"hands":[[[0.,wheel[0],1.],[.1,"pull",1.],[.34,"pull",1.],[.46,"pull",0.],[.98,"edge",0.],[1.16,"edge",1.],[1.38,"edge",1.],[1.56,"edge",0.]],
				[[0.,wheel[1],1.],[.32,wheel[1],1.],[.52,pillar,1.],[.74,pillar,1.],[.92,pillar,0.]]]}
	# Both feet out first, then up with a hand on the pillar.
	var out={"seated":0.,"stands":1.3,"secs":1.95,"how":how,
		"door":[[.08,0.],[.36,WIDE],[1.46,WIDE],[1.78,0.]],
		"tilt":[[.5,1.],[1.,0.]],
		"hip":[[0.,Vector3(-.4,sy,sz)],[.3,Vector3(-.44,sy,sz)],[.7,Vector3(x+.36,sy,sz)],[.86,Vector3(x+.28,sy+.02,sz)],[1.06,Vector3(x-.08,.84,sz+.02)],[1.26,Vector3(x-.3,.92,sz+.16)],[1.46,Vector3(end.x,.92,end.y)],[1.95,Vector3(end.x,.94,end.y)]],
		"yaw":[[0.,0.],[.26,.3],[.6,1.2],[.84,1.35],[1.06,1.2],[1.3,.2],[1.5,-.45],[1.95,yaw1]],
		"turns":{F.BEND:[[0.,.08],[.3,-.05],[.66,-.2],[.9,-.95],[1.08,-.5],[1.3,-.12],[1.5,-.26],[1.7,-.16],[1.95,-.03]],
			F.NOD:[[0.,-.05],[.66,.1],[.9,.35],[1.2,0.],[1.95,0.]],F.LOOK:[[0.,0.],[.14,.4],[.5,.1],[1.3,-.3],[1.7,0.]],F.LEAN:[[0.,0.],[.16,.14],[.4,0.]]},
		"feet":[[[0.,Vector3(-.62,FLOOR,fz+.05)],[.24,Vector3(-.62,FLOOR,fz+.05)],[.54,Vector3(x-.24,0.,sz+.1),.1],[1.25,Vector3(x-.24,0.,sz+.1)],[1.45,z[0]]],
			[[0.,Vector3(-.42,FLOOR,fz)],[.44,Vector3(-.42,FLOOR,fz)],[.74,Vector3(x-.22,0.,sz-.12),.12],[1.05,Vector3(x-.22,0.,sz-.12)],[1.25,z[1]]]],
		"hands":[[[0.,wheel[0],1.],[.1,"pull",1.],[.34,"pull",1.],[.46,"pull",0.],[1.26,"edge",0.],[1.44,"edge",1.],[1.66,"edge",1.],[1.84,"edge",0.]],
			[[0.,wheel[1],1.],[.36,wheel[1],1.],[.66,pillar,.9],[.84,pillar,1.],[1.08,pillar,1.],[1.24,pillar,0.]]]}
	return Staged.paced(out,1.3) if how=="hurt" else out

# Where he stands once he is out, clear of the door as it falls shut: in the car's frame, left.
static func place(m:Dictionary)->Vector2:return Vector2(-m.half.x-.55,m.door[1]+.24)

# The first of these that is free: by his own door, by the other one, or anywhere beside it.
func landing(game)->Array:
	var q=place(Makes.KINDS[game.car.kind])
	for s in [1.,-1.]:
		var p=world(game,Vector2(q.x*s,q.y))
		if not game.walker.inside(p,.3):return [p,-game.sim.yaw-.5*s]
	return [game.walker.safe(world(game,q)),-game.sim.yaw]

# --- Moment by moment ------------------------------------------------------------------------

func tick(dt:float,game):
	if t<0.:return
	var walker=game.walker
	var st=walker.motion.stage
	if game.sim.v.length()>1.6 or entering==walker.active or st.is_empty():
		if open_>.05:game.fx.play_sound("car_shut",.3,1.05)
		stop(game)
		return
	if not way.is_empty():
		go(dt,game)
		return
	var before=t
	t+=dt
	# Somebody who wants to go goes: the door gets a push and falls shut without him.
	if t>=play.secs:
		stop(game)
		return
	st.t=t
	st.w=smoothstep(0.,FADE,t) if entering else 1.-smoothstep(play.secs-FADE*1.6,play.secs,t)
	if entering:st.t=t
	var was=open_
	swing(game,door(play.door,t))
	st.frame=frame(game)
	st.spots=spots(game)
	var fx=game.fx
	var d=play.door
	for k in [[d[0][0],"car_open",.3,1.],[d[3][0],"car_shut",.36 if chosen!="haste" else .6,1. if chosen!="haste" else .92],[play.seated,"rustle",.1,.9]]:
		if before<k[0] and t>=k[0] and k[0]>0.:fx.play_sound(k[1],k[2],k[3])
	if entering:
		# His own node goes with his hip, so that light and shadow find him.
		var hip=frame(game)*Staged.at(play.hip,t)
		walker.hero.p=Vector2(hip.x,hip.z)
		walker.motion.speed=0.
		walker.heading=lerp_angle(walker.heading,-game.sim.yaw+float(play.yaw[0][1]),1.-exp(-dt*14.))
		walker.pose()
		walker.visible=not (t>play.seated and open_<.1)

# From rest to rest, quick when it is thrown shut.
static func door(keys:Array,at:float)->float:
	for i in keys.size()-1:
		if at<keys[i+1][0]:
			var u=clampf((at-keys[i][0])/(keys[i+1][0]-keys[i][0]),0.,1.)
			return lerpf(keys[i][1],keys[i+1][1],smoothstep(0.,1.,u) if keys[i+1][1]>keys[i][1] else u*u*(1.6-.6*u))
	return keys[-1][1]

# The few steps to the door.
func go(dt:float,game):
	var walker=game.walker
	walked+=dt
	var pace=4.2 if chosen=="haste" else (1.3 if chosen=="hurt" else 2.1)
	# He does not run into the door but comes to a stand before it.
	if way.size()==1:pace=minf(pace,maxf(.8,sqrt(2.*(14. if chosen=="haste" else 6.)*world(game,way[0]).distance_to(spot))))
	going=minf(pace,going+dt*(26. if chosen=="haste" else 11.))
	pace=going
	var left=pace*dt
	var p:=spot
	while left>0. and not way.is_empty():
		var to=world(game,way[0])
		var d=to-p
		if d.length()<=left:
			left-=d.length()
			p=to
			way.pop_front()
		else:
			p+=d.normalized()*left
			walker.hero.aim=d.normalized()
			left=0.
	spot=p
	walker.hero.p=p
	# He turns to the door over the last of it.
	var yaw=-game.sim.yaw+float(play.yaw[0][1])
	var near=1. if way.is_empty() else (1.-smoothstep(.1,.7,world(game,way[0]).distance_to(p)) if way.size()==1 else 0.)
	var goal=lerp_angle(-Vector2.UP.angle_to(walker.hero.aim),yaw,near)
	walker.heading=lerp_angle(walker.heading,goal,1.-exp(-dt*14.))
	walker.motion.travel(pace if not way.is_empty() else 0.,dt)
	walker.pose()
	if walked>WALK_MOST:way.clear()
	if way.is_empty():walker.motion.speed=0.
