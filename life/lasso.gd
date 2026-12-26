extends Node3D
# A noose on nine metres of rope. He whirls it over his head and throws it: an animal is caught by
# the neck, one of the dead by a leg, and what lies there by whatever sticks out. Then two pull at
# one rope, and the heavier and fresher of them has its way. The other end can be made fast to a
# trunk, a post or the car. One rope at a time.
#
# Who pulls whom is worked out along the shortest way of the rope, bent around the trunks it
# touches. What is seen of it are POINTS weights on a string that hang, swing and lie on the ground.
const L=preload("res://world/land.gd")
const Flyover=preload("res://world/flyover.gd")
const Items=preload("res://life/items.gd")
const Beasts=preload("res://life/beasts.gd")
const Batch=preload("res://world/batch.gd")
const Makes=preload("res://drive/makes.gd")
const Parts=preload("res://life/parts.gd")
const Figure=preload("res://life/figure.gd")
const POINTS:=12
const RING:=10
# The whole of it, the least he leaves, how fast it flies (m/s) and how fast he hauls it in.
const LONG:=9.
const LEAST:=1.7
const SPEED:=11.5
const HAUL:=1.5
# How close the noose lies, and how soon it has drawn tight.
const SNUG:=1.16
const SHUT:=.2
# Those too small for a noose, or that fly out of it.
const SLIPS:=[Beasts.RABBIT,Beasts.PARTRIDGE,Beasts.DUCK,Beasts.HEN,Beasts.CAT]
# Seconds against a tight rope until it gives in.
const TIRES:={Beasts.DEER:15.,Beasts.BOAR:20.,Beasts.WOLF:16.,Beasts.SHEEP:5.,Beasts.BEAR:90.,Beasts.FOX:6.,Beasts.DOG:9.,Beasts.GOAT:6.,Beasts.COW:9.}
# What goes for him instead of away.
const FIERCE:=[Beasts.BOAR,Beasts.WOLF,Beasts.BEAR]

var life
var game
# "", "fly", "back", "held" (one end in his hands), "tied" (to a post or the car).
var state:=""
# What is in the noose: {"what": "beast"/"dead"/"thing", "it", "herd", "left": 1 fresh..0 spent}.
var got:={}
# What the other end is made fast to: {"p", "r", "y"} or {"car"}; and the item that hangs there.
var post:={}
var item=null
var long:=LONG
# Hauling in: the big button is down.
var hauling:=false
# 0..1 how hard the rope pulls, for hands and back; and which way it leaves his hands.
var strain:=0.
var way:=Vector2.UP
var drag:=0.
var swept:=0.
var age:=0.
var worn:=0.
var side:=0.
# The noose in the air.
var tip:=Vector3.ZERO
var v:=Vector3.ZERO
var mark={}
# Where the noose was when it closed.
var from_:=Vector3.ZERO
# Trunks the rope goes around: [solid, where it bends, which way].
var bends:=[]
var near:=[]
var close:=[]
var looked:=0.
var pts:=PackedVector3Array()
var was:=PackedVector3Array()
var low_:=PackedFloat32Array()
var turn_:=0
var sheet=MultiMeshInstance3D.new()
# Its own, so that the animals' dice stay what they were.
var dice:=RandomNumberGenerator.new()

func setup(to):
	life=to
	game=to.game
	dice.seed=4177
	var b=Batch.new()
	# Pale new hemp, or it is lost in dry grass.
	b.rod(Vector3(0,0,-.5),Vector3(0,0,.5),.029,Color("f3e9cd"),5)
	sheet.multimesh=MultiMesh.new()
	sheet.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	sheet.multimesh.mesh=b.mesh()
	sheet.multimesh.instance_count=POINTS-1+RING
	sheet.material_override=game.scene.mat
	sheet.custom_aabb=AABB(Vector3(-1e4,-1e3,-1e4),Vector3(2e4,2e3,2e4))
	# Placed anew in every picture.
	sheet.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(sheet)
	sheet.hide()
	pts.resize(POINTS)
	was.resize(POINTS)
	low_.resize(POINTS)

# Drawn once behind the loading picture, so that its shader is ready.
func warm(aim:Vector3):
	for i in sheet.multimesh.instance_count:sheet.multimesh.set_instance_transform(i,Transform3D(Basis().scaled(Vector3.ONE*.001),aim))
	sheet.show()

func cool():sheet.hide()

func clear():
	state=""
	got={}
	post={}
	item=null
	bends=[]
	hauling=false
	strain=0.
	drag=0.
	hands_=0.
	mark={}
	sheet.hide()

# A rope left at a tree is still there; what was in it has got out.
func pack()->Dictionary:
	if state!="tied" or item==null:return {}
	var at=post_at()
	return {"p":at.snappedf(.01),"r":snappedf(post.get("r",.2),.01),"item":item}

func unpack(from:Dictionary):
	clear()
	if not from.has("item"):return
	item=from.item
	post={"p":from.p,"r":from.get("r",.2)}
	state="tied"
	long=LEAST
	lay_out(foot_of_post(),foot_of_post())

