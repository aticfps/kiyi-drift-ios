extends Node3D
# Garaj odası: tek ağ. Köken arabanın altı; kamera tarafı açık.
const Batch=preload("res://world/batch.gd")
func build(neon:=Color("e8a33a")):
	var b=Batch.new()
	var W=6.2
	var D=5.4
	var H=4.2
	var wall=Color("4a4d5c")
	var low=Color("343643")
	# Zemin: derzli beton levhalar, arabanın altında boyalı kare.
	for i in 7:
		for j in 7:
			var c=Color("6d6a70").lightened(.05*fposmod(sin(i*12.9+j*78.2)*437.5,1.))
			b.box(Vector3(-W-1.+(i+.5)*2.1,-.05,-D+(j+.5)*2.1),Vector3(2.07,.1,2.07),c)
	b.box(Vector3(0,-.09,0),Vector3(40,.05,40),Color("2a2a33"))
	for e in [-1.,1.]:
		b.box(Vector3(e*2.05,.004,0.),Vector3(.09,.01,6.6),Color("d9a23c"))
		b.box(Vector3(0.,.004,e*3.3),Vector3(4.1,.01,.09),Color("d9a23c"))
	# Arka ve yan duvarlar: altı koyu kuşak, üstü tuğla.
	for y in 13:
		for i in 22:
			var g=fposmod(sin(y*41.3+i*17.7)*951.,1.)
			var x=-W-.6+(i+.5*(y%2))*.62
			b.box(Vector3(x,1.25+y*.24,-D-.02),Vector3(.6,.22,.1),wall.lightened(.09*g) if g<.93 else Color("5d5560"))
	b.box(Vector3(0,2.,-D-.12),Vector3(W*2+2,4.6,.1),low.darkened(.3))
	b.box(Vector3(0,.56,-D),Vector3(W*2+2,1.14,.12),low)
	b.box(Vector3(0,1.15,-D+.03),Vector3(W*2+2,.05,.12),Color("d9a23c"))
	for e in [-1.,1.]:
		b.box(Vector3(e*(W+.7),2.,-D*.5),Vector3(.1,4.4,D+1.),wall.darkened(.12))
		b.box(Vector3(e*(W+.64),.56,-D*.5),Vector3(.1,1.14,D+1.),low)
		b.box(Vector3(e*(W+.6),1.15,-D*.5),Vector3(.1,.05,D+1.),Color("d9a23c"))
	# Kepenk.
	for y in 11:b.box(Vector3(2.9,.14+y*.27,-D+.1),Vector3(3.5,.24,.07),Color("8b8f9b").darkened(.08*(y%2)))
	for e in [-1.,1.]:b.box(Vector3(2.9+e*1.84,1.55,-D+.12),Vector3(.16,3.1,.12),Color("d9a23c"))
	b.box(Vector3(2.9,3.2,-D+.16),Vector3(3.9,.36,.26),Color("3b3d49"))
	# Raf: lastikler, kutular, bidonlar.
	for y in [.25,1.15,2.05]:b.box(Vector3(-3.9,y,-D+.45),Vector3(3.,.06,.75),Color("9a6b3f"))
	for x in [-5.35,-2.45]:for z in [.12,.8]:b.box(Vector3(x,1.35,-D+z),Vector3(.07,2.7,.07),Color("2a2c36"))
	for i in 5:
		b.rod(Vector3(-5.05+i*.31,.62,-D+.45),Vector3(-4.8+i*.31,.62,-D+.45),.34,Color("23222a"),14)
		b.rod(Vector3(-4.81+i*.31,.62,-D+.45),Vector3(-4.795+i*.31,.62,-D+.45),.2,Color("a9adb8"),10)
	b.box(Vector3(-2.95,.5,-D+.45),Vector3(.62,.44,.5),Color("b8322a"))
	for i in 5:b.box(Vector3(-5.1+i*.5,1.4,-D+.42),Vector3(.36,.42,.4),[Color("35617b"),Color("c9973f"),Color("8a8f99"),Color("3f7d5a"),Color("c8392b")][i])
	for i in 4:b.rod(Vector3(-5.+i*.42,2.08,-D+.4),Vector3(-5.+i*.42,2.42,-D+.4),.13,[Color("d96f2c"),Color("7fb8c2"),Color("e8e2cf"),Color("6d4a86")][i],10)
	b.box(Vector3(-3.1,2.3,-D+.42),Vector3(.7,.4,.42),Color("6b5a48"))
	# Takım dolabı ve tezgâh, solda.
	b.box(Vector3(-W+.1,.5,-2.6),Vector3(.8,1.,1.5),Color("b8322a"))
	for y in 4:
		b.box(Vector3(-W+.52,.2+y*.22,-2.6),Vector3(.03,.18,1.4),Color("d2483c"))
		b.box(Vector3(-W+.55,.24+y*.22,-2.6),Vector3(.03,.025,.9),Color("d8dae0"))
	b.box(Vector3(-W+.1,1.04,-2.6),Vector3(.9,.07,1.6),Color("3b3d49"))
	b.box(Vector3(-W,1.22,-2.2),Vector3(.4,.26,.34),Color("35617b"))
	# Yedek motor, askıda.
	b.box(Vector3(W-.5,.42,-3.),Vector3(.7,.5,.9),Color("6a6e79"))
	b.box(Vector3(W-.5,.72,-3.),Vector3(.5,.2,.8),Color("b8322a"))
	for i in 4:b.rod(Vector3(W-.86,.62,-3.3+i*.2),Vector3(W-1.05,.36,-3.3+i*.2),.035,Color("c9973f"),6)
	for z in [-3.4,-2.6]:b.box(Vector3(W-.5,.09,z),Vector3(.9,.12,.08),Color("2a2c36"))
	for i in 3:
		b.rod(Vector3(W-.3,.13+i*.26,-4.6),Vector3(W-.3,.37+i*.26,-4.6),.4,Color("201d21"),16)
		b.rod(Vector3(W-.3,.36+i*.26,-4.6),Vector3(W-.3,.385+i*.26,-4.6),.22,Color("2e2b33"),12)
	# Işıklar kendi ışıldar.
	b.tag=Vector2(1.,1.1)
	for x in [-3.4,0.,3.4]:b.box(Vector3(x,3.9,-D+.5),Vector3(2.2,.05,.12),Color("fff3d2"))
	b.tag=Vector2(1.,.9)
	var G={"A":[2,5,7,5,5],"P":[6,5,6,4,4],"E":[7,4,6,4,7],"X":[5,5,2,5,5]}
	var px=.13
	var t="APEX"
	for i in 4:for r in 5:for c in 3:
		if G[t[i]][r]>>(2-c)&1:b.box(Vector3(-1.35+(i*4+c)*px,2.62-r*px,-D+.14),Vector3(px*.86,px*.86,.05),neon)
	b.tag=Vector2.ZERO
	var m=MeshInstance3D.new()
	m.mesh=b.mesh()
	m.material_override=ShaderMaterial.new()
	m.material_override.shader=preload("res://race/room.gdshader")
	m.name="oda"
	add_child(m)
	return m.material_override
