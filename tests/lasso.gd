extends RefCounted
# Checks of the lasso (PART=lasso): who is caught and who is not, who pulls whom, that the rope
# goes around a trunk and not through it, never stretches and comes to rest, and that no rope is
# lost or doubled whatever becomes of it.
const L=preload("res://world/land.gd")
const Items=preload("res://life/items.gd")
const Beasts=preload("res://life/beasts.gd")
const Limbs=preload("res://life/limbs.gd")
var t
var g
var s
var r
var field:=Vector2.ZERO
var tree:=Vector4.ZERO

func _init(to):t=to

func same(ok:bool,text:String,more:=""):t.test(ok,text if more=="" else "%s: %s"%[text,more])

func stand(p:Vector2):
	g.scene.update(p,999.)
	g.scene.finish()
	g.aim=L.xyz(p)
	g.walker.gathered=Vector2(1e9,1e9)
	g.walker.hero.p=p
	g.walker.over={}
	g.walker.trip=0.
	g.walker.motion.stance=""
	s.at=p

func fresh(p:Vector2):
	s.wild.clear()
	s.undead.clear()
	s.undead.many=0.
	s.stock.list=[]
	s.fight.clear()
	s.lasso.clear()
	s.notes.clear()
	s.body.breath=1.
	s.body.tired=0.
	s.bag=[Items.make("lasso")]
	s.hunt.arm="lasso"
	stand(p)
	g.weather.shove=Vector2.ZERO

func beast(kind:int,off:Vector2)->Dictionary:
	var h=s.wild.raise(Vector2i(7100,kind),{"kind":kind,"n":1,"points":[0,0,0,0,0,0].map(func(_x):return s.here()+off),"seed":5},1,s.here()+off)
	var a=h.list[0]
	a.size=1.
	return a

func steps(n:int,stick:=Vector2.ZERO,also:=Callable()):
	for i in n:
		g.walker.step(1./120.,g,stick,false,s.lasso.slows())
		s.at=g.walker.hero.p
		s.wild.step(1./120.)
		s.undead.step(1./120.)
		s.lasso.step(1./120.)
		if also.is_valid():also.call()

# In the noose without the throw.
func caught(a:Dictionary)->Dictionary:
	var h=null
	for q in s.wild.herds.values():
		if q.list.has(a):h=q
	r.catch_({"what":"beast","it":a,"herd":h})
	r.lay_out(r.hand(),r.holds(r.got))
	return h

func run(tree_:SceneTree):
	g=load("res://coast.tscn").instantiate()
	tree_.root.add_child(g)
	for k in 3:await tree_.process_frame
	g.set_physics_process(false)
	g.life.file=""
	g.on_action("life_new")
	s=g.life
	r=s.lasso
	s.surge.share=0.
	for i in 5000:
		var q=Vector2(sin(i*1.3),cos(i*2.1))*(1500.+i*1.7)
		var v=L.sample(q)
		if v[1]>90. and v[3]<.15 and v[9]<.05 and v[4]<.05 and absf(v[7])>90. and L.slope(q).length()<.08 and L.nearest_node(q).p.distance_to(q)>500.:
			field=q
			break
	stand(field)
	# A trunk that stands by itself, with room for nine metres of rope about it.
	for far in [0,120,240]:
		stand(field+Vector2(far,0))
		var all=g.scene.solids_near(s.here(),90.)
		for o in all:
			var c=Vector2(o.x,o.y)
			if tree!=Vector4.ZERO or o.z<.1 or o.z>.6 or L.dist(c)<20.:continue
			if all.filter(func(q):return Vector2(q.x,q.y).distance_to(c)<7.).size()==1:tree=Vector4(o.x,o.y,o.z,0)
		if tree!=Vector4.ZERO:break
	print("LASSO field %s, tree %s, solids at the field %d"%[field,tree,g.scene.solids_near(field,12.).size()])
	same(field!=Vector2.ZERO and tree!=Vector4.ZERO,"there is an open field and a tree by itself")
	throws()
	tug()
	around()
	dead()
	loads()
	kept()
	hand()
	necks()