func busy()->bool:return state=="held"
func out()->bool:return state!=""

# --- In his hands -----------------------------------------------------------------------

# Whirled `power` of the way up and let go.
func throw(aim:Vector2,power:float):
	if out():return
	var p=life.here()
	var far=lerpf(3.2,LONG-.6,power)
	mark=target(p,aim,LONG-.4)
	var from=L.xyz(p+aim*.3,game.walker.lift+2.05)
	var to=L.xyz(p+aim*far,.1)
	if not mark.is_empty():
		var it=mark.it
		var t=it.p.distance_to(p)/SPEED
		var pace=Vector2.UP.rotated(it.yaw)*it.get("speed",it.get("pace",0.)) if mark.what!="thing" else Vector2.ZERO
		# At the neck, where the noose has to close: a deer side on carries it a metre ahead.
		var on=holds(mark)
		var q=Vector2(on.x,on.z)+pace*t*dice.randf_range(.7,1.1)
		to=Vector3(q.x,high_of(mark),q.y)
		aim=(q-p).normalized()
	aim=aim.rotated(dice.randfn(0.,.035+.05*(1.-power)+.05*(1.-life.body.grip())+.04*life.body.shiver))
	var flat=Vector2(to.x-from.x,to.z-from.z).length()
	var t=maxf(.12,flat/SPEED)
	tip=from
	v=Vector3(aim.x*flat/t,(to.y-from.y)/t+4.9*t,aim.y*flat/t)
	state="fly"
	age=0.
	long=LONG
	bends=[]
	lay_out(hand(),tip)
	game.fx.play_sound("rope_throw",.62,1.08-.12*power)

# Whom the noose is meant for.
func target(p:Vector2,aim:Vector2,far:float)->Dictionary:
	var best={}
	var least=.42
	for o in all_near(p,far):
		var to=o.it.p-p
		var d=to.length()
		if d<.8 or d>far:continue
		var off=absf(aim.angle_to(to))+(.12 if o.what=="thing" else 0.)
		if off<least:
			least=off
			best=o
	return best

func all_near(p:Vector2,far:float)->Array:
	var out_=[]
	for h in life.wild.herds.values():
		for a in h.list:
			if a.p.distance_squared_to(p)<far*far and not a.kind in SLIPS and a.get("floor",-1)<0:out_.append({"what":"beast","it":a,"herd":h})
	for a in life.stock.list:
		if a.p.distance_squared_to(p)<far*far and not a.kind in SLIPS and not a.hidden and not a.led:out_.append({"what":"beast","it":a,"herd":null})
	for z in life.undead.list:
		if z.p.distance_squared_to(p)<far*far and z.floor<0 and not z.mood in ["dead","grab"] and not z.has("limp"):out_.append({"what":"dead","it":z})
	for c in life.wild.dead:
		if c.p.distance_squared_to(p)<far*far and not c.has("y"):out_.append({"what":"thing","it":c,"kg":Beasts.WHAT[c.kind].kg*c.size})
	for b in life.undead.bodies:
		if b.p.distance_squared_to(p)<far*far and b.get("floor",-1)<0 and not b.has("limp"):out_.append({"what":"thing","it":b,"kg":72.,"body":true})
	return out_

func high_of(o:Dictionary)->float:
	if o.what=="beast":
		var w=Beasts.WHAT[o.it.kind]
		return o.it.y+w.high*o.it.size*1.12
	if o.what=="dead":return o.it.y+.3
	return L.y(o.it.p)+.22

# Where on it the noose sits: round the neck of a beast, above the ankle of one that walks on
# two legs. The middle, half the width across, the way the limb goes, half the depth.
func grip(o:Dictionary,f:=1.)->Transform3D:
	if o.what=="beast" or o.what=="thing" and not o.has("body"):return life.wild.collar(o.it,f)
	var k=life.undead.bones(o.it) if o.what=="dead" else life.undead.bones_lying(o.it)
	var s=o.get("leg",0)
	var at=func(p):return k[2]*Parts.at(k[0],k[1],Figure.SHIN_L+s,p)
	var x=-.1 if s==0 else .1
	var mid=at.call(Vector3(x,.17,.008))
	var along=(at.call(Vector3(x,.4,.0))-mid).normalized()
	var across=(at.call(Vector3(x+.1,.17,.008))-mid)
	across=(across-along*across.dot(along)).normalized()
	if f<1. and o.what=="dead":
		var off=life.undead.p_now(o.it,life.undead.beat_now(),f)-o.it.p
		mid+=Vector3(off.x,0,off.y)
	return Transform3D(Basis(across*.062,along,across.cross(along)*.07),mid)

func holds(o:Dictionary)->Vector3:return grip(o).origin

# Where the rope leaves the noose: on the side towards him, and rather above than below.
static func knot(g:Transform3D,to:Vector3)->Vector3:
	var way_=(to-g.origin).normalized()+Vector3.UP*.45
	var x=way_.dot(g.basis.x.normalized())
	var z=way_.dot(g.basis.z.normalized())
	var d=Vector2(x,z).normalized() if Vector2(x,z).length()>.01 else Vector2(0,1)
	return g*Vector3(d.x*SNUG,0,d.y*SNUG)

