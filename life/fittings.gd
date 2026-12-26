extends Node3D
# What was done to the doors and windows of houses: boards nailed across, curtains, broken
# panes and raised sashes. One small mesh for each house that was touched, and for the one
# at hand its curtains. life/indoors.gd keeps the state; places are in the house's own frame.
const Batch=preload("res://world/batch.gd")
const Props=preload("res://world/props.gd")
const Plans=preload("res://world/plans.gd")
const FAR:=85.
const PINE:=Color("b58e5c")
const HOLE:=Color("1b2326")
const CLOTH:=["8a4f45","56697a","77745a","8b7458"]

var house
# House -> [node, what it looked like]
var shown={}
var scan:=0.

func setup(to):house=to

func clear():
	for k in shown:shown[k][0].queue_free()
	shown.clear()

# One opening as it is kept in the save: [x, z, nx, nz, width, height, sill, window].
static func build(list:Array,rows:=[])->Batch:
	var b=Batch.new()
	for i_ in list.size():
		var q=list[i_]
		var from_=b.verts.size()
		var g=q[0]
		var o=q[1]
		var n=Vector3(g[2],0,g[3])
		var r=Vector3.UP.cross(n)
		var at=Vector3(g[0],Plans.FLOOR+g[6]+g[5]*.5,g[1])
		var w=g[4]
		var h=g[5]
		b.tag=Vector2.ZERO
		if g[7]:
			b.chill=.75
			if o.get("broken",false) or o.get("open",false):
				var low=0. if o.get("broken",false) else -h*.22
				var tall=h if o.get("broken",false) else h*.56
				for face in [.045,-Plans.OUTER-.045]:
					b.tag.x=10.
					Props.card(b,at+n*face+Vector3.UP*low,n*signf(face),w,tall,HOLE)
					if not o.get("broken",false) or o.get("clear",false):continue
					# What is left of the pane stands in the frame.
					var m=n*(face+signf(face)*.012)
					for k in 5:
						var x=-w*.5+w*(k+.5)/5.
						var up=1. if k%2==0 else -1.
						var root=at+m+r*x-Vector3.UP*up*h*.5
						var tip=root+Vector3.UP*up*h*[.42,.2,.3,.16,.38][k]+r*.04
						b.tri(root-r*w*.1,root+r*w*.1,tip,Color("a9bcc2"))
						b.tri(root+r*w*.1,root-r*w*.1,tip,Color("a9bcc2"))
			var c=Color(CLOTH[absi(int(g[0]*3.)+int(g[1]*5.))%CLOTH.size()])
			b.tag.x=10.
			match int(o.get("curtain",0)):
				1:
					for k in 4:
						var x=-w*.5-.1+(w+.2)*(k+.5)/4.
						Props.card(b,at-n*(Plans.OUTER+.07+.02*(k%2))+r*x+Vector3.UP*.02,-n,(w+.2)/4.,h+.26,c*(1. if k%2 else .88))
						Props.card(b,at+n*(.05+.004*(k%2))+r*(-w*.5+w*(k+.5)/4.),n,w/4.,h-.06,c*(.8 if k%2 else .7))
				2:
					for s in [-1.,1.]:Props.card(b,at-n*(Plans.OUTER+.07)+r*s*w*.5+Vector3.UP*.02,-n,.24,h+.26,c*.92)
			if int(o.get("curtain",0))>0:b.box(at-n*(Plans.OUTER+.08)+Vector3.UP*(h*.5+.17),(r*(w+.4)+n*.04+Vector3.UP*.04).abs(),Color("4a3a2c"))
		b.chill=.7
		b.tag.x=10.
		if o.get("bars",false):
			var iron=Color("3b4145")
			for k in maxi(3,roundi(w/.17)):
				var x=-w*.5+w*(k+.5)/maxi(3,roundi(w/.17))
				b.box(at+n*.09+r*x,(r*.032+n*.032+Vector3.UP*(h+.16)).abs(),iron)
			for y in [-.4,0.,.4]:b.box(at+n*.105+Vector3.UP*h*y,(r*(w+.2)+n*.03+Vector3.UP*.045).abs(),iron*1.25)
		if o.get("plate",false) and not o.get("ajar",false):
			for face in [.03,-Plans.OUTER+.02]:
				b.box(at+n*face,(r*(w-.12)+n*.025+Vector3.UP*(h-.25)).abs(),Color("77828a"))
				for y in [-.42,0.,.42]:b.box(at+n*(face+signf(face)*.018)+Vector3.UP*h*y,(r*(w-.06)+n*.02+Vector3.UP*.07).abs(),Color("4a5257"))
		for k in int(o.get("boards",0)):
			var lean=[.07,-.05,.04][k%3]
			var x=r.rotated(n,lean)
			var turn=Basis(x,n.cross(x),n)
			var y=Vector3.UP*h*[-.24,.05,.32][k%3]
			for face in [.1,-Plans.OUTER-.11]:b.box(at+y+n*face,Vector3(w+.34,.19,.045),PINE*[1.,.9,.96][k%3],turn)
		# It goes with the wall it hangs on.
		if i_<rows.size():preload("res://world/rooms.gd").mark(b,from_,rows[i_])
	b.tag=Vector2.ZERO
	return b