func throws():
	fresh(field)
	var got=0
	var least=9.
	for i in 40:
		fresh(field)
		var a=beast(Beasts.SHEEP,Vector2(5,0))
		a.mood="calm"
		a.goal=a.p
		# A beginner each time: every catch teaches him something.
		s.skills.clear()
		r.throw(Vector2.RIGHT,1.)
		for k in 200:
			r.step(1./120.)
			if r.state!="fly":break
		if r.state=="held":got+=1
		same(s.bag.size()==1 and Items.count(s.bag,"lasso")==1,"the rope is still his") if i==0 else null
	same(got>=22 and got<=39,"five metres off most throws catch a sheep, not all",str(got))
	# A deer that stands side on has its neck a metre from its middle.
	got=0
	for i in 40:
		fresh(field)
		var a=beast(Beasts.DEER,Vector2(5,0))
		a.mood="calm"
		a.goal=a.p
		# A beginner each time: every catch teaches him something.
		s.skills.clear()
		a.yaw=0. if i%2==0 else PI
		r.throw(Vector2.RIGHT,1.)
		for k in 200:
			r.step(1./120.)
			if r.state!="fly":break
		if r.state=="held":got+=1
	same(got>=16 and got<=38,"a deer that stands side on is caught as often as not",str(got))
	fresh(field)
	r.throw(Vector2.RIGHT,1.)
	steps(400)
	same(r.state=="" and s.has("lasso"),"an empty noose is gathered in again",r.state)
	for kind in r.SLIPS:
		fresh(field)
		beast(kind,Vector2(4,0))
		same(r.target(s.here(),Vector2.RIGHT,8.).is_empty(),Beasts.WHAT[kind].name+" slips out of a noose")
	fresh(field)
	s.hunt.hold()
	same(s.hunt.aiming and s.hunt.look()=="lasso_up","he whirls it")
	s.hunt.pull=.1
	s.hunt.loose()
	same(r.state=="","a turn too few and nothing flies")
	s.hunt.hold()
	s.hunt.pull=1.
	s.hunt.loose()
	same(r.state=="fly" and s.hunt.look()=="","let go it flies, and his hand is empty")

func tug():
	# Who has its way: a deer drags him, a sheep hardly.
	var went={}
	for kind in [Beasts.SHEEP,Beasts.DEER,Beasts.COW]:
		fresh(field)
		var a=beast(kind,Vector2(6,0))
		caught(a)
		var over=[0.]
		var from=s.here()
		steps(360,Vector2.ZERO,func():
			if r.state=="held":over[0]=maxf(over[0],r.path(r.ends())-r.long))
		went[kind]=s.here().distance_to(from)
		same(over[0]<.3,Beasts.WHAT[kind].name+" does not stretch the rope","%.2f m"%over[0])
	same(went[Beasts.DEER]>went[Beasts.SHEEP],"a deer drags him farther than a sheep","%.1f, %.1f, inek %.1f"%[went[Beasts.DEER],went[Beasts.SHEEP],went[Beasts.COW]])
	same(went[Beasts.DEER]>.4,"it does drag him","%.1f m"%went[Beasts.DEER])
	fresh(field)
	var a=beast(Beasts.SHEEP,Vector2(6,0))
	var h=caught(a)
	steps(120*24)
	same(r.state=="held" and r.got.left<=0.,"a sheep gives in",str(r.got.get("left",-1)))
	a.p=s.here()+Vector2(7.,0)
	r.long=7.2
	var ring=r.path(r.ends())
	s.hunt.hold()
	same(r.hauling,"the big button hauls")
	steps(120*6)
	s.hunt.loose()
	same(r.path(r.ends())<minf(ring,3.),"hand over hand it comes to him","%.1f -> %.1f"%[ring,r.path(r.ends())])
	same(not r.hauling,"and stops when he lets the button go")
	var from=s.here()
	steps(120*5,Vector2(0,1))
	same(s.here().distance_to(from)>4. and a.p.distance_to(s.here())<r.long+1.,"it walks behind him","%.1f, %.1f"%[s.here().distance_to(from),a.p.distance_to(s.here())])
	steps(200)
	a.p=s.here()+Vector2(1.5,0)
	same(r.offers(s.here()).any(func(o):return o.do=="rope_keep"),"tired out it can join his own")
	r.keep()
	same(s.stock.list.size()==1 and h.list.is_empty() and r.state=="held" and is_same(r.got.it,s.stock.list[0]),"now it is his, still on the rope")
	r.let_go()
	same(not s.stock.list[0].has("rope") and s.has("lasso"),"let off the rope")
	# The fierce ones turn on him, and a bear is too much for any rope.
	fresh(field)
	a=beast(Beasts.BOAR,Vector2(6,0))
	caught(a)
	steps(40)
	same(a.mood=="charge","a boar turns on him",a.mood)
	fresh(field)
	a=beast(Beasts.BEAR,Vector2(7.5,0))
	caught(a)
	r.post={"p":field+Vector2(0,.2),"r":.2}
	r.tie(r.post)
	s.at=field+Vector2(-30,0)
	g.walker.hero.p=s.at
	for i in 120*12:
		s.wild.step(1./120.)
		r.step(1./120.)
		if r.state!="tied" or r.got.is_empty():break
	same(r.got.is_empty(),"a bear tears itself loose")