func catch_(o:Dictionary):
	got=o
	from_=tip
	if o.what=="dead" or o.has("body"):
		o.leg=0
		var left=grip(o).origin.distance_to(tip)
		o.leg=1
		if left<grip(o).origin.distance_to(tip):o.leg=0
	state="held"
	age=0.
	hauling=false
	swept=0.
	worn=0.
	looked=0.
	bends=[]
	var p=life.here()
	long=clampf(o.it.p.distance_to(p)+1.2,LEAST,LONG)
	life.hunt.dull("lasso",1)
	if o.what=="beast":
		o.left=1.
		o.it.rope=true
		o.it.erase("act")
		o.it.rest=0.
		o.it.lie=0.
		if o.herd!=null:life.wild.alarm(o.herd,o.it,p)
		life.skills.practise("hunt",.35)
		life.say({Beasts.BEAR:"Ayıyı ip tutmaz! Bırak ya da kaç",Beasts.BOAR:"Domuz dönüyor! İpi bir ağaca bağla",Beasts.WOLF:"Kurt dönüyor! İpi bir ağaca bağla"}.get(o.it.kind,"Tuttu! Yorulana kadar ipi bırakma"),5.)
	elif o.what=="dead":life.say("Bacağından yakaladın. Çek, düşsün",5.)
	game.fx.play_sound("rope_catch",.6,.96)
	creak=.5
	# Those with a voice complain.
	if o.what=="beast" and life.stock.WAY.has(o.it.kind):life.stock.call_of(o.it,.4,1.08)

func opens():
	if got.get("what","")=="beast":got.it.erase("rope")
	got={}
	bends=[]

# He opens his hands: the noose opens and he gathers the rope.
func let_go(words:=""):
	if state in ["held","tied"]:
		tip=holds(got) if not got.is_empty() else foot_of_post()
		if state=="tied" and item!=null:
			life.gain(item)
			item=null
		opens()
		post={}
	if state in ["held","tied"]:game.fx.play_sound("rope_drag",.3)
	state="back"
	age=0.
	dragged=false
	v=Vector3.ZERO
	hauling=false
	if words!="":life.say(words,5.)

func hand()->Vector3:
	return L.xyz(life.here()+way*.42,game.walker.lift+1.02)

# --- Made fast --------------------------------------------------------------------------

func post_near(p:Vector2)->Dictionary:
	for c in life.cars.all():
		if life.cars.gap(c,p)<1.1:return {"car":c}
	var best={}
	var least=1.25
	for o in game.scene.solids_near(p,3.):
		if o.z<.06 or o.z>.8:continue
		var d=p.distance_to(Vector2(o.x,o.y))-o.z
		if d<least:
			least=d
			best={"p":Vector2(o.x,o.y),"r":o.z}
	return best

func post_at()->Vector2:
	if post.has("car"):
		var c=post.car
		if is_same(c,life.cars.driving):return game.sim.p-Vector2.UP.rotated(game.sim.yaw)*game.sim.body.y
		return c.p-Vector2.UP.rotated(c.yaw)*Makes.of(c).half.y
	return post.get("p",life.here())

func foot_of_post()->Vector3:
	var at=post_at()
	if post.has("car"):return L.xyz(at,.55)
	var r=post.get("r",.2)
	var to=(Vector2(tip.x,tip.z) if got.is_empty() else got.it.p)-at
	return L.xyz(at+to.normalized()*r,.62)

func tie(to:Dictionary):
	if state!="held" or to.is_empty():return
	post=to
	state="tied"
	hauling=false
	var mine=life.find("lasso")
	item=null
	if not mine.is_empty():
		# What is taken out of a bag counts down to nothing.
		item=mine.duplicate()
		item.n=1
		life.remove(mine)
	long=clampf(maxf(3.2,path(ends())),LEAST,LONG)
	if life.hunt.arm=="lasso":life.hunt.arm=""
	game.fx.play_sound("rope_knot",.55)
	life.say("Arabaya bağladın. Yavaş sür" if to.has("car") else "Bağladın",4.)

func offers(p:Vector2)->Array:
	var out_=[]
	if state=="held":
		var to=post_near(p)
		if not to.is_empty():out_.append(life.offer("rope_tie","ARABAYA BAĞLA" if to.has("car") else "İPİ BAĞLA","Kement",to))
		out_.append_array(keeps(p))
		out_.append(life.offer("rope_off","İPİ BIRAK",named(),null))
	elif state=="tied":
		var at=post_at()
		if at.distance_to(p)<post.get("r",.2)+1.6 or post.has("car") and life.cars.gap(post.car,p)<1.2:out_.append(life.offer("rope_off","İPİ ÇÖZ","Kement",null))
		out_.append_array(keeps(p))
	return out_