func refresh(p:Vector2):
	var want={}
	for key in house.fits:
		var f=house.fits[key]
		if Vector2(f.at[0],f.at[1]).distance_to(p)>FAR:continue
		var list=[]
		for id in f.gaps:
			var o=f.gaps[id]
			# The sheet on a door swings away with it, and at hand it is part of it (life/leaves.gd).
			if o.get("plate",false) and (house.ready_ and key==house.key_of(house.s) or (int(house.doors.get(key,[0,0])[0])>>int(id))&1==1):
				o=o.duplicate()
				o.ajar=true
			list.append([f.gaps[id].g,o])
		want[key]=[f.at,list]
	if house.ready_:
		# Curtains nobody touched yet are seen from close by only.
		var key=house.key_of(house.s)
		if not want.has(key):want[key]=[house.frame(),[]]
		for g in house.gaps:
			if g.window and house.state(g.id).is_empty() and house.hung(g.id)>0:want[key][1].append([house.shape(g),{"curtain":house.hung(g.id)}])
	for key in shown.keys():
		if want.has(key) and not want[key][1].is_empty() and shown[key][1]==print_of(key,want[key][1]):continue
		shown[key][0].queue_free()
		shown.erase(key)
	for key in want:
		if shown.has(key) or want[key][1].is_empty():continue
		var at=want[key][0]
		var node=MeshInstance3D.new()
		node.mesh=build(want[key][1],house.sight.rows_of(want[key][1]) if house.ready_ and key==house.key_of(house.s) else []).mesh()
		var m=ShaderMaterial.new()
		m.shader=house.mat.shader
		m.set_shader_parameter("weathering",preload("res://art/grains.png"))
		m.set_shader_parameter("ground",at[2]+Plans.FLOOR)
		node.material_override=m
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.transform=Transform3D(Basis(Vector3.UP,-at[3]),Vector3(at[0],at[2],at[1]))
		add_child(node)
		shown[key]=[node,print_of(key,want[key][1])]

# Made anew too when he comes to the house: then it belongs to walls that can be cut.
func print_of(key,list:Array)->int:
	return hash([list,house.ready_ and key==house.key_of(house.s)])

# How high the walls of the house at hand are left standing for one who is outside; 0 for all.
var stub:=0.
func draw(dt:float):
	scan-=dt
	if scan<=0.:
		scan=.4
		refresh(house.life.here())
	var own=house.key_of(house.s) if house.ready_ else null
	var low={}
	for v in house.game.cutaway.down.values():low[house.key_of(v.it.build)]=true
	stub=house.game.cutaway.STUB-Plans.FLOOR if low.has(own) else 0.
	for key in shown:
		var m=shown[key][0].material_override
		var here=house.inside and key==own
		m.set_shader_parameter("whole",0. if here else 1.)
		m.set_shader_parameter("stub",house.game.cutaway.STUB-Plans.FLOOR if low.has(key) else 0.)
		shown[key][0].visible=not here or house.floor_==0

func lit()->Array:
	return shown.values().map(func(q):return q[0].material_override)