func around():
	# Around the trunk, not through it.
	var c=Vector2(tree.x,tree.y)
	fresh(c+Vector2(-3,.05))
	var a=beast(Beasts.SHEEP,Vector2(6,0))
	caught(a)
	r.got.left=0.
	r.long=r.path(r.ends())+.8
	var in_it=[0,0]
	var far=[0.]
	steps(120*3,Vector2.ZERO,func():
		for i in range(1,r.POINTS-1):
			if Vector2(r.pts[i].x,r.pts[i].z).distance_to(c)<tree.z-.02:in_it[0]+=1
		in_it[1]=maxi(in_it[1],r.bends.size())
		far[0]=maxf(far[0],a.p.distance_to(s.here())))
	same(in_it[1]>=1,"the rope lies against the trunk")
	same(in_it[0]==0,"no part of it goes through",str(in_it[0]))
	r.let_go()
	# Tied there, it goes round and round no farther than the rope.
	fresh(c+Vector2(-.9,0))
	a=beast(Beasts.SHEEP,Vector2(-3.,0))
	caught(a)
	var o=r.offers(s.here()).filter(func(q):return q.do=="rope_tie")
	same(o.size()==1,"at a tree he can make it fast")
	if o.is_empty():return
	r.tie(o[0].arg)
	same(r.state=="tied" and not s.has("lasso"),"the rope hangs at the tree and not in his bag")
	r.got.left=0.
	stand(c+Vector2(-18,0))
	var most=0.
	for i in 120*30:
		s.wild.step(1./120.)
		r.step(1./120.)
		most=maxf(most,a.p.distance_to(c))
	same(most<r.long+.3,"it goes no farther than the rope","%.1f of %.1f"%[most,r.long])
	# With a fresh deer on it too: once round the trunk, the trunk bears it while he ties the knot.
	r.clear()
	fresh(c+Vector2(-.9,0))
	var d=beast(Beasts.DEER,Vector2(-5.,0))
	caught(d)
	o=r.offers(s.here()).filter(func(q):return q.do=="rope_tie")
	s.start("rope_tie",o[0].arg)
	same(s.doing.get("do","")=="rope_tie","he kneels to tie it")
	var stood=s.here()
	for i in 120*3:
		if s.doing.is_empty():break
		s.doing.left-=1./120.
		s.wild.step(1./120.)
		r.step(1./120.)
		if s.doing.left<=0.:s.finish()
	same(r.state=="tied" and s.here().distance_to(stood)<.05,"and a deer that pulls does not tear him away from it","%s %.2f"%[r.state,s.here().distance_to(stood)])
	r.clear()
	fresh(c+Vector2(-.9,0))
	a=beast(Beasts.SHEEP,Vector2(-3.,0))
	caught(a)
	r.tie(r.post_near(s.here()))
	r.got.left=0.
	stand(c+Vector2(-18,0))
	# At rest nothing trembles.
	a.goal=a.p
	a.speed=0.
	var shake=0.
	for i in 600:
		r.step(1./120.)
	var at=r.pts.duplicate()
	for i in 120:
		r.step(1./120.)
		for k in r.POINTS:shake=maxf(shake,r.pts[k].distance_to(at[k]))
	same(shake<.03,"a rope at rest lies still, to less than a pixel","%.3f m"%shake)
	var kept_=r.pack()
	same(kept_.has("item"),"it is written down")
	var again=str_to_var(var_to_str(kept_))
	s.wild.clear()
	r.clear()
	r.unpack(again)

	same(r.state=="tied" and r.got.is_empty(),"it still hangs there the next day")
	stand(c+Vector2(-.9,0))
	same(r.offers(s.here()).any(func(q):return q.do=="rope_off"),"and can be taken off")
	r.let_go()
	same(Items.count(s.bag,"lasso")==1,"one rope, not two",str(Items.count(s.bag,"lasso")))