func named()->String:
	if got.is_empty():return "Kement"
	return Beasts.WHAT[got.it.kind].name if got.what=="beast" else ("Zombi" if got.what=="dead" else "Yük")

# A farm animal that has given in and stands beside him can be his.
func keeps(p:Vector2)->Array:
	if got.get("what","")!="beast" or got.herd==null or got.left>0. or not Beasts.tame(got.it.kind) or got.it.p.distance_to(p)>3. or life.stock.list.size()>=life.stock.MOST:return []
	return [life.offer("rope_keep","SÜRÜNE KAT",named(),null)]

func keep():
	if keeps(life.here()).is_empty():return
	var b=life.stock.tame(got.it)
	life.stock.herd_off([got.herd,got.it])
	life.stock.list.append(b)
	b.rope=true
	got={"what":"beast","it":b,"herd":null,"left":0.}
	life.stock.call_of(b,.4,1.)
	life.skills.practise("farm",.4)
	life.say(life.stock.name_of(b)+" artık senin. İple evine götür",6.)

# --- What it does in the noose ----------------------------------------------------------

# Asked by life/wild.gd and life/stock.gd before the animal thinks for itself.
func rules(a:Dictionary,p:Vector2)->bool:
	if not a.has("rope"):return false
	if not is_same(got.get("it"),a):
		a.erase("rope")
		return false
	a.off=null
	a.fear=0.
	var d=a.p.distance_to(p)
	if got.left>0.:
		if a.kind in FIERCE and a.size>.8 and not life.hidden():
			if a.mood!="charge":
				a.mood="charge"
				a.wait=4.
		else:a.mood="flee"
		return true
	if state=="held":
		a.mood="follow"
		a.goal=p
	elif post.has("car"):
		a.mood="follow"
		a.goal=post_at()
	else:
		# Around its tree it goes on as if nothing had happened, as far as the rope lets it.
		if a.mood!="calm" or a.p.distance_to(a.goal)<.7 and dice.randf()<.03 or a.goal.distance_to(post_at())>long:
			a.mood="calm"
			a.goal=post_at()+Vector2.from_angle(dice.randf()*TAU)*long*dice.randf_range(.4,.85)
		if d<3. and game.walker.going>2.9:a.look=1.
	return true

# --- Every physics step -----------------------------------------------------------------

func step(dt:float):
	if life.hunt.aiming and life.hunt.arm=="lasso":
		var was_=spun
		spun+=dt*lerpf(7.6,10.4,life.hunt.pull)
		# Heard as it comes past in front of him.
		if floorf(spun/TAU)!=floorf(was_/TAU):
			round_=(round_+1)%4
			game.fx.play_sound("rope_turn%d"%round_,.27+.3*life.hunt.pull,.74+.28*life.hunt.pull)
	if state=="":
		strain=0.
		drag=0.
		return
	age+=dt
	looked-=dt
	if looked<=0.:
		looked=.2
		survey()
	strain=move_toward(strain,0.,dt*2.5)
	drag=0.
	hands_=move_toward(hands_,hands_goal(),dt*3.4)
	match state:
		"fly":fly(dt)
		"back":gather_in(dt)
		"held","tied":pull(dt)
	if state!="":swing(dt)
	groan(dt)
	pose()

func survey():
	var a=hand() if state!="tied" else foot_of_post()
	var b=tip if got.is_empty() else holds(got)
	var from=Vector2(a.x,a.z)
	var to=Vector2(b.x,b.z)
	var mid=(from+to)*.5
	near=[]
	close=[]
	for o in game.scene.solids_near(mid,from.distance_to(to)*.5+3.):
		if post.has("p") and Vector2(o.x,o.y).distance_to(post.p)<.05:continue
		near.append(o)
		var c=Vector2(o.x,o.y)
		if c.distance_to(Geometry2D.get_closest_point_to_segment(c,from,to))<o.z+1.4:close.append(o)

func fly(dt:float):
	var from=tip
	v.y-=9.8*dt
	tip+=v*dt
	var q=Vector2(tip.x,tip.z)
	way=(q-life.here()).normalized()
	for o in ([mark] if not mark.is_empty() else [])+all_near(q,1.3):
		var on=holds(o)
		var room=.5+(.22 if o.what=="beast" else .12)
		if Vector2(on.x,on.z).distance_to(q)<room and absf(tip.y-on.y)<.7:
			if o.what=="beast" and dice.randf()>sure(o.it):
				if o.herd!=null:life.wild.alarm(o.herd,o.it,life.here())
				let_go("İlmek boynundan kaydı")
				return
			catch_(o)
			return
	for o in close:
		if Vector2(o.x,o.y).distance_to(q)<o.z+.12 and tip.y<L.y(q)+1.9:
			tip=from
			v=Vector3(0,v.y,0)
	if tip.y<ground(q)+.05 or age>1.6 or q.distance_to(life.here())>LONG+.4:
		tip.y=ground(q)+.05
		game.fx.play_sound("rope_land",.4,randf_range(.94,1.06))
		let_go()

