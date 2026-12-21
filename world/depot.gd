extends RefCounted
const L=preload("res://world/land.gd")
const Batch=preload("res://world/batch.gd")

static func build(root,mat,center):
	var lamps=[]
	var b=Batch.new()
	var rng=RandomNumberGenerator.new()
	rng.seed=816
	# Paver joints, fallen leaves and weeds on the verges around the relay.
	for side in [-1,1]:
		for j in 48:
			var z=center.y-17.+j*.74
			var p=Vector2(L.road(z)+side*4.85,z)
			b.box(L.xyz(p,-.063),Vector3(.31,.19,.714),Color("a19c8c")*rng.randf_range(.68,1.09),Basis(Vector3.UP,.3))
			for i in 8:
				var at=p+Vector2(side*rng.randf_range(.25,4.),rng.randf_range(-.4,.4))
				var sprig=L.xyz(at,-.06)
				var hue=Color("47552c").lerp(Color("ab9b43"),rng.randf())
				for k in 4:
					var h=rng.randf_range(.16,.64)
					var x=k*.066
					var origin=sprig+Vector3(x,0,0)
					b.tri(origin,origin+Vector3(.077,0,0),origin+Vector3(.11,h,.05),hue*rng.randf_range(.72,1.29))
		for i in 210:
			var z=center.y+rng.randf_range(-15.,17.)
			var p=Vector2(L.road(z)+side*rng.randf_range(2.25,5.9),z)
			b.box(L.xyz(p,.037),Vector3(.043+rng.randf()*.095,.022,.09+rng.randf()*.074),Color("856342").lerp(Color("e1a246"),rng.randf()),Basis(Vector3.UP,rng.randf()*PI))
	b.put(root,mat,false)
	for side in [-1.,1.]:
		b=Batch.new()
		var z=center.y+side*5.
		var loc=L.xyz(Vector2(L.road(z)+side*5.75,z))
		b.rod(loc,loc+Vector3.UP*4.8,.092,Color("393538"),6,.06)
		b.rod(loc+Vector3.UP*4.76,loc+Vector3(-side*1.4,5.,0),.065,Color("353643"))
		b.box(loc+Vector3(-side*1.44,5.,0),Vector3(.79,.18,.39),Color("34313b"))
		b.box(loc+Vector3(-side*1.44,4.88,0),Vector3(.61,.09,.29),Color(2.7,2.0,1.05))
		var at=Vector2(loc.x,z)
		var item=root.scene.settlement.register(b,at,"pole")
		root.scene.solid(at,.126)
		item.solid=root.scene.obstacles.back()
		root.scene.settlement.entries[item.solid]=item
		lamps.append(item)
	return lamps

static func player(parent,mat,main):
	var root=Node3D.new()
	parent.add_child(root)
	var top=Node3D.new()
	root.add_child(top)
	var b=Batch.new()
	var jacket=Color("f6a424") if main else Color("943339")
	var dark=Color("24232a")
	var boots=Color("241f20")
	var jeans=Color("334c60") if main else Color("30333d")
	var skin=Color("ce8856")
	b.box(Vector3(0,.91,0),Vector3(.5,.61,.37),jacket)
	b.box(Vector3(0,.68,0),Vector3(.53,.12,.405),boots)
	b.box(Vector3(0,1.23,0),Vector3(.47,.14,.41),jacket*.69)
	b.box(Vector3(0,1.491,-.045),Vector3(.407,.432,.412),skin if main else dark)
	b.box(Vector3(0,1.68,-.008),Vector3(.472,.196,.471),dark)
	b.box(Vector3(0,1.54,.128),Vector3(.45,.195,.21),boots)
	b.box(Vector3(0,1.535,-.255),Vector3(.417,.094,.056),Color("30353a") if main else Color("cb6743"))
	b.box(Vector3(0,1.633,-.267),Vector3(.43,.065,.21),dark)
	b.box(Vector3(0,.974,.234),Vector3(.421,.49,.23),Color("474331"))
	b.box(Vector3(0,1.077,.353),Vector3(.38,.165,.046),Color("776546"))
	for s in [-1.,1.]:
		b.box(Vector3(.161*s,1.04,-.185),Vector3(.055,.38,.048),boots)
		b.box(Vector3(.28*s,1.08,-.117),Vector3(.174,.223,.424),jacket*.88)
		b.box(Vector3(.18*s,1.09,-.367),Vector3(.169,.148,.345),jacket,Basis(Vector3.UP,s*.49))
		b.box(Vector3(.086*s,1.094,-.508),Vector3(.154,.14,.132),skin)
	b.box(Vector3(.042,1.17,-.673),Vector3(.124,.142,.561),Color("161b26"))
	b.box(Vector3(.042,1.246,-.58),Vector3(.089,.028,.236),Color("657684"))
	b.box(Vector3(.042,1.034,-.613),Vector3(.097,.192,.11),dark)
	b.put(top,mat)
	var legs=[]
	for s in [-1.,1.]:
		b=Batch.new()
		b.box(Vector3(0,-.283,0),Vector3(.197,.576,.238),jeans)
		b.box(Vector3(0,-.555,-.044),Vector3(.207,.209,.31),boots)
		var leg=b.put(root,mat)
		leg.position=Vector3(.128*s,.66,0)
		legs.append(leg)
	return {"body":root,"top":top,"legs":legs,"p":Vector2.ZERO,"hp":6 if main else 3,"cool":0.,"pulse":0.,"walk":0.,"aim":Vector2.DOWN,"fired":0,"target":Vector2.ZERO}