func dead():
	fresh(field)
	var u=s.undead
	var z=u.rise(s.here()+Vector2(5,0),0,41)
	z.heat=0.
	r.catch_({"what":"dead","it":z})
	r.lay_out(r.hand(),r.holds(r.got))
	r.hauling=true
	var fell=[false]
	steps(90,Vector2.ZERO,func():
		if z.mood=="down":fell[0]=true)
	same(fell[0],"one of the dead loses its leg on a tight rope",z.mood)
	var from=z.p
	r.hauling=true
	r.long-=.9
	steps(60)
	same(z.p.distance_to(s.here())<from.distance_to(s.here())-.3,"and is dragged over the ground","%.1f -> %.1f"%[from.distance_to(s.here()),z.p.distance_to(s.here())])
	same(z.mood=="down","it does not get up while he pulls",z.mood)
	r.let_go()
	# Already upon him, one that walks at him falls on its back, away from him.
	fresh(field)
	z=u.rise(s.here()+Vector2(1.7,0),0,42)
	z.heat=0.
	z.yaw=Vector2.UP.angle_to(Vector2.LEFT)
	r.catch_({"what":"dead","it":z})
	r.hauling=true
	var ticks=0
	while z.mood!="down" and ticks<120:
		steps(1)
		ticks+=1
	same(z.mood=="down" and z.clip=="back" and ticks<60,"a jerk throws one that is nearly upon him on its back","%s %s %d"%[z.mood,z.clip,ticks])
	r.let_go()
	# Tied to a tree it cannot reach him.
	var c=Vector2(tree.x,tree.y)
	fresh(c+Vector2(-1.,0))
	z=u.rise(c+Vector2(-3.,0),0,43)
	r.catch_({"what":"dead","it":z})
	r.tie(r.post_near(s.here()))
	same(r.state=="tied","tied to a tree")
	stand(c+Vector2(-16,0))
	var most=0.
	for i in 120*14:
		z.heat=9.
		z.goal=s.here()
		u.step(1./120.)
		r.step(1./120.)
		most=maxf(most,z.p.distance_to(c))
	same(most<r.long+.4,"it cannot come farther than its rope","%.1f of %.1f"%[most,r.long])
	u.fell(z,Vector2.RIGHT)
	r.step(1./120.)
	same(r.got.is_empty() and r.state=="tied","killed, it lies there and the rope is free")

func loads():
	fresh(field)
	var c=s.wild.lay(Beasts.DEER,true,field+Vector2(3,0),0.,1.)
	r.catch_({"what":"thing","it":c,"kg":95.})
	r.lay_out(r.hand(),r.holds(r.got))
	var from=c.p
	steps(120*4,Vector2(0,1))
	same(c.p.distance_to(from)>.8,"a carcass is dragged behind him","%.1f"%c.p.distance_to(from))
	same(r.slows()<.95,"and it is slow work","%.2f"%r.slows())
	same(s.wild.carcass_at(c.p)!=null,"it can be cut up where it came to")