# Chance that the noose closes: near, unhurried and with a practised hand.
func sure(a:Dictionary)->float:
	var d=a.p.distance_to(life.here())
	return clampf(1.02-.04*d-.02*a.speed+.2*life.skills.share("hunt"),.3,.97)

# The empty noose comes back over the ground.
func gather_in(dt:float):
	if age<.3:return
	if not dragged and to_go()>1.5:
		dragged=true
		game.fx.play_sound("rope_drag",.34,.95)
	var p=life.here()
	var to=hand()-tip
	var flat=Vector2(to.x,to.z)
	if flat.length()<.5 or age>4.:
		state=""
		sheet.hide()
		return
	way=-flat.normalized()
	var q=Vector2(tip.x,tip.z)+flat.normalized()*dt*minf(6.5,2.+age*5.)
	tip=Vector3(q.x,maxf(ground(q)+.04,tip.y-dt*3.),q.y)
	if flat.length()<1.6:tip.y=lerpf(tip.y,hand().y,1.-flat.length()/1.6)

func ends()->Array:
	var a=life.here() if state!="tied" else post_at()
	return [a,got.it.p if not got.is_empty() else a]

# How long the rope is that lies tight between the two, around what stands between them.
func path(e:Array)->float:
	var line=[e[0]]
	for b in bends:line.append(b[1])
	line.append(e[1])
	var sum=0.
	for i in line.size()-1:sum+=line[i].distance_to(line[i+1])
	return sum

func bend(e:Array):
	# Off a trunk again once the rope leads past it.
	for i in range(bends.size()-1,-1,-1):
		var a=e[0] if i==0 else bends[i-1][1]
		var b=e[1] if i==bends.size()-1 else bends[i+1][1]
		if (bends[i][1]-a).cross(b-bends[i][1])*bends[i][2]<=0.:bends.remove_at(i)
	if bends.size()>=3:return
	for i in bends.size()+1:
		var a=e[0] if i==0 else bends[i-1][1]
		var b=e[1] if i==bends.size() else bends[i][1]
		for o in near:
			if bends.any(func(k):return k[0]==o):continue
			var c=Vector2(o.x,o.y)
			var q=Geometry2D.get_closest_point_to_segment(c,a,b)
			var off=q-c
			if off.length()>o.z*.92 or a.distance_to(c)<o.z+.12 or b.distance_to(c)<o.z+.12:continue
			var out_=off.normalized() if off.length()>.01 else (b-a).normalized().orthogonal()
			var at=c+out_*(o.z+.03)
			var turn=signf((at-a).cross(b-at))
			if turn==0.:continue
			bends.insert(i,[o,at,turn])
			return

func lost()->bool:
	if got.is_empty():return false
	var it=got.it
	match got.what:
		"beast":
			if it.has("gone") or it.hp<=0.:return true
			if got.herd!=null:return not got.herd.list.has(it) or not life.wild.herds.values().any(func(h):return is_same(h,got.herd))
			return not life.stock.list.has(it)
		"dead":return it.mood=="dead" or not life.undead.list.has(it) or it.has("limp") or it.floor>=0
	return not (life.undead.bodies if got.has("body") else life.wild.dead).has(it)

# How much there is to move, and how much of it pulls back.
func pulls()->Array:
	var it=got.it
	match got.what:
		"beast":
			var kg=Beasts.WHAT[it.kind].kg*it.size
			return [kg,kg*(.3+1.1*got.left)]
		"dead":return [70.,95. if it.mood!="down" else 26.]
	return [got.kg,minf(got.kg*.34,70.)]