func kept():
	# Whatever ends it, there is one rope.
	for how in ["swim","door","other","drop"]:
		fresh(field)
		var a=beast(Beasts.GOAT,Vector2(5,0))
		caught(a)
		steps(10)
		match how:
			"swim":s.swimming=true
			"door":s.house.inside=true
			"other":s.hunt.arm=""
			"drop":r.let_go()
		r.step(1./120.)
		same(r.state=="back" and not a.has("rope") and Items.count(s.bag,"lasso")==1,"let go: "+how,r.state)
		s.swimming=false
		s.house.inside=false
	fresh(field)
	var a=beast(Beasts.GOAT,Vector2(5,0))
	caught(a)
	s.bag=[]
	r.step(1./120.)
	same(r.state=="back","a rope he no longer has holds nothing")
	fresh(field)
	var us=Time.get_ticks_usec()
	a=beast(Beasts.GOAT,Vector2(5,0))
	caught(a)
	us=Time.get_ticks_usec()
	for i in 600:r.step(1./120.)
	print("LASSO one step %.0f us"%((Time.get_ticks_usec()-us)/600.))
	r.clear()
	same(r.pack().is_empty(),"nothing is written down without a rope")

# The hand travels: from his side in rounds up over his head, out after the noose and to the
# rope, never from one place to another at once.
func hand():
	fresh(field)
	var a=beast(Beasts.SHEEP,Vector2(5.,0))
	a.goal=a.p
	var m=g.walker.motion
	var frame=func(i:int):
		s.hunt.step(1./120.)
		s.lasso.step(1./120.)
		if i&1:return
		s.show_body(1./60.)
		m.tick(1./60.)
	for i in 120:frame.call(i)
	var was=m.palm(1)
	var most=0.
	var early=0.
	var turns=0
	var last=0.
	var when=""
	var thrown=0.
	s.hunt.hold()
	for i in 120*5:
		if i==200:s.hunt.loose()
		frame.call(i)
		if i&1:continue
		var at=m.palm(1)
		# The throw itself may be as fast as an arm throws.
		var fast=at.distance_to(was)*60.
		if i>=200 and i<212:
			thrown=maxf(thrown,fast)
		elif fast>most:
			most=at.distance_to(was)*60.
			when="%.2f s %s"%[i/120.,s.lasso.state]
		was=at
		if i<30:early=maxf(early,at.y)
		if i<200 and at.y>1.7:turns+=1
	same(early<1.25,"a quarter of a second after the button his hand is still below the shoulder","%.2f m"%early)
	same(turns>20,"then it goes round above his head",str(turns))
	same(thrown>5. and thrown<24.,"he throws with a swing of the arm","%.1f m/s"%thrown)
	same(most<9.,"the hand never jumps","%.1f m/s at %s"%[most,when])
	same(s.lasso.hands_>.95 or s.lasso.state!="held","both hands are at the rope that holds something","%s %.2f"%[s.lasso.state,s.lasso.hands_])
	# Every sound of it is in the bank.
	for key in ["rope_throw","rope_catch","rope_land","rope_drag","rope_knot"]+range(4).map(func(k):return "rope_turn%d"%k)+range(4).map(func(k):return "rope_creak%d"%k)+range(3).map(func(k):return "rope_haul%d"%k):
		if not g.fx.BANK.has(key):same(false,"sound "+key)