func pull(dt:float):
	if lost():
		var what=got.what
		var at=holds(got)
		opens()
		if state=="held":
			tip=at
			let_go("" if what!="dead" else "İp boşaldı")
		return
	if state=="held" and (not life.has("lasso") or life.driving() or life.house.inside or life.body.asleep or life.hunt.arm!="lasso" or life.over!="" or life.swimming):
		let_go()
		return
	if got.is_empty():return
	var it=got.it
	var e=ends()
	if e[0].distance_to(e[1])>LONG+7.:
		let_go_tied("İp koptu" if post.has("car") else "")
		return
	bend(e)
	var len_=path(e)
	var first=bends[0][1] if not bends.is_empty() else e[1]
	var last=bends[-1][1] if not bends.is_empty() else e[0]
	if first.distance_to(e[0])>.05:way=(first-e[0]).normalized()
	var back=(last-e[1]).normalized() if last.distance_to(e[1])>.05 else Vector2.ZERO
	var k=pulls()
	# A man of eighty-five kilos, more when he digs his heels in.
	# While he makes it fast it already lies around the trunk once, and the trunk bears it.
	var fast=state=="tied" or life.doing.get("do","")=="rope_tie"
	var man=INF if fast else 85.*life.body.able()*life.body.grip()*(1.75 if hauling and life.body.breath>.05 else 1.)*(1. if game.walker.going<2.9 else .7)
	# Down, it is kept out of reach; on its feet a jerk takes the leg away at any distance.
	var least=LEAST if got.what!="dead" else (2.3 if it.mood=="down" else 1.)
	if hauling and state=="held" and long>least:
		if man*1.1>k[1]:long=maxf(least,minf(long,len_)-HAUL*dt*clampf(man/maxf(1.,k[1])-.6,.25,1.6))
		else:long=minf(long,maxf(least,len_))
	var over=len_-long
	if over<=0.:
		if got.what=="beast":got.left=minf(1.,got.left+dt/90.) if got.left>0. else 0.
		return
	# The hands let some of it run before the feet give way.
	if not fast and not hauling and long<LONG:
		var run=minf(over*.6,LONG-long)
		long+=run
		over-=run
	var theirs=1. if fast else man/(man+k[1])
	strain=minf(1.,strain+dt*6.)
	if theirs<.999:
		var by=way*over*(1.-theirs)
		drag=by.length()/dt
		game.walker.move(by)
		# Swept off his feet.
		swept=swept+dt if drag>2.9 else maxf(0.,swept-dt*2.)
		if swept>.45:
			game.walker.stumble(1.1)
			let_go("Seni yere devirdi, ip elinden çıktı")
			return
	bring(back*over*theirs,dt,back)
	if got.is_empty():return
	if got.what=="beast":
		var a=it
		a.speed*=exp(-dt*clampf(3.2*minf(man,400.)/k[0],.8,9.))
		if got.left>0.:
			got.left=maxf(0.,got.left-dt/TIRES[a.kind]*(1.35 if hauling else 1.))
			a.wind=maxf(0.,a.wind-dt*.08)
			# At the end of the rope it goes from one side to the other.
			side-=dt
			if side<=0. and a.mood=="flee":
				side=dice.randf_range(.9,1.8)
				a.zig=dice.randf()*TAU
				a.bank=[life.wild.clock+side,Vector2.UP.angle_to(-back.rotated(dice.randf_range(.5,1.15)*(1. if dice.randf()<.5 else -1.)))]
			if got.left<=0.:
				a.mood="calm"
				a.erase("bank")
				life.say("Yoruldu, artık peşinden gelir" if state=="held" else "Yoruldu, sakinleşti",5.)
		# A bear, and a boar in its first rage, tears it.
		worn+=dt*got.left*({Beasts.BEAR:.42,Beasts.BOAR:.03}.get(a.kind,0.))
		if worn>1.:
			life.hunt.dull("lasso",12)
			if item!=null:item.left=maxi(1,item.get("left",1)-12)
			let_go("Kement koptu!" if state=="held" else "İpi kopardı!")
			return
	if state=="held" and not hauling and theirs<.4 or hauling:life.body.breath=maxf(0.,life.body.breath-dt*.045)

func let_go_tied(words:String):
	if state!="tied":
		let_go(words)
		return
	opens()
	if words!="":life.say(words,4.)
	# Behind the car it comes loose, and the rope stays on the car.

# The one in the noose comes this way.
func bring(by:Vector2,dt:float,back:Vector2):
	var it=got.it
	match got.what:
		"beast":
			var r=Beasts.WHAT[it.kind].body.y*it.size+.05
			var next=it.p+by
			for o in near:
				var c=Vector2(o.x,o.y)
				var off=next-c
				if off.length_squared()<(o.z+r)*(o.z+r) and off.length()>.001:next=c+off.normalized()*(o.z+r)
			if L.drive_dist(next)>-.6:it.p=next
			# Faster than it can run behind a car: out of the noose with it.
			if by.length()/dt>Beasts.WHAT[it.kind].run*.8 and post.has("car") and game.sim.v.length()>4.:
				worn+=dt
				if worn>.8:let_go_tied("Yetişemedi, ilmekten çıktı")
		"dead":
			if it.mood=="down":
				it.stay=maxf(it.stay,.7)
				life.undead.slide(it,by)
			elif it.mood!="rise":
				life.undead.slide(it,by)
				# The leg goes from under it.
				worn+=dt
				if worn>.12:
					worn=0.
					life.undead.topple(it,-back)
					it.stay=maxf(it.stay,2.4)
					game.fx.play_sound("thud",.35,.9)
			else:life.undead.slide(it,by*.5)
		_:
			var next=it.p+by
			for o in near:
				var c=Vector2(o.x,o.y)
				var off=next-c
				if off.length_squared()<(o.z+.3)*(o.z+.3) and off.length()>.001:next=c+off.normalized()*(o.z+.3)
			it.p=next
			if it.has("y"):it.y=L.y(next)

# The view leans towards the one at the other end, or it would be off the picture.
var gaze:=Vector2.ZERO
func lead(dt:float)->Vector2:
	var to=Vector2.ZERO
	if state=="held" and not got.is_empty():to=((got.it.p-life.here())*.45).limit_length(3.6)
	gaze=gaze.lerp(to,1.-exp(-dt*1.9))
	return gaze

# What is left of his pace with a weight on the rope.
func slows()->float:
	if state!="held" or strain<.05 or got.is_empty():return 1.
	return lerpf(1.,clampf(1.-pulls()[1]/190.,.22,1.),strain)

# --- Hands and back ---------------------------------------------------------------------

func pose():
	var m=game.walker.motion
	if not life.grip.task.is_empty():return
	if state!="held" and hands_<.01:
		if gripped:life.grip.let_go()
		gripped=false
		return
	gripped=true
	var on=smoothstep(0.,1.,hands_)
	var hard=strain*(1. if hauling or drag>.2 else .6)
	if (game.walker.going<.6 or hauling) and strain>.1:game.walker.face(way)
	# Hand over hand while he hauls.
	var gather=state=="back" and age>.3
	var beat=clockwork*TAU*(.9 if not gather else 1.5) if hauling and strain>.05 or gather else 0.
	var base=life.here()
	var up=game.walker.lift+1.06-.1*hard
	for s in 2:
		var far=(.44 if s==1 else .27)+(.13*sin(beat+(PI if s==1 else 0.)) if hauling or gather else 0.)
		m.grips[s][0]=L.xyz(base+way*far+way.orthogonal()*(.04 if s==0 else -.04),up+(.05 if s==1 else 0.))
		m.grips[s][1]=on*(1. if absf(angle_difference(Vector2.UP.angle_to(way),Vector2.UP.angle_to(game.walker.hero.aim)))<1.25 else (0. if s==0 else .0))
	m.heave[0]=lerpf(m.heave[0],-.24*hard,.08)
	m.lunge=m.lunge.lerp(-Vector3(way.x,0,way.y)*.17*hard,.08)
	m.brace=lerpf(m.brace,.15*hard if game.walker.going<.4 else 0.,.08)

var gripped:=false
# 0..1 how firmly both hands are at the rope. They come to it and leave it, never at once.
var hands_:=0.
func hands_goal()->float:
	match state:
		"held":return 1.
		# The throwing arm first follows through; then both take up what runs out.
		"fly":return .75 if age>.24 else 0.
		"back":return .85 if to_go()>1.1 else 0.
	return 0.

func to_go()->float:
	var a=life.here()
	return Vector2(tip.x-a.x,tip.z-a.y).length()

# What is heard of a rope under load: hemp that creaks, and each arm's length through the palms.
var creak:=0.
var dragged:=false
var stroke_:=0
var round_:=0
func groan(dt:float):
	creak-=dt
	if state=="held" and hauling and strain>.05:
		var n=floori(clockwork*1.8)
		if n!=stroke_:
			stroke_=n
			game.fx.play_sound("rope_haul%d"%(absi(n)%3),.24+.12*strain,randf_range(.94,1.08))
	if creak>0. or strain<.35 or got.is_empty():return
	creak=randf_range(.7,1.5)
	var far_=1.
	if state=="tied":far_=1.-smoothstep(4.,22.,post_at().distance_to(life.here()))
	if far_>.03:game.fx.play_sound("rope_creak%d"%randi_range(0,3),(.16+.26*strain)*far_,randf_range(.84,1.02))

# The big button goes down: the noose hangs behind his hip and starts to swing from there.
func begin():
	spun=-PI*.5
	round_=randi()%4

# How far the round has climbed: 0 beside him, 1 above his head.
func aloft()->float:return smoothstep(.24,.9,life.hunt.pull)

var spun:=0.
var clockwork:=0.

# --- The string of weights --------------------------------------------------------------

func ground(q:Vector2)->float:
	return Flyover.y(q,game.walker.feet+Flyover.STEP_UP)

func lay_out(a:Vector3,b:Vector3):
	for i in POINTS:
		pts[i]=a.lerp(b,i/float(POINTS-1))
		was[i]=pts[i]
		low_[i]=ground(Vector2(pts[i].x,pts[i].z))

func start()->Vector3:return hand() if state!="tied" else foot_of_post()

func swing(dt:float):
	clockwork+=dt
	var a=start()
	var b=tip if got.is_empty() else knot(grip(got),pts[POINTS-2])
	if state=="tied" and got.is_empty():
		var at=Vector2(a.x,a.z)+Vector2(.5,.3)
		b=Vector3(at.x,ground(at)+.04,at.y)
	var span=a.distance_to(b)
	# In the air it runs out behind the noose; else it is as long as he left it.
	var whole=span*1.05 if state in ["fly","back"] else maxf(span,minf(long,span+2.2))
	if state=="tied" and got.is_empty():whole=1.6
	var each=whole/(POINTS-1)
	turn_=(turn_+1)%POINTS
	low_[turn_]=ground(Vector2(pts[turn_].x,pts[turn_].z))
	for i in range(1,POINTS-1):
		var q=pts[i]
		var by=(q-was[i])*.978
		# On the ground it drags, and what hardly moves lies still.
		if q.y<=low_[i]+.035:
			by.x*=.6
			by.z*=.6
		was[i]=q
		pts[i]=q+by+Vector3(0,-9.8*dt*dt,0)
	was[0]=pts[0]
	was[POINTS-1]=pts[POINTS-1]
	pts[0]=a
	pts[POINTS-1]=b
	# From one end to the other and back, or one of them would always have the last word.
	for n in 6:
		for k in POINTS-1:
			var i=k if n&1==0 else POINTS-2-k
			var d=pts[i+1]-pts[i]
			var l=d.length()
			if l<=each:continue
			var off=d*(1.-each/l)
			if i==0:pts[1]-=off
			elif i==POINTS-2:pts[i]+=off
			else:
				pts[i]+=off*.5
				pts[i+1]-=off*.5
	for i in range(1,POINTS-1):
		var q=pts[i]
		if q.y<low_[i]+.03:
			q.y=low_[i]+.03
			was[i].y=q.y
		for o in close:
			var x=q.x-o.x
			var z=q.z-o.y
			var r=o.z+.03
			if x*x+z*z<r*r:
				var l=maxf(.001,sqrt(x*x+z*z))
				q.x=o.x+x/l*r
				q.z=o.y+z/l*r
				was[i].x=q.x
				was[i].z=q.z
		pts[i]=q