# The noose lies round the neck, whatever the beast is doing: the skin where it sits stays within
# the ring in every movement, on all sides of its middle.
func necks():
	fresh(field)
	var W=s.wild
	var wrong=[]
	var out_=[]
	for k in W.sheets.size():
		if W.sheets[k]==null or k/2 in r.SLIPS:continue
		if not W.NECKS.has(k):
			wrong.append(k)
			continue
		var q=girth(k)
		var n=W.NECKS[k]
		if Vector2(q[0].y,q[0].z).distance_to(Vector2(n[0],n[1]))>.004 or Vector2(q[1].y,q[1].z).angle_to(Vector2(n[2],n[3]))>.03 or absf(q[2]-n[4])>.004 or absf(q[3]-n[5])>.004:wrong.append([k,q])
		var skin=ringed(W.sheets[k].mesh.surface_get_arrays(0),W.GRIP)
		for name in Limbs.CLIPS:
			var c=Limbs.CLIPS[name]
			for i in range(0,c[1],3):
				var how=Color(c[0]+i,c[0]+mini(i+1,c[1]-1),.4,0.)
				var at=Transform3D(Basis(Vector3.UP,.7).scaled(Vector3.ONE*1.1),Vector3(3,1,-2))
				var ring=W.round_neck(k,at,how).affine_inverse()
				var a=W.joint_of(W.necks[k],0,how)
				var b=W.joint_of(W.necks[k],2,how)
				var sides=[0.,0.,0.,0.]
				var far=0.
				for p in skin:
					var v=Vector4(p.x,p.y,p.z,1.)
					var o=ring*(at*(Vector3(a[0].dot(v),a[1].dot(v),a[2].dot(v)).lerp(Vector3(b[0].dot(v),b[1].dot(v),b[2].dot(v)),W.GRIP)))
					far=maxf(far,Vector2(o.x,o.z).length())
					sides=[maxf(sides[0],o.x),maxf(sides[1],-o.x),maxf(sides[2],o.z),maxf(sides[3],-o.z)]
				if far>r.SNUG+.06 or sides.min()<.8:out_.append([k,name,i,snappedf(far,.01),snappedf(sides.min(),.01)])
	same(wrong.is_empty(),"the sizes of the necks are those of the skins",str(wrong))
	same(out_.is_empty(),"the noose goes round the neck in every movement","%d %s"%[out_.size(),out_.slice(0,4)])
	# The rope ends at the noose and nowhere else.
	var a=beast(Beasts.DEER,Vector2(0,-4))
	caught(a)
	var off=[0.]
	steps(240,Vector2.ZERO,func():
		if not r.got.is_empty():off[0]=maxf(off[0],r.pts[r.POINTS-1].distance_to(r.holds(r.got))))
	same(off[0]>.04 and off[0]<.2,"the rope is tied to the noose","%.2f m from its middle"%off[0])
	# One on two legs has it above the ankle.
	fresh(field)
	var z=s.undead.rise(field+Vector2(0,-4),0,31)
	r.catch_({"what":"dead","it":z})
	r.lay_out(r.hand(),r.holds(r.got))
	var low=9.
	var high=0.
	for i in 40:
		z.clip="drag"
		z.t=i/40.
		var c=r.grip(r.got)
		low=minf(low,c.origin.y-z.y)
		high=maxf(high,c.origin.y-z.y)
	same(low>.06 and high<.6 and absf(r.grip(r.got).basis.x.length()-.062)<.02,"a dead one has it above its foot","%.2f to %.2f m"%[low,high])
	fresh(field)

# The neck where the noose sits: [middle, along, half width, half height] at rest. The skin says
# itself how far up the neck it is, by the joints it hangs on.
func girth(k:int)->Array:
	var from=s.wild.sheets[k].mesh.surface_get_arrays(0)
	var all=[ringed(from,s.wild.GRIP-.15),ringed(from,s.wild.GRIP),ringed(from,s.wild.GRIP+.15)]
	if all.any(func(l):return l.is_empty()):return []
	var mid=all.map(func(l):
		var low=l[0]
		var high=l[0]
		for p in l:
			low=low.min(p)
			high=high.max(p)
		return (low+high)*.5)
	var along=(mid[2]-mid[0]).normalized()
	var up=Vector3.RIGHT.cross(along).normalized()
	var low=Vector2(INF,INF)
	var high=-low
	for p in all[1]:
		var flat=Vector2(p.x,(p-mid[1]).dot(up))
		low=low.min(flat)
		high=high.max(flat)
	return [mid[1]+up*(low.y+high.y)*.5,along,(high.x-low.x)*.5,(high.y-low.y)*.5]

static func ringed(from:Array,share:float)->Array:
	var skin=from[Mesh.ARRAY_VERTEX]
	var on=from[Mesh.ARRAY_TEX_UV]
	var more=from[Mesh.ARRAY_TEX_UV2]
	var index=from[Mesh.ARRAY_INDEX]
	var spine=[Limbs.CHEST,Limbs.NECK,Limbs.NAPE,Limbs.HEAD]
	var up=func(n):
		if not int(on[n].x) in spine or not int(on[n].y) in spine or on[n].x==on[n].y:return -1.
		return spine.find(int(on[n].x))-1.+1.-more[n].x
	var out=[]
	for i in range(0,index.size(),3):
		for e in 3:
			var n=index[i+e]
			var m=index[i+(e+1)%3]
			var a=up.call(n)
			var b=up.call(m)
			if a<-.99 or b<-.99 or (a<share)==(b<share):continue
			out.append(skin[n].lerp(skin[m],(share-a)/(b-a)))
	return out