# --- Drawing ----------------------------------------------------------------------------

func bar(k:int,a:Vector3,b:Vector3):
	var d=b-a
	if d.length_squared()<1e-6:d=Vector3(0,.001,0)
	var l=d.length()
	var to=d/l
	sheet.multimesh.set_instance_transform(k,Transform3D(Basis.looking_at(to,Vector3.UP if absf(to.y)<.98 else Vector3.RIGHT).scaled_local(Vector3(1,1,l*1.06)),(a+b)*.5))

func ring(at:Vector3,r:float,face:Basis):
	var last=at+face*Vector3(r,0,0)
	for i in RING:
		var t=TAU*(i+1)/RING
		var q=at+face*Vector3(cos(t)*r,0,sin(t)*r)
		bar(POINTS-1+i,last,q)
		last=q

func palm()->Vector3:
	var node=game.walker.figure.node
	if node==null or not node.is_inside_tree():return hand()
	return node.get_global_transform_interpolated()*game.walker.motion.palm(1)

func draw():
	var whirl=state=="" and life.hunt.aiming and life.hunt.arm=="lasso"
	sheet.visible=whirl or state!="" and pts[0].distance_to(L.xyz(life.here(),1.))<70.
	if not sheet.visible:return
	if whirl:
		# First upright beside him, then the wheel leans over until it lies flat above his head.
		var at=palm()
		var up=aloft()
		var grown=smoothstep(0.,.3,life.hunt.pull)
		var r=lerpf(.2,.48,smoothstep(0.,1.,life.hunt.pull))
		var wide=(lerpf(.2,.38,grown)+.06*up)
		var a=Vector3(life.hunt.way.x,0,life.hunt.way.y).normalized()
		var left=Vector3.UP.cross(a)
		var b=Vector3.UP.slerp(left,up)
		var out_=a*cos(spun)+b*sin(spun)
		var c=at+out_*wide+Vector3(0,.15*up,0)
		# It does not lie quite flat in its round, or it would be a wheel and not a rope.
		var n=a.cross(b).rotated(out_,.26)
		var face=Basis(out_,n,out_.cross(n))
		ring(c,r,face)
		var last=at
		for i in POINTS-1:
			var q=at.lerp(c-out_*r,(i+1.)/(POINTS-1))
			bar(i,last,q)
			last=q
		return
	var f=Engine.get_physics_interpolation_fraction()
	var shift=palm()-was[0].lerp(pts[0],f) if state!="tied" else Vector3.ZERO
	var last=Vector3.ZERO
	# Both ends are where hand and neck are in this picture, not a step ago.
	var hold=Transform3D()
	var far=Vector3.ZERO
	if not got.is_empty():
		hold=closing(grip(got,f))
		far=knot(hold,was[POINTS-2].lerp(pts[POINTS-2],f))-was[POINTS-1].lerp(pts[POINTS-1],f)
	for i in POINTS:
		var q=was[i].lerp(pts[i],f)+shift*maxf(0.,1.-i/3.)+far*maxf(0.,1.-(POINTS-1-i)/3.)
		if i>0:bar(i-1,last,q)
		last=q
	if got.is_empty():
		var spin=age*9. if state=="fly" else 0.
		var tilt=.3 if state=="fly" else 0.
		ring(last,.42 if state=="fly" else .3,Basis(Vector3(cos(spin),0,sin(spin)),tilt))
	else:ring(hold.origin,SNUG,hold.basis)

# Wide open it goes over the head, and draws tight in a moment.
func closing(g:Transform3D)->Transform3D:
	var k=smoothstep(0.,SHUT,age) if state=="held" else 1.
	if k>=1.:return g
	var x=g.basis.x
	var z=g.basis.z
	var slack=.36
	return Transform3D(Basis(x.normalized()*lerpf(slack,x.length(),k),g.basis.y,z.normalized()*lerpf(slack,z.length(),k)),from_.lerp(g.origin,smoothstep(0.,.6,k)))
